'use strict';

const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { initializeTestEnvironment, assertFails, assertSucceeds } = require('@firebase/rules-unit-testing');
const {
  doc, setDoc, getDoc, updateDoc, deleteDoc, writeBatch,
  arrayUnion, arrayRemove, query, collection, where, getDocs, serverTimestamp,
} = require('firebase/firestore');

if (!process.env.FIRESTORE_EMULATOR_HOST) {
  throw new Error('Firestore emulator required');
}

async function seedUser(env, uid, nickname = 'Maitri') {
  await env.withSecurityRulesDisabled(async ctx => {
    await setDoc(doc(ctx.firestore(), 'sanghaMembers', uid), {
      nickname,
      joined: [],
      saved: [],
      blocked: [],
      agreementVersion: 1,
      updatedAt: serverTimestamp(),
    });
  });
}

async function createRoomWithInvite(db, roomPath, code, { uid, name, kind, description = '' }) {
  const roomId = roomPath.split('/').pop();
  const batch = writeBatch(db);
  batch.set(doc(db, roomPath), {
    name,
    ...(description ? { description } : {}),
    kind,
    adminId: uid,
    members: [uid],
    banned: [],
    inviteCode: code,
    closed: false,
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  });
  batch.set(doc(db, 'sanghaInvites', code), {
    roomId,
    kind,
    adminId: uid,
    active: true,
    createdAt: serverTimestamp(),
  });
  return batch.commit();
}

