'use strict';

const fs = require('node:fs');
const path = require('node:path');

const root = path.join(__dirname, '..');
const fixturePath = path.join(root, '../atmadeepa/assets/content/ui_fixture.json');
const curationDir = path.join(root, 'curation');
const fixture = JSON.parse(fs.readFileSync(fixturePath, 'utf8'));
const verses = new Map(fixture.verses.map(verse => [verse.id, verse]));
let changed = 0;
let metadataChanged = 0;

for (const filename of fs.readdirSync(curationDir).filter(name => name.endsWith('.js')).sort()) {
  const curation = require(path.join(curationDir, filename));
  const metadata = curation.__meta || {};
  for (const [id, patch] of Object.entries(curation).filter(([id]) => id !== '__meta')) {
    let verse = verses.get(id);
    const next = structuredClone(patch);
    const create = next._create === true;
    delete next._create;
    if (!verse) {
      if (!create) throw new Error(`${filename}: unknown verse ${id}`);
      verse = { id };
      fixture.verses.push(verse);
      verses.set(id, verse);
    }
    const wordMeanings = next.wordMeanings;
    const englishWordMeanings = next.englishWordMeanings;
    delete next.wordMeanings;
    delete next.englishWordMeanings;
    Object.assign(verse, next);
    if (englishWordMeanings) {
      if (englishWordMeanings.length !== verse.wordBreakdown.length) {
        throw new Error(`${filename}: ${id}.englishWordMeanings has ${englishWordMeanings.length} entries; expected ${verse.wordBreakdown.length}`);
      }
      verse.wordBreakdown = verse.wordBreakdown.map((word, index) => ({
        ...word,
        directMeaning: englishWordMeanings[index],
      }));
    }
    if (wordMeanings) {
      for (const locale of ['hi', 'ne']) {
        if (wordMeanings[locale]?.length !== verse.wordBreakdown.length) {
          throw new Error(`${filename}: ${id}.${locale} has ${wordMeanings[locale]?.length || 0} word meanings; expected ${verse.wordBreakdown.length}`);
        }
        verse.translations[locale].words = verse.wordBreakdown.map((word, index) => ({
          sanskritWord: word.sanskritWord,
          transliteration: word.transliteration,
          grammaticalRole: word.grammaticalRole,
          directMeaning: wordMeanings[locale][index],
        }));
      }
    }
    changed += 1;
  }
  for (const [collection, patches] of Object.entries(metadata)) {
    if (!['scriptures', 'chapters'].includes(collection)) {
      throw new Error(`${filename}: unsupported metadata collection ${collection}`);
    }
    const rows = fixture[collection];
    for (const [id, patch] of Object.entries(patches)) {
      const row = rows.find(item => item.id === id);
      if (!row) throw new Error(`${filename}: unknown ${collection} record ${id}`);
      Object.assign(row, structuredClone(patch));
      metadataChanged += 1;
    }
  }
}

fs.writeFileSync(fixturePath, `${JSON.stringify(fixture, null, 2)}\n`);
console.log(JSON.stringify({ changed, metadataChanged, fixturePath }));
