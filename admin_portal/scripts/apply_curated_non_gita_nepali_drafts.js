'use strict';

/*
 * Moves locally curated, Sanskrit-checked Nepali renderings into Firestore
 * drafts. It never publishes a content release. Only records whose Firestore
 * IDs exactly match a curation record are touched; unmatched legacy records
 * are intentionally left alone for source-addressed editorial work.
 */

const fs = require('node:fs');
const path = require('node:path');
const { FieldValue } = require('firebase-admin/firestore');
const { initializeFirebase } = require('../lib/firebase');
const { canonicalJson, normalizeRecord, publicRecord, validateRecord } = require('../../backend/content_schema');

const curationDir = path.join(__dirname, '../../backend/curation');
const scriptCurations = ['mandukya.js', 'nirvana_shatkam.js'];
const actor = 'non-gita-nepali-editorial-pass';
const batchSize = 80; // Four writes per record remain below Firestore's 500-write limit.

function usableNepali(value, source) {
  if (!value?.meaning?.trim() || !value?.commentary?.trim() || !value?.contemplation?.trim()) return null;
  const translation = {
    meaning: value.meaning,
    commentary: value.commentary,
    contemplation: value.contemplation,
    source: value.source || source,
  };
  if (value.anvaya?.trim()) translation.anvaya = value.anvaya;
  // Some source-checked curations intentionally do not yet include word notes.
  // Preserve the existing notes in that case rather than replacing them with [].
  if (Array.isArray(value.words) && value.words.length) translation.words = value.words;
  return translation;
}

function loadCurations() {
  const records = new Map();
  for (const file of fs.readdirSync(curationDir).filter(file => file.endsWith('.json')).sort()) {
    const curation = JSON.parse(fs.readFileSync(path.join(curationDir, file), 'utf8'));
    if (curation.scriptureId === 'gita') continue;
    for (const [id, patch] of Object.entries(curation.verses || {})) {
      const ne = usableNepali(patch.translations?.ne, curation.localeSources?.ne);
      if (ne) records.set(id, { scriptureId: curation.scriptureId, translation: ne });
    }
  }
  for (const file of scriptCurations) {
    const entries = require(path.join(curationDir, file));
    for (const [id, verse] of Object.entries(entries)) {
      const ne = usableNepali(verse.translations?.ne);
      if (ne) records.set(id, { scriptureId: id.startsWith('mandukya_') ? 'mandukya' : 'nirvana_shatkam', translation: ne });
    }
  }
  return records;
}

function sameTranslation(left, right) {
  return canonicalJson(left) === canonicalJson(right);
}

async function main() {
  const apply = process.argv.includes('--apply');
  const curated = loadCurations();
  const { db, admin } = initializeFirebase();
  try {
    const [meta, snapshot] = await Promise.all([
      db.doc('_system/content').get(),
      db.collection('verses').get(),
    ]);
    if (meta.data()?.lockUntil?.toMillis() > Date.now()) throw new Error('A release is currently being built; retry after it completes.');

    const matched = [];
    const unmatched = [];
    for (const doc of snapshot.docs) {
      const curatedRecord = curated.get(doc.id);
      if (!curatedRecord) continue;
      const before = doc.data();
      if (before.scriptureId !== curatedRecord.scriptureId) {
        throw new Error(`${doc.id}: curation scripture does not match Firestore.`);
      }
      const ne = { ...before.translations?.ne, ...curatedRecord.translation };
      const contentChanged = !sameTranslation(
        { ...before.translations?.ne, reviewStatus: undefined },
        { ...ne, reviewStatus: undefined },
      );
      ne.reviewStatus = contentChanged ? 'draft' : (before.translations?.ne?.reviewStatus || 'draft');
      const candidate = publicRecord('verses', normalizeRecord('verses', {
        ...before,
        id: doc.id,
        translations: { ...before.translations, ne },
      }));
      validateRecord('verses', candidate);
      matched.push({ doc, before, ne, contentChanged });
    }
    for (const [id, record] of curated) {
      if (!snapshot.docs.some(doc => doc.id === id)) unmatched.push({ id, scriptureId: record.scriptureId });
    }
    const changed = matched.filter(item => item.contentChanged);
    const report = {
      curatedRecords: curated.size,
      liveMatches: matched.length,
      changed: changed.length,
      alreadyEquivalent: matched.length - changed.length,
      curatedNotYetInFirestore: unmatched.length,
      untouchedLiveNonGita: snapshot.docs.filter(doc => doc.data().scriptureId !== 'gita' && !curated.has(doc.id)).length,
    };
    console.log(JSON.stringify(report, null, 2));
    if (!apply) {
      console.log('Dry run only. Pass --apply to write auditable drafts; this script cannot publish a release.');
      return;
    }

    for (let index = 0; index < changed.length; index += batchSize) {
      const group = changed.slice(index, index + batchSize);
      const batch = db.batch();
      for (const { doc, before, ne } of group) {
        const ref = doc.ref;
        const revision = (before.revision || 0) + 1;
        const after = { ...before, translations: { ...before.translations, ne }, revision };
        batch.update(ref, {
          'translations.ne': ne,
          revision,
          updatedAt: FieldValue.serverTimestamp(),
          updatedBy: actor,
        });
        const auditRef = db.collection('audit_logs').doc();
        batch.create(auditRef, { action: 'save', collection: 'verses', recordId: doc.id, actor, revision, at: FieldValue.serverTimestamp() });
        batch.create(auditRef.collection('versions').doc('before'), before);
        batch.create(auditRef.collection('versions').doc('after'), after);
      }
      batch.set(db.doc('_system/content'), { revision: FieldValue.increment(group.length) }, { merge: true });
      await batch.commit();
      console.log(`Committed ${Math.min(index + group.length, changed.length)}/${changed.length} Nepali drafts.`);
    }
    console.log(`Applied ${changed.length} audited Nepali drafts. No release was published.`);
  } finally {
    await db.terminate();
    await admin.deleteApp(admin.getApp());
  }
}

main().catch(error => {
  console.error(error.stack || error.message);
  process.exitCode = 1;
});
