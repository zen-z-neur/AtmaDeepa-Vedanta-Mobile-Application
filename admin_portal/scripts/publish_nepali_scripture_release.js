'use strict';

const { initializeFirebase } = require('../lib/firebase');
const { createContentStore } = require('../lib/content_store');

function nextPatch(version) {
  const match = String(version || '').match(/^(\d+)\.(\d+)\.(\d+)$/);
  if (!match) throw new Error(`Latest release has an invalid version: ${version}`);
  return `${match[1]}.${match[2]}.${Number(match[3]) + 1}`;
}

async function main() {
  if (!process.argv.includes('--apply')) throw new Error('Pass --apply to publish a release.');
  const { db, admin } = initializeFirebase();
  try {
    const store = createContentStore(db, admin);
    const report = await store.audit();
    console.log(JSON.stringify({ phase: 'preflight', counts: report.counts, errors: report.errors, warningCount: report.warnings.length }, null, 2));
    if (report.errors.length) throw new Error('Publication blocked by corpus errors.');

    const latest = await db.doc('content_releases/latest').get();
    if (!latest.exists || latest.data().status !== 'published') throw new Error('No valid latest published release exists.');
    let version = nextPatch(latest.data().version);
    while ((await db.collection('content_releases').doc(version).get()).exists) version = nextPatch(version);

    const result = await store.publish({
      version,
      releaseNotes: 'Approved Nepali scripture translation and interpretation update: Bhagavad Gita, Brahma Sutras, Upanishads, and Prakarana Granthas.',
      acknowledgeWarnings: true,
    }, {
      uid: 'owner-nepali-scripture-release',
      role: 'admin',
    });
    console.log(JSON.stringify({ phase: 'published', ...result }, null, 2));
  } finally {
    await db.terminate();
    await admin.deleteApp(admin.getApp());
  }
}

main().catch(error => {
  console.error(error.stack || error.message);
  process.exitCode = 1;
});
