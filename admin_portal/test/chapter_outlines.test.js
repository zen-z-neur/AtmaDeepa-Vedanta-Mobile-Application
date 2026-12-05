'use strict';

const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { createApp } = require('../studio/server');
const { StudioStore, isGenericChapterTitle } = require('../studio/store');

function createTempStore() {
  const dataDir = fs.mkdtempSync(path.join(os.tmpdir(), 'atmadeepa_outlines_test_'));
  const store = new StudioStore({ dataDir });
  return {
    dataDir,
    store,
    cleanup: () => fs.rmSync(dataDir, { recursive: true, force: true }),
  };
}

test('creating a scripture leaves chapters empty by default and only creates Ch 1 when explicitly requested', () => {
  const { store, cleanup } = createTempStore();
  try {
    const emptySc = store.upsertScripture({
      id: 'garuda_saroddhara_test',
      titleEnglish: 'Garuda Purana Saroddhara',
      titleSanskrit: 'गरुडपुराणसारोद्धारः',
      category: 'PURANAS',
      contentEngine: 'SHLOKA_STUDY',
    });
    assert.equal(emptySc.chapters.length, 0);

    const withFirst = store.upsertScripture({
      id: 'explicit_ch1_test',
      titleEnglish: 'Explicit First Chapter Scripture',
      titleSanskrit: 'प्रथमः',
      category: 'PURANAS',
      contentEngine: 'SHLOKA_STUDY',
      createFirstChapter: true,
    });
    assert.equal(withFirst.chapters.length, 1);
    assert.equal(withFirst.chapters[0].titleEnglish, 'Chapter 1');
  } finally {
    cleanup();
  }
});

test('addGeneratedChapters inserts all chapters starting from Chapter 1 when scripture is empty', () => {
  const { store, cleanup } = createTempStore();
  try {
    store.upsertScripture({
      id: 'new_purana_test',
      titleEnglish: 'New Purana Test',
      titleSanskrit: 'नवपुराणम्',
      category: 'PURANAS',
      contentEngine: 'SHLOKA_STUDY',
    });

    const res = store.addGeneratedChapters('new_purana_test', [
      {
        scriptureId: 'new_purana_test',
        chapterNumber: 0,
        is_chapter: false,
        sectionType: 'PURVANGA',
        titleEnglish: 'Auspicious Invocation',
        titleSanskrit: 'मङ्गलाचरणम्',
      },
      {
        scriptureId: 'new_purana_test',
        chapterNumber: 1,
        is_chapter: true,
        sectionType: 'CHAPTER',
        titleEnglish: 'Chapter 1: Garuda Questions the Lord',
        titleSanskrit: 'प्रथमः अध्यायः — गरुडप्रश्नः',
        titles: { en: 'Chapter 1: Garuda Questions the Lord', ne: 'अध्याय १: गरुड प्रश्न', hi: 'अध्याय १: गरुड प्रश्न' },
        summary: 'Dialogue opening.',
      },
      {
        scriptureId: 'new_purana_test',
        chapterNumber: 2,
        is_chapter: true,
        sectionType: 'CHAPTER',
        titleEnglish: 'Chapter 2: The Perils of Yama Path',
        titleSanskrit: 'द्वितीयोऽध्यायः — यममार्गः',
      },
    ]);

    assert.equal(res.inserted, 3);
    assert.equal(res.updated, 0);
    const sc = store.getScripture('new_purana_test');
    const mainChs = sc.chapters.filter(c => c.is_chapter !== false);
    assert.equal(mainChs.length, 2);
    assert.equal(mainChs[0].chapterNumber, 1);
    assert.equal(mainChs[0].titleEnglish, 'Chapter 1: Garuda Questions the Lord');
    assert.equal(mainChs[1].chapterNumber, 2);
  } finally {
    cleanup();
  }
});

