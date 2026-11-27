'use strict';
const { test, before, after } = require('node:test');
const fs = require('node:fs');
const { initializeTestEnvironment, assertFails, assertSucceeds } = require('@firebase/rules-unit-testing');
const { doc, writeBatch, serverTimestamp } = require('firebase/firestore');

if (!process.env.FIRESTORE_EMULATOR_HOST) throw new Error('Use the guarded demo Firestore emulator.');
let environment;
before(async () => {
  environment = await initializeTestEnvironment({ projectId: 'demo-atmadeepa', firestore: {
    rules: fs.readFileSync(require.resolve('../firestore.sangha-live.rules'), 'utf8'),
  } });
});
after(async () => environment?.cleanup());

test('Devanagari writing uses the same character limits as English', async () => {
  const uid = 'writing_unicode_limits';
  const db = environment.authenticatedContext(uid, { firebase: { sign_in_provider: 'password' } }).firestore();
  const registration = writeBatch(db);
  registration.set(doc(db, `sanghaMembers/${uid}`), {
    nickname: 'Jijnasu', joined: ['gita'], saved: [], blocked: [], agreementVersion: 1, updatedAt: serverTimestamp(),
  });
  registration.set(doc(db, `sanghaProfiles/${uid}`), {
    nickname: 'Jijnasu', displayName: 'Test Seeker', avatarUrl: '', updatedAt: serverTimestamp(),
  });
  await assertSucceeds(registration.commit());
  function publish(id, title, body) {
    const batch = writeBatch(db);
    batch.set(doc(db, `sanghaPosts/${id}`), {
      circleId: 'gita', authorId: uid, nickname: 'Jijnasu', title, body, kind: 'reflection',
      verseId: '', verseReference: '', promptKey: '', createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
      edited: false, removed: false, locked: false, pinned: false, searchTokens: [],
    });
    batch.update(doc(db, `sanghaMembers/${uid}`), { lastPostAt: serverTimestamp(), lastPostId: id, updatedAt: serverTimestamp() });
    return batch.commit();
  }
  await assertFails(publish('writing_long_title', 'क'.repeat(121), 'शान्ति'));
  await assertFails(publish('writing_long_body', 'शान्ति', 'क'.repeat(4001)));
  await assertSucceeds(publish('writing_valid', 'क'.repeat(120), 'क'.repeat(4000)));
  function reply(id, body) {
    const batch = writeBatch(db);
    batch.set(doc(db, `sanghaPosts/writing_valid/replies/${id}`), {
      authorId: uid, nickname: 'Jijnasu', body, createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
      edited: false, removed: false, parentReplyId: '', replyToId: '', replyToNickname: '', mentions: [],
    });
    batch.update(doc(db, `sanghaMembers/${uid}`), { lastReplyAt: serverTimestamp(), lastReplyId: id, updatedAt: serverTimestamp() });
    return batch.commit();
  }
  await assertFails(reply('writing_long_reply', 'क'.repeat(2001)));
  await assertSucceeds(reply('writing_valid_reply', 'क'.repeat(2000)));
});
