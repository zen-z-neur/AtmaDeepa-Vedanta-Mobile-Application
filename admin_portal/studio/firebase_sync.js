'use strict';

const fs = require('node:fs');
const path = require('node:path');
const zlib = require('node:zlib');
const { createHash } = require('node:crypto');
const { initializeApp, getApps, applicationDefault } = require('firebase-admin/app');
const { getFirestore, FieldValue, FieldPath } = require('firebase-admin/firestore');
const {
  COLLECTIONS,
  REPO_ROOT,
  DATA_DIR,
  CLOUD_FIXTURE_GZ,
  canonicalJson,
  hashRecord,
} = require('./store');

const SYNC_STATE_FILE = path.join(DATA_DIR, 'firestore_sync_state.json');
const MANIFEST_FILE = path.join(REPO_ROOT, 'cloud_data', 'manifest.json');
const PROJECT_ID = process.env.GCLOUD_PROJECT || 'atmadipa-1b2a1';

let cachedDb = null;

function getDb() {
  if (cachedDb) return cachedDb;
  if (!getApps().length) {
    initializeApp({
      credential: applicationDefault(),
      projectId: PROJECT_ID,
    });
  }
  cachedDb = getFirestore();
  return cachedDb;
}

function loadSyncState() {
  if (fs.existsSync(SYNC_STATE_FILE)) {
    try {
      return JSON.parse(fs.readFileSync(SYNC_STATE_FILE, 'utf8'));
    } catch {}
  }
  return { hashes: {}, lastPushAt: null, lastPullAt: null };
}

function saveSyncState(state) {
  fs.writeFileSync(SYNC_STATE_FILE, JSON.stringify(state, null, 2), 'utf8');
}

function cleanForExport(collection, row) {
  const out = structuredClone(row);
  delete out.isDeleted;
  delete out.revision;
  delete out.updatedAt;
  delete out.createdAt;
  delete out.updatedBy;
  delete out.lastModifiedBy;
  delete out.schemaVersion;
  return out;
}

function nextPatchVersion(current) {
  const m = String(current || '1.0.0').match(/^(\d+)\.(\d+)\.(\d+)$/);
  if (!m) return '1.0.1';
  return `${m[1]}.${m[2]}.${Number(m[3]) + 1}`;
}

async function getCloudStatus(store) {
  const localSummary = store.getSummary();
  const bundleStat = fs.existsSync(CLOUD_FIXTURE_GZ) ? fs.statSync(CLOUD_FIXTURE_GZ) : null;
  const delta = computeDelta(store);

  const result = {
    projectId: PROJECT_ID,
    connected: false,
    error: null,
    latestRelease: null,
    suggestedNextVersion: '1.0.6',
    cloudCounts: null,
    localCounts: localSummary.counts,
    bundle: bundleStat
      ? {
          path: CLOUD_FIXTURE_GZ,
          sizeMB: Number((bundleStat.size / (1024 * 1024)).toFixed(2)),
          updatedAt: bundleStat.mtime.toISOString(),
        }
      : null,
    delta: {
      toWrite: delta.toWrite.length,
      toDelete: delta.toDelete.length,
      unchanged: delta.unchanged,
      hasSyncBaseline: delta.hasSyncBaseline,
    },
  };

  try {
    const db = getDb();
    const [latestSnap, ...countSnaps] = await Promise.all([
      db.doc('content_releases/latest').get(),
      ...COLLECTIONS.map(col => db.collection(col).count().get()),
    ]);
    result.connected = true;
    if (latestSnap.exists) {
      const d = latestSnap.data();
      result.latestRelease = {
        version: d.version,
        releaseNotes: d.releaseNotes || '',
        counts: d.counts || {},
        publishedAt: d.published_at?.toDate?.()?.toISOString?.() || null,
      };
      result.suggestedNextVersion = nextPatchVersion(d.version);
    }
    result.cloudCounts = {};
    COLLECTIONS.forEach((col, i) => {
      result.cloudCounts[col] = countSnaps[i].data().count;
    });
  } catch (err) {
    result.error = err.message;
  }

  return result;
}

function computeDelta(store) {
  const state = loadSyncState();
  const prevHashes = state.hashes || {};
  const hasSyncBaseline = Object.keys(prevHashes).length > 0;
  const currentKeys = new Set();
  const toWrite = [];
  let unchanged = 0;

  for (const col of COLLECTIONS) {
    for (const row of store.data[col]) {
      const cleaned = cleanForExport(col, row);
      const key = `${col}/${cleaned.id}`;
      const hash = hashRecord(cleaned);
      currentKeys.add(key);
      if (prevHashes[key] === hash) {
        unchanged++;
      } else {
        toWrite.push({ collection: col, id: cleaned.id, key, hash, data: cleaned });
      }
    }
  }

  const toDelete = [];
  for (const key of Object.keys(prevHashes)) {
    if (!currentKeys.has(key)) {
      const [collection, ...rest] = key.split('/');
      toDelete.push({ collection, id: rest.join('/'), key });
    }
  }

  return { toWrite, toDelete, unchanged, hasSyncBaseline };
}

