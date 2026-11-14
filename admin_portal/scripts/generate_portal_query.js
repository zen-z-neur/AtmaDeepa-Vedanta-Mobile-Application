'use strict';

/**
 * Generate JSON query for the Admin Portal Query Console
 * Usage:
 *   node scripts/generate_portal_query.js --verse gita_1_1
 *   node scripts/generate_portal_query.js --scripture isha
 */

const fs = require('node:fs');
const path = require('node:path');

const FIXTURE_PATH = path.join(__dirname, '../../atmadeepa/assets/content/ui_fixture.json');
const fixture = JSON.parse(fs.readFileSync(FIXTURE_PATH, 'utf8'));

const args = process.argv.slice(2);
const verseArgIdx = args.indexOf('--verse');
const targetVerseId = verseArgIdx !== -1 ? args[verseArgIdx + 1] : null;

const scriptureArgIdx = args.indexOf('--scripture');
const targetScriptureId = scriptureArgIdx !== -1 ? args[scriptureArgIdx + 1] : null;

if (targetVerseId) {
  const verse = fixture.verses.find(v => v.id === targetVerseId);
  if (!verse) {
    console.error(`Verse ${targetVerseId} not found.`);
    process.exit(1);
  }
  const query = {
    action: 'update',
    collection: 'verses',
    id: verse.id,
    data: {
      translations: verse.translations || {}
    }
  };
  console.log(JSON.stringify(query, null, 2));
} else if (targetScriptureId) {
  const verses = fixture.verses.filter(v => v.scriptureId === targetScriptureId);
  console.log(`// Query for ${targetScriptureId} (${verses.length} verses)`);
  console.log(`// Run via Admin Console async JS mode:`);
  console.log(`
const verses = ${JSON.stringify(verses.map(v => ({ id: v.id, translations: v.translations })))};
const batch = db.batch();
for (const v of verses) {
  batch.set(db.collection('verses').doc(v.id), {
    translations: v.translations,
    updatedAt: FieldValue.serverTimestamp(),
    lastModifiedBy: 'admin-portal-query'
  }, { merge: true });
}
await batch.commit();
return { success: true, updatedCount: verses.length };
`);
} else {
  // Default: sample query for gita_2_47
  const verse = fixture.verses.find(v => v.id === 'gita_2_47') || fixture.verses[0];
  const query = {
    action: 'update',
    collection: 'verses',
    id: verse.id,
    data: {
      translations: verse.translations || {}
    }
  };
  console.log('// Sample Single-Verse Update Query (paste into Admin Portal Query Console):');
  console.log(JSON.stringify(query, null, 2));
}

