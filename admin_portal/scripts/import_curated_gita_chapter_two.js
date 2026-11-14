'use strict';

// Deliberately scoped production importer: applies the locally curated,
// reviewed Bhagavad Gita chapter-two records without touching other scriptures.
const fs = require('node:fs');
const path = require('node:path');
const { initializeFirebase } = require('../lib/firebase');
const { createContentStore } = require('../lib/content_store');

async function main() {
  const expectedProject = 'atmadipa-1b2a1';
  if (process.env.GCLOUD_PROJECT !== expectedProject) {
    throw new Error(`GCLOUD_PROJECT must be ${expectedProject}.`);
  }
  if (!process.argv.includes('--apply')) {
    throw new Error('Pass --apply to write the scoped Gita draft updates.');
  }
  const corpus = JSON.parse(fs.readFileSync(path.join(__dirname, '../../backend/artifacts/corpus_draft.json'), 'utf8'));
  const from = Number.parseInt(process.argv[process.argv.indexOf('--from') + 1] || '1', 10);
  if (!Number.isInteger(from) || from < 1 || from > 23) throw new Error('--from must be a chapter-two verse number from 1 to 23.');
  const verses = corpus.verses.filter((verse) =>
    verse.scriptureId === 'gita' && verse.chapterNumber === 2 && verse.verseNumber >= from && verse.verseNumber <= 23 &&
    verse.translations?.hi?.reviewStatus === 'reviewed' && verse.translations?.ne?.reviewStatus === 'reviewed'
  );
  if (verses.length !== 24 - from) throw new Error(`Expected ${24 - from} reviewed Gita records; found ${verses.length}.`);
  const { db, admin } = initializeFirebase();
  const store = createContentStore(db, admin);
  try {
    for (const verse of verses) {
      const existing = await db.collection('verses').doc(verse.id).get();
      if (!existing.exists) throw new Error(`Missing existing draft verse: ${verse.id}`);
      await store.mutate('verses', verse.id, verse, existing.data().revision || 0, {
        uid: 'curated-gita-importer', role: 'admin',
      }, false, true);
      console.log(`Updated ${verse.id}`);
    }
    console.log(JSON.stringify({ updated: verses.length, scripture: 'gita', chapter: 2 }, null, 2));
  } finally {
    await db.terminate();
    await admin.deleteApp(admin.getApp());
  }
}

main().catch((error) => { console.error(error.message); process.exitCode = 1; });
