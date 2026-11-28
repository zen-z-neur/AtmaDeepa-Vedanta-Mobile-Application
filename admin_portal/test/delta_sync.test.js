'use strict';

const { test } = require('node:test');
const assert = require('node:assert/strict');
const os = require('node:os');
const path = require('node:path');
const fs = require('node:fs/promises');
const { StudioStore } = require('../studio/store');
const firebaseSync = require('../studio/firebase_sync');

function createFakeFirestore() {
  const docs = new Map();
  let totalBatchCommits = 0;
  let totalWrites = 0;

  function makeColRef(prefix) {
    return {
      doc(id) {
        const docPath = `${prefix}/${id}`;
        return makeDocRef(docPath);
      },
      count() {
        return {
          async get() {
            const pfx = `${prefix}/`;
            let count = 0;
            for (const k of docs.keys()) {
              if (k.startsWith(pfx) && !k.slice(pfx.length).includes('/')) {
                count++;
              }
            }
            return { data: () => ({ count }) };
          },
        };
      },
    };
  }

  function makeDocRef(docPath) {
    return {
      _path: docPath,
      collection(sub) {
        return makeColRef(`${docPath}/${sub}`);
      },
      async get() {
        const val = docs.get(docPath);
        return {
          exists: val !== undefined,
          id: docPath.split('/').pop(),
          data: () => (val === undefined ? undefined : structuredClone(val)),
        };
      },
      async set(data, opts) {
        totalWrites++;
        if (opts?.merge && docs.has(docPath)) {
          docs.set(docPath, { ...docs.get(docPath), ...structuredClone(data) });
        } else {
          docs.set(docPath, structuredClone(data));
        }
      },
    };
  }

  return {
    docs,
    get stats() {
      return { totalBatchCommits, totalWrites };
    },
    resetStats() {
      totalBatchCommits = 0;
      totalWrites = 0;
    },
    collection(name) {
      return makeColRef(name);
    },
    doc(docPath) {
      return makeDocRef(docPath);
    },
    batch() {
      const ops = [];
      return {
        set(ref, data, opts) {
          ops.push({ ref, data, opts });
        },
        async commit() {
          totalBatchCommits++;
          for (const op of ops) {
            await op.ref.set(op.data, op.opts);
          }
        },
      };
    },
  };
}

test('Studio delta sync & incremental delta release publishing', async t => {
  const tempDataDir = await fs.mkdtemp(path.join(os.tmpdir(), 'atmadeepa-delta-sync-'));
  const store = new StudioStore({ dataDir: tempDataDir });
  const fakeDb = createFakeFirestore();

  t.after(async () => {
    await fs.rm(tempDataDir, { recursive: true, force: true });
  });

  // Seed initial catalog
  store.upsertScripture({
    id: 'isha',
    titleEnglish: 'Isha Upanishad',
    titleSanskrit: 'ईशावास्योपनिषत्',
    category: 'UPANISHADS',
    createFirstChapter: true,
  });
  for (let i = 1; i <= 5; i++) {
    store.upsertVerse({
      scriptureId: 'isha',
      chapterNumber: 1,
      verseNumber: i,
      sanskritVerse: `ॐ श्लोक ${i}॥`,
      asItIsMeaning: `Meaning ${i}`,
    });
  }

  // 1. Live pushDeltaToFirestore only pushes diffs after baseline
  const push1 = await firebaseSync.pushDeltaToFirestore(store, { pushAssets: false, db: fakeDb });
  assert.equal(push1.written, 7); // 1 scripture + 1 chapter + 5 verses
  assert.equal(push1.deleted, 0);

  fakeDb.resetStats();
  const push2 = await firebaseSync.pushDeltaToFirestore(store, { pushAssets: false, db: fakeDb });
  assert.equal(push2.written, 0);
  assert.equal(push2.unchanged, 7);
  assert.equal(fakeDb.stats.totalWrites, 0);

  // Edit 1 verse -> writes ONLY 1 doc!
  store.upsertVerse({
    scriptureId: 'isha',
    chapterNumber: 1,
    verseNumber: 3,
    sanskritVerse: 'ॐ श्लोक ३ (संशोधितम्)॥',
    asItIsMeaning: 'Updated Meaning 3',
  });
  fakeDb.resetStats();
  const push3 = await firebaseSync.pushDeltaToFirestore(store, { pushAssets: false, db: fakeDb });
  assert.equal(push3.written, 1);
  assert.equal(push3.unchanged, 6);
  assert.equal(fakeDb.stats.totalWrites, 1);

  // 2. First publishFirestoreRelease writes a full baseline (7 docs)
  fakeDb.resetStats();
  const rel1 = await firebaseSync.publishFirestoreRelease(store, {
    version: '1.0.0',
    releaseNotes: 'Initial full baseline',
    skipBundle: true,
    db: fakeDb,
  });
  assert.equal(rel1.releaseMode, 'full');
  assert.equal(rel1.fullSnapshotVersion, '1.0.0');
  assert.equal(rel1.writtenDocs, 7);

  // 3. Edit 1 verse and add 1 concept -> publish v1.0.1 as DELTA!
  store.upsertVerse({
    scriptureId: 'isha',
    chapterNumber: 1,
    verseNumber: 2,
    sanskritVerse: 'ॐ श्लोक २ (नवम्)॥',
    asItIsMeaning: 'Edited Meaning 2',
  });
  store.upsertGeneric('concepts', {
    id: 'atman',
    titleEnglish: 'Atman',
    titleSanskrit: 'आत्मन्',
    coreDefinition: 'The pure witnessing Self.',
  });

  const statusBefore = await firebaseSync.getCloudStatus(store, { db: fakeDb });
  assert.equal(statusBefore.releaseDelta.recommendedMode, 'delta');
  assert.equal(statusBefore.releaseDelta.toUpsert, 2);

  fakeDb.resetStats();
  const rel2 = await firebaseSync.publishFirestoreRelease(store, {
    version: '1.0.1',
    releaseNotes: '2-doc incremental patch',
    skipBundle: true,
    db: fakeDb,
  });
  assert.equal(rel2.releaseMode, 'delta');
  assert.equal(rel2.baseVersion, '1.0.0');
  assert.equal(rel2.fullSnapshotVersion, '1.0.0');
  assert.equal(rel2.deltaCount, 2);
  assert.equal(rel2.writtenDocs, 2); // Only 2 delta docs written instead of 8!

  const v101Latest = fakeDb.docs.get('content_releases/latest');
  assert.equal(v101Latest.version, '1.0.1');
  assert.equal(v101Latest.releaseMode, 'delta');
  assert.equal(v101Latest.counts.verses, 5);
  assert.equal(v101Latest.counts.concepts, 1);

  // 4. Delete concept & add a v1.0.2 delta release
  store.deleteGeneric('concepts', 'atman');
  const rel3 = await firebaseSync.publishFirestoreRelease(store, {
    version: '1.0.2',
    releaseNotes: 'Delete test concept',
    skipBundle: true,
    db: fakeDb,
  });
  assert.equal(rel3.releaseMode, 'delta');
  assert.equal(rel3.baseVersion, '1.0.1');
  assert.equal(rel3.deltaCount, 1);
  const delDoc = fakeDb.docs.get('content_releases/1.0.2/delta/concepts__atman');
  assert.equal(delDoc.op, 'delete');
  assert.equal(delDoc.collection, 'concepts');
  assert.equal(delDoc.docId, 'atman');
});
