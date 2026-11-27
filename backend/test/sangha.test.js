'use strict';
const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { initializeTestEnvironment, assertFails, assertSucceeds } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, updateDoc, deleteDoc, writeBatch, serverTimestamp, Timestamp,
  collection, query, where, orderBy, limit, getDocs } = require('firebase/firestore');

if (!process.env.FIRESTORE_EMULATOR_HOST) throw new Error('Sangha tests require the demo Firestore emulator.');
let environment;
const client = (uid, claims = {}) => environment.authenticatedContext(uid, { firebase: { sign_in_provider: 'password' }, ...claims }).firestore();
const member = uid => `sanghaMembers/${uid}`;
async function register(db, uid, nickname = 'Jijnasu') {
  const batch = writeBatch(db);
  batch.set(doc(db, member(uid)), { nickname, joined: ['gita'], saved: [], blocked: [], agreementVersion: 1, updatedAt: serverTimestamp() });
  batch.set(doc(db, `sanghaProfiles/${uid}`), { nickname, displayName: 'Test Seeker', avatarUrl: 'preset:om', updatedAt: serverTimestamp() });
  return batch.commit();
}
function post(uid, overrides = {}) {
  return { circleId: 'gita', authorId: uid, nickname: 'Jijnasu', title: 'A sincere question', body: 'How can I bring this teaching into daily life?',
    kind: 'question', verseId: 'gita_2_47', verseReference: 'Bhagavad Gita 2.47', promptKey: '', createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    edited: false, removed: false, locked: false, pinned: false, ...overrides };
}
async function publish(db, uid, id, overrides = {}) {
  const batch = writeBatch(db);
  batch.set(doc(db, `sanghaPosts/${id}`), post(uid, overrides));
  batch.update(doc(db, member(uid)), { lastPostAt: serverTimestamp(), lastPostId: id, updatedAt: serverTimestamp() });
  return batch.commit();
}
async function reply(db, uid, postId, id, overrides = {}) {
  const parent = await getDoc(doc(db, `sanghaPosts/${postId}`));
  const recipient = parent.data()?.authorId;
  const batch = writeBatch(db);
  if (recipient && recipient !== uid) batch.set(doc(db, `sanghaActivity/${recipient}/items/${id}`), {actorId: uid, postId, seen: false, createdAt: serverTimestamp()});
  batch.set(doc(db, `sanghaPosts/${postId}/replies/${id}`), { authorId: uid, nickname: 'Jijnasu', body: 'Thank you for this question.',
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(), edited: false, removed: false, ...overrides });
  batch.update(doc(db, member(uid)), { lastReplyAt: serverTimestamp(), lastReplyId: id, updatedAt: serverTimestamp() });
  return batch.commit();
}
before(async () => {
  environment = await initializeTestEnvironment({ projectId: process.env.SANGHA_TEST_PROJECT || 'demo-sangha', firestore: { rules: fs.readFileSync(process.env.SANGHA_RULES_FILE || require.resolve('../firestore.rules'), 'utf8') } });
  await environment.clearFirestore();
});
after(async () => environment?.cleanup());