test('addGeneratedChapters replaces a generic Chapter 1 placeholder title while keeping its existing verses and named chapters intact', () => {
  const { store, cleanup } = createTempStore();
  try {
    store.upsertScripture({
      id: 'garuda_existing_test',
      titleEnglish: 'Garuda Purana Saroddhara',
      titleSanskrit: 'गरुडपुराणसारोद्धारः',
      category: 'PURANAS',
      contentEngine: 'SHLOKA_STUDY',
      createFirstChapter: true,
    });
    store.upsertChapter({
      id: 'garuda_existing_test_ch2',
      scriptureId: 'garuda_existing_test',
      chapterNumber: 2,
      titleEnglish: 'Chapter 2: The Perils of the Yama Path',
      titleSanskrit: 'द्वितीयोऽध्यायः',
    });
    store.upsertVerse({
      id: 'garuda_existing_test_1_1',
      scriptureId: 'garuda_existing_test',
      chapterNumber: 1,
      verseNumber: 1,
      sanskritVerse: 'ॐ नमो भगवते वासुदेवाय ॥',
      meaningEnglish: 'Salutations to Lord Vasudeva.',
    });

    assert.equal(isGenericChapterTitle({ titleEnglish: 'Chapter 1', is_chapter: true }), true);
    assert.equal(isGenericChapterTitle({ titleEnglish: 'Chapter 2: The Perils of the Yama Path', is_chapter: true }), false);

    const res = store.addGeneratedChapters('garuda_existing_test', [
      {
        scriptureId: 'garuda_existing_test',
        chapterNumber: 1,
        is_chapter: true,
        sectionType: 'CHAPTER',
        titleEnglish: 'Chapter 1: Misery of the Wicked & Yama Realm',
        titleSanskrit: 'प्रथमः अध्यायः — यमलोकवर्णनम्',
        titles: { en: 'Chapter 1: Misery of the Wicked & Yama Realm', ne: 'अध्याय १: यमलोक वर्णन', hi: 'अध्याय १: यमलोक वर्णन' },
        summary: 'Opening dialogue between Garuda and Lord Vishnu.',
        summaries: { en: 'Opening dialogue between Garuda and Lord Vishnu.' },
      },
      {
        scriptureId: 'garuda_existing_test',
        chapterNumber: 2,
        is_chapter: true,
        sectionType: 'CHAPTER',
        titleEnglish: 'Chapter 2: Attempted Overwrite Should Be Ignored',
      },
      {
        scriptureId: 'garuda_existing_test',
        chapterNumber: 3,
        is_chapter: true,
        sectionType: 'CHAPTER',
        titleEnglish: 'Chapter 3: The Hells & Torments',
      },
    ]);

    assert.equal(res.updated, 1);
    assert.equal(res.inserted, 1);

    const sc = store.getScripture('garuda_existing_test');
    assert.equal(sc.chapters.length, 3);
    assert.equal(sc.chapters[0].id, 'garuda_existing_test_ch1');
    assert.equal(sc.chapters[0].titleEnglish, 'Chapter 1: Misery of the Wicked & Yama Realm');
    assert.equal(sc.chapters[0].summary, 'Opening dialogue between Garuda and Lord Vishnu.');
    assert.equal(sc.chapters[1].titleEnglish, 'Chapter 2: The Perils of the Yama Path');
    assert.equal(sc.chapters[2].titleEnglish, 'Chapter 3: The Hells & Torments');
    // Existing verse on Chapter 1 stays intact
    assert.equal(store.getChapter('garuda_existing_test_ch1').verses.length, 1);
  } finally {
    cleanup();
  }
});

test('POST /api/scriptures creates scripture with 0 chapters and /api/ai/apply-chapter-outlines fills from Ch 1', async () => {
  const dataDir = fs.mkdtempSync(path.join(os.tmpdir(), 'atmadeepa_http_outlines_'));
  const { app } = createApp({ dataDir });
  const srv = app.listen(0, '127.0.0.1');
  await new Promise(resolve => srv.once('listening', resolve));
  try {
    const base = `http://127.0.0.1:${srv.address().port}`;
    const createRes = await fetch(`${base}/api/scriptures`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        titleEnglish: 'HTTP Outline Test',
        titleSanskrit: 'परीक्षा',
        category: 'PURANAS',
        contentEngine: 'SHLOKA_STUDY',
        createFirstChapter: false,
      }),
    }).then(r => r.json());
    assert.equal(createRes.chapters.length, 0);

    const applyRes = await fetch(`${base}/api/ai/apply-chapter-outlines`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        scriptureId: createRes.id,
        chapters: [
          {
            scriptureId: createRes.id,
            chapterNumber: 1,
            is_chapter: true,
            sectionType: 'CHAPTER',
            titleEnglish: 'Chapter 1: Authentic Opening',
            titleSanskrit: 'प्रथमः अध्यायः',
          },
          {
            scriptureId: createRes.id,
            chapterNumber: 2,
            is_chapter: true,
            sectionType: 'CHAPTER',
            titleEnglish: 'Chapter 2: Second Teaching',
            titleSanskrit: 'द्वितीयः अध्यायः',
          },
        ],
      }),
    }).then(r => r.json());
    assert.equal(applyRes.inserted, 2);

    const sc = await fetch(`${base}/api/scriptures/${encodeURIComponent(createRes.id)}`).then(r => r.json());
    assert.equal(sc.chapters.length, 2);
    assert.equal(sc.chapters[0].titleEnglish, 'Chapter 1: Authentic Opening');
  } finally {
    await new Promise(resolve => srv.close(resolve));
    fs.rmSync(dataDir, { recursive: true, force: true });
  }
});
