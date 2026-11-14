'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const fixture = require('../../atmadeepa/assets/content/ui_fixture.json');
const inventory = require('../../backend/scripture_inventory.json');
const { auditRelease } = require('../shared/release_audit');

function nirvanaCorpus() {
  return {
    scriptures: fixture.scriptures.filter(row => row.id === 'nirvana_shatkam'),
    chapters: fixture.chapters.filter(row => row.scriptureId === 'nirvana_shatkam'),
    verses: fixture.verses.filter(row => row.scriptureId === 'nirvana_shatkam'),
    dictionary: [], concepts: [], faqs: [], canon: [],
  };
}

test('curated Nirvana Shatkam passes the strict release audit', () => {
  const definition = inventory.scriptures.find(row => row.id === 'nirvana_shatkam');
  const report = auditRelease(nirvanaCorpus(), { scriptures: [definition] });
  assert.deepEqual(report.errors, []);
});

test('strict release audit rejects reviewed translation without provenance', () => {
  const corpus = structuredClone(nirvanaCorpus());
  delete corpus.verses[0].translations.ne.source;
  const definition = inventory.scriptures.find(row => row.id === 'nirvana_shatkam');
  const report = auditRelease(corpus, { scriptures: [definition] });
  assert.ok(report.errors.includes('verses/nirvana_shatkam_1: ne.source is missing'));
});

test('strict release audit rejects an incomplete canonical count', () => {
  const corpus = nirvanaCorpus();
  corpus.verses = corpus.verses.slice(0, -1);
  const definition = inventory.scriptures.find(row => row.id === 'nirvana_shatkam');
  const report = auditRelease(corpus, { scriptures: [definition] });
  assert.ok(report.errors.some(message => message.includes('5/6 canonical shloka records present')));
});