test('two reply levels, participant mentions and private recipients are enforced together', async () => {
  const postId = 'sg_nested_post';
  await environment.withSecurityRulesDisabled(async ctx => {
    const db = ctx.firestore();
    await setDoc(doc(db, `sanghaPosts/${postId}`), post('sg_nested_author', {
      createdAt: Timestamp.fromMillis(1), updatedAt: Timestamp.fromMillis(1),
      searchTokens: ['daily', 'life', 'gita', '2', '47'],
    }));
    for (const [id, uid, parentReplyId] of [
      ['root', 'sg_nested_root', ''], ['child', 'sg_nested_child', 'root'],
      ['other_root', 'sg_nested_other', ''],
      ...Array.from({length: 3}, (_, i) => [`proof_${i}`, `sg_mention_${i}`, '']),
    ]) await setDoc(doc(db, `sanghaPosts/${postId}/replies/${id}`), {
      authorId: uid, nickname: 'Jijnasu', body: 'A thoughtful contribution.',
      parentReplyId, createdAt: Timestamp.fromMillis(1), updatedAt: Timestamp.fromMillis(1), edited: false, removed: false,
    });
  });
  const uid = 'sg_nested_writer', db = client(uid);
  await register(db, uid);
  const mentions = Array.from({length: 3}, (_, i) => ({uid: `sg_mention_${i}`, nickname: 'Jijnasu', replyId: `proof_${i}`}));
  const hierarchy = {parentReplyId: 'root', replyToId: 'child', replyToNickname: 'Jijnasu', mentions};
  await assertFails(reply(db, uid, postId, 'bad_deep', {...hierarchy, parentReplyId: 'child'}));
  await assertFails(reply(db, uid, postId, 'cross_branch', {...hierarchy, replyToId: 'other_root'}));
  await assertFails(reply(db, uid, postId, 'missing_target', {...hierarchy, replyToId: 'absent'}));
  await assertFails(reply(db, uid, postId, 'wrong_label', {...hierarchy, replyToNickname: 'Spoofed'}));
  await assertFails(reply(db, uid, postId, 'outsider', {...hierarchy, mentions: [{uid: 'outsider', nickname: 'Jijnasu', replyId: 'root'}]}));
  await assertFails(reply(db, uid, postId, 'too_many', {...hierarchy, mentions: [...mentions, mentions[0]]}));
  const id = 'valid_nested';
  const batch = writeBatch(db);
  batch.set(doc(db, `sanghaPosts/${postId}/replies/${id}`), {
    authorId: uid, nickname: 'Jijnasu', body: '@Jijnasu Thank you.', ...hierarchy,
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(), edited: false, removed: false,
  });
  batch.update(doc(db, member(uid)), {lastReplyAt: serverTimestamp(), lastReplyId: id, updatedAt: serverTimestamp()});
  for (const recipient of ['sg_nested_author', 'sg_nested_child', ...mentions.map(m => m.uid)])
    batch.set(doc(db, `sanghaActivity/${recipient}/items/${id}`), {actorId: uid, postId, createdAt: serverTimestamp(), seen: false});
  await assertSucceeds(batch.commit());
  await assertFails(getDoc(doc(db, `sanghaActivity/sg_mention_0/items/${id}`)));
  await assertSucceeds(getDoc(doc(client('sg_mention_0'), `sanghaActivity/sg_mention_0/items/${id}`)));
  await assertFails(updateDoc(doc(db, `sanghaPosts/${postId}/replies/${id}`), {parentReplyId: 'other_root', edited: true, updatedAt: serverTimestamp()}));
  await assertFails(updateDoc(doc(db, `sanghaPosts/${postId}/replies/${id}`), {mentions: [], edited: true, updatedAt: serverTimestamp()}));
  await assertSucceeds(updateDoc(doc(db, `sanghaPosts/${postId}/replies/${id}`), {body: 'A careful revision.', edited: true, updatedAt: serverTimestamp()}));
  await assertSucceeds(getDocs(query(collection(db, 'sanghaPosts'), where('verseId', '==', 'gita_2_47'), orderBy('createdAt', 'desc'), limit(20))));
  const results = await assertSucceeds(getDocs(query(collection(db, 'sanghaPosts'), where('searchTokens', 'array-contains', 'daily'), orderBy('createdAt', 'desc'), limit(20))));
  assert(results.docs.some(doc => doc.id === postId));
});

test('profile name fallback is explicit, bounded and matches the public profile', async () => {
  const uid = 'sg_profile_fallback', db = client(uid);
  const name = 'A seeker with a longer public profile name';
  const batch = writeBatch(db);
  batch.set(doc(db, member(uid)), {nickname: name, usesProfileName: true, joined: ['gita'], saved: [], blocked: [], agreementVersion: 1, updatedAt: serverTimestamp()});
  batch.set(doc(db, `sanghaProfiles/${uid}`), {nickname: name, displayName: name, avatarUrl: '', updatedAt: serverTimestamp()});
  await assertSucceeds(batch.commit());
  await assertFails(updateDoc(doc(db, member(uid)), {usesProfileName: false, updatedAt: serverTimestamp()}));
  await assertFails(updateDoc(doc(db, member(uid)), {nickname: 'Different', updatedAt: serverTimestamp()}));
  await assertSucceeds(publish(db, uid, 'sg_fallback_post', {nickname: name}));
});

