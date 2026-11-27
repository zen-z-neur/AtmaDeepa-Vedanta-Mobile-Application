'use strict';

// The existing Flutter ContentCatalog JSON contract is canonical. Do not rename
// fields to match the abandoned SQL prototype or discard unknown legacy content.
const COLLECTIONS = ['scriptures', 'chapters', 'verses', 'dictionary', 'concepts', 'faqs', 'canon'];
const ID = /^[\p{L}\p{N}][\p{L}\p{M}\p{N}_-]{0,159}$/u;
const CATEGORIES = ['UPANISHADS', 'BHAGAVAD_GITA', 'BRAHMA_SUTRAS', 'PRAKARANA_GRANTHAS'];
class DomainError extends Error {
  constructor(status, message) { super(message); this.status = status; }
}
const fail = message => { throw new DomainError(400, message); };
function validId(id) {
  if (typeof id !== 'string' || !ID.test(id)) fail('ID must contain 1–160 Unicode letters, digits, underscores or hyphens.');
  return id;
}
function normalizeRecord(collection, input) {
  if (!COLLECTIONS.includes(collection) || !input || Array.isArray(input) || typeof input !== 'object') fail('Invalid content record.');
  const row = structuredClone(input);
  if (collection === 'canon' && row.id == null) row.id = String(row.number);
  if (row.category === 'GITA') row.category = 'BHAGAVAD_GITA';
  if (row.category === 'BRAHMASUTRA') row.category = 'BRAHMA_SUTRAS';
  if (collection === 'verses') {
    if (row.isMahavakya === undefined && row.ismahavakyam !== undefined) row.isMahavakya = row.ismahavakyam === true;
    delete row.ismahavakyam;
  }
  if (row.translations && typeof row.translations === 'object') {
    for (const translation of Object.values(row.translations)) {
      if (translation && translation.wordBreakdown !== undefined) {
        translation.words = translation.wordBreakdown;
        delete translation.wordBreakdown;
      }
    }
  }
  return row;
}
const FIELDS = {
  scriptures: 'titleSanskrit titleEnglish category vedaOrigin summary centralTheme badgeSymbol authorOrRishi totalVerses totalChapters sortOrder coverAssetPath thumbnailUrl imageUrl',
  chapters: 'scriptureId chapterNumber titleSanskrit titleEnglish summary verseCount',
  verses: 'scriptureId scriptureTitle chapterNumber verseNumber chapterTitle reference sanskritVerse transliteration anvaya wordBreakdown asItIsMeaning vedanticExplanation keyConcepts isMahavakya mahavakyaText contemplationQuestion audioAssetUrl sortOrder',
  dictionary: 'sanskritWord transliteration grammaticalCategory rootAndBreakdown literalMeaning vedanticMeaning classicalAnalogy category keyVerses',
  concepts: 'titleSanskrit titleEnglish subtitle coreDefinition analogy deepExplanation practicalInsight relatedVerseIds',
  faqs: 'category questionEnglish questionNepali questionHindi quickAnswerEnglish quickAnswerNepali quickAnswerHindi primaryVerseId scriptureReference keyTags',
  canon: 'number nameSanskrit nameEnglish veda isMajorOrAvailable availableScriptureId briefTheme',
};
const REQUIRED = {
  scriptures: ['titleSanskrit', 'titleEnglish', 'category'],
  chapters: ['scriptureId', 'chapterNumber', 'titleSanskrit', 'titleEnglish'],
  verses: ['scriptureId', 'chapterNumber', 'verseNumber', 'sanskritVerse'],
  dictionary: ['sanskritWord', 'transliteration'], concepts: ['titleEnglish', 'coreDefinition'],
  faqs: ['questionEnglish', 'quickAnswerEnglish'], canon: ['number', 'nameEnglish', 'nameSanskrit', 'veda'],
};
const NUMBERS = new Set(['chapterNumber', 'verseNumber', 'verseCount', 'totalVerses', 'totalChapters', 'sortOrder', 'number']);
const BOOLEANS = new Set(['isMahavakya', 'isMajorOrAvailable', 'isDeleted']);
const ARRAYS = new Set(['keyConcepts', 'keyVerses', 'relatedVerseIds', 'keyTags']);
function checkJson(value, depth = 0) {
  if (depth > 12) fail('Content nesting exceeds 12 levels.');
  if (typeof value === 'string' && value.length > 100000) fail('A text field exceeds 100,000 characters.');
  if (typeof value === 'number' && !Number.isFinite(value)) fail('Numbers must be finite.');
  if (value && typeof value === 'object') {
    for (const [key, child] of Object.entries(value)) {
      if (['__proto__', 'prototype', 'constructor'].includes(key)) fail('Reserved field name.');
      checkJson(child, depth + 1);
    }
  }
}
function validateRecord(collection, input, { partial = false } = {}) {
  const row = normalizeRecord(collection, input);
  validId(row.id);
  checkJson(row);
  if (Buffer.byteLength(JSON.stringify(row)) > 700000) fail('Record exceeds the 700 KB application limit.');
  const allowed = new Set(['id', 'translations', 'isDeleted', ...FIELDS[collection].split(' ')]);
  for (const key of Object.keys(row)) {
    if (!allowed.has(key)) fail(`Unknown ${collection} field: ${key}`);
    const value = row[key];
    if (key === 'id' || key === 'translations' || key === 'wordBreakdown') continue;
    if (NUMBERS.has(key)) {
      const min = ['chapterNumber', 'verseNumber', 'totalChapters', 'number'].includes(key) ? 1 : 0;
      if (!Number.isSafeInteger(value) || value < min || value > 1000000) fail(`${key} must be an integer from ${min} to 1,000,000.`);
    } else if (BOOLEANS.has(key)) {
      if (typeof value !== 'boolean') fail(`${key} must be boolean.`);
    } else if (ARRAYS.has(key)) {
      if (!Array.isArray(value) || value.length > 1000 || value.some(v => typeof v !== 'string')) fail(`${key} must be a list of strings.`);
    } else if (value !== null && typeof value !== 'string') fail(`${key} must be text.`);
  }
  if (!partial) for (const key of REQUIRED[collection]) {
    if (row[key] == null || (typeof row[key] === 'string' && !row[key].trim())) fail(`${collection}.${key} is required.`);
  }
  if (row.scriptureId !== undefined) validId(row.scriptureId);
  if (collection === 'scriptures' && row.category && !CATEGORIES.includes(row.category)) fail('Unknown scripture category.');
  if (row.wordBreakdown !== undefined) {
    if (!Array.isArray(row.wordBreakdown) || row.wordBreakdown.length > 1000) fail('wordBreakdown must be a list of up to 1,000 words.');
    for (const word of row.wordBreakdown) {
      if (!word || Array.isArray(word) || typeof word !== 'object' || Object.keys(word).some(k => !['sanskritWord', 'transliteration', 'grammaticalRole', 'directMeaning'].includes(k)) || Object.values(word).some(v => typeof v !== 'string')) fail('Invalid wordBreakdown row.');
    }
  }
  if (row.translations !== undefined) {
    if (!row.translations || Array.isArray(row.translations) || typeof row.translations !== 'object') fail('translations must be a language map.');
    for (const [locale, translation] of Object.entries(row.translations)) {
      if (!['en', 'hi', 'ne'].includes(locale) || !translation || typeof translation !== 'object' || Array.isArray(translation)) fail('Unsupported translation language or structure.');
      for (const [key, value] of Object.entries(translation)) {
        if (!['meaning', 'commentary', 'contemplation', 'anvaya', 'words', 'source', 'reviewStatus'].includes(key)) fail(`Unknown translation field: ${key}`);
        if (key === 'words') {
          validateRecord('verses', { id: row.id, wordBreakdown: value }, { partial: true });
        } else if (typeof value !== 'string') fail(`translations.${locale}.${key} must be text.`);
        if (key === 'reviewStatus' && !['draft', 'reviewed'].includes(value)) fail('Invalid translation review status.');
      }
    }
  }
  return row;
}
function publicRecord(collection, row) {
  const allowed = ['id', 'translations', ...FIELDS[collection].split(' ')];
  return Object.fromEntries(allowed.filter(k => row[k] !== undefined).map(k => [k, row[k]]));
}
function canonicalJson(value) {
  if (Array.isArray(value)) return `[${value.map(canonicalJson).join(',')}]`;
  if (value && typeof value === 'object') return `{${Object.keys(value).sort().map(k => `${JSON.stringify(k)}:${canonicalJson(value[k])}`).join(',')}}`;
  return JSON.stringify(value);
}
function auditCorpus(corpus) {
  const errors = [], warnings = [];
  const rows = {};
  for (const collection of COLLECTIONS) {
    rows[collection] = [];
    const ids = new Set();
    for (const input of corpus[collection] || []) {
      try {
        const row = validateRecord(collection, publicRecord(collection, normalizeRecord(collection, input)));
        if (input.isDeleted !== undefined && typeof input.isDeleted !== 'boolean') fail('isDeleted must be boolean.');
        if (input.isDeleted === true) continue;
        if (ids.has(row.id)) errors.push(`${collection}/${row.id}: duplicate ID`);
        ids.add(row.id); rows[collection].push(row);
      } catch (error) { errors.push(`${collection}/${input.id ?? input.number}: ${error.message}`); }
    }
  }
  const scriptures = new Set(rows.scriptures.map(s => s.id));
  const verses = new Set(rows.verses.map(v => v.id));
  const chapters = new Set(), slots = new Set();
  for (const chapter of rows.chapters) {
    const key = `${chapter.scriptureId}:${chapter.chapterNumber}`;
    if (chapters.has(key)) errors.push(`chapters/${chapter.id}: duplicate chapter number ${key}`);
    chapters.add(key);
    if (!scriptures.has(chapter.scriptureId)) errors.push(`chapters/${chapter.id}: missing scripture ${chapter.scriptureId}`);
  }
  for (const verse of rows.verses) {
    const key = `${verse.scriptureId}:${verse.chapterNumber}:${verse.verseNumber}`;
    if (slots.has(key)) errors.push(`verses/${verse.id}: duplicate verse address ${key}`);
    slots.add(key);
    if (!scriptures.has(verse.scriptureId)) errors.push(`verses/${verse.id}: missing scripture ${verse.scriptureId}`);
    if (!chapters.has(`${verse.scriptureId}:${verse.chapterNumber}`)) errors.push(`verses/${verse.id}: missing chapter ${verse.chapterNumber}`);
    if (!/[\u0900-\u097f]/u.test(verse.sanskritVerse)) errors.push(`verses/${verse.id}: original is missing Devanagari`);
  }
  for (const [collection, field] of [['dictionary', 'keyVerses'], ['concepts', 'relatedVerseIds'], ['faqs', 'primaryVerseId']]) {
    for (const row of rows[collection]) {
      const refs = typeof row[field] === 'string' ? [row[field]] : row[field] || [];
      for (const ref of refs) if (ref && !verses.has(ref)) warnings.push(`${collection}/${row.id}: unresolved verse reference ${ref}`);
    }
  }
  for (const s of rows.scriptures) {
    const actual = rows.verses.filter(v => v.scriptureId === s.id).length;
    if (s.totalVerses !== undefined && s.totalVerses !== actual) warnings.push(`scriptures/${s.id}: declared ${s.totalVerses} verses, available ${actual}`);
  }
  for (const c of rows.chapters) {
    const actual = rows.verses.filter(v => v.scriptureId === c.scriptureId && v.chapterNumber === c.chapterNumber).length;
    if (c.verseCount !== undefined && c.verseCount !== actual) warnings.push(`chapters/${c.id}: declared ${c.verseCount} verses, available ${actual}`);
  }
  for (const c of rows.canon) if (c.availableScriptureId && !scriptures.has(c.availableScriptureId)) warnings.push(`canon/${c.id}: missing available scripture ${c.availableScriptureId}`);
  return { errors, warnings, counts: Object.fromEntries(COLLECTIONS.map(c => [c, rows[c].length])), corpus: rows };
}
module.exports = { COLLECTIONS, FIELDS, REQUIRED, DomainError, validId, validateRecord, normalizeRecord, publicRecord, auditCorpus, canonicalJson };
