'use strict';
const fs = require('node:fs');
const { initializeFirebase } = require('../lib/firebase');
const { createContentStore } = require('../lib/content_store');
const { COLLECTIONS, validId, validateRecord, auditCorpus } = require('../shared/content_schema');
const args = process.argv.slice(2);
const flag = name => { const i = args.indexOf(name); return i >= 0 ? args[i + 1] : undefined; };
async function main() {
  const command = args[0], project = flag('--project');
  if (!['audit', 'export', 'get', 'apply', 'publish', 'rollback'].includes(command)) throw new Error('Commands: audit | export --out file.json | get --collection verses --id gita_2_47 | apply --file operations.json [--apply] | publish --version 1.0.0 --apply [--acknowledge-warnings] | rollback --version 1.0.0 --apply. All require --project matching GCLOUD_PROJECT.');
  if (!project || project !== process.env.GCLOUD_PROJECT) throw new Error('--project must exactly match GCLOUD_PROJECT.');
  if ((process.env.FIRESTORE_EMULATOR_HOST || process.env.FIREBASE_AUTH_EMULATOR_HOST) && !project.startsWith('demo-')) throw new Error('Use a demo- project ID with emulators.');
  let operations;
  if (command === 'apply') {
    if (!flag('--file')) throw new Error('--file is required.');
    operations = JSON.parse(fs.readFileSync(flag('--file'), 'utf8'));
    if (!Array.isArray(operations) || !operations.length || operations.length > 50) throw new Error('Use an array of 1–50 operations.');
    const seen = new Set();
    for (const op of operations) {
      if (!COLLECTIONS.includes(op.collection) || !['save', 'delete'].includes(op.action)) throw new Error('Unsupported operation.');
      validId(op.id);
      if (seen.has(`${op.collection}/${op.id}`)) throw new Error('Duplicate record in script.');
      seen.add(`${op.collection}/${op.id}`);
      if (!Number.isSafeInteger(op.expectedRevision) || op.expectedRevision < 0) throw new Error('Every operation requires expectedRevision.');
      if (op.action === 'save') validateRecord(op.collection, { ...op.data, id: op.id }, { partial: true });
    }
  }
  const { db, auth, admin } = initializeFirebase();
  const store = createContentStore(db, admin), actor = { uid: 'maintenance-cli', role: 'admin' };
  try {
    if (command === 'audit') console.log(JSON.stringify(await store.audit(), null, 2));
    if (command === 'export') { if (!flag('--out')) throw new Error('--out is required.'); fs.writeFileSync(flag('--out'), JSON.stringify(await store.readCorpus(), null, 2), { flag: 'wx' }); console.log('Drafts exported. Existing files are never overwritten.'); }
    if (command === 'get') { const name = flag('--collection'); if (!COLLECTIONS.includes(name)) throw new Error('Unsupported collection.'); const snap = await db.collection(name).doc(validId(flag('--id'))).get(); if (!snap.exists) throw new Error('Record not found.'); console.log(JSON.stringify({ ...snap.data(), id: snap.id }, null, 2)); }
    if (command === 'apply') {
      const corpus = await store.readCorpus();
      for (const op of operations) {
        const index = corpus[op.collection].findIndex(r => r.id === op.id), before = corpus[op.collection][index];
        if ((before?.revision || 0) !== op.expectedRevision) throw new Error(`Revision changed: ${op.id}`);
        if (op.action === 'delete' && !before) throw new Error(`Missing record: ${op.id}`);
        const next = { ...before, ...(op.action === 'delete' ? { isDeleted: true } : op.data), id: op.id };
        if (index < 0) corpus[op.collection].push(next); else corpus[op.collection][index] = next;
      }
      const report = auditCorpus(corpus);
      console.log(JSON.stringify({ operationCount: operations.length, errors: report.errors, warningCount: report.warnings.length }, null, 2));
      if (report.errors.length) throw new Error('Script creates structural errors. No records changed.');
      if (!args.includes('--apply')) return console.log('Dry run. Add --apply after reviewing the script.');
      const results = [];
      for (const op of operations) {
        try { results.push(await store.mutate(op.collection, op.id, op.data || {}, op.expectedRevision, actor, op.action === 'delete')); }
        catch (e) { console.error(JSON.stringify({ completed: results, stoppedAt: `${op.collection}/${op.id}`, error: e.message }, null, 2)); throw e; }
      }
      console.log(JSON.stringify({ success: true, results }, null, 2));
    }
    if (['publish', 'rollback'].includes(command)) {
      if (!args.includes('--apply')) throw new Error('Publication/rollback requires explicit --apply.');
      const result = command === 'publish' ? await store.publish({ version: flag('--version'), releaseNotes: flag('--notes') || '', acknowledgeWarnings: args.includes('--acknowledge-warnings') }, actor) : await store.rollback(flag('--version'), actor);
      console.log(JSON.stringify(result, null, 2));
    }
  } finally { await db.terminate(); await admin.deleteApp(admin.getApp()); }
}
main().catch(e => { console.error(e.message); process.exitCode = 1; });
