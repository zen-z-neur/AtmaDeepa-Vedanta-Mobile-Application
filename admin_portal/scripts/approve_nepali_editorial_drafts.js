'use strict';

/*
 * Marks only AtmaDeepa's current Nepali editorial-pass records as reviewed.
 * This is an approval operation, not a publication operation.
 */

const { FieldValue } = require('firebase-admin/firestore');
const { initializeFirebase } = require('../lib/firebase');

const actor = 'owner-approved-nepali-editorial-pass';
const approvalBasis = 'explicit-owner-instruction-2026-11-17';
const batchSize = 80;
const editorialActors = new Set([
  'gita-nepali-editorial-pass',
  'non-gita-nepali-editorial-pass',
  'gita-nepali-draft-generator',
  'brahma-sutra-nepali-draft-generator',
  'nepali-quality-repair-generator',
]);

function belongsToCurrentPass(data) {
  const source = data.translations?.ne?.source || '';
  return editorialActors.has(data.updatedBy)
    || source.includes('gita-ne-v1')
    || source.includes('brahma-sutra-ne-v1')
    || source.includes('ne-quality-repair-v1');
}

async function main() {
  const apply = process.argv.includes('--apply');
  const { db, admin } = initializeFirebase();
  try {
    const [meta, snapshot] = await Promise.all([
      db.doc('_system/content').get(),
      db.collection('verses').get(),
    ]);
    if (meta.data()?.lockUntil?.toMillis() > Date.now()) {
      throw new Error('A content release is currently being built.');
    }
    const targets = snapshot.docs.filter(doc => {
      const data = doc.data();
      return data.translations?.ne?.reviewStatus === 'draft' && belongsToCurrentPass(data);
    });
    const byScripture = {};
    for (const doc of targets) {
      const id = doc.data().scriptureId;
      byScripture[id] = (byScripture[id] || 0) + 1;
    }
    console.log(JSON.stringify({ targetCount: targets.length, byScripture, mode: apply ? 'apply' : 'dry-run' }, null, 2));
    if (!apply) return;

    for (let index = 0; index < targets.length; index += batchSize) {
      const group = targets.slice(index, index + batchSize);
      const batch = db.batch();
      for (const doc of group) {
        const before = doc.data();
        const revision = (before.revision || 0) + 1;
        const ne = { ...before.translations.ne, reviewStatus: 'reviewed' };
        const after = { ...before, translations: { ...before.translations, ne }, revision };
        batch.update(doc.ref, {
          'translations.ne.reviewStatus': 'reviewed',
          revision,
          updatedAt: FieldValue.serverTimestamp(),
          updatedBy: actor,
        });
        const audit = db.collection('audit_logs').doc();
        batch.create(audit, {
          action: 'review_translation',
          collection: 'verses',
          recordId: doc.id,
          locale: 'ne',
          actor,
          approvalBasis,
          revision,
          at: FieldValue.serverTimestamp(),
        });
        batch.create(audit.collection('versions').doc('before'), before);
        batch.create(audit.collection('versions').doc('after'), after);
      }
      batch.set(db.doc('_system/content'), { revision: FieldValue.increment(group.length) }, { merge: true });
      await batch.commit();
      console.log(`Approved ${Math.min(index + group.length, targets.length)}/${targets.length} Nepali drafts.`);
    }
    console.log(`Approved ${targets.length} Nepali translations. No release was published.`);
  } finally {
    await db.terminate();
    await admin.deleteApp(admin.getApp());
  }
}

main().catch(error => {
  console.error(error.stack || error.message);
  process.exitCode = 1;
});
