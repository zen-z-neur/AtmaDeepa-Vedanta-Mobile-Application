'use strict';
const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const runtimeRequire = require('node:module').createRequire(require.resolve('../../website/package.json'));
const admin = runtimeRequire('firebase-admin/app');
const { getFirestore, Timestamp } = runtimeRequire('firebase-admin/firestore');
const { initializeTestEnvironment, assertFails, assertSucceeds } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, serverTimestamp } = require('firebase/firestore');
const { createContentStore } = require('../../website/lib/content_store');
if (!process.env.FIRESTORE_EMULATOR_HOST) throw new Error('This integration suite requires the Firestore emulator. It must never run against production.');
const projectId = 'demo-atmadeepa';
let environment, db, store;
before(async () => {
  environment = await initializeTestEnvironment({ projectId, firestore: { rules: fs.readFileSync(require.resolve('../firestore.rules'), 'utf8') } });
  admin.initializeApp({ projectId }); db = getFirestore(); store = createContentStore(db, admin);
});
after(async () => { await environment?.cleanup(); await db?.terminate(); if (admin.getApps().length) await admin.deleteApp(admin.getApp()); });
test('rules isolate owners and reject anonymous, cross-user and malformed writes', async () => {
  const alice = environment.authenticatedContext('alice', { firebase: { sign_in_provider: 'password' } }).firestore();
  const bob = environment.authenticatedContext('bob', { firebase: { sign_in_provider: 'password' } }).firestore();
  const guest = environment.unauthenticatedContext().firestore();
  const anonymous = environment.authenticatedContext('alice', { firebase: { sign_in_provider: 'anonymous' } }).firestore();
  const data = { userId: 'alice', schemaVersion: 1, bookmarks: ['gita_1_1'], positions: {}, settings: {}, revision: 1, updatedAt: serverTimestamp() };
  await assertSucceeds(setDoc(doc(alice, 'users/alice/userData/sync'), data));
  await assertSucceeds(getDoc(doc(alice, 'users/alice/userData/sync')));
  for (const client of [bob, guest, anonymous]) {
    await assertFails(getDoc(doc(client, 'users/alice/userData/sync')));
    await assertFails(setDoc(doc(client, 'users/alice/userData/sync'), { ...data, revision: 2 }));
  }
  await assertFails(setDoc(doc(alice, 'users/alice/userData/sync'), data)); // stale revision
  await assertFails(setDoc(doc(alice, 'users/alice/userData/sync'), { ...data, revision: 2, role: 'admin' }));
  await assertFails(setDoc(doc(alice, 'verses/injected'), { sanskritVerse: 'x' }));
});
test('draft editing enforces parents, uniqueness, revisions, soft deletes and audit history', async () => {
  const actor = { uid: 'editor', role: 'editor' };
  await store.mutate('scriptures', 'gita', { titleEnglish: 'Gita', titleSanskrit: 'गीता', category: 'BHAGAVAD_GITA' }, 0, actor);
  await store.mutate('chapters', 'gita_ch_1', { scriptureId: 'gita', chapterNumber: 1, titleEnglish: 'One', titleSanskrit: 'प्रथम' }, 0, actor);
  const verse = { scriptureId: 'gita', chapterNumber: 1, verseNumber: 1, sanskritVerse: 'धर्म', translations: { ne: { meaning: 'अर्थ', source: 'edition A' } } };
  await store.mutate('verses', 'gita_1_1', verse, 0, actor);
  await assert.rejects(store.mutate('verses', 'duplicate', verse, 0, actor), /already exists/);
  await assert.rejects(store.mutate('verses', 'gita_1_1', { sanskritVerse: 'नव' }, 0, actor), /changed/);
  await assert.rejects(store.mutate('scriptures', 'gita', {}, 1, actor, true), /child records/);
  await store.mutate('verses', 'gita_1_1', { translations: { ne: { commentary: 'भाष्य' } } }, 1, actor);
  let verseDoc = await db.doc('verses/gita_1_1').get();
  assert.equal(verseDoc.data().translations.ne.source, 'edition A');
  assert.equal(verseDoc.data().translations.ne.meaning, 'अर्थ');
  await store.mutate('verses', 'gita_1_2', { ...verse, verseNumber: 2 }, 0, actor);
  await store.mutate('verses', 'gita_1_2', {}, 1, actor, true);
  assert.equal((await db.doc('verses/gita_1_2').get()).data().isDeleted, true);
  assert.ok((await db.collection('audit_logs').get()).size >= 6);
  const client = environment.unauthenticatedContext().firestore();
  await assertFails(getDoc(doc(client, 'verses/gita_1_1')));
});
test('publication exposes a complete immutable snapshot, preserves history and supports rollback', async () => {
  const publisher = { uid: 'publisher', role: 'publisher' };
  const client = environment.unauthenticatedContext().firestore();
  await db.doc('content_releases/unpublished').set({ status: 'building' });
  await db.doc('content_releases/unpublished/verses/leak').set({ sanskritVerse: 'draft' });
  await assertFails(getDoc(doc(client, 'content_releases/unpublished/verses/leak')));
  const release = await store.publish({ version: '1.0.0' }, publisher);
  assert.equal(release.counts.verses, 1);
  await assertSucceeds(getDoc(doc(client, 'content_releases/1.0.0/verses/gita_1_1')));
  const published = (await db.doc('content_releases/1.0.0/verses/gita_1_1').get()).data();
  assert.deepEqual(published.translations, {}); // unreviewed translations stay private
  await assert.rejects(store.publish({ version: '1.0.0' }, publisher), /already exists/);
  await store.mutate('verses', 'gita_1_1', { sanskritVerse: 'नव' }, 2, publisher);
  await store.publish({ version: '1.0.1' }, publisher);
  assert.equal((await db.doc('content_releases/1.0.0/verses/gita_1_1').get()).data().sanskritVerse, 'धर्म');
  await store.rollback('1.0.0', publisher);
  assert.equal((await db.doc('content_releases/latest').get()).data().version, '1.0.0');
  await assertFails(setDoc(doc(client, 'content_releases/1.0.0/verses/gita_1_1'), { sanskritVerse: 'bad' }));
});
test('active publication lease blocks edits; failed validation cannot activate a release', async () => {
  await db.doc('_system/content').set({ lockToken: 'test', lockUntil: Timestamp.fromMillis(Date.now() + 10000) }, { merge: true });
  await assert.rejects(store.mutate('verses', 'gita_1_1', { sanskritVerse: 'अन्य' }, 3, { uid: 'editor' }), /release is being built/);
  await db.doc('_system/content').update({ lockUntil: null, lockToken: null });
  await db.doc('verses/orphan').set({ id: 'orphan', scriptureId: 'missing', chapterNumber: 1, verseNumber: 1, sanskritVerse: 'अन्य' });
  await assert.rejects(store.publish({ version: '1.0.2' }, { uid: 'publisher' }), /Publication blocked/);
  assert.equal((await db.doc('content_releases/1.0.2').get()).data().status, 'failed');
  assert.equal((await db.doc('content_releases/latest').get()).data().version, '1.0.0');
  await assertFails(getDoc(doc(environment.unauthenticatedContext().firestore(), 'content_releases/1.0.2')));
});
test('concurrent saves cannot both overwrite the same revision', async () => {
  const actor = { uid: 'editor', role: 'editor' };
  const attempts = await Promise.allSettled([
    store.mutate('verses', 'gita_1_1', { asItIsMeaning: 'first' }, 3, actor),
    store.mutate('verses', 'gita_1_1', { asItIsMeaning: 'second' }, 3, actor),
  ]);
  assert.equal(attempts.filter(r => r.status === 'fulfilled').length, 1);
  const rejected = attempts.find(r => r.status === 'rejected');
  assert.equal(rejected.reason.status, 409);
});
test('HTTP cursor advances across tombstones and never trusts the stored ID field', async t => {
  await db.doc('dictionary/a').set({ id: 'forged', sanskritWord: 'अ', transliteration: 'a', isDeleted: true });
  await db.doc('dictionary/b').set({ id: 'forged', sanskritWord: 'ब', transliteration: 'b' });
  const { createApp } = require('../../website/server');
  const app = createApp({ db, admin, auth: { verifySessionCookie: async () => ({ uid: 'editor', role: 'editor' }) }, env: { ADMIN_ORIGIN: 'http://localhost:3000' } });
  const server = app.listen(0, '127.0.0.1');
  await new Promise(resolve => server.once('listening', resolve));
  t.after(() => new Promise(resolve => server.close(resolve)));
  const base = `http://127.0.0.1:${server.address().port}`;
  const first = await fetch(`${base}/api/dictionary?limit=1`);
  assert.deepEqual(await first.json(), []);
  assert.equal(first.headers.get('X-Next-Cursor'), 'a');
  const second = await fetch(`${base}/api/dictionary?limit=1&after=a`);
  assert.equal((await second.json())[0].id, 'b');
  assert.equal((await fetch(`${base}/api/dictionary?limit=-1`)).status, 400);
});