test('nickname setup is atomic, scoped, bounded and contains only public name/photo fields', async () => {
  const alice = client('sg_identity');
  await assertSucceeds(register(alice, 'sg_identity', 'जिज्ञासु'));
  const bob = client('sg_identity_bob');
  await assertSucceeds(getDoc(doc(bob, 'sanghaProfiles/sg_identity')));
  await assertFails(getDoc(doc(bob, member('sg_identity'))));
  await assertFails(updateDoc(doc(bob, 'sanghaProfiles/sg_identity'), { nickname: 'Spoofed', updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(alice, 'sanghaProfiles/sg_identity'), { email: 'private@example.com', updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(alice, 'sanghaProfiles/sg_identity'), { avatarUrl: 'C:/private/photo.jpg', updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(alice, member('sg_identity')), { nickname: 'Different', updatedAt: serverTimestamp() }));
  await assertFails(register(client('sg_badname'), 'sg_badname', '!!!'));
  await assertFails(register(client('sg_longname'), 'sg_longname', 'x'.repeat(33)));
  await assertFails(updateDoc(doc(alice, member('sg_identity')), { joined: ['nonexistent'], updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(alice, member('sg_identity')), { blocked: ['sg_identity'], updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(alice, member('sg_identity')), { role: 'admin', updatedAt: serverTimestamp() }));
});

test('guest and anonymous principals cannot read community content or participate', async () => {
  const guest = environment.unauthenticatedContext().firestore();
  const anonymous = environment.authenticatedContext('sg_anon', { firebase: { sign_in_provider: 'anonymous' } }).firestore();
  for (const db of [guest, anonymous]) {
    await assertFails(getDoc(doc(db, 'sanghaProfiles/sg_identity')));
    await assertFails(getDocs(query(collection(db, 'sanghaPosts'), limit(20))));
    await assertFails(register(db, 'sg_anon'));
  }
});

test('open discussions work without joining circles while preserving author/nickname, timestamps and cooldown', async () => {
  const uid = 'sg_writer', db = client(uid);
  await register(db, uid);
  await assertFails(setDoc(doc(db, 'sanghaPosts/sg_no_clock'), post(uid)));
  const unjoinedUid = 'sg_open_poster', unjoinedDb = client(unjoinedUid);
  const setupBatch = writeBatch(unjoinedDb);
  setupBatch.set(doc(unjoinedDb, member(unjoinedUid)), { nickname: 'Jijnasu', joined: [], saved: [], blocked: [], agreementVersion: 1, updatedAt: serverTimestamp() });
  setupBatch.set(doc(unjoinedDb, `sanghaProfiles/${unjoinedUid}`), { nickname: 'Jijnasu', displayName: 'Open Seeker', avatarUrl: 'preset:om', updatedAt: serverTimestamp() });
  await assertSucceeds(setupBatch.commit());
  await assertSucceeds(publish(unjoinedDb, unjoinedUid, 'sg_open_sadhana', { circleId: 'sadhana' }));
  await assertSucceeds(reply(unjoinedDb, unjoinedUid, 'sg_open_sadhana', 'sg_open_reply'));
  await assertFails(publish(db, uid, 'sg_spoof', { authorId: 'somebody_else' }));
  await assertFails(publish(db, uid, 'sg_spoof_name', { nickname: 'Another' }));
  await assertFails(publish(db, uid, 'sg_pin_forged', { pinned: true }));
  await assertFails(publish(db, uid, 'sg_script', { body: ' '.repeat(10) }));
  await assertFails(publish(db, uid, 'sg_oversized', { body: 'x'.repeat(4001) }));
  await assertFails(publish(db, uid, 'sg_badtime', { createdAt: Timestamp.fromMillis(1) }));
  const spam = writeBatch(db);
  spam.set(doc(db, 'sanghaPosts/sg_batch_one'), post(uid));
  spam.set(doc(db, 'sanghaPosts/sg_batch_two'), post(uid));
  spam.update(doc(db, member(uid)), {lastPostAt: serverTimestamp(), lastPostId: 'sg_batch_two', updatedAt: serverTimestamp()});
  await assertFails(spam.commit()); // One cooldown receipt cannot authorize many posts.
  await assertSucceeds(publish(db, uid, 'sg_post'));
  await assertFails(publish(db, uid, 'sg_too_fast'));
  await assertFails(updateDoc(doc(db, member(uid)), { lastPostAt: Timestamp.fromMillis(1), updatedAt: serverTimestamp() }));
  await assertFails(deleteDoc(doc(db, 'sanghaPosts/sg_post')));
  await assertSucceeds(getDocs(query(collection(db, 'sanghaPosts'), where('circleId', '==', 'gita'), orderBy('createdAt', 'desc'), orderBy('__name__', 'desc'), limit(20))));
  await assertFails(getDocs(collection(db, 'sanghaPosts')));
  await assertFails(getDocs(query(collection(db, 'sanghaPosts'), limit(100))));
});

test('only author can edit; trusted moderators can pin/close/remove without rewriting teachings', async () => {
  const db = client('sg_writer'), other = client('sg_reader');
  await register(other, 'sg_reader');
  const ref = doc(db, 'sanghaPosts/sg_post');
  await assertSucceeds(updateDoc(ref, { title: 'A clearer question', body: 'A careful revision.', edited: true, updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(other, 'sanghaPosts/sg_post'), { body: 'Hijacked', edited: true, updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(ref, { authorId: 'sg_reader', updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(ref, { verseId: 'other', updatedAt: serverTimestamp() }));
  const mod = client('sg_mod', { sanghaModerator: true });
  await register(mod, 'sg_mod');
  const modRef = doc(mod, 'sanghaPosts/sg_post');
  await assertSucceeds(updateDoc(modRef, { pinned: true, locked: true, updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(ref, { body: 'Bypass closed', edited: true, updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(modRef, { body: 'Moderator rewrite', updatedAt: serverTimestamp() }));
  await assertSucceeds(updateDoc(modRef, { locked: false, updatedAt: serverTimestamp() }));
});

test('replies respect parent membership, locked state, ownership and rate limits', async () => {
  const uid = 'sg_reader', db = client(uid);
  await assertSucceeds(reply(db, uid, 'sg_post', 'sg_reply'));
  await assertFails(reply(db, uid, 'sg_post', 'sg_fast_reply'));
  await assertFails(reply(db, uid, 'sg_missing', 'sg_orphan'));
  await assertSucceeds(updateDoc(doc(db, 'sanghaPosts/sg_post/replies/sg_reply'), { body: 'A revised reply.', edited: true, updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(client('sg_writer'), 'sanghaPosts/sg_post/replies/sg_reply'), { body: 'Other user edit', edited: true, updatedAt: serverTimestamp() }));
  await assertSucceeds(getDocs(query(collection(db, 'sanghaPosts/sg_post/replies'), orderBy('createdAt'), orderBy('__name__'), limit(30))));
  const mod = client('sg_mod', { sanghaModerator: true });
  await updateDoc(doc(mod, 'sanghaPosts/sg_post'), { locked: true, updatedAt: serverTimestamp() });
  await assertFails(reply(client('sg_writer'), 'sg_writer', 'sg_post', 'sg_closed_reply'));
  await updateDoc(doc(mod, 'sanghaPosts/sg_post'), { locked: false, updatedAt: serverTimestamp() });
});

test('reply activity is private and cannot be forged, redirected or rewritten', async () => {
  const writer = client('sg_writer'), reader = client('sg_reader');
  await assertSucceeds(getDoc(doc(writer, 'sanghaActivity/sg_writer/items/sg_reply')));
  await assertFails(getDoc(doc(reader, 'sanghaActivity/sg_writer/items/sg_reply')));
  await assertSucceeds(getDocs(query(collection(writer, 'sanghaActivity/sg_writer/items'), orderBy('createdAt', 'desc'), limit(50))));
  await assertSucceeds(updateDoc(doc(writer, 'sanghaActivity/sg_writer/items/sg_reply'), {seen: true, updatedAt: serverTimestamp()}));
  await assertFails(updateDoc(doc(writer, 'sanghaActivity/sg_writer/items/sg_reply'), {actorId: 'somebody_else', updatedAt: serverTimestamp()}));
  await assertFails(setDoc(doc(reader, 'sanghaActivity/sg_writer/items/sg_forged'), {actorId: 'sg_reader', postId: 'sg_post', seen: false, createdAt: serverTimestamp()}));
});

test('saved discussions, blocks and gratitude remain private to their owner', async () => {
  const db = client('sg_reader'), other = client('sg_writer');
  await assertSucceeds(updateDoc(doc(db, member('sg_reader')), { saved: ['sg_post'], blocked: ['sg_identity'], updatedAt: serverTimestamp() }));
  await assertFails(getDoc(doc(other, member('sg_reader'))));
  await assertSucceeds(setDoc(doc(db, 'sanghaPosts/sg_post/gratitude/sg_reader'), { at: serverTimestamp() }));
  await assertFails(getDoc(doc(other, 'sanghaPosts/sg_post/gratitude/sg_reader')));
  await assertFails(setDoc(doc(other, 'sanghaPosts/sg_post/gratitude/sg_reader'), { at: serverTimestamp() }));
  await assertSucceeds(deleteDoc(doc(db, 'sanghaPosts/sg_post/gratitude/sg_reader')));
});

test('reports are private, verified against target authors, throttled and actionable by trusted moderators', async () => {
  const uid = 'sg_reporter', db = client(uid);
  await register(db, uid);
  async function report(id, overrides = {}) {
    const batch = writeBatch(db);
    batch.set(doc(db, `sanghaReports/${id}`), { reporterId: uid, postId: 'sg_post', replyId: 'sg_reply', authorId: 'sg_reader', reason: 'User conduct', status: 'open', createdAt: serverTimestamp(), ...overrides });
    batch.update(doc(db, member(uid)), { lastReportAt: serverTimestamp(), lastReportId: id, updatedAt: serverTimestamp() });
    return batch.commit();
  }
  await assertFails(report('sg_badreport', { authorId: 'uninvolved' }));
  await assertSucceeds(report('sg_report', {reason: 'Off-topic'}));
  await assertFails(report('sg_report_spam'));
  await assertFails(getDoc(doc(db, 'sanghaReports/sg_report')));
  await assertFails(getDocs(query(collection(db, 'sanghaReports'), limit(50))));
  const mod = client('sg_mod', { sanghaModerator: true });
  const reports = await assertSucceeds(getDocs(query(collection(mod, 'sanghaReports'), where('status', '==', 'open'), orderBy('createdAt'), limit(50))));
  assert.ok(reports.docs.some(d => d.id === 'sg_report'));
  await assertSucceeds(updateDoc(doc(mod, 'sanghaPosts/sg_post/replies/sg_reply'), { body: '', removed: true, updatedAt: serverTimestamp() }));
  await assertSucceeds(updateDoc(doc(mod, 'sanghaReports/sg_report'), { status: 'resolved', updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(db, 'sanghaReports/sg_report'), { status: 'resolved', updatedAt: serverTimestamp() }));
  await assertSucceeds(updateDoc(doc(mod, 'sanghaPosts/sg_post'), { title: '', body: '', verseId: '', verseReference: '', removed: true, updatedAt: serverTimestamp() }));
  await assertFails(reply(client('sg_writer'), 'sg_writer', 'sg_post', 'sg_removed_reply'));
});

test('private earned receipts back member-visible streaks and shared badge cards', async () => {
  const uid = 'practice_owner', other = 'practice_peer', db = client(uid), peer = client(other);
  await register(db, uid);
  await register(peer, other);
  const day = '2026-11-17', badge = 'shloka_1';
  const path = 'sanghaPractice/gita/members/' + uid;
  const receipt = 'users/' + uid + '/milestones/' + badge;
  const saved = {badgeId: badge, earnedDay: day, path: 'shloka', target: 1, reward: 5};
  const batch = writeBatch(db);
  batch.set(doc(db, 'users/' + uid + '/userData/sync'), {
    schemaVersion: 1, userId: uid, bookmarks: [], positions: {}, revision: 1, updatedAt: serverTimestamp(),
    settings: {dipa: {practiceBadges: {[badge]: day}, streakV2: {last: day, count: 1, best: 1, milestones: []}}}
  });
  batch.set(doc(db, receipt), saved);
  await assertSucceeds(batch.commit());
  await assertSucceeds(getDoc(doc(db, receipt)));
  await assertFails(getDoc(doc(peer, receipt)));
  await assertFails(updateDoc(doc(db, receipt), {reward: 999}));
  const summary = {lastDay: day, streak: 1, best: 1, badges: 1, latest: badge, updatedAt: serverTimestamp()};
  await assertSucceeds(setDoc(doc(db, path), summary));
  const share = {sharedKey: badge, shared: {[badge]: {date: day, target: 1}}, updatedAt: serverTimestamp()};
  await assertSucceeds(setDoc(doc(db, path), share, {merge:true}));
  await assertSucceeds(setDoc(doc(db, path), share, {merge:true}));
  await assertFails(updateDoc(doc(db, path), {best: 30, updatedAt: serverTimestamp()}));
  await assertFails(setDoc(doc(db, path), {sharedKey:'shloka_3', shared:{shloka_3:{date:day,target:3}},updatedAt:serverTimestamp()}, {merge:true}));
  await assertFails(setDoc(doc(peer, path), summary));
  await assertFails(getDoc(doc(client('practice_outsider'), path)));
  await assertSucceeds(getDocs(query(collection(peer,'sanghaPractice/gita/members'), orderBy('updatedAt','desc'), limit(100))));
  await assertFails(getDocs(collection(peer,'sanghaPractice/gita/members')));
  const leave = writeBatch(db);
  leave.update(doc(db, member(uid)), {joined:[],updatedAt:serverTimestamp()});
  leave.delete(doc(db,path));
  await assertSucceeds(leave.commit());
  await assertFails(setDoc(doc(db,path),summary));
});

test('private milestone receipts accept the new practice paths', async () => {
  const uid = 'new_path_owner', db = client(uid), day = '2026-11-18';
  await register(db, uid);
  const badges = {
    chanting_1: day,
    acharya_1: day,
    innerGuidance_1: day,
  };
  await assertSucceeds(setDoc(doc(db, 'users/' + uid + '/userData/sync'), {
    schemaVersion: 1, userId: uid, bookmarks: [], positions: {}, revision: 1,
    updatedAt: serverTimestamp(), settings: {dipa: {practiceBadges: badges}},
  }));
  for (const [badgeId, path] of [
    ['chanting_1', 'chanting'],
    ['acharya_1', 'acharya'],
    ['innerGuidance_1', 'innerGuidance'],
  ]) {
    await assertSucceeds(setDoc(doc(db, 'users/' + uid + '/milestones/' + badgeId), {
      badgeId, earnedDay: day, path, target: 1, reward: 5,
    }));
  }
  await assertFails(setDoc(doc(db, 'users/' + uid + '/milestones/invalid_path'), {
    badgeId: 'invalid_path', earnedDay: day, path: 'screenVisit', target: 1, reward: 5,
  }));
});

test('public circle chats enforce membership, rapid messaging without cooldown, and delete rules', async () => {
  const joinedUid = 'cc_joined', unjoinedUid = 'cc_unjoined', modUid = 'cc_mod';
  const joinedDb = client(joinedUid);
  const unjoinedDb = client(unjoinedUid);
  const modDb = client(modUid, { sanghaModerator: true });
  await register(joinedDb, joinedUid, 'JoinedSeeker');
  await register(unjoinedDb, unjoinedUid, 'OpenSeeker');
  await updateDoc(doc(unjoinedDb, member(unjoinedUid)), { joined: [], updatedAt: serverTimestamp() });
  await register(modDb, modUid, 'ModSeeker');

  const msg = (uid, nickname, body) => ({
    uid, nickname, body, quote: '', verseId: '', verseReference: '', createdAt: serverTimestamp(),
  });
  await assertSucceeds(setDoc(doc(joinedDb, 'sanghaCircleChats/gita/messages/m1'), msg(joinedUid, 'JoinedSeeker', 'Namaste!')));
  await assertSucceeds(setDoc(doc(joinedDb, 'sanghaCircleChats/gita/messages/m2'), msg(joinedUid, 'JoinedSeeker', 'Quick follow-up!')));
  await assertFails(setDoc(doc(unjoinedDb, 'sanghaCircleChats/gita/messages/m3'), msg(unjoinedUid, 'OpenSeeker', 'Not joined')));
  await assertSucceeds(getDocs(query(collection(unjoinedDb, 'sanghaCircleChats/gita/messages'), orderBy('createdAt', 'desc'), limit(40))));
  await assertFails(updateDoc(doc(joinedDb, 'sanghaCircleChats/gita/messages/m1'), { body: 'Edited' }));
  await assertFails(deleteDoc(doc(unjoinedDb, 'sanghaCircleChats/gita/messages/m1')));
  await assertSucceeds(deleteDoc(doc(joinedDb, 'sanghaCircleChats/gita/messages/m1')));
  await assertSucceeds(deleteDoc(doc(modDb, 'sanghaCircleChats/gita/messages/m2')));
});
