'use strict';

const { test } = require('node:test');
const assert = require('node:assert/strict');
const os = require('node:os');
const path = require('node:path');
const fs = require('node:fs/promises');
const { chromium } = require('playwright');
const { createApp } = require('../studio/server');

const ARTIFACT_DIR = 'C:\\Users\\CYBORG\\.gemini\\antigravity\\brain\\8ad17a58-5721-4fc5-b384-733355734083';

test('AtmaDeepa Scripture Studio v2 multi-tradition architecture & UI', async t => {
  const tempDataDir = await fs.mkdtemp(path.join(os.tmpdir(), 'atmadeepa-studio-v2-'));
  const { app, store } = createApp({ dataDir: tempDataDir });
  const server = app.listen(0, '127.0.0.1');
  await new Promise(resolve => server.once('listening', resolve));
  const base = `http://127.0.0.1:${server.address().port}`;

  const browser = await chromium.launch({
    headless: true,
    ...(process.env.PLAYWRIGHT_CHANNEL ? { channel: process.env.PLAYWRIGHT_CHANNEL } : {}),
  });

  t.after(async () => {
    await browser.close();
    server.closeAllConnections();
    await new Promise(resolve => server.close(resolve));
    await fs.rm(tempDataDir, { recursive: true, force: true });
  });

  await t.test('seeds 12 categories across CORE_VEDANTA and SACRED_HERITAGE', async () => {
    const res = await fetch(`${base}/api/tree`);
    assert.equal(res.status, 200);
    const tree = await res.json();
    assert.equal(tree.categories.length, 12);
    const core = tree.categories.filter(c => c.realm === 'CORE_VEDANTA');
    const heritage = tree.categories.filter(c => c.realm === 'SACRED_HERITAGE');
    assert.equal(core.length, 4);
    assert.equal(heritage.length, 8);
    assert.ok(heritage.some(c => c.code === 'KATHA'));
    assert.ok(heritage.some(c => c.code === 'PURANAS'));
  });

  await t.test('supports SHLOKA_STUDY, DIRECT_READING Nepali Lok Katha (no Sanskrit), and RITUAL_VIDHI', async () => {
    // 1. Devi Mahatmya (Durga Saptashati) - PURANAS, SHLOKA_STUDY, CANONICAL_SHASTRIC
    let r = await fetch(`${base}/api/scriptures`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        id: 'durga_saptashati',
        titleEnglish: 'Devi Mahatmya (Durga Saptashati)',
        titleSanskrit: 'दुर्गासप्तशती (चण्डीपाठः)',
        realm: 'SACRED_HERITAGE',
        category: 'PURANAS',
        contentEngine: 'SHLOKA_STUDY',
        authenticityTier: 'CANONICAL_SHASTRIC',
        hasSanskrit: true,
        hasShlokas: true,
        availableLanguages: ['en', 'ne', 'hi'],
        enabledLayers: { meaning: true, word_breakdown: false, anvaya: false, contemplation: false, commentary: true },
        createFirstChapter: true,
      }),
    });
    assert.equal(r.status, 200);

    r = await fetch(`${base}/api/verses`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        scriptureId: 'durga_saptashati',
        chapterNumber: 1,
        verseNumber: 1,
        sanskritVerse: 'या देवी सर्वभूतेषु शक्तिरूपेण संस्थिता। नमस्तस्यै नमस्तस्यै नमस्तस्यै नमो नमः॥',
        asItIsMeaning: 'Salutations again and again to the Goddess who abides in all beings as Power.',
        vedanticExplanation: 'In Advaita Vedanta, Devi is Chit-Shakti—the non-dual Consciousness appearing as cosmic energy.',
      }),
    });
    assert.equal(r.status, 200);

    // 2. Swasthani Vrata Katha - KATHA, DIRECT_READING, TRADITIONAL_PARAMPARA, Nepal, hasShlokas: true
    r = await fetch(`${base}/api/scriptures`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        id: 'swasthani_vrata_katha',
        titleEnglish: 'Swasthani Vrata Katha',
        titleSanskrit: 'श्री स्वस्थानी व्रत कथा',
        titles: { en: 'Swasthani Vrata Katha', ne: 'श्री स्वस्थानी व्रत कथा', hi: 'श्री स्वस्थानी व्रत कथा' },
        realm: 'SACRED_HERITAGE',
        category: 'KATHA',
        contentEngine: 'DIRECT_READING',
        authenticityTier: 'TRADITIONAL_PARAMPARA',
        hasSanskrit: false,
        hasShlokas: true,
        hasChapters: true,
        isLocalized: true,
        regionOrigin: 'NEPAL',
        primaryLanguage: 'ne',
        availableLanguages: ['ne', 'en'],
        createFirstChapter: true,
      }),
    });
    assert.equal(r.status, 200);

    await fetch(`${base}/api/chapters`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        id: 'swasthani_vrata_katha_ch1',
        scriptureId: 'swasthani_vrata_katha',
        chapterNumber: 1,
        titleEnglish: 'Chapter 1: Invocation & Creation',
        titleSanskrit: 'प्रथम अध्याय',
        titles: { ne: 'प्रथम अध्याय : सृष्टि वर्णन', en: 'Chapter 1: Invocation & Creation' },
        vedanticReflection: {
          en: 'Behind the Puranic narrative of cosmic creation lies Brahman—the changeless witness substrate.',
          ne: 'सृष्टिको पौराणिक कथाको भित्री तात्पर्य एउटै अद्वैत चैतन्य परब्रह्मको स्मरण हो।',
        },
      }),
    });

    r = await fetch(`${base}/api/reading-blocks`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        scriptureId: 'swasthani_vrata_katha',
        chapterNumber: 1,
        blockNumber: 1,
        blockType: 'EMBEDDED_SHLOKA',
        sanskritText: 'यं ब्रह्मा वरुणेन्द्ररुद्रमरुतः स्तुन्वन्ति दिव्यैः स्तवैः।',
        primaryText: 'जसको ब्रह्मा, वरुण, इन्द्र, रुद्र र मरुद्गणहरूले दिव्य स्तोत्रद्वारा स्तुति गर्दछन्।',
        contentTranslations: {
          ne: 'जसको ब्रह्मा, वरुण, इन्द्र, रुद्र र मरुद्गणहरूले दिव्य स्तोत्रद्वारा स्तुति गर्दछन्।',
          en: 'Whom Brahma, Varuna, Indra, Rudra, and the Maruts praise with divine hymns.',
        },
      }),
    });
    assert.equal(r.status, 200);

    // 3. Nepali Folk Story (Pure Nepali, ZERO Sanskrit, FOLK_CULTURAL)
    r = await fetch(`${base}/api/scriptures`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        id: 'machhindranath_lok_katha',
        titleEnglish: 'Rato Machhindranath Folk Story',
        titleSanskrit: 'रातो मच्छिन्द्रनाथ लोककथा',
        titles: { ne: 'रातो मच्छिन्द्रनाथ लोककथा', en: 'Rato Machhindranath Folk Story' },
        realm: 'SACRED_HERITAGE',
        category: 'KATHA',
        contentEngine: 'DIRECT_READING',
        authenticityTier: 'FOLK_CULTURAL',
        hasSanskrit: false,
        hasShlokas: false,
        hasChapters: false,
        isLocalized: true,
        regionOrigin: 'NEPAL',
        primaryLanguage: 'ne',
        availableLanguages: ['ne', 'en'],
        createFirstChapter: true,
      }),
    });
    assert.equal(r.status, 200);

    r = await fetch(`${base}/api/reading-blocks/bulk-paste`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        scriptureId: 'machhindranath_lok_katha',
        chapterNumber: 1,
        language: 'ne',
        blockType: 'PROSE',
        rawText: 'प्राचीन कालमा काठमाडौँ उपत्यकामा बाह्र वर्षसम्म पानी नपरी अनिकाल परेको थियो।\n\nत्यसपछि करुणामय मच्छिन्द्रनाथलाई उपत्यकामा ल्याएपछि वर्षा भई सबै प्राणीको कल्याण भयो।',
      }),
    });
    assert.equal(r.status, 200);
    const bulkRes = await r.json();
    assert.equal(bulkRes.count, 2);

    // 4. Ritual Vidhi Pilot
    r = await fetch(`${base}/api/scriptures`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        id: 'nitya_puja_vidhi',
        titleEnglish: 'Nitya Puja Vidhi',
        titleSanskrit: 'नित्यपूजाविधिः',
        realm: 'SACRED_HERITAGE',
        category: 'AGAMA_PUJA',
        contentEngine: 'RITUAL_VIDHI',
        authenticityTier: 'TRADITIONAL_PARAMPARA',
        hasSanskrit: true,
        hasShlokas: true,
        hasChapters: false,
        createFirstChapter: true,
      }),
    });
    assert.equal(r.status, 200);

    r = await fetch(`${base}/api/vidhi-steps`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        scriptureId: 'nitya_puja_vidhi',
        chapterNumber: 1,
        stepType: 'SANKALPA',
        titleTranslations: { en: 'Sacred Resolve (Sankalpa)', ne: 'संकल्प' },
        instructionTranslations: { en: 'Hold water and flowers in your right palm with calm awareness.' },
        mantraSanskrit: 'ॐ तत्सत्',
      }),
    });
    assert.equal(r.status, 200);

    // Health audit MUST pass with 0 errors even for Nepali-only folk story!
    const auditRes = await fetch(`${base}/api/audit`);
    const audit = await auditRes.json();
    assert.equal(audit.ok, true, JSON.stringify(audit.errors));
    assert.equal(audit.errorCount, 0);
    assert.equal(audit.counts.reading_blocks, 3);
    assert.equal(audit.counts.vidhi_steps, 1);

    // Search must find reading blocks
    const searchRes = await fetch(`${base}/api/search?q=${encodeURIComponent('मच्छिन्द्रनाथ')}`);
    const searchJson = await searchRes.json();
    assert.ok(searchJson.results.some(item => item.type === 'reading_block'));
    assert.ok(store.data.reading_blocks.length === 3);
  });

  await t.test('renders Studio v2 UI cleanly and captures screenshots', async () => {
    const page = await browser.newPage({ viewport: { width: 1440, height: 920 } });
    const pageErrors = [];
    page.on('pageerror', err => pageErrors.push(err.message));

    await page.goto(base);
    await page.waitForSelector('.tree-realm-header');

    // Expand Sacred Heritage KATHA category & open Swasthani Vrata Katha
    await page.locator('[data-action="cat"][data-code="KATHA"]').click();
    await page.locator('[data-action="scripture"][data-id="swasthani_vrata_katha"]').click();
    await page.waitForSelector('#scEngine');
    await page.waitForSelector('#scHasSanskrit');

    await page.screenshot({
      path: path.join(ARTIFACT_DIR, 'studio_v2_scripture_editor.png'),
    });

    // Open Swasthani Chapter 1 (Direct Reading Block table + Vedantic Reflection)
    await page.locator('[data-open-ch="swasthani_vrata_katha_ch1"]').click();
    await page.waitForSelector('#btnBulkStory');
    await page.waitForSelector('#chVedEn');

    await page.screenshot({
      path: path.join(ARTIFACT_DIR, 'studio_v2_katha_editor.png'),
    });

    assert.deepEqual(pageErrors, []);
    await page.close();
  });
});
