'use strict';

/**
 * Build a structurally complete editorial draft without touching the active
 * Flutter fixture. Existing verse work is retained by canonical ID, while the
 * pinned Sanskrit artifacts supply the complete source inventory.
 *
 * The output is deliberately a draft: newly created locale fields are never
 * labelled reviewed. Publication must still pass audit_release.js.
 */

const fs = require('node:fs');
const path = require('node:path');

const backendRoot = path.join(__dirname, '..');
const workspaceRoot = path.join(backendRoot, '..');
const fixturePath = path.join(
  workspaceRoot,
  'atmadeepa',
  'assets',
  'content',
  'ui_fixture.json',
);
const sourceDir = path.join(backendRoot, 'artifacts', 'sanskrit_sources');
const inventoryPath = path.join(backendRoot, 'scripture_inventory.json');
const curationDir = path.join(backendRoot, 'curation');
const defaultOutput = path.join(backendRoot, 'artifacts', 'corpus_draft.json');
const trustedLegacyScriptures = new Set(['mandukya', 'nirvana_shatkam']);
const trustedLegacyVerses = new Set(['kena_1_9']);

function appVerseId(scriptureId, unit) {
  if (scriptureId === 'chandogya' && unit.canonicalReference) {
    return `chandogya_${unit.canonicalReference.replaceAll('.', '_')}`;
  }
  return unit.id;
}

function normalizeSanskrit(value) {
  return (value || '')
    .normalize('NFC')
    .replace(/[\p{P}\p{Z}\p{N}]/gu, '');
}

function devanagariNumber(value) {
  const digits = '०१२३४५६७८९';
  return Number([...value].map(character => {
    const index = digits.indexOf(character);
    return index < 0 ? character : String(index);
  }).join(''));
}

function referencedShlokaNumber(verse) {
  const match = (verse.reference || '').match(/श्लोक\s+([०-९\d]+)/u);
  return match ? devanagariNumber(match[1]) : null;
}

function legacyAliasIds(scriptureId, unit) {
  if (scriptureId === 'isha' || scriptureId === 'mandukya') {
    return [`${scriptureId}_${unit.verseNumber}`];
  }
  if (scriptureId === 'nirvana_shatkam') {
    return [`nirvana_shatkam_${unit.verseNumber}`];
  }
  if (scriptureId === 'ashtavakra_gita') {
    return [`ashtavakra_${unit.chapterNumber}_${unit.verseNumber}`];
  }
  if (scriptureId === 'avadhuta_gita') {
    return [`avadhuta_${unit.chapterNumber}_${unit.verseNumber}`];
  }
  return [];
}

function sourceReference(scriptureId, unit) {
  if (unit.canonicalReference) return unit.canonicalReference;
  if (unit.adhyayaNumber && unit.padaNumber) {
    return `${unit.adhyayaNumber}.${unit.padaNumber}.${unit.verseNumber}`;
  }
  return `${unit.chapterNumber}.${unit.verseNumber}`;
}

function emptyTranslation(source) {
  return {
    meaning: '',
    commentary: '',
    contemplation: '',
    anvaya: '',
    words: [],
    source,
    reviewStatus: 'draft',
  };
}

function draftVerse({ id, scripture, chapter, unit, source }) {
  const reference = sourceReference(scripture.id, unit);
  const sourceLabel = [
    source.source.revisionUrl || source.source.url,
    source.source.comparisonWitness?.url,
  ].filter(Boolean).join('; comparison: ');
  return {
    id,
    scriptureId: scripture.id,
    scriptureTitle: scripture.titleSanskrit,
    chapterNumber: unit.chapterNumber,
    verseNumber: unit.verseNumber,
    chapterTitle: chapter.titleEnglish,
    reference: `${scripture.titleEnglish} ${reference}`,
    sanskritVerse: unit.sanskritVerse,
    transliteration: '',
    anvaya: '',
    wordBreakdown: [],
    asItIsMeaning: '',
    vedanticExplanation: '',
    keyConcepts: [],
    isMahavakya: false,
    mahavakyaText: null,
    contemplationQuestion: '',
    translations: {
      hi: emptyTranslation(`AtmaDeepa editorial draft from Sanskrit source: ${sourceLabel}`),
      ne: emptyTranslation(`AtmaDeepa editorial draft from Sanskrit source: ${sourceLabel}`),
    },
  };
}

function mergeCuration(target, patch) {
  for (const [key, value] of Object.entries(patch)) {
    if (
      value &&
      typeof value === 'object' &&
      !Array.isArray(value) &&
      target[key] &&
      typeof target[key] === 'object' &&
      !Array.isArray(target[key])
    ) {
      mergeCuration(target[key], value);
    } else {
      target[key] = structuredClone(value);
    }
  }
}

