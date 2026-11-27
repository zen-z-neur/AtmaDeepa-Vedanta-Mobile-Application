'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const { auditCorpus } = require('../content_schema');
const { buildCorpusDraft } = require('../scripts/build_corpus_draft');

const backendRoot = path.join(__dirname, '..');
const fixture = JSON.parse(fs.readFileSync(
  path.join(backendRoot, '..', 'atmadeepa', 'assets', 'content', 'ui_fixture.json'),
  'utf8',
));
const inventory = JSON.parse(fs.readFileSync(
  path.join(backendRoot, 'scripture_inventory.json'),
  'utf8',
));
const artifacts = inventory.scriptures.map(item => JSON.parse(fs.readFileSync(
  path.join(backendRoot, 'artifacts', 'sanskrit_sources', `${item.id}.json`),
  'utf8',
)));
const curationDir = path.join(backendRoot, 'curation');
const curations = fs.readdirSync(curationDir)
  .filter(file => file.endsWith('.json'))
  .sort()
  .map(file => JSON.parse(fs.readFileSync(path.join(curationDir, file), 'utf8')));

test('draft builder covers every pinned Sanskrit unit without touching locale review state', () => {
  const { corpus, summary } = buildCorpusDraft({ fixture, inventory, artifacts, curations });
  assert.equal(summary.length, inventory.scriptures.length);
  assert.equal(corpus.verses.length, 4321);
  for (const definition of inventory.scriptures) {
    const verses = corpus.verses.filter(verse => verse.scriptureId === definition.id);
    assert.equal(verses.length, definition.targetUnits, definition.id);
    assert.equal(new Set(verses.map(verse => verse.id)).size, verses.length, definition.id);
    assert.equal(
      corpus.scriptures.find(scripture => scripture.id === definition.id).totalVerses,
      definition.targetUnits,
      definition.id,
    );
  }
  const newKaivalya = corpus.verses.find(verse => verse.id === 'kaivalya_1_26');
  assert.equal(newKaivalya.translations.hi.reviewStatus, 'reviewed');
  assert.equal(newKaivalya.translations.ne.reviewStatus, 'reviewed');
  assert.match(newKaivalya.asItIsMeaning, /absolute non-dual freedom/);
  const completedAparokshanubhutiVerse = corpus.verses.find(
    verse => verse.id === 'aparokshanubhuti_1_144',
  );
  assert.equal(completedAparokshanubhutiVerse.translations.hi.reviewStatus, 'reviewed');
  assert.equal(completedAparokshanubhutiVerse.translations.ne.reviewStatus, 'reviewed');
  assert.equal(
    corpus.verses.find(verse => verse.id === 'vivekachudamani_1_580').translations.hi.reviewStatus,
    'reviewed',
    'the complete Vivekachudamani curation promotes the explicitly re-edited locale content',
  );
  assert.equal(
    corpus.scriptures.find(scripture => scripture.id === 'isha').thumbnailUrl,
    fixture.scriptures.find(scripture => scripture.id === 'isha').thumbnailUrl,
    'concurrent cover metadata must be preserved',
  );
  assert.deepEqual(auditCorpus(corpus).errors, []);
  assert.equal(summary.find(item => item.id === 'isha').retained, 18);
  assert.equal(summary.find(item => item.id === 'mandukya').retained, 12);
  assert.equal(summary.find(item => item.id === 'aitareya').retained, 33);
  assert.equal(summary.find(item => item.id === 'tattvabodha').retained, 38);
  assert.equal(summary.find(item => item.id === 'atmabodha').retained, 68);
  assert.equal(summary.find(item => item.id === 'drik_drishya_viveka').retained, 46);
  assert.equal(summary.find(item => item.id === 'bhaja_govindam').retained, 31);
  assert.ok(corpus.verses.some(verse => verse.id === 'isha_1'));
  assert.ok(corpus.verses.some(verse => verse.id === 'drik_drishya_2_14'));
  const ishaNine = corpus.verses.find(verse => verse.id === 'isha_9');
  assert.match(ishaNine.asItIsMeaning, /meditation on deities/);
  assert.match(ishaNine.vedanticExplanation, /not knowledge of the supreme Self/);
  assert.match(ishaNine.translations.hi.meaning, /देवता-उपासना/);
  assert.match(ishaNine.translations.ne.commentary, /परमात्मज्ञान होइन/);
  assert.match(ishaNine.translations.hi.source, /revision 303687/);
  assert.match(ishaNine.translations.ne.source, /original Nepali rendering/);
  assert.equal(
    corpus.verses.find(verse => verse.id === 'katha_1_1').translations.hi.reviewStatus,
    'reviewed',
    'explicit Katha curation must promote reviewed locale content',
  );
  assert.match(
    corpus.verses.find(verse => verse.id === 'katha_1_1').translations.ne.meaning,
    /वाजश्रवसले/,
  );
  assert.equal(
    corpus.verses.find(verse => verse.id === 'katha_6_18').translations.hi.reviewStatus,
    'reviewed',
    'the complete Katha curation promotes the explicitly re-edited locale content',
  );
  assert.equal(
    corpus.verses.find(verse => verse.id === 'mandukya_1').translations.hi.reviewStatus,
    'reviewed',
    'previously re-edited locales remain trusted',
  );
});