for (const [name, factory] of [['website', createContentStore], ['admin', require('../../admin_portal/lib/content_store').createContentStore]]) {
  test(`${name}: save cannot bypass parent deletion guards or silently restore tombstones`, async t => {
    let storeDb = db;
    if (name === 'admin') {
      // Each independently installed server owns its SDK types and sentinels.
      const portalRequire = require('node:module').createRequire(require.resolve('../../admin_portal/package.json'));
      const portalApp = portalRequire('firebase-admin/app');
      const instance = portalApp.initializeApp({ projectId }, 'admin-regression');
      storeDb = portalRequire('firebase-admin/firestore').getFirestore(instance);
      t.after(async () => { await storeDb.terminate(); await portalApp.deleteApp(instance); });
    }
    const content = factory(storeDb, admin), actor = { uid: 'qa' }, id = `${name}_book`;
    await content.mutate('scriptures', id, { titleEnglish: 'Book', titleSanskrit: 'ग्रन्थ', category: 'UPANISHADS' }, 0, actor);
    await content.mutate('chapters', `${id}_chapter`, { scriptureId: id, chapterNumber: 1, titleEnglish: 'One', titleSanskrit: 'एक' }, 0, actor);
    await assert.rejects(content.mutate('scriptures', id, { isDeleted: true }, 1, actor), /child records/);
    const verse = { scriptureId: id, chapterNumber: 1, verseNumber: 1, sanskritVerse: 'ॐ' };
    // Multiple old tombstones must not hide a later active duplicate address.
    for (const suffix of ['a', 'b', 'c']) {
      await content.mutate('verses', `${id}_${suffix}`, verse, 0, actor);
      if (suffix !== 'c') await content.mutate('verses', `${id}_${suffix}`, {}, 1, actor, true);
    }
    await assert.rejects(content.mutate('verses', `${id}_d`, verse, 0, actor), /already exists/);
    await content.mutate('verses', `${id}_c`, {}, 1, actor, true);
    await content.mutate('verses', `${id}_c`, { asItIsMeaning: 'Still deleted' }, 2, actor);
    assert.equal((await db.doc(`verses/${id}_c`).get()).data().isDeleted, true);
    await content.mutate('verses', `${id}_c`, { isDeleted: false }, 3, actor);
    assert.equal((await db.doc(`verses/${id}_c`).get()).data().isDeleted, false);
    await assert.rejects(content.mutate('users', 'intruder', {}, 0, actor), /Unknown content/);
  });
}