function applyCurations(corpus, curations) {
  const verseById = new Map(corpus.verses.map(verse => [verse.id, verse]));
  for (const curation of curations) {
    for (const [verseId, patch] of Object.entries(curation.verses || {})) {
      const verse = verseById.get(verseId);
      if (!verse) throw new Error(`${curation.scriptureId}: unknown curated verse ${verseId}`);
      if (verse.scriptureId !== curation.scriptureId) {
        throw new Error(`${verseId}: curation scripture does not match corpus`);
      }
      mergeCuration(verse, patch);
      for (const [locale, source] of Object.entries(curation.localeSources || {})) {
        if (patch.translations?.[locale]) verse.translations[locale].source = source;
      }
      for (const locale of curation.reviewedLocales || []) {
        if (patch.translations?.[locale]) {
          verse.translations[locale].reviewStatus = 'reviewed';
        }
      }
    }
    for (const [locale, ids] of Object.entries(curation.reviewedLocaleOverrides || {})) {
      if (!Array.isArray(ids)) {
        throw new Error(`${curation.scriptureId}: reviewedLocaleOverrides.${locale} must be an ID list`);
      }
      for (const verseId of ids) {
        const verse = verseById.get(verseId);
        if (!verse || verse.scriptureId !== curation.scriptureId) {
          throw new Error(`${curation.scriptureId}: unknown reviewed locale verse ${verseId}`);
        }
        if (!verse.translations?.[locale]) {
          throw new Error(`${verseId}: ${locale} translation is missing`);
        }
        verse.translations[locale].source = curation.localeSources?.[locale]
          || verse.translations[locale].source;
        verse.translations[locale].reviewStatus = 'reviewed';
      }
    }
  }
}

