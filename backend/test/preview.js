'use strict';
// Disposable UI review environment. The guard prevents accidental production use.
if (!process.env.FIRESTORE_EMULATOR_HOST || process.env.GCLOUD_PROJECT !== 'demo-atmadeepa') throw new Error('Preview requires the demo Firestore emulator.');
const { initializeFirebase } = require('../../website/lib/firebase');
const { createApp } = require('../../website/server');
const { auditCorpus } = require('../content_schema');
async function main() {
  const runtime = initializeFirebase();
  const { corpus } = auditCorpus(require('../../atmadeepa/assets/content/ui_fixture.json'));
  for (const [collection, rows] of Object.entries(corpus)) for (let start = 0; start < rows.length; start += 100) {
    const batch = runtime.db.batch();
    for (const row of rows.slice(start, start + 100)) batch.set(runtime.db.collection(collection).doc(row.id), { ...row, revision: 1 });
    await batch.commit();
  }
  const app = createApp({ ...runtime, env: { PORT: '3417', ADMIN_ORIGIN: 'http://localhost:3417', ADMIN_LOCAL_TOKEN: 'demo-only-local-preview-token-1234567890' } });
  const server = app.listen(3417, '127.0.0.1', () => console.log('Disposable admin preview ready at http://localhost:3417/login.html'));
  setTimeout(async () => { server.close(); await runtime.db.terminate(); await runtime.admin.deleteApp(runtime.admin.getApp()); }, 10 * 60 * 1000);
}
main().catch(error => { console.error(error.message); process.exitCode = 1; });
