'use strict';

/**
 * AtmaDeepa Vedanta - Cloud Firestore Universal Scripture Sync Script
 * 
 * Synchronizes Nepali and Hindi translations (meaning, commentary, contemplation,
 * anvaya, and word-by-word breakdowns) for all 1,970 verses across all 23 scriptures
 * from ui_fixture.json directly to Cloud Firestore.
 * 
 * Features:
 *  - Checkpoint tracking (.firestore_sync_checkpoint.json) to resume seamlessly
 *  - Batch committing (100 docs/batch) to avoid network / memory bottlenecks
 *  - Scripture-by-scripture filtering (--scripture <id>)
 *  - Safe quota handling (Spark plan free tier limit detection & friendly resume)
 */

const fs = require('node:fs');
const path = require('node:path');
const { initializeFirebase } = require('../lib/firebase');
const { FieldValue } = require('firebase-admin/firestore');

const CHECKPOINT_FILE = path.join(__dirname, '../.firestore_sync_checkpoint.json');
const FIXTURE_PATH = path.join(__dirname, '../../atmadeepa/assets/content/ui_fixture.json');

function loadCheckpoint() {
  if (fs.existsSync(CHECKPOINT_FILE)) {
    try {
      return JSON.parse(fs.readFileSync(CHECKPOINT_FILE, 'utf8'));
    } catch {
      return { syncedIds: {}, lastRun: null };
    }
  }
  return { syncedIds: {}, lastRun: null };
}

function saveCheckpoint(checkpoint) {
  checkpoint.lastRun = new Date().toISOString();
  fs.writeFileSync(CHECKPOINT_FILE, JSON.stringify(checkpoint, null, 2), 'utf8');
}

async function main() {
  console.log('='.repeat(70));
  console.log('AtmaDeepa Vedanta - Cloud Firestore Universal Scripture Syncer');
  console.log('='.repeat(70));

  if (!fs.existsSync(FIXTURE_PATH)) {
    throw new Error(`ui_fixture.json not found at: ${FIXTURE_PATH}`);
  }

  const fixture = JSON.parse(fs.readFileSync(FIXTURE_PATH, 'utf8'));
  const allVerses = fixture.verses || [];
  console.log(`Loaded ${allVerses.length} total verses across ${fixture.scriptures.length} scriptures from ui_fixture.json.`);

  // Parse arguments
  const args = process.argv.slice(2);
  const scriptureFilterIdx = args.indexOf('--scripture');
  const targetScripture = scriptureFilterIdx !== -1 ? args[scriptureFilterIdx + 1] : null;
  const resetCheckpoint = args.includes('--reset-checkpoint');
  const batchSizeArgIdx = args.indexOf('--batch-size');
  const BATCH_SIZE = batchSizeArgIdx !== -1 ? parseInt(args[batchSizeArgIdx + 1], 10) : 100;

  let checkpoint = resetCheckpoint ? { syncedIds: {}, lastRun: null } : loadCheckpoint();
  if (resetCheckpoint) {
    console.log('[Notice] Checkpoint reset requested. All targeted verses will be synced.');
  }

  // Filter verses
  let versesToSync = allVerses;
  if (targetScripture) {
    versesToSync = allVerses.filter(v => v.scriptureId === targetScripture);
    console.log(`Filtering for scripture: "${targetScripture}". Found ${versesToSync.length} verses.`);
  }

  // Filter out already synced
  const pendingVerses = versesToSync.filter(v => !checkpoint.syncedIds[v.id]);
  console.log(`Verses already synced in checkpoint: ${versesToSync.length - pendingVerses.length}`);
  console.log(`Verses pending sync: ${pendingVerses.length}`);

  if (pendingVerses.length === 0) {
    console.log('\n[SUCCESS] All target verses are already marked as synced in checkpoint!');
    console.log('To force re-syncing, run with --reset-checkpoint.');
    return;
  }

  console.log(`\nInitializing Firebase Cloud Firestore connection...`);
  const { db, admin } = initializeFirebase();

  let totalCommitted = 0;
  let batchIndex = 0;

  try {
    for (let i = 0; i < pendingVerses.length; i += BATCH_SIZE) {
      batchIndex++;
      const chunk = pendingVerses.slice(i, i + BATCH_SIZE);
      const batch = db.batch();

      for (const v of chunk) {
        const ref = db.collection('verses').doc(v.id);
        batch.set(ref, {
          translations: v.translations || {},
          updatedAt: FieldValue.serverTimestamp(),
          lastModifiedBy: 'atmadeepa-admin-sync'
        }, { merge: true });
      }

      await batch.commit();

      // Update checkpoint for committed chunk
      for (const v of chunk) {
        checkpoint.syncedIds[v.id] = true;
      }
      saveCheckpoint(checkpoint);

      totalCommitted += chunk.length;
      console.log(`  [Batch ${batchIndex}] Committed ${chunk.length} verses (Total: ${totalCommitted}/${pendingVerses.length})`);
    }

    console.log(`\n[COMPLETE] Successfully committed all ${totalCommitted} pending verses to Cloud Firestore!`);
  } catch (err) {
    console.error(`\n[WARNING] Sync paused due to error: ${err.message}`);
    if (err.message.includes('RESOURCE_EXHAUSTED')) {
      console.log(`\n>>> Note: Google Cloud Firestore daily write quota limit reached for the current day.`);
      console.log(`>>> Checkpoint has saved ${Object.keys(checkpoint.syncedIds).length} verses.`);
      console.log(`>>> Once your quota resets at midnight Pacific Time, run this command again to resume without losing any progress:`);
      console.log(`    node --env-file=.env scripts/upload_all_scriptures_to_firestore.js`);
    }
  } finally {
    await db.terminate();
    await admin.deleteApp(admin.getApp());
  }
}

main().catch(err => {
  console.error('[Fatal Error]', err);
  process.exitCode = 1;
});