function buildCorpusDraft({ fixture, inventory, artifacts, curations = [] }) {
  const output = structuredClone(fixture);
  const definitions = new Map(inventory.scriptures.map(item => [item.id, item]));
  const sourceById = new Map(artifacts.map(item => [item.scriptureId, item]));
  const scriptureOrder = new Map(output.scriptures.map((item, index) => [item.id, index]));
  const existingVerses = new Map(output.verses.map(verse => [verse.id, verse]));
  const chapterBySlot = new Map(
    output.chapters.map(chapter => [
      `${chapter.scriptureId}:${chapter.chapterNumber}`,
      chapter,
    ]),
  );
  const retainedChapters = output.chapters.filter(
    chapter => !definitions.has(chapter.scriptureId),
  );
  const completeVerses = output.verses.filter(
    verse => !definitions.has(verse.scriptureId),
  );
  const summary = [];

  for (const scripture of output.scriptures) {
    const definition = definitions.get(scripture.id);
    if (!definition) continue;
    const source = sourceById.get(scripture.id);
    if (!source) throw new Error(`${scripture.id}: Sanskrit artifact is missing`);
    if (source.extractedUnits !== definition.targetUnits || source.validationErrors.length) {
      throw new Error(`${scripture.id}: Sanskrit artifact is not exact`);
    }

    const chapterNumbers = [...new Set(source.units.map(unit => unit.chapterNumber))]
      .sort((left, right) => left - right);
    scripture.totalVerses = definition.targetUnits;
    scripture.totalChapters = chapterNumbers.length;
    const chapters = new Map();
    for (const chapterNumber of chapterNumbers) {
      const slot = `${scripture.id}:${chapterNumber}`;
      const existing = chapterBySlot.get(slot);
      const chapter = existing
        ? structuredClone(existing)
        : {
            id: `${scripture.id}_ch_${chapterNumber}`,
            scriptureId: scripture.id,
            chapterNumber,
            titleSanskrit: `अध्यायः ${chapterNumber}`,
            titleEnglish: `Chapter ${chapterNumber}`,
            summary: '',
          };
      chapter.verseCount = source.units.filter(
        unit => unit.chapterNumber === chapterNumber,
      ).length;
      chapters.set(chapterNumber, chapter);
      retainedChapters.push(chapter);
    }

    let retained = 0;
    let created = 0;
    const usedExistingIds = new Set();
    const scriptureExisting = output.verses
      .filter(verse => verse.scriptureId === scripture.id)
      .sort((left, right) =>
        left.chapterNumber - right.chapterNumber || left.verseNumber - right.verseNumber,
      );
    const existingByShloka = new Map();
    const existingBySanskrit = new Map();
    for (const verse of scriptureExisting) {
      const shlokaNumber = referencedShlokaNumber(verse);
      if (shlokaNumber != null) existingByShloka.set(shlokaNumber, verse);
      const textKey = normalizeSanskrit(verse.sanskritVerse);
      if (!textKey) continue;
      const candidates = existingBySanskrit.get(textKey) || [];
      candidates.push(verse);
      existingBySanskrit.set(textKey, candidates);
    }

    for (const [unitIndex, unit] of source.units.entries()) {
      const id = appVerseId(scripture.id, unit);
      let existing = null;
      if (scripture.id === 'tattvabodha' && scriptureExisting.length === source.units.length) {
        // Tattvabodha chapters are an app editorial aid, not divisions in the
        // source text. Match its complete legacy corpus by global section order.
        existing = scriptureExisting[unitIndex];
      }
      if (!existing) {
        existing = [id, ...legacyAliasIds(scripture.id, unit)]
          .map(candidate => existingVerses.get(candidate))
          .find(candidate => candidate && !usedExistingIds.has(candidate.id));
      }
      if (!existing && unit.chapterNumber === 1) {
        const candidate = existingByShloka.get(unit.verseNumber);
        if (candidate && !usedExistingIds.has(candidate.id)) existing = candidate;
      }
      if (!existing) {
        const textMatches = existingBySanskrit.get(normalizeSanskrit(unit.sanskritVerse)) || [];
        if (textMatches.length === 1 && !usedExistingIds.has(textMatches[0].id)) {
          existing = textMatches[0];
        }
      }
      const chapter = chapters.get(unit.chapterNumber);
      const verse = existing
        ? structuredClone(existing)
        : draftVerse({ id, scripture, chapter, unit, source });
      if (existing) {
        retained += 1;
        usedExistingIds.add(existing.id);
      } else {
        created += 1;
      }
      // Existing IDs remain stable for bookmarks and local reader state. New
      // records use the pinned source ID.
      verse.id = existing?.id || id;
      verse.scriptureId = scripture.id;
      verse.scriptureTitle ||= scripture.titleSanskrit;
      verse.chapterNumber = unit.chapterNumber;
      verse.verseNumber = unit.verseNumber;
      verse.chapterTitle ||= chapter.titleEnglish;
      verse.reference ||= `${scripture.titleEnglish} ${sourceReference(scripture.id, unit)}`;
      verse.sanskritVerse = unit.sanskritVerse;
      completeVerses.push(verse);
    }
    summary.push({
      id: scripture.id,
      target: definition.targetUnits,
      retained,
      created,
      chapters: chapterNumbers.length,
    });
  }

  output.chapters = retainedChapters.sort(
    (left, right) =>
      (scriptureOrder.get(left.scriptureId) ?? Number.MAX_SAFE_INTEGER) -
        (scriptureOrder.get(right.scriptureId) ?? Number.MAX_SAFE_INTEGER) ||
      left.chapterNumber - right.chapterNumber,
  );
  output.verses = completeVerses.sort(
    (left, right) =>
      (scriptureOrder.get(left.scriptureId) ?? Number.MAX_SAFE_INTEGER) -
        (scriptureOrder.get(right.scriptureId) ?? Number.MAX_SAFE_INTEGER) ||
      left.chapterNumber - right.chapterNumber ||
      left.verseNumber - right.verseNumber,
  );
  for (const verse of output.verses) {
    if (
      trustedLegacyScriptures.has(verse.scriptureId) ||
      trustedLegacyVerses.has(verse.id)
    ) {
      continue;
    }
    for (const locale of ['hi', 'ne']) {
      if (verse.translations?.[locale]) {
        verse.translations[locale].reviewStatus = 'draft';
      }
    }
  }
  applyCurations(output, curations);
  return { corpus: output, summary };
}

function main() {
  const outputPath = process.argv[2] || defaultOutput;
  const fixture = JSON.parse(fs.readFileSync(fixturePath, 'utf8'));
  const inventory = JSON.parse(fs.readFileSync(inventoryPath, 'utf8'));
  const artifacts = inventory.scriptures.map(item => JSON.parse(
    fs.readFileSync(path.join(sourceDir, `${item.id}.json`), 'utf8'),
  ));
  const curations = fs.existsSync(curationDir)
    ? fs.readdirSync(curationDir)
      .filter(file => file.endsWith('.json'))
      .sort()
      .map(file => JSON.parse(fs.readFileSync(path.join(curationDir, file), 'utf8')))
    : [];
  const result = buildCorpusDraft({ fixture, inventory, artifacts, curations });
  fs.writeFileSync(outputPath, `${JSON.stringify(result.corpus, null, 2)}\n`);
  console.log(JSON.stringify({ outputPath, summary: result.summary }, null, 2));
}

if (require.main === module) main();

module.exports = { appVerseId, applyCurations, buildCorpusDraft };