async function pullFromFirestore(store, { mode = 'merge' } = {}) {
  const db = getDb();
  const pulled = {};
  const syncHashes = {};

  for (const col of COLLECTIONS) {
    const snap = await db.collection(col).orderBy(FieldPath.documentId()).get();
    pulled[col] = snap.docs
      .map(d => ({ ...d.data(), id: d.id }))
      .filter(d => d.isDeleted !== true);
    for (const row of pulled[col]) {
      const cleaned = cleanForExport(col, row);
      syncHashes[`${col}/${cleaned.id}`] = hashRecord(cleaned);
    }
  }

  store.createBackup(`cloud_pull_${mode}`);

  if (mode === 'replace') {
    for (const col of COLLECTIONS) {
      store.data[col] = pulled[col].map(r => cleanForExport(col, r));
    }
  } else {
    // Smart Merge: bring in cloud records & translations without wiping local extra verses/canon
    for (const col of COLLECTIONS) {
      const localMap = new Map(store.data[col].map(r => [r.id, r]));
      for (const raw of pulled[col]) {
        const cloudRow = cleanForExport(col, raw);
        const existing = localMap.get(cloudRow.id);
        if (!existing) {
          localMap.set(cloudRow.id, cloudRow);
        } else if (col === 'verses') {
          // Merge translations per locale cleanly
          const mergedTranslations = { ...(existing.translations || {}) };
          for (const [loc, t] of Object.entries(cloudRow.translations || {})) {
            if (t && (t.meaning || t.commentary || t.contemplation)) {
              mergedTranslations[loc] = { ...(mergedTranslations[loc] || {}), ...t };
            }
          }
          localMap.set(cloudRow.id, {
            ...existing,
            ...cloudRow,
            translations: mergedTranslations,
          });
        } else {
          localMap.set(cloudRow.id, { ...existing, ...cloudRow });
        }
      }
      store.data[col] = Array.from(localMap.values());
    }
  }

  store.data = store._ensureShape(store.data);
  store.save();

  const state = loadSyncState();
  state.hashes = { ...state.hashes, ...syncHashes };
  state.lastPullAt = new Date().toISOString();
  saveSyncState(state);

  return {
    mode,
    pulledCounts: Object.fromEntries(COLLECTIONS.map(c => [c, pulled[c].length])),
    summary: store.getSummary(),
  };
}

async function pushDeltaToFirestore(store, { batchSize = 100 } = {}) {
  const audit = store.audit();
  if (!audit.ok) {
    throw new Error(`Fix ${audit.errorCount} validation error(s) before pushing to Firestore: ${audit.errors[0]?.message}`);
  }

  const db = getDb();
  const delta = computeDelta(store);
  const state = loadSyncState();
  state.hashes = state.hashes || {};

  let written = 0;
  let deleted = 0;

  try {
    // Write changed/new docs in safe 100-doc chunks
    for (let i = 0; i < delta.toWrite.length; i += batchSize) {
      const chunk = delta.toWrite.slice(i, i + batchSize);
      const batch = db.batch();
      for (const item of chunk) {
        const ref = db.collection(item.collection).doc(item.id);
        batch.set(ref, {
          ...item.data,
          isDeleted: false,
          schemaVersion: 1,
          updatedAt: FieldValue.serverTimestamp(),
          lastModifiedBy: 'atmadeepa-scripture-studio',
        }, { merge: true });
      }
      await batch.commit();
      for (const item of chunk) {
        state.hashes[item.key] = item.hash;
      }
      written += chunk.length;
      saveSyncState(state);
    }

    // Soft-delete removed docs
    for (let i = 0; i < delta.toDelete.length; i += batchSize) {
      const chunk = delta.toDelete.slice(i, i + batchSize);
      const batch = db.batch();
      for (const item of chunk) {
        const ref = db.collection(item.collection).doc(item.id);
        batch.set(ref, {
          isDeleted: true,
          updatedAt: FieldValue.serverTimestamp(),
          lastModifiedBy: 'atmadeepa-scripture-studio',
        }, { merge: true });
      }
      await batch.commit();
      for (const item of chunk) {
        delete state.hashes[item.key];
      }
      deleted += chunk.length;
      saveSyncState(state);
    }

    state.lastPushAt = new Date().toISOString();
    saveSyncState(state);
    return { written, deleted, unchanged: delta.unchanged };
  } catch (err) {
    saveSyncState(state);
    if (String(err.message).includes('RESOURCE_EXHAUSTED')) {
      throw new Error(`Firebase daily free write quota reached after saving ${written} records. Progress is checkpointed — click Sync again tomorrow to resume remaining ${delta.toWrite.length - written} records.`);
    }
    throw err;
  }
}

