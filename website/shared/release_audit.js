'use strict';

const { auditCorpus } = require('./content_schema');

const REQUIRED_TOP_LEVEL = [
  'reference', 'sanskritVerse', 'transliteration', 'anvaya',
  'wordBreakdown', 'asItIsMeaning', 'vedanticExplanation',
  'contemplationQuestion',
];
const REQUIRED_TRANSLATION = [
  'meaning', 'commentary', 'contemplation', 'anvaya', 'words', 'source',
];
const MACHINE_MARKERS = /googletrans|clients5\.google|machine[- ]translated|automatic translation/i;
const LATIN_WORD = /\b[A-Za-z]{4,}\b/g;
const present = value => Array.isArray(value)
  ? value.length > 0
  : typeof value === 'string' && value.trim().length > 0;
const normalized = value => String(value || '').normalize('NFKC').toLowerCase()
  .replace(/[\p{P}\p{S}\s]+/gu, ' ').trim();

function auditRelease(input, inventory) {
  const base = auditCorpus(input);
  const errors = [...base.errors];
  const warnings = [...base.warnings];
  const rows = base.corpus;
  const definitions = new Map((inventory?.scriptures || []).map(item => [item.id, item]));

  for (const scripture of rows.scriptures) {
    const definition = definitions.get(scripture.id);
    const verses = rows.verses.filter(verse => verse.scriptureId === scripture.id);
    if (!definition) {
      errors.push(`scriptures/${scripture.id}: missing source-inventory entry`);
      continue;
    }
    if (verses.length !== definition.targetUnits) {
      errors.push(`scriptures/${scripture.id}: ${verses.length}/${definition.targetUnits} canonical ${definition.unit} records present`);
    }
    if (scripture.totalVerses !== definition.targetUnits) {
      errors.push(`scriptures/${scripture.id}: declared total ${scripture.totalVerses}, inventory requires ${definition.targetUnits}`);
    }
  }
  for (const definition of definitions.values()) {
    if (!rows.scriptures.some(scripture => scripture.id === definition.id)) {
      errors.push(`inventory/${definition.id}: scripture is absent from corpus`);
    }
  }

  const repetition = new Map();
  for (const verse of rows.verses) {
    for (const field of REQUIRED_TOP_LEVEL) {
      if (!present(verse[field])) errors.push(`verses/${verse.id}: missing English/original field ${field}`);
    }
    for (const locale of ['hi', 'ne']) {
      const translation = verse.translations?.[locale];
      if (!translation) {
        errors.push(`verses/${verse.id}: missing ${locale} translation`);
        continue;
      }
      for (const field of REQUIRED_TRANSLATION) {
        if (!present(translation[field])) errors.push(`verses/${verse.id}: ${locale}.${field} is missing`);
      }
      if (translation.reviewStatus !== 'reviewed') errors.push(`verses/${verse.id}: ${locale} is not editorially reviewed`);
      if (MACHINE_MARKERS.test(translation.source || '')) errors.push(`verses/${verse.id}: ${locale} cites machine translation as a reviewed source`);
      for (const field of ['meaning', 'commentary', 'contemplation']) {
        const value = translation[field] || '';
        if (!/[\u0900-\u097f]/u.test(value)) errors.push(`verses/${verse.id}: ${locale}.${field} has no Devanagari text`);
        if ((value.match(LATIN_WORD) || []).length > 4) errors.push(`verses/${verse.id}: ${locale}.${field} contains excessive untranslated Latin text`);
        if (normalized(value) === normalized(verse.asItIsMeaning) || normalized(value) === normalized(verse.vedanticExplanation)) {
          errors.push(`verses/${verse.id}: ${locale}.${field} duplicates English content`);
        }
      }
      const key = `${locale}:${normalized(translation.contemplation)}`;
      if (normalized(translation.contemplation).length > 20) {
        if (!repetition.has(key)) repetition.set(key, []);
        repetition.get(key).push(verse.id);
      }
    }
  }
  for (const [key, ids] of repetition) {
    if (ids.length > 1) errors.push(`duplicate contemplation (${key.slice(0, 80)}…): ${ids.join(', ')}`);
  }
  return { ...base, errors, warnings };
}

module.exports = { auditRelease };
