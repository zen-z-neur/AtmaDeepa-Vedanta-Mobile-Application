'use strict';
if (!process.env.FIRESTORE_EMULATOR_HOST || !process.env.FIREBASE_AUTH_EMULATOR_HOST || process.env.GCLOUD_PROJECT !== 'demo-atmadeepa-web') throw new Error('Preview seeding requires the isolated demo-atmadeepa-web emulators.');
const { initializeFirebase } = require('../lib/firebase');
const { createContentStore } = require('../lib/content_store');
const { createApp } = require('../server');
async function main() {
  const runtime = initializeFirebase();
  const corpus = require('../shared/seed.json');
  for (const [name, rows] of Object.entries(corpus)) for (let i = 0; i < rows.length; i += 100) {
    const batch = runtime.db.batch();
    for (const row of rows.slice(i, i + 100)) batch.set(runtime.db.collection(name).doc(row.id), { ...row, revision: 1, schemaVersion: 1, isDeleted: false });
    await batch.commit();
  }
  for (const [uid, name, role] of [['preview-admin', 'Editorial Seeker', 'admin'], ['preview-reader', 'Fellow Seeker', null], ['preview-editor', 'Scripture Editor', 'editor']]) {
    await runtime.auth.createUser({ uid, email: `${role || 'reader'}@atmadeepa.local`, password: 'AtmaDeepa-demo-2026!', displayName: name, emailVerified: true });
    if (role) await runtime.auth.setCustomUserClaims(uid, { role });
  }
  await createContentStore(runtime.db, runtime.admin).publish({ version: '0.1.0', releaseNotes: 'Disposable local preview seeded from the bundled study collection. Not a reviewed production edition.', acknowledgeWarnings: true }, { uid: 'preview-seeder', role: 'admin' });
  process.env.FIREBASE_WEB_API_KEY = 'demo-atmadeepa-web-key';
  process.env.FIREBASE_WEB_APP_ID = '1:123:web:preview';
  process.env.ADMIN_ORIGIN = 'http://localhost:3000';
  process.env.PORT = '3000';
  const server = createApp(runtime).listen(3000, '127.0.0.1', () => console.log('AtmaDeepa website ready: http://localhost:3000\nLocal admin: admin@atmadeepa.local / AtmaDeepa-demo-2026!\nLocal reader: reader@atmadeepa.local / AtmaDeepa-demo-2026!'));
  for (const signal of ['SIGINT', 'SIGTERM']) process.on(signal, () => server.close(async () => { await runtime.db.terminate(); process.exit(0); }));
}
main().catch(e => { console.error(e.message); process.exitCode = 1; });
