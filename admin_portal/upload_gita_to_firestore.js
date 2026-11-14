'use strict';

const fs = require('node:fs');
const path = require('node:path');
const { initializeFirebase } = require('./lib/firebase');
const { FieldValue } = require('firebase-admin/firestore');

async function main() {
  console.log('='.repeat(65));
  console.log('AtmaDeepa Vedanta - Uploading Complete Gita (with Words) to Cloud Firestore');
  console.log('='.repeat(65));

  const fixturePath = path.join(__dirname, '../atmadeepa/assets/content/ui_fixture.json');
  if (!fs.existsSync(fixturePath)) {
    throw new Error('ui_fixture.json not found!');
  }

  const fixture = JSON.parse(fs.readFileSync(fixturePath, 'utf8'));
  const gitaVerses = fixture.verses.filter(v => v.scriptureId === 'gita');
  console.log(`Found ${gitaVerses.length} Gita verses to sync to Cloud Firestore.`);

  const { db, admin } = initializeFirebase();

  try {
    const BATCH_SIZE = 150;
    let committedCount = 0;

    for (let i = 0; i < gitaVerses.length; i += BATCH_SIZE) {
      const chunk = gitaVerses.slice(i, i + BATCH_SIZE);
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
      committedCount += chunk.length;
      console.log(`  --> Committed batch [${committedCount}/${gitaVerses.length}] to Cloud Firestore.`);
    }

    console.log(`\n[SUCCESS] Successfully synced all ${committedCount} Gita verses with word breakdowns to Cloud Firestore!`);
  } finally {
    await db.terminate();
    await admin.deleteApp(admin.getApp());
  }
}

main().catch(err => {
  console.error('[Error] Upload failed:', err.message);
  process.exitCode = 1;
});