function exportOfflineBundle(store) {
  const audit = store.audit();
  if (!audit.ok) {
    throw new Error(`Fix ${audit.errorCount} validation error(s) before building bundle: ${audit.errors[0]?.message}`);
  }

  const payload = {
    fixtureOnly: false,
    source: 'AtmaDeepa Scripture Studio',
    exportedAt: new Date().toISOString(),
    categories: store.data.categories,
  };
  for (const col of COLLECTIONS) {
    payload[col] = store.data[col].map(r => cleanForExport(col, r));
  }

  const jsonBytes = Buffer.from(JSON.stringify(payload), 'utf8');
  const gzBytes = zlib.gzipSync(jsonBytes, { level: 9 });
  fs.mkdirSync(path.dirname(CLOUD_FIXTURE_GZ), { recursive: true });
  const tmp = `${CLOUD_FIXTURE_GZ}.tmp`;
  fs.writeFileSync(tmp, gzBytes);
  fs.renameSync(tmp, CLOUD_FIXTURE_GZ);

  const sha256 = createHash('sha256').update(gzBytes).digest('hex');

  // Update cloud_data/manifest.json if present
  if (fs.existsSync(MANIFEST_FILE)) {
    try {
      const manifest = JSON.parse(fs.readFileSync(MANIFEST_FILE, 'utf8'));
      if (manifest.files && manifest.files['content/ui_fixture.json.gz']) {
        manifest.files['content/ui_fixture.json.gz'].size = gzBytes.length;
        manifest.files['content/ui_fixture.json.gz'].sha256 = sha256;
        manifest.generatedAt = new Date().toISOString();
        fs.writeFileSync(MANIFEST_FILE, JSON.stringify(manifest, null, 2), 'utf8');
      }
    } catch {}
  }

  return {
    path: CLOUD_FIXTURE_GZ,
    rawMB: Number((jsonBytes.length / (1024 * 1024)).toFixed(2)),
    gzipMB: Number((gzBytes.length / (1024 * 1024)).toFixed(2)),
    sha256,
    counts: audit.counts,
    warnings: audit.warningCount,
  };
}

async function publishFirestoreRelease(store, { version, releaseNotes = '' }) {
  if (!/^(0|[1-9]\d{0,5})\.(0|[1-9]\d{0,5})\.(0|[1-9]\d{0,5})$/.test(String(version || ''))) {
    throw new Error('Version must be like 1.0.6 (major.minor.patch).');
  }
  const audit = store.audit();
  if (!audit.ok) {
    throw new Error(`Fix ${audit.errorCount} validation error(s) first: ${audit.errors[0]?.message}`);
  }

  // Also refresh the offline/CDN gzip bundle at the same time so everything stays 100% in sync!
  const bundle = exportOfflineBundle(store);

  const db = getDb();
  const releaseRef = db.collection('content_releases').doc(version);
  const existing = await releaseRef.get();
  if (existing.exists) {
    throw new Error(`Release version ${version} already exists. Increment the version number.`);
  }

  const releaseSchemaVersion = (store.data.reading_blocks?.length || store.data.vidhi_steps?.length) ? 2 : 1;
  await releaseRef.set({
    version,
    status: 'building',
    schemaVersion: releaseSchemaVersion,
    createdAt: FieldValue.serverTimestamp(),
    createdBy: 'atmadeepa-scripture-studio',
  });

  const hashes = {};
  const counts = {};

  try {
    for (const col of COLLECTIONS) {
      const rows = store.data[col]
        .map(r => cleanForExport(col, r))
        .sort((a, b) => (a.id < b.id ? -1 : a.id > b.id ? 1 : 0));
      counts[col] = rows.length;

      const hash = createHash('sha256');
      for (let i = 0; i < rows.length; i += 100) {
        const chunk = rows.slice(i, i + 100);
        const batch = db.batch();
        for (const row of chunk) {
          hash.update(canonicalJson(row) + '\n');
          batch.set(releaseRef.collection(col).doc(row.id), row);
        }
        await batch.commit();
      }
      hashes[col] = hash.digest('hex');
    }

    const schemaVersion = (counts.reading_blocks > 0 || counts.vidhi_steps > 0) ? 2 : 1;
    const manifest = {
      version,
      releaseNotes: String(releaseNotes || '').slice(0, 10000),
      schemaVersion,
      counts,
      hashes,
      bundleUrl: 'https://raw.githubusercontent.com/zen-z-neur/AtmaDeepa-Vedanta-Mobile-Application/main/cloud_data/content/ui_fixture.json.gz',
      bundleSha256: bundle.sha256,
      status: 'published',
      published_at: FieldValue.serverTimestamp(),
      publishedBy: 'atmadeepa-scripture-studio',
      warningCount: audit.warningCount,
    };

    const finalBatch = db.batch();
    finalBatch.set(releaseRef, manifest, { merge: true });
    finalBatch.set(db.doc('content_releases/latest'), manifest);
    await finalBatch.commit();

    store.data.meta.lastPublishedVersion = version;
    store.save();

    return { version, counts, hashes, bundle, warningCount: audit.warningCount };
  } catch (err) {
    await releaseRef.set({ status: 'failed', error: err.message }, { merge: true }).catch(() => {});
    throw err;
  }
}

module.exports = {
  getCloudStatus,
  computeDelta,
  pullFromFirestore,
  pushDeltaToFirestore,
  exportOfflineBundle,
  publishFirestoreRelease,
};
