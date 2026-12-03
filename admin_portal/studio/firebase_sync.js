'use strict';

const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const zlib = require('node:zlib');
const { execFile } = require('node:child_process');
const { promisify } = require('node:util');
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

const execFileAsync = promisify(execFile);
const CLOUD_DATA_DIR = path.join(REPO_ROOT, 'cloud_data');
const MANIFEST_FILE = path.join(CLOUD_DATA_DIR, 'manifest.json');
const PROJECT_ID = process.env.GCLOUD_PROJECT || 'atmadipa-1b2a1';
const DEFAULT_BATCH_SIZE = 400; // Firestore max batch limit is 500
const DEFAULT_CONCURRENCY = 4;

let cachedDb = null;

function getDb(overrideDb = null) {
  if (overrideDb) return overrideDb;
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

function statePaths(store) {
  const dir = store?.dataDir || DATA_DIR;
  return {
    syncStateFile: path.join(dir, 'firestore_sync_state.json'),
    publishStateFile: path.join(dir, 'publish_state.json'),
    assetHashCacheFile: path.join(dir, 'asset_hash_cache.json'),
  };
}

function readJsonSafe(filePath, fallback) {
  if (fs.existsSync(filePath)) {
    try {
      return JSON.parse(fs.readFileSync(filePath, 'utf8'));
    } catch {}
  }
  return fallback;
}

function writeJsonSafe(filePath, data) {
  fs.mkdirSync(path.dirname(filePath), { recursive: true });
  const tmp = `${filePath}.tmp`;
  fs.writeFileSync(tmp, JSON.stringify(data, null, 2), 'utf8');
  fs.renameSync(tmp, filePath);
}

function loadSyncState(store) {
  return readJsonSafe(statePaths(store).syncStateFile, {
    hashes: {},
    lastPushAt: null,
    lastPullAt: null,
  });
}

function saveSyncState(store, state) {
  writeJsonSafe(statePaths(store).syncStateFile, state);
}

function loadPublishState(store) {
  return readJsonSafe(statePaths(store).publishStateFile, {
    lastPublishedVersion: null,
    fullSnapshotVersion: null,
    hashes: {},
    lastPublishedAt: null,
  });
}

function savePublishState(store, state) {
  writeJsonSafe(statePaths(store).publishStateFile, state);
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

function computeCollectionManifestStats(store) {
  const counts = {};
  const hashes = {};
  const cleanedByCol = {};
  for (const col of COLLECTIONS) {
    const rows = (store.data[col] || [])
      .map(r => cleanForExport(col, r))
      .sort((a, b) => (a.id < b.id ? -1 : a.id > b.id ? 1 : 0));
    cleanedByCol[col] = rows;
    counts[col] = rows.length;
    const h = createHash('sha256');
    for (const row of rows) {
      h.update(canonicalJson(row) + '\n');
    }
    hashes[col] = h.digest('hex');
  }
  return { counts, hashes, cleanedByCol };
}

function computeHashDelta(store, prevHashes = {}) {
  const hasBaseline = Object.keys(prevHashes).length > 0;
  const currentKeys = new Set();
  const toWrite = [];
  const byCollection = {};
  let unchanged = 0;

  for (const col of COLLECTIONS) {
    let colWrite = 0;
    let colDelete = 0;
    for (const row of store.data[col] || []) {
      const cleaned = cleanForExport(col, row);
      const key = `${col}/${cleaned.id}`;
      const hash = hashRecord(cleaned);
      currentKeys.add(key);
      if (prevHashes[key] === hash) {
        unchanged++;
      } else {
        toWrite.push({ collection: col, id: cleaned.id, key, hash, data: cleaned });
        colWrite++;
      }
    }
    byCollection[col] = { write: colWrite, delete: colDelete };
  }

  const toDelete = [];
  for (const key of Object.keys(prevHashes)) {
    if (!currentKeys.has(key)) {
      const slash = key.indexOf('/');
      const collection = slash >= 0 ? key.slice(0, slash) : key;
      const id = slash >= 0 ? key.slice(slash + 1) : '';
      toDelete.push({ collection, id, key });
      if (!byCollection[collection]) byCollection[collection] = { write: 0, delete: 0 };
      byCollection[collection].delete++;
    }
  }

  return { toWrite, toDelete, unchanged, hasBaseline, byCollection };
}

function computeDelta(store) {
  const state = loadSyncState(store);
  const res = computeHashDelta(store, state.hashes || {});
  return { ...res, hasSyncBaseline: res.hasBaseline };
}

function computeReleaseDelta(store) {
  const pub = loadPublishState(store);
  const delta = computeHashDelta(store, pub.hashes || {});
  const totalRecords = COLLECTIONS.reduce((sum, col) => sum + (store.data[col]?.length || 0), 0);
  const changedCount = delta.toWrite.length + delta.toDelete.length;
  const canUseDelta = Boolean(pub.fullSnapshotVersion) && delta.hasBaseline && changedCount < Math.max(1, Math.floor(totalRecords * 0.6));
  return {
    ...delta,
    totalRecords,
    changedCount,
    lastPublishedVersion: pub.lastPublishedVersion || null,
    fullSnapshotVersion: pub.fullSnapshotVersion || null,
    recommendedMode: canUseDelta ? 'delta' : 'full',
  };
}

/**
 * Commit an arbitrary list of operations in parallel batches up to `concurrency` at a time.
 * Invokes `onChunkDone(chunk)` as each batch settles so caller can checkpoint progress.
 */
async function commitInParallelBatches(db, items, { batchSize = DEFAULT_BATCH_SIZE, concurrency = DEFAULT_CONCURRENCY, applyToBatch, onChunkDone }) {
  const chunks = [];
  for (let i = 0; i < items.length; i += batchSize) {
    chunks.push(items.slice(i, i + batchSize));
  }
  let cursor = 0;
  let completed = 0;

  async function worker() {
    while (cursor < chunks.length) {
      const idx = cursor++;
      const chunk = chunks[idx];
      const batch = db.batch();
      for (const item of chunk) {
        applyToBatch(batch, item);
      }
      await batch.commit();
      completed += chunk.length;
      if (onChunkDone) onChunkDone(chunk);
    }
  }

  const workers = Array.from({ length: Math.min(concurrency, chunks.length) }, () => worker());
  await Promise.all(workers);
  return completed;
}

async function getCloudMediaChanges() {
  try {
    const { stdout } = await execFileAsync('git', ['status', '--porcelain', 'cloud_data/'], { cwd: REPO_ROOT });
    const lines = stdout.trim().split('\n').map(l => l.trim()).filter(Boolean);
    const mediaFiles = [];
    const allFiles = [];
    for (const line of lines) {
      const rel = line.slice(3).trim();
      allFiles.push(rel);
      if (!rel.startsWith('cloud_data/content/') && rel !== 'cloud_data/manifest.json') {
        mediaFiles.push(rel);
      }
    }
    return { totalChanged: allFiles.length, mediaChanged: mediaFiles.length, mediaFiles, allFiles };
  } catch {
    return { totalChanged: 0, mediaChanged: 0, mediaFiles: [], allFiles: [] };
  }
}

async function getCloudStatus(store, { db: overrideDb } = {}) {
  const localSummary = store.getSummary();
  const bundleStat = fs.existsSync(CLOUD_FIXTURE_GZ) ? fs.statSync(CLOUD_FIXTURE_GZ) : null;
  const delta = computeDelta(store);
  const relDelta = computeReleaseDelta(store);
  const mediaStatus = await getCloudMediaChanges();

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
      byCollection: delta.byCollection,
    },
    releaseDelta: {
      toUpsert: relDelta.toWrite.length,
      toDelete: relDelta.toDelete.length,
      unchanged: relDelta.unchanged,
      totalRecords: relDelta.totalRecords,
      lastPublishedVersion: relDelta.lastPublishedVersion,
      fullSnapshotVersion: relDelta.fullSnapshotVersion,
      recommendedMode: relDelta.recommendedMode,
    },
    mediaStatus,
  };

  try {
    const db = getDb(overrideDb);
    const [latestSnap, ...countSnaps] = await Promise.all([
      db.doc('content_releases/latest').get(),
      ...COLLECTIONS.map(async col => {
        const [totSnap, delSnap] = await Promise.all([
          db.collection(col).count().get(),
          db.collection(col).where('isDeleted', '==', true).count().get(),
        ]);
        const total = totSnap.data().count;
        const deleted = delSnap.data().count;
        return { active: Math.max(0, total - deleted), total, deleted };
      }),
    ]);
    result.connected = true;
    if (latestSnap.exists) {
      const d = latestSnap.data();
      result.latestRelease = {
        version: d.version,
        releaseMode: d.releaseMode || 'full',
        baseVersion: d.baseVersion || null,
        fullSnapshotVersion: d.fullSnapshotVersion || d.version,
        releaseNotes: d.releaseNotes || '',
        counts: d.counts || {},
        publishedAt: d.published_at?.toDate?.()?.toISOString?.() || null,
      };
      result.suggestedNextVersion = nextPatchVersion(d.version);

      // Auto-bootstrap publish baseline if missing and current Studio collections match published latest!
      if (!relDelta.hasBaseline && d.hashes && typeof d.hashes === 'object') {
        const stats = computeCollectionManifestStats(store);
        const allMatch = COLLECTIONS.every(c => !d.hashes[c] || d.hashes[c] === stats.hashes[c]);
        if (allMatch) {
          const hashes = {};
          for (const col of COLLECTIONS) {
            for (const row of stats.cleanedByCol[col]) {
              hashes[`${col}/${row.id}`] = hashRecord(row);
            }
          }
          const fullVer = d.fullSnapshotVersion || d.version;
          savePublishState(store, {
            lastPublishedVersion: d.version,
            fullSnapshotVersion: fullVer,
            hashes,
            lastPublishedAt: new Date().toISOString(),
          });
          result.releaseDelta = {
            toUpsert: 0,
            toDelete: 0,
            unchanged: relDelta.totalRecords,
            totalRecords: relDelta.totalRecords,
            lastPublishedVersion: d.version,
            fullSnapshotVersion: fullVer,
            recommendedMode: 'delta',
          };
        }
      }
    }
    result.cloudCounts = {};
    result.cloudDeletedCounts = {};
    COLLECTIONS.forEach((col, i) => {
      result.cloudCounts[col] = countSnaps[i].active;
      result.cloudDeletedCounts[col] = countSnaps[i].deleted;
    });
  } catch (err) {
    result.error = err.message;
  }

  return result;
}

