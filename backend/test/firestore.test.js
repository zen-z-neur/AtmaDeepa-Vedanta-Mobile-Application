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