test('private circle lifecycle: invites, admin privileges, kick/ban/unban, code rotation, transfer, delete message & close', async () => {
  const env = await initializeTestEnvironment({
    projectId: 'demo-atmadeepa',
    firestore: {
      rules: fs.readFileSync(
        process.env.SANGHA_RULES_FILE || require.resolve('../firestore.rules'),
        'utf8',
      ),
    },
  });
  try {
    const ids = ['adminA', 'memberB', 'outsiderC'];
    for (const id of ids) await seedUser(env, id);
    const [a, b, c] = ids.map(uid =>
      env.authenticatedContext(uid, { firebase: { sign_in_provider: 'password' } }).firestore(),
    );
    const rooms = 'sanghaMembers/_community/rooms';
    const circleId = 'ZbCdEfGh123456789013';
    const circlePath = `${rooms}/${circleId}`;
    const code1 = 'ABCD2345';
    const code2 = 'WXYZ6789';

    // Create private circle + active invite code atomically.
    await assertSucceeds(createRoomWithInvite(a, circlePath, code1, {
      uid: 'adminA',
      name: 'Gita study',
      description: 'Daily verses',
      kind: 'circle',
    }));

    // Non-members can look up invite metadata, but CANNOT read the room document directly.
    const inviteSnap = await assertSucceeds(getDoc(doc(b, 'sanghaInvites', code1)));
    assert.equal(inviteSnap.data().roomId, circleId);
    assert.equal(inviteSnap.data().active, true);
    await assertFails(getDoc(doc(b, circlePath)));

    // Non-member B self-joins via arrayUnion without reading the room first.
    await assertSucceeds(updateDoc(doc(b, circlePath), {
      members: arrayUnion('memberB'),
      updatedAt: serverTimestamp(),
    }));
    await assertSucceeds(getDoc(doc(b, circlePath)));

    // Chat messages inside private circle: both members chat; admin can delete B's message, B cannot delete A's.
    await assertSucceeds(setDoc(doc(a, `${circlePath}/messages/mA`), {
      uid: 'adminA', nickname: 'Maitri', body: 'Welcome!', time: serverTimestamp(),
    }));
    await assertSucceeds(setDoc(doc(b, `${circlePath}/messages/mB`), {
      uid: 'memberB', nickname: 'Maitri', body: 'Thank you!', time: serverTimestamp(),
    }));
    await assertFails(getDoc(doc(c, `${circlePath}/messages/mA`)));
    await assertFails(deleteDoc(doc(b, `${circlePath}/messages/mA`)));
    await assertSucceeds(deleteDoc(doc(a, `${circlePath}/messages/mB`)));

    // Seed practice doc for B so admin kick cleans it up too.
    await assertSucceeds(env.withSecurityRulesDisabled(ctx =>
      setDoc(doc(ctx.firestore(), `sanghaPractice/${circleId}/members/memberB`), {
        streak: 1, best: 1, lastDay: '2026-11-19', badges: 0, latest: '', updatedAt: serverTimestamp(),
      }),
    ));

    // Non-admin B cannot kick or rename.
    await assertFails(updateDoc(doc(b, circlePath), { name: 'Hacked', updatedAt: serverTimestamp() }));

    // Admin kicks + bans B and deletes B's practice doc in a batch; banned B cannot rejoin.
    const kickBatch = writeBatch(a);
    kickBatch.update(doc(a, circlePath), {
      members: arrayRemove('memberB'),
      banned: arrayUnion('memberB'),
      updatedAt: serverTimestamp(),
    });
    kickBatch.delete(doc(a, `sanghaPractice/${circleId}/members/memberB`));
    await assertSucceeds(kickBatch.commit());
    await assertFails(getDoc(doc(b, circlePath)));
    await assertFails(updateDoc(doc(b, circlePath), {
      members: arrayUnion('memberB'),
      updatedAt: serverTimestamp(),
    }));

    // Admin unbans B; B can rejoin.
    await assertSucceeds(updateDoc(doc(a, circlePath), {
      banned: arrayRemove('memberB'),
      updatedAt: serverTimestamp(),
    }));
    await assertSucceeds(updateDoc(doc(b, circlePath), {
      members: arrayUnion('memberB'),
      updatedAt: serverTimestamp(),
    }));

    // Admin rotates invite code: old invite becomes inactive, new invite becomes active; C fails old, succeeds new.
    const rotateBatch = writeBatch(a);
    rotateBatch.update(doc(a, circlePath), { inviteCode: code2, updatedAt: serverTimestamp() });
    rotateBatch.set(doc(a, 'sanghaInvites', code2), {
      roomId: circleId, kind: 'circle', adminId: 'adminA', active: true, createdAt: serverTimestamp(),
    });
    rotateBatch.update(doc(a, 'sanghaInvites', code1), { active: false });
    await assertSucceeds(rotateBatch.commit());

    const oldInviteSnap = await getDoc(doc(c, 'sanghaInvites', code1));
    assert.equal(oldInviteSnap.data().active, false);
    await assertSucceeds(updateDoc(doc(c, circlePath), {
      members: arrayUnion('outsiderC'),
      updatedAt: serverTimestamp(),
    }));

    // Admin edits name & transfers admin role to B, then B leaves (auto-promoting members[0] = adminA), then adminA closes circle.
    await assertSucceeds(updateDoc(doc(a, circlePath), {
      name: 'Gita Evening',
      description: 'Chapter 2',
      adminId: 'memberB',
      updatedAt: serverTimestamp(),
    }));
    await assertFails(updateDoc(doc(a, circlePath), { name: 'NotAdminNow', updatedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(doc(b, circlePath), {
      members: arrayRemove('memberB'),
      closed: false,
      adminId: 'adminA',
      updatedAt: serverTimestamp(),
    }));
    const closeBatch = writeBatch(a);
    closeBatch.update(doc(a, circlePath), { closed: true, updatedAt: serverTimestamp() });
    closeBatch.update(doc(a, 'sanghaInvites', code2), { active: false });
    await assertSucceeds(closeBatch.commit());
  } finally {
    await env.cleanup();
  }
});

test('1:1 friend invite admits one friend, deactivates code atomically, and preserves adminId on leave', async () => {
  const env = await initializeTestEnvironment({
    projectId: 'demo-atmadeepa',
    firestore: {
      rules: fs.readFileSync(
        process.env.SANGHA_RULES_FILE || require.resolve('../firestore.rules'),
        'utf8',
      ),
    },
  });
  try {
    const ids = ['friendA', 'friendB', 'outsiderC'];
    for (const id of ids) await seedUser(env, id);
    const [a, b, c] = ids.map(uid =>
      env.authenticatedContext(uid, { firebase: { sign_in_provider: 'password' } }).firestore(),
    );
    const roomPath = 'sanghaMembers/_community/rooms/AbCdEfGh123456789012';
    const code = 'FRND2345';

    await assertSucceeds(createRoomWithInvite(a, roomPath, code, {
      uid: 'friendA', name: 'Maitri', kind: 'friend',
    }));

    const joinBatch = writeBatch(b);
    joinBatch.update(doc(b, roomPath), { members: arrayUnion('friendB'), updatedAt: serverTimestamp() });
    joinBatch.update(doc(b, 'sanghaInvites', code), { active: false });
    await assertSucceeds(joinBatch.commit());

    await assertFails(updateDoc(doc(c, roomPath), { members: arrayUnion('outsiderC'), updatedAt: serverTimestamp() }));

    await assertSucceeds(setDoc(doc(a, `${roomPath}/messages/hi1`), {
      uid: 'friendA', nickname: 'Maitri', body: 'Hari Om!', time: serverTimestamp(),
    }));
    await assertSucceeds(getDoc(doc(b, `${roomPath}/messages/hi1`)));
    await assertFails(getDoc(doc(c, `${roomPath}/messages/hi1`)));

    // Friend leaving preserves adminId and closes the 1:1 room.
    await assertSucceeds(updateDoc(doc(a, roomPath), {
      members: arrayRemove('friendA'),
      closed: true,
      adminId: 'friendA',
      updatedAt: serverTimestamp(),
    }));
    await assertFails(getDoc(doc(a, `${roomPath}/messages/hi1`)));
  } finally {
    await env.cleanup();
  }
});