test('publication cleanup never invalidates a successfully activated release after a lost response', async () => {
  await environment.clearFirestore();
  const actor = { uid: 'qa' };
  await store.mutate('scriptures', 'book', { titleEnglish: 'Book', titleSanskrit: 'ग्रन्थ', category: 'UPANISHADS' }, 0, actor);
  await store.mutate('chapters', 'chapter', { scriptureId: 'book', chapterNumber: 1, titleEnglish: 'One', titleSanskrit: 'एक' }, 0, actor);
  await store.mutate('verses', 'verse', { scriptureId: 'book', chapterNumber: 1, verseNumber: 1, sanskritVerse: 'ॐ' }, 0, actor);
  let transactions = 0;
  const interrupted = Object.create(db);
  interrupted.runTransaction = async fn => {
    const outcome = await db.runTransaction(fn);
    if (++transactions === 2) throw new Error('Commit response lost');
    return outcome;
  };
  await assert.rejects(createContentStore(interrupted, admin).publish({ version: '9.0.0' }, actor), /Commit response lost/);
  assert.equal((await db.doc('content_releases/9.0.0').get()).data().status, 'published');
  assert.equal((await db.doc('content_releases/latest').get()).data().status, 'published');
  assert.equal((await db.doc('_system/content').get()).data().lockToken, null);
});

test('payment reservation survives ambiguous processor failure and reuses the same gateway key', async () => {
  const { createVerifyDipaGpayHandler } = require('../functions/dipa_payments');
  const processorKeys = []; let first = true;
  const handler = createVerifyDipaGpayHandler({ getFirestore: () => db, verifyIdToken: async () => ({ uid: 'payment_user' }),
    chargeProductionToken: async args => {
      processorKeys.push(args.idempotencyKey);
      if (first) { first = false; throw new Error('Connection lost after charge'); }
      return { ok: true, chargeId: 'same_gateway_charge' };
    },
  });
  const response = () => ({ status(code) { this.code = code; return this; }, json(body) { this.body = body; return this; } });
  const request = { method: 'POST', headers: { authorization: 'Bearer fake' }, body: { packId: 'pack_sadhana', idempotencyKey: 'payment_123', environment: 'PRODUCTION', currencyCode: 'INR', amount: '149.00', paymentData: { paymentMethodData: { tokenizationData: { token: 'fake-gateway-token' } } } } };
  const failed = response(); await handler(request, failed); assert.equal(failed.code, 503);
  const pending = response(); await handler(request, pending); assert.equal(pending.code, 409); assert.equal(processorKeys.length, 1);
  await db.doc('users/payment_user/dipaPurchases/payment_123').update({ leaseUntil: 0 });
  const retried = response(); await handler(request, retried); assert.equal(retried.code, 200);
  assert.equal(processorKeys[0], processorKeys[1]);
  const saved = (await db.doc('users/payment_user/dipaPurchases/payment_123').get()).data();
  assert.equal(saved.status, 'verified'); assert.equal(saved.processorChargeId, 'same_gateway_charge');
  assert.ok(!JSON.stringify(saved).includes('fake-gateway-token'));
});

test('AI quota is shared across concurrent requests through real Firestore transactions', async () => {
  const { createQuotaLimiter } = require('../functions/ai_handler');
  const limit = createQuotaLimiter(() => db, { limit: 2 });
  const results = await Promise.allSettled(Array.from({ length: 5 }, () => limit('quota_user')));
  assert.equal(results.filter(result => result.status === 'fulfilled').length, 2);
  for (const result of results.filter(result => result.status === 'rejected')) assert.equal(result.reason.status, 429);
});
