'use strict';
const fs = require('node:fs');
const path = require('node:path');
const { auditCorpus, canonicalJson, publicRecord, normalizeRecord, COLLECTIONS } = require('../../backend/content_schema');
const { initializeFirebase } = require('../lib/firebase');
const { createContentStore } = require('../lib/content_store');
async function main() {
  const fixture = JSON.parse(fs.readFileSync(path.join(__dirname, '../../atmadeepa/assets/content/ui_fixture.json'), 'utf8'));
  const report = auditCorpus(fixture);
  console.log(JSON.stringify({ counts: report.counts, errors: report.errors, warnings: report.warnings }, null, 2));
  if (report.errors.length) throw new Error('Fix corpus validation errors before importing.');
  if (!process.argv.includes('--apply')) { console.log('Dry run only. No cloud credentials loaded and no database changed.'); return; }
  const project = process.argv[process.argv.indexOf('--project') + 1];
  if (!process.argv.includes('--project') || !project || project !== process.env.GCLOUD_PROJECT) throw new Error('--project must match GCLOUD_PROJECT.');
  const { db, admin } = initializeFirebase();
  try {
    const store = createContentStore(db, admin);
    for (const collection of COLLECTIONS) for (const row of report.corpus[collection]) {
      const existing = await db.collection(collection).doc(row.id).get();
      if (existing.exists) {
        const before = publicRecord(collection, normalizeRecord(collection, { ...existing.data(), id: existing.id }));
        if (canonicalJson(before) !== canonicalJson(row)) throw new Error(`${collection}/${row.id} differs from the fixture. Import refuses to overwrite editorial content.`);
        continue; // Resumable after a failure; never rewrites published releases.
      }
      await store.mutate(collection, row.id, row, 0, { uid: 'fixture-importer', role: 'admin' });
    }
    console.log('Draft import complete. Audit/review in the portal before publishing a NEW release.');
  } finally { await db.terminate(); await admin.deleteApp(admin.getApp()); }
}
main().catch(error => { console.error(error.message); process.exitCode = 1; });