async function pullFromFirestore(store, { mode = 'merge', db: overrideDb } = {}) {
  const db = getDb(overrideDb);
  const pulled = {};
  const syncHashes = {};

  await Promise.all(
    COLLECTIONS.map(async col => {
      const snap = await db.collection(col).orderBy(FieldPath.documentId()).get();
      pulled[col] = snap.docs
        .map(d => ({ ...d.data(), id: d.id }))
        .filter(d => d.isDeleted !== true);
      for (const row of pulled[col]) {
        const cleaned = cleanForExport(col, row);
        syncHashes[`${col}/${cleaned.id}`] = hashRecord(cleaned);
      }
    })
  );

  store.createBackup(`cloud_pull_${mode}`);

  if (mode === 'replace') {
    for (const col of COLLECTIONS) {
      store.data[col] = pulled[col].map(r => cleanForExport(col, r));
    }
  } else {
    for (const col of COLLECTIONS) {
      const localMap = new Map(store.data[col].map(r => [r.id, r]));
      for (const raw of pulled[col]) {
        const cloudRow = cleanForExport(col, raw);
        const existing = localMap.get(cloudRow.id);
        if (!existing) {
          localMap.set(cloudRow.id, cloudRow);
        } else if (col === 'verses') {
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

  const state = loadSyncState(store);
  state.hashes = { ...state.hashes, ...syncHashes };
  state.lastPullAt = new Date().toISOString();
  saveSyncState(store, state);

  return {
    mode,
    pulledCounts: Object.fromEntries(COLLECTIONS.map(c => [c, pulled[c].length])),
    summary: store.getSummary(),
  };
}

async function pushDeltaToFirestore(
  store,
  {
    batchSize = DEFAULT_BATCH_SIZE,
    concurrency = DEFAULT_CONCURRENCY,
    pushAssets = 'if_media_changed',
    db: overrideDb,
  } = {}
) {
  const t0 = Date.now();
  const audit = store.audit();
  if (!audit.ok) {
    throw new Error(`Fix ${audit.errorCount} validation error(s) before pushing to Firestore: ${audit.errors[0]?.message}`);
  }

  let githubSync = null;
  if (pushAssets === true) {
    try {
      githubSync = await pushAssetsToGitHub({ store, message: 'Auto-sync scripture covers & manifest from Studio' });
    } catch (gitErr) {
      console.warn('[Studio] GitHub auto-push notice:', gitErr.message);
    }
  } else if (pushAssets === 'if_media_changed') {
    const media = await getCloudMediaChanges();
    if (media.mediaChanged > 0) {
      try {
        githubSync = await pushAssetsToGitHub({ store, message: 'Auto-sync scripture covers & media from Studio' });
      } catch (gitErr) {
        console.warn('[Studio] GitHub auto-push notice:', gitErr.message);
      }
    }
  }

  const db = getDb(overrideDb);
  const delta = computeDelta(store);
  const state = loadSyncState(store);
  state.hashes = state.hashes || {};

  let written = 0;
  let deleted = 0;

  try {
    if (delta.toWrite.length > 0) {
      written = await commitInParallelBatches(db, delta.toWrite, {
        batchSize,
        concurrency,
        applyToBatch: (batch, item) => {
          const ref = db.collection(item.collection).doc(item.id);
          // Write full canonical document (without merge:true) so cleared nested map keys
          // such as chapterBody/titles/summaries/translations are removed in Firestore too.
          batch.set(
            ref,
            {
              ...item.data,
              isDeleted: false,
              schemaVersion: 1,
              updatedAt: FieldValue.serverTimestamp(),
              lastModifiedBy: 'atmadeepa-scripture-studio',
            }
          );
        },
        onChunkDone: chunk => {
          for (const item of chunk) state.hashes[item.key] = item.hash;
          saveSyncState(store, state);
        },
      });
    }

    if (delta.toDelete.length > 0) {
      deleted = await commitInParallelBatches(db, delta.toDelete, {
        batchSize,
        concurrency,
        applyToBatch: (batch, item) => {
          const ref = db.collection(item.collection).doc(item.id);
          batch.set(
            ref,
            {
              isDeleted: true,
              updatedAt: FieldValue.serverTimestamp(),
              lastModifiedBy: 'atmadeepa-scripture-studio',
            },
            { merge: true }
          );
        },
        onChunkDone: chunk => {
          for (const item of chunk) delete state.hashes[item.key];
          saveSyncState(store, state);
        },
      });
    }

    // Safety reconciliation: if Firebase active count in any collection still exceeds local Studio,
    // scan just that collection's IDs and soft-delete any stale orphan not in local Studio.
    for (const col of COLLECTIONS) {
      const localRows = store.data[col] || [];
      const [totSnap, delSnap] = await Promise.all([
        db.collection(col).count().get(),
        db.collection(col).where('isDeleted', '==', true).count().get(),
      ]);
      const activeCloud = Math.max(0, totSnap.data().count - delSnap.data().count);
      if (activeCloud > localRows.length) {
        const localIds = new Set(localRows.map(r => r.id));
        const idSnap = await db.collection(col).select('isDeleted').get();
        const stale = [];
        for (const doc of idSnap.docs) {
          if (doc.data()?.isDeleted === true) continue;
          if (!localIds.has(doc.id)) {
            stale.push({ collection: col, id: doc.id, key: `${col}/${doc.id}` });
          }
        }
        if (stale.length > 0) {
          deleted += await commitInParallelBatches(db, stale, {
            batchSize,
            concurrency,
            applyToBatch: (batch, item) => {
              batch.set(
                db.collection(item.collection).doc(item.id),
                {
                  isDeleted: true,
                  updatedAt: FieldValue.serverTimestamp(),
                  lastModifiedBy: 'atmadeepa-scripture-studio',
                },
                { merge: true }
              );
            },
            onChunkDone: chunk => {
              for (const item of chunk) delete state.hashes[item.key];
              saveSyncState(store, state);
            },
          });
        }
      }
    }

    state.lastPushAt = new Date().toISOString();
    saveSyncState(store, state);
    return {
      written,
      deleted,
      unchanged: delta.unchanged,
      byCollection: delta.byCollection,
      durationMs: Date.now() - t0,
      githubSync,
    };
  } catch (err) {
    saveSyncState(store, state);
    if (String(err.message).includes('RESOURCE_EXHAUSTED')) {
      throw new Error(`Firebase daily free write quota reached after saving ${written} records. Progress is checkpointed — click Sync again tomorrow to resume remaining ${delta.toWrite.length - written} records.`);
    }
    throw err;
  }
}

function walkFiles(dir, baseDir) {
  const out = [];
  if (!fs.existsSync(dir)) return out;
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      out.push(...walkFiles(full, baseDir));
    } else if (entry.isFile()) {
      out.push(path.relative(baseDir, full).replace(/\\/g, '/'));
    }
  }
  return out;
}

function rebuildAssetManifest(store = null) {
  const cachePath = store ? statePaths(store).assetHashCacheFile : path.join(DATA_DIR, 'asset_hash_cache.json');
  const prevCache = readJsonSafe(cachePath, {});
  const nextCache = {};

  const requiredAssets = [];
  const onDemandAssets = [];
  const requiredDirs = ['content', 'covers', 'concepts', 'inner_states'];
  const ignoreExts = new Set(['.tmp', '.bak', '.ds_store']);

  const addEntry = (target, relPath) => {
    const ext = path.extname(relPath).toLowerCase();
    if (ignoreExts.has(ext) || path.basename(relPath).startsWith('.')) return;
    const full = path.join(CLOUD_DATA_DIR, relPath);
    const stat = fs.statSync(full);
    const cached = prevCache[relPath];
    let sha256;
    if (cached && cached.mtimeMs === stat.mtimeMs && cached.size === stat.size && cached.sha256) {
      sha256 = cached.sha256;
    } else {
      const buf = fs.readFileSync(full);
      sha256 = createHash('sha256').update(buf).digest('hex');
    }
    nextCache[relPath] = { mtimeMs: stat.mtimeMs, size: stat.size, sha256 };
    target.push({
      key: `assets/${relPath}`,
      cloudPath: relPath,
      bytes: stat.size,
      sha256,
    });
  };

  for (const dir of requiredDirs) {
    for (const rel of walkFiles(path.join(CLOUD_DATA_DIR, dir), CLOUD_DATA_DIR).sort()) {
      addEntry(requiredAssets, rel);
    }
  }
  for (const rel of walkFiles(path.join(CLOUD_DATA_DIR, 'audio'), CLOUD_DATA_DIR).sort()) {
    if (rel === 'audio/tanpura_chant_bg.mp3') addEntry(requiredAssets, rel);
    else addEntry(onDemandAssets, rel);
  }

  writeJsonSafe(cachePath, nextCache);

  const totalRequiredBytes = requiredAssets.reduce((s, a) => s + a.bytes, 0);
  const totalOnDemandBytes = onDemandAssets.reduce((s, a) => s + a.bytes, 0);
  const manifest = {
    version: '2.1.0',
    generatedAt: new Date().toISOString(),
    totalRequiredBytes,
    totalOnDemandBytes,
    requiredAssets,
    onDemandAssets,
  };
  const json = JSON.stringify(manifest, null, 2);
  fs.writeFileSync(MANIFEST_FILE, json, 'utf8');
  const manifestSha256 = createHash('sha256').update(json).digest('hex');
  return {
    manifestPath: MANIFEST_FILE,
    requiredCount: requiredAssets.length,
    onDemandCount: onDemandAssets.length,
    totalRequiredMB: Number((totalRequiredBytes / (1024 * 1024)).toFixed(2)),
    manifestSha256,
  };
}

async function pushAssetsToGitHub({ store = null, message } = {}) {
  const manifestInfo = rebuildAssetManifest(store);
  const { stdout: branchOut } = await execFileAsync('git', ['rev-parse', '--abbrev-ref', 'HEAD'], { cwd: REPO_ROOT });
  const currentBranch = branchOut.trim();
  const { stdout: statusOut } = await execFileAsync('git', ['status', '--porcelain', 'cloud_data/'], { cwd: REPO_ROOT });
  const commitMsg = message || `Update AtmaDeepa cloud_data assets & manifest`;
  let changedCount = 0;

  if (statusOut.trim()) {
    changedCount = statusOut.trim().split('\n').length;
    await execFileAsync('git', ['add', 'cloud_data/'], { cwd: REPO_ROOT });
    await execFileAsync('git', ['commit', '-m', commitMsg], { cwd: REPO_ROOT });
    await execFileAsync('git', ['push'], { cwd: REPO_ROOT });
  }

  // Always sync cloud_data/ to origin/main as well, since the mobile app
  // downloads covers & manifest.json from raw.githubusercontent.com/.../main/cloud_data/
  let pushedToMain = false;
  if (currentBranch !== 'main') {
    const legacyWtDir = path.join(DATA_DIR, '.main_assets_wt');
    const wtDir = path.join(os.tmpdir(), `atmadeepa_assets_wt_${process.pid}_${Date.now()}`);
    const cleanupWt = async (dir = wtDir) => {
      await execFileAsync('git', ['worktree', 'remove', '--force', dir], { cwd: REPO_ROOT }).catch(() => {});
      await execFileAsync('git', ['worktree', 'prune'], { cwd: REPO_ROOT }).catch(() => {});
      if (fs.existsSync(dir)) {
        fs.rmSync(dir, { recursive: true, force: true, maxRetries: 3, retryDelay: 100 });
      }
    };
    try {
      await cleanupWt(legacyWtDir);
      await cleanupWt(wtDir);
      await execFileAsync('git', ['fetch', 'origin', 'main'], { cwd: REPO_ROOT });
      await execFileAsync('git', ['worktree', 'add', '--detach', wtDir, 'origin/main'], { cwd: REPO_ROOT });
      fs.cpSync(CLOUD_DATA_DIR, path.join(wtDir, 'cloud_data'), { recursive: true, force: true });
      const { stdout: wtStatus } = await execFileAsync('git', ['status', '--porcelain', 'cloud_data/'], { cwd: wtDir });
      if (wtStatus.trim()) {
        await execFileAsync('git', ['add', 'cloud_data/'], { cwd: wtDir });
        await execFileAsync('git', ['commit', '-m', commitMsg], { cwd: wtDir });
        await execFileAsync('git', ['push', 'origin', 'HEAD:main'], { cwd: wtDir });
        pushedToMain = true;
      }
    } finally {
      await cleanupWt().catch(() => {});
    }
  }

  if (!changedCount && !pushedToMain) {
    return { pushed: false, message: 'cloud_data/ is already up to date on GitHub (main)!', manifest: manifestInfo };
  }
  return {
    pushed: true,
    changedCount: changedCount || 1,
    pushedToMain,
    message: `Pushed cloud_data/ + manifest.json to GitHub (main)! Mobile apps will auto-sync them.`,
    manifest: manifestInfo,
  };
}

function writeGzipJsonIfChanged(filePath, payloadObj) {
  const jsonBytes = Buffer.from(JSON.stringify(payloadObj), 'utf8');
  if (fs.existsSync(filePath)) {
    try {
      const existingRaw = zlib.gunzipSync(fs.readFileSync(filePath));
      if (Buffer.compare(existingRaw, jsonBytes) === 0) {
        const existingGz = fs.readFileSync(filePath);
        return {
          bytes: existingGz.length,
          sha256: createHash('sha256').update(existingGz).digest('hex'),
          changed: false,
        };
      }
    } catch {}
  }
  fs.mkdirSync(path.dirname(filePath), { recursive: true });
  const gzBytes = zlib.gzipSync(jsonBytes, { level: 9 });
  const tmp = `${filePath}.tmp`;
  fs.writeFileSync(tmp, gzBytes);
  fs.renameSync(tmp, filePath);
  return {
    bytes: gzBytes.length,
    sha256: createHash('sha256').update(gzBytes).digest('hex'),
    changed: true,
  };
}

function exportSplitBundles(store, cleanedByCol) {
  const contentDir = path.dirname(CLOUD_FIXTURE_GZ);
  const scripturesDir = path.join(contentDir, 'scriptures');
  fs.mkdirSync(scripturesDir, { recursive: true });

  const scriptures = cleanedByCol.scriptures || [];
  const activeIds = new Set(scriptures.map(s => s.id).filter(Boolean));
  // Delete removed scripture split bundles cleanly
  for (const fname of fs.readdirSync(scripturesDir)) {
    if (!fname.endsWith('.json.gz')) continue;
    const scId = fname.slice(0, -'.json.gz'.length);
    if (!activeIds.has(scId)) {
      try { fs.unlinkSync(path.join(scripturesDir, fname)); } catch {}
    }
  }

  const groupByScripture = (rows) => {
    const map = new Map();
    for (const r of rows || []) {
      const scId = r.scriptureId;
      if (!scId) continue;
      if (!map.has(scId)) map.set(scId, []);
      map.get(scId).push(r);
    }
    return map;
  };
  const versesBySc = groupByScripture(cleanedByCol.verses);
  const blocksBySc = groupByScripture(cleanedByCol.reading_blocks);
  const stepsBySc = groupByScripture(cleanedByCol.vidhi_steps);

  const scriptureFiles = {};
  let splitTotalBytes = 0;
  for (const s of scriptures) {
    const scVerses = versesBySc.get(s.id) || [];
    const scBlocks = blocksBySc.get(s.id) || [];
    const scSteps = stepsBySc.get(s.id) || [];
    const scPayload = {
      scriptureId: s.id,
      verses: scVerses,
      reading_blocks: scBlocks,
      vidhi_steps: scSteps,
    };
    const filePath = path.join(scripturesDir, `${s.id}.json.gz`);
    const meta = writeGzipJsonIfChanged(filePath, scPayload);
    splitTotalBytes += meta.bytes;
    scriptureFiles[s.id] = {
      cloudPath: `content/scriptures/${s.id}.json.gz`,
      bytes: meta.bytes,
      sha256: meta.sha256,
      verseCount: scVerses.length,
      blockCount: scBlocks.length,
      stepCount: scSteps.length,
    };
  }

  const indexPayload = {
    schemaVersion: 2,
    source: 'AtmaDeepa Scripture Studio',
    categories: store.data.categories,
    scriptures,
    chapters: cleanedByCol.chapters || [],
    dictionary: cleanedByCol.dictionary || [],
    concepts: cleanedByCol.concepts || [],
    faqs: cleanedByCol.faqs || [],
    canon: cleanedByCol.canon || [],
    calendar_events: cleanedByCol.calendar_events || [],
    scriptureFiles,
  };
  const indexMeta = writeGzipJsonIfChanged(
    path.join(contentDir, 'catalog_index.json.gz'),
    indexPayload,
  );

  const compactVerses = (cleanedByCol.verses || []).map(v => ({
    id: v.id,
    scriptureId: v.scriptureId,
    chapterNumber: v.chapterNumber,
    verseNumber: v.verseNumber,
    chapterTitle: v.chapterTitle || '',
    reference: v.reference || '',
    sanskritVerse: v.sanskritVerse || '',
    transliteration: v.transliteration || '',
    asItIsMeaning: v.asItIsMeaning || '',
    isMahavakya: Boolean(v.isMahavakya || v.ismahavakyam),
  }));
  const searchMeta = writeGzipJsonIfChanged(
    path.join(contentDir, 'search_index.json.gz'),
    { verses: compactVerses },
  );

  return {
    scriptureFilesCount: scriptures.length,
    indexKB: Number((indexMeta.bytes / 1024).toFixed(1)),
    searchKB: Number((searchMeta.bytes / 1024).toFixed(1)),
    scripturesTotalMB: Number((splitTotalBytes / (1024 * 1024)).toFixed(2)),
  };
}

function exportOfflineBundle(store) {
  const audit = store.audit();
  if (!audit.ok) {
    throw new Error(`Fix ${audit.errorCount} validation error(s) before building bundle: ${audit.errors[0]?.message}`);
  }

  const cleanedByCol = {};
  for (const col of COLLECTIONS) {
    cleanedByCol[col] = (store.data[col] || []).map(r => cleanForExport(col, r));
  }

  const splitStats = exportSplitBundles(store, cleanedByCol);

  const payload = {
    fixtureOnly: false,
    source: 'AtmaDeepa Scripture Studio',
    exportedAt: new Date().toISOString(),
    categories: store.data.categories,
    ...cleanedByCol,
  };

  const jsonBytes = Buffer.from(JSON.stringify(payload), 'utf8');
  const gzBytes = zlib.gzipSync(jsonBytes, { level: 9 });
  fs.mkdirSync(path.dirname(CLOUD_FIXTURE_GZ), { recursive: true });
  const tmp = `${CLOUD_FIXTURE_GZ}.tmp`;
  fs.writeFileSync(tmp, gzBytes);
  fs.renameSync(tmp, CLOUD_FIXTURE_GZ);

  const sha256 = createHash('sha256').update(gzBytes).digest('hex');
  const manifest = rebuildAssetManifest(store);

  return {
    path: CLOUD_FIXTURE_GZ,
    rawMB: Number((jsonBytes.length / (1024 * 1024)).toFixed(2)),
    gzipMB: Number((gzBytes.length / (1024 * 1024)).toFixed(2)),
    sha256,
    manifest,
    splitStats,
    counts: audit.counts,
    warnings: audit.warningCount,
  };
}

async function resolveCurrentBranch() {
  try {
    const { stdout } = await execFileAsync('git', ['rev-parse', '--abbrev-ref', 'HEAD'], { cwd: REPO_ROOT });
    const branch = stdout.trim();
    return branch && branch !== 'HEAD' ? branch : 'main';
  } catch {
    return 'main';
  }
}

async function publishFirestoreRelease(
  store,
  {
    version,
    releaseNotes = '',
    releaseMode,
    strictDelta = false,
    pushGitHub = false,
    skipBundle = false,
    db: overrideDb,
  } = {}
) {
  const t0 = Date.now();
  if (!/^(0|[1-9]\d{0,5})\.(0|[1-9]\d{0,5})\.(0|[1-9]\d{0,5})$/.test(String(version || ''))) {
    throw new Error('Version must be like 1.0.6 (major.minor.patch).');
  }
  const audit = store.audit();
  if (!audit.ok) {
    throw new Error(`Fix ${audit.errorCount} validation error(s) first: ${audit.errors[0]?.message}`);
  }

  const db = getDb(overrideDb);
  const releaseRef = db.collection('content_releases').doc(version);
  const [existing, latestSnap] = await Promise.all([
    releaseRef.get(),
    db.doc('content_releases/latest').get(),
  ]);
  if (existing.exists) {
    throw new Error(`Release version ${version} already exists. Increment the version number.`);
  }

  const stats = computeCollectionManifestStats(store);
  const pubState = loadPublishState(store);

  // If publish_state.json doesn't exist locally yet, check if Firestore `latest` matches our local hashes!
  if (!Object.keys(pubState.hashes || {}).length && latestSnap.exists) {
    const ld = latestSnap.data();
    const lHashes = ld?.hashes || {};
    const allMatch = COLLECTIONS.every(c => !lHashes[c] || lHashes[c] === stats.hashes[c]);
    if (allMatch) {
      for (const col of COLLECTIONS) {
        for (const row of stats.cleanedByCol[col]) {
          pubState.hashes[`${col}/${row.id}`] = hashRecord(row);
        }
      }
      pubState.lastPublishedVersion = ld.version;
      pubState.fullSnapshotVersion = ld.fullSnapshotVersion || ld.version;
      savePublishState(store, pubState);
    }
  }

  const delta = computeHashDelta(store, pubState.hashes || {});
  const totalRecords = COLLECTIONS.reduce((sum, col) => sum + (store.data[col]?.length || 0), 0);
  const deltaOps = [
    ...delta.toWrite.map(item => ({
      docId: `${item.collection}__${item.id}`.replace(/[^a-zA-Z0-9_-]/g, '_'),
      collection: item.collection,
      targetId: item.id,
      op: 'upsert',
      data: item.data,
      key: item.key,
      hash: item.hash,
    })),
    ...delta.toDelete.map(item => ({
      docId: `${item.collection}__${item.id}`.replace(/[^a-zA-Z0-9_-]/g, '_'),
      collection: item.collection,
      targetId: item.id,
      op: 'delete',
      key: item.key,
    })),
  ];

  // Use delta release whenever requested (default) AND a base full snapshot exists AND < 60% of records changed
  const canDelta = Boolean(pubState.fullSnapshotVersion) && delta.hasBaseline && deltaOps.length < Math.max(1, Math.floor(totalRecords * 0.6));
  const effectiveMode = releaseMode === 'full' ? 'full' : canDelta ? 'delta' : 'full';
  if (strictDelta && effectiveMode !== 'delta') {
    throw new Error(
      !pubState.fullSnapshotVersion || !delta.hasBaseline
        ? 'No full snapshot baseline exists yet. Open Advanced Options and publish one Force Full Snapshot first.'
        : `Too many changed records (${deltaOps.length} of ${totalRecords}) for delta release. Use Force Full Snapshot in Advanced Options.`
    );
  }
  const baseVersion = effectiveMode === 'delta' ? pubState.lastPublishedVersion : null;
  const fullSnapshotVersion = effectiveMode === 'delta' ? pubState.fullSnapshotVersion : version;

  let bundle = null;
  let githubSync = null;
  if (!skipBundle && (effectiveMode === 'full' || pushGitHub)) {
    bundle = exportOfflineBundle(store);
    if (pushGitHub) {
      try {
        githubSync = await pushAssetsToGitHub({ store, message: `Release v${version} (${effectiveMode}) assets & manifest` });
      } catch (gitErr) {
        console.warn('[Studio] GitHub auto-push notice:', gitErr.message);
      }
    }
  } else if (!skipBundle) {
    // Still keep local gzip bundle fresh when changes occurred, or compute existing bundle sha
    if (fs.existsSync(CLOUD_FIXTURE_GZ) && deltaOps.length === 0) {
      const gzBytes = fs.readFileSync(CLOUD_FIXTURE_GZ);
      bundle = {
        path: CLOUD_FIXTURE_GZ,
        sha256: createHash('sha256').update(gzBytes).digest('hex'),
      };
    } else {
      bundle = exportOfflineBundle(store);
    }
  }

  const releaseSchemaVersion = (store.data.reading_blocks?.length || store.data.vidhi_steps?.length) ? 2 : 1;
  await releaseRef.set({
    version,
    status: 'building',
    releaseMode: effectiveMode,
    baseVersion,
    fullSnapshotVersion,
    schemaVersion: releaseSchemaVersion,
    createdAt: FieldValue.serverTimestamp(),
    createdBy: 'atmadeepa-scripture-studio',
  });

  let writtenDocs = 0;

  try {
    if (effectiveMode === 'delta') {
      if (deltaOps.length > 0) {
        writtenDocs = await commitInParallelBatches(db, deltaOps, {
          batchSize: DEFAULT_BATCH_SIZE,
          concurrency: DEFAULT_CONCURRENCY,
          applyToBatch: (batch, op) => {
            const payload = {
              collection: op.collection,
              docId: op.targetId,
              op: op.op,
              ...(op.op === 'upsert' ? { data: op.data } : {}),
            };
            batch.set(releaseRef.collection('delta').doc(op.docId), payload);
          },
        });
      }
    } else {
      // Full snapshot mode: write all collections using 400-doc parallel batches
      for (const col of COLLECTIONS) {
        const rows = stats.cleanedByCol[col];
        if (!rows.length) continue;
        writtenDocs += await commitInParallelBatches(db, rows, {
          batchSize: DEFAULT_BATCH_SIZE,
          concurrency: DEFAULT_CONCURRENCY,
          applyToBatch: (batch, row) => {
            batch.set(releaseRef.collection(col).doc(row.id), row);
          },
        });
      }
    }

    const bundlePublishedToGitHub = Boolean(pushGitHub && githubSync);
    const branch = githubSync?.pushed ? await resolveCurrentBranch() : 'main';
    const manifest = {
      version,
      releaseMode: effectiveMode,
      baseVersion,
      fullSnapshotVersion,
      deltaCount: effectiveMode === 'delta' ? deltaOps.length : totalRecords,
      releaseNotes: String(releaseNotes || '').slice(0, 10000),
      schemaVersion: releaseSchemaVersion,
      counts: stats.counts,
      hashes: stats.hashes,
      ...(bundlePublishedToGitHub && bundle?.sha256
        ? {
            bundleUrl: `https://raw.githubusercontent.com/zen-z-neur/AtmaDeepa-Vedanta-Mobile-Application/${branch}/cloud_data/content/ui_fixture.json.gz`,
            bundleSha256: bundle.sha256,
          }
        : {}),
      status: 'published',
      published_at: FieldValue.serverTimestamp(),
      publishedBy: 'atmadeepa-scripture-studio',
      warningCount: audit.warningCount,
    };

    const finalBatch = db.batch();
    finalBatch.set(releaseRef, manifest, { merge: true });
    finalBatch.set(db.doc('content_releases/latest'), manifest);
    await finalBatch.commit();

    // Update publish baseline so next publish diffs strictly from this release!
    const nextHashes = {};
    for (const col of COLLECTIONS) {
      for (const row of stats.cleanedByCol[col]) {
        nextHashes[`${col}/${row.id}`] = hashRecord(row);
      }
    }
    savePublishState(store, {
      lastPublishedVersion: version,
      fullSnapshotVersion,
      hashes: nextHashes,
      lastPublishedAt: new Date().toISOString(),
    });

    store.data.meta.lastPublishedVersion = version;
    store.save();

    return {
      version,
      releaseMode: effectiveMode,
      baseVersion,
      fullSnapshotVersion,
      deltaCount: manifest.deltaCount,
      writtenDocs,
      totalRecords,
      counts: stats.counts,
      hashes: stats.hashes,
      bundle,
      githubSync,
      durationMs: Date.now() - t0,
      warningCount: audit.warningCount,
    };
  } catch (err) {
    await releaseRef.set({ status: 'failed', error: err.message }, { merge: true }).catch(() => {});
    throw err;
  }
}

const ALLOWED_ASSET_FOLDERS = ['covers', 'concepts', 'inner_states', 'Scriptures', 'audio', 'content'];
const IMAGE_EXTS = new Set(['.jpg', '.jpeg', '.png', '.webp', '.gif']);
const AUDIO_EXTS = new Set(['.mp3', '.wav', '.ogg', '.m4a', '.aac']);

async function getCloudGitStatusMap() {
  try {
    const { stdout } = await execFileAsync('git', ['status', '--porcelain', 'cloud_data/'], { cwd: REPO_ROOT });
    const map = {};
    for (const line of stdout.split('\n')) {
      if (!line.trim()) continue;
      const code = line.slice(0, 2).trim() || 'M';
      let rel = line.slice(3).trim().replace(/^"|"$/g, '').replace(/\\/g, '/');
      if (rel.startsWith('cloud_data/')) rel = rel.slice('cloud_data/'.length);
      map[rel] = code;
    }
    return map;
  } catch {
    return {};
  }
}

async function listAssets(store, { folder = 'all', q = '' } = {}) {
  const gitMap = await getCloudGitStatusMap();
  const ignoreExts = new Set(['.tmp', '.bak', '.ds_store']);
  const foldersCount = { all: 0 };
  for (const f of ALLOWED_ASSET_FOLDERS) foldersCount[f] = 0;

  const scriptureById = new Map((store?.data?.scriptures || []).map(s => [s.id, s]));
  const coverIds = new Set();
  const allAssets = [];

  for (const dir of ALLOWED_ASSET_FOLDERS) {
    const absDir = path.join(CLOUD_DATA_DIR, dir);
    for (const rel of walkFiles(absDir, CLOUD_DATA_DIR).sort()) {
      const ext = path.extname(rel).toLowerCase();
      const base = path.basename(rel);
      if (ignoreExts.has(ext) || base.startsWith('.')) continue;
      const stat = fs.statSync(path.join(CLOUD_DATA_DIR, rel));
      const stem = path.basename(rel, ext);
      if (dir === 'covers' || dir === 'Scriptures') coverIds.add(stem);
      foldersCount[dir] = (foldersCount[dir] || 0) + 1;
      foldersCount.all++;

      const linkedSc = (dir === 'covers' || dir === 'Scriptures') ? scriptureById.get(stem) : null;
      const isImage = IMAGE_EXTS.has(ext);
      allAssets.push({
        relPath: rel,
        folder: dir,
        filename: base,
        ext: ext.replace(/^\./, ''),
        url: `/cloud_data/${rel}`,
        bytes: stat.size,
        isImage,
        isAudio: AUDIO_EXTS.has(ext),
        isLargeImage: isImage && stat.size > 350 * 1024,
        gitStatus: gitMap[rel] || null,
        linkedTo: linkedSc ? { id: linkedSc.id, title: linkedSc.titleEnglish || linkedSc.id } : null,
      });
    }
  }

  const missingCovers = (store?.data?.scriptures || [])
    .filter(s => !coverIds.has(s.id) && !s.thumbnailUrl)
    .map(s => ({ id: s.id, titleEnglish: s.titleEnglish || s.id, titleSanskrit: s.titleSanskrit || '', category: s.category || '' }));

  const needle = String(q || '').trim().toLowerCase();
  const assets = allAssets.filter(a => {
    if (folder && folder !== 'all' && a.folder !== folder) return false;
    if (!needle) return true;
    return `${a.relPath} ${a.filename} ${a.linkedTo?.title || ''}`.toLowerCase().includes(needle);
  });

  return {
    foldersCount,
    missingCovers,
    assets,
    pendingPushCount: Object.keys(gitMap).length,
  };
}

function saveAssetFile(store, { folder = 'covers', subfolder = '', filename, dataUrl, linkScriptureId } = {}) {
  const safeFolder = ALLOWED_ASSET_FOLDERS.includes(folder) ? folder : 'covers';
  const cleanSub = String(subfolder || '').split(/[\\/]/).map(s => s.replace(/[^a-zA-Z0-9._-]/g, '_')).filter(Boolean).join('/');
  const cleanName = path.basename(String(filename || 'asset.bin')).replace(/[^a-zA-Z0-9._-]/g, '_');
  if (!dataUrl || typeof dataUrl !== 'string' || !dataUrl.includes('base64,')) {
    throw new Error('Invalid base64 dataUrl.');
  }
  const base64 = dataUrl.split('base64,')[1];
  const buf = Buffer.from(base64, 'base64');
  const targetDir = path.join(CLOUD_DATA_DIR, safeFolder, cleanSub);
  fs.mkdirSync(targetDir, { recursive: true });
  const targetFile = path.join(targetDir, cleanName);
  fs.writeFileSync(targetFile, buf);

  const relPath = path.relative(CLOUD_DATA_DIR, targetFile).replace(/\\/g, '/');
  if (linkScriptureId && store) {
    const existing = store.getScripture(linkScriptureId);
    if (existing) {
      store.upsertScripture({
        ...existing,
        thumbnailUrl: safeFolder === 'covers' && !cleanSub
          ? `https://raw.githubusercontent.com/zen-z-neur/AtmaDeepa-Vedanta-Mobile-Application/main/cloud_data/${relPath}`
          : existing.thumbnailUrl,
      });
    }
  }
  const manifest = rebuildAssetManifest(store);
  return { relPath, bytes: buf.length, url: `/cloud_data/${relPath}`, manifest };
}

function deleteAssetFile(store, { relPath } = {}) {
  const clean = String(relPath || '').replace(/\\/g, '/').replace(/^\/+/, '');
  const full = path.resolve(CLOUD_DATA_DIR, clean);
  if (!full.startsWith(path.resolve(CLOUD_DATA_DIR) + path.sep)) {
    throw new Error('Invalid asset path.');
  }
  if (fs.existsSync(full) && fs.statSync(full).isFile()) {
    fs.unlinkSync(full);
  }
  const manifest = rebuildAssetManifest(store);
  return { deleted: clean, manifest };
}

module.exports = {
  getCloudStatus,
  computeDelta,
  computeReleaseDelta,
  pullFromFirestore,
  pushDeltaToFirestore,
  exportOfflineBundle,
  publishFirestoreRelease,
  rebuildAssetManifest,
  pushAssetsToGitHub,
  listAssets,
  saveAssetFile,
  deleteAssetFile,
};
