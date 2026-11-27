'use strict';

/*
 * Applies only the Sanskrit-checked Nepali Gita records in curation/gita.json.
 * It uses the normal content-store transaction so every edit is audited and
 * deliberately leaves the locale as a draft.  It cannot publish a release.
 *
 * Usage (from admin_portal):
 *   GCLOUD_PROJECT=atmadipa-1b2a1 node scripts/apply_curated_gita_nepali_drafts.js --apply
 */

const fs = require('node:fs');
const path = require('node:path');
const { initializeFirebase } = require('../lib/firebase');
const { createContentStore } = require('../lib/content_store');
const { canonicalJson } = require('../../backend/content_schema');

const curationPath = path.join(__dirname, '../../backend/curation/gita.json');

function loadCuration() {
  const curation = JSON.parse(fs.readFileSync(curationPath, 'utf8'));
  if (curation.scriptureId !== 'gita' || !curation.localeSources?.ne) {
    throw new Error('Expected a Gita curation file with a Nepali source attribution.');
  }
  const entries = Object.entries(curation.verses || {}).map(([id, patch]) => {
    const ne = patch.translations?.ne;
    if (!ne?.meaning || !ne?.commentary || !ne?.contemplation || !Array.isArray(ne.words)) {
      throw new Error(`${id}: curated Nepali translation is incomplete.`);
    }
    return [id, { ...ne, source: curation.localeSources.ne }];
  });
  if (!entries.length) throw new Error('No curated Gita translations found.');
  return entries;
}

async function main() {
  const apply = process.argv.includes('--apply');
  const entries = loadCuration();
  console.log(`${apply ? 'Applying' : 'Validating'} ${entries.length} curated Nepali Gita drafts.`);
  if (!apply) {
    console.log('Dry run only. Pass --apply to write audited drafts; publication is never performed by this script.');
    return;
  }

  const { db, admin } = initializeFirebase();
  const store = createContentStore(db, admin);
  let changed = 0;
  let skipped = 0;
  try {
    for (const [id, ne] of entries) {
      const snapshot = await db.collection('verses').doc(id).get();
      if (!snapshot.exists || snapshot.data().scriptureId !== 'gita') {
        throw new Error(`${id}: expected an existing Bhagavad Gita verse in Firestore.`);
      }
      if (canonicalJson(snapshot.data().translations?.ne) === canonicalJson({ ...ne, reviewStatus: 'draft' })) {
        skipped += 1;
        continue;
      }
      await store.mutate(
        'verses',
        id,
        { translations: { ne } },
        snapshot.data().revision || 0,
        { uid: 'gita-nepali-editorial-pass', role: 'admin' },
      );
      changed += 1;
      console.log(`[${changed}/${entries.length}] ${id}`);
    }
    console.log(`Applied ${changed} and retained ${skipped} Nepali Gita translations as auditable drafts. No release was published.`);
  } finally {
    await db.terminate();
    await admin.deleteApp(admin.getApp());
  }
}

main().catch(error => {
  console.error(error.message);
  process.exitCode = 1;
});
