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
        transliteration: 'yā devī sarvabhūteṣu śaktirūpeṇa saṁsthitā | namastasyai namastasyai namastasyai namo namaḥ ||',
        anvaya: 'या देवी सर्वभूतेषु शक्तिरूपेण संस्थिता तस्यै नमः।',
        asItIsMeaning: 'Salutations again and again to the Goddess who abides in all beings as Power.',
        vedanticExplanation: 'In Advaita Vedanta, Devi is Chit-Shakti—the non-dual Consciousness appearing as cosmic energy.',
        contemplationQuestion: 'Where do I sense undivided Awareness behind all forms of energy?',
        translations: {
          en: {
            meaning: 'Salutations again and again to the Goddess who abides in all beings as Power.',
            commentary: 'In Advaita Vedanta, Devi is Chit-Shakti—the non-dual Consciousness appearing as cosmic energy.',
            contemplation: 'Where do I sense undivided Awareness behind all forms of energy?',
          },
          ne: {
            meaning: 'जो देवी सम्पूर्ण प्राणीहरूमा शक्तिरूपमा विराजमान हुनुहुन्छ, उहाँलाई बारम्बार नमस्कार छ।',
            commentary: 'अद्वैत वेदान्तमा देवी भन्नाले अद्वैत चित्-शक्ति अर्थात् चैतन्यस्वरूपिणी परम सत्ता बुझिन्छ।',
            contemplation: 'सबै प्राणीभित्र रहेको एउटै चेतन शक्तिको अनुभव म कसरी गर्न सक्छु?',
            words: [
              { sanskritWord: 'या', transliteration: 'yā', grammaticalRole: 'Pronoun', directMeaning: 'जो' },
              { sanskritWord: 'देवी', transliteration: 'devī', grammaticalRole: 'Noun', directMeaning: 'देवी (दिव्य माता)' },
            ],
          },
          hi: {
            meaning: 'जो देवी समस्त प्राणियों में शक्ति रूप में स्थित हैं, उनको बारंबार नमस्कार है।',
            commentary: 'अद्वैत वेदान्त के अनुसार देवी चित्-शक्ति हैं—अद्वैत चेतना जो सृष्टि की ऊर्जा के रूप में प्रकाशित है।',
            contemplation: 'मैं समस्त जीवों में विद्यमान एक ही चैतन्य शक्ति का अनुभव कैसे कर सकता हूँ?',
            words: [
              { sanskritWord: 'या', transliteration: 'yā', grammaticalRole: 'Pronoun', directMeaning: 'जो' },
              { sanskritWord: 'देवी', transliteration: 'devī', grammaticalRole: 'Noun', directMeaning: 'देवी (दिव्य माँ)' },
            ],
          },
        },
        wordBreakdown: [
          { sanskritWord: 'या', transliteration: 'yā', grammaticalRole: 'Pronoun', directMeaning: 'who' },
          { sanskritWord: 'देवी', transliteration: 'devī', grammaticalRole: 'Noun', directMeaning: 'the Goddess' },
        ],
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
        translations: {
          en: {
            title: 'Swasthani Vrata Katha',
            authorOrRishi: 'Skanda Purana / Nepalese Vrata Tradition',
            vedaOrigin: 'Magha Snana & Himalaya Parampara',
            centralTheme: 'Devotion, truthfulness, and Non-Dual Grace of Maa Swasthani',
            summary: 'Beloved Nepalese sacred narrative recited daily during the month of Poush–Magh.',
          },
          ne: {
            title: 'श्री स्वस्थानी व्रत कथा',
            authorOrRishi: 'स्कन्द पुराण / नेपाली सनातन परम्परा',
            vedaOrigin: 'पौष–माघ माघस्नान परम्परा',
            centralTheme: 'भक्ति, सत्यनिष्ठा र श्रीस्वस्थानी माताको अद्वैत कृपा',
            summary: 'पौष शुक्ल पूर्णिमादेखि माघ शुक्ल पूर्णिमासम्म प्रत्येक घरमा श्रद्धापूर्वक वाचन गरिने पवित्र कथा।',
          },
          hi: {
            title: 'श्री स्वस्थानी व्रत कथा',
            authorOrRishi: 'स्कन्द पुराण / हिमालयी परंपरा',
            vedaOrigin: 'पौष–माघ स्नान व्रत परंपरा',
            centralTheme: 'भक्ति, सत्यनिष्ठा और माँ स्वस्थानी की अद्वैत कृपा',
            summary: 'पौष पूर्णिमा से माघ पूर्णिमा तक श्रद्धापूर्वक पाठ की जाने वाली पावन व्रत कथा।',
          },
        },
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
        availableLanguages: ['ne', 'hi', 'en'],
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
        titles: {
          ne: 'प्रथम अध्याय : सृष्टि वर्णन',
          hi: 'प्रथम अध्याय : सृष्टि वर्णन',
          en: 'Chapter 1: Invocation & Creation',
        },
        summary: 'Opening invocation to Sri Swasthani Devi and Kumara-Agastya dialogue on cosmic creation.',
        summaries: {
          en: 'Opening invocation to Sri Swasthani Devi and Kumara-Agastya dialogue on cosmic creation.',
          ne: 'श्री स्वस्थानी माताको वन्दना तथा कुमार र अगस्त्य ऋषिबीचको सृष्टि-उत्पत्ति संवाद।',
          hi: 'श्री स्वस्थानी माता की वंदना तथा कुमार और अगस्त्य ऋषि के बीच सृष्टि-वर्णन संवाद।',
        },
        vedanticReflection: {
          en: 'Behind the Puranic narrative of cosmic creation lies Brahman—the changeless witness substrate.',
          ne: 'सृष्टिको पौराणिक कथाको भित्री तात्पर्य एउटै अद्वैत चैतन्य परब्रह्मको स्मरण हो।',
          hi: 'पौराणिक सृष्टि-कथा के मूल में एकमात्र अद्वैत चैतन्य परब्रह्म ही अधिष्ठान रूप में विद्यमान हैं।',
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
          hi: 'जिनकी ब्रह्मा, वरुण, इन्द्र, रुद्र और मरुद्गण दिव्य स्तोत्रों से स्तुति करते हैं।',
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

    // Batch update API check (inline spreadsheet editing)
    const batchRes = await fetch(`${base}/api/batch-update`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        label: 'test_batch_multilang',
        changeset: {
          reading_blocks: [
            {
              id: 'swasthani_vrata_katha_ch1_b1',
              scriptureId: 'swasthani_vrata_katha',
              chapterNumber: 1,
              blockNumber: 1,
              contentTranslations: {
                hi: 'जिनकी ब्रह्मा, वरुण, इन्द्र, रुद्र और मरुद्गण दिव्य स्तोत्रों से स्तुति करते हैं।',
              },
            },
          ],
        },
      }),
    });
    assert.equal(batchRes.status, 200);
    const batchJson = await batchRes.json();
    assert.equal(batchJson.applied.reading_blocks, 1);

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

  await t.test('renders multi-language Studio v2 UI, AI form auto-fill pipeline, inline table, and captures screenshots', async () => {
    const page = await browser.newPage({ viewport: { width: 1440, height: 920 } });
    const pageErrors = [];
    page.on('pageerror', err => pageErrors.push(err.message));

    // Mock /api/ai/autofill-form so UI pipeline is tested end-to-end without external API quota/network dependency
    await page.route('**/api/ai/autofill-form', async route => {
      const payload = route.request().postDataJSON();
      if (payload.formType === 'verse') {
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({
            formType: 'verse',
            model: 'mock-gemini',
            formData: {
              sanskritVerse: 'या देवी सर्वभूतेषु शक्तिरूपेण संस्थिता। नमस्तस्यै नमस्तस्यै नमस्तस्यै नमो नमः॥',
              transliteration: 'yā devī sarvabhūteṣu śaktirūpeṇa saṁsthitā | namastasyai namastasyai namastasyai namo namaḥ ||',
              anvayaEnglish: 'या देवी सर्वभूतेषु शक्तिरूपेण संस्थिता तस्यै नमः।',
              englishMeaning: 'Salutations again and again to the Goddess who abides in all beings as Power.',
              englishCommentary: 'In Advaita Vedanta, Devi is Chit-Shakti—non-dual Consciousness appearing as cosmic energy.',
              englishContemplation: 'Where do I sense undivided Awareness behind all forms of energy?',
              anvayaNepali: 'या देवी सर्वभूतेषु शक्तिरूपेण संस्थिता तस्यै नमः।',
              nepaliMeaning: 'जो देवी सम्पूर्ण प्राणीहरूमा शक्तिरूपमा विराजमान हुनुहुन्छ, उहाँलाई बारम्बार नमस्कार छ।',
              nepaliCommentary: 'अद्वैत वेदान्तमा देवी भन्नाले अद्वैत चित्-शक्ति अर्थात् चैतन्यस्वरूपिणी परम सत्ता बुझिन्छ।',
              nepaliContemplation: 'सबै प्राणीभित्र रहेको एउटै चेतन शक्तिको अनुभव म कसरी गर्न सक्छु?',
              anvayaHindi: 'या देवी सर्वभूतेषु शक्तिरूपेण संस्थिता तस्यै नमः।',
              hindiMeaning: 'जो देवी समस्त प्राणियों में शक्ति रूप में स्थित हैं, उनको बारंबार नमस्कार है।',
              hindiCommentary: 'अद्वैत वेदान्त के अनुसार देवी चित्-शक्ति हैं—अद्वैत चेतना जो सृष्टि की ऊर्जा के रूप में प्रकाशित है।',
              hindiContemplation: 'मैं समस्त जीवों में विद्यमान एक ही चैतन्य शक्ति का अनुभव कैसे कर सकता हूँ?',
              wordBreakdown: [
                {
                  sanskritWord: 'या',
                  transliteration: 'yā',
                  grammaticalRole: 'Pronoun',
                  directMeaning: 'who',
                  directMeaningNe: 'जो',
                  directMeaningHi: 'जो',
                },
                {
                  sanskritWord: 'देवी',
                  transliteration: 'devī',
                  grammaticalRole: 'Noun',
                  directMeaning: 'the Goddess',
                  directMeaningNe: 'देवी (दिव्य माता)',
                  directMeaningHi: 'देवी (दिव्य माँ)',
                },
              ],
            },
          }),
        });
        return;
      }
      await route.continue();
    });

    await page.goto(base);
    await page.waitForSelector('.tree-realm-header');
    await page.waitForSelector('#studioLangBar');

    // Expand Sacred Heritage KATHA category & open Swasthani Vrata Katha (3-column EN·NE·HI Scripture Editor)
    await page.locator('[data-action="cat"][data-code="KATHA"]').click();
    await page.locator('[data-action="scripture"][data-id="swasthani_vrata_katha"]').click();
    await page.waitForSelector('#scEngine');
    await page.waitForSelector('#scTitleNe');
    await page.waitForSelector('#scSummaryHi');
    await page.waitForSelector('#btnAiFillEmpty_scripture');

    assert.equal(await page.locator('#scTitleNe').inputValue(), 'श्री स्वस्थानी व्रत कथा');
    assert.ok((await page.locator('#scSummaryHi').inputValue()).includes('पौष पूर्णिमा'));

    await page.screenshot({
      path: path.join(ARTIFACT_DIR, 'studio_v2_scripture_editor.png'),
    });

    // Open Swasthani Chapter 1 (3-column Chapter metadata + Multi-Language Reading Blocks table + Inline Table Edit)
    await page.locator('[data-open-ch="swasthani_vrata_katha_ch1"]').click();
    await page.waitForSelector('#btnBulkStory');
    await page.waitForSelector('#chSummaryNe');
    await page.waitForSelector('#chVedHi');
    await page.waitForSelector('#btnToggleInlineTable');

    // Toggle Quick Inline Edit Table (All Languages) & verify inline editors appear
    await page.locator('#btnToggleInlineTable').click();
    await page.waitForSelector('#btnSaveInlineTable');
    await page.waitForSelector('.inl-ne');
    await page.waitForSelector('.inl-hi');
    await page.waitForSelector('.inl-en');

    await page.screenshot({
      path: path.join(ARTIFACT_DIR, 'studio_v2_katha_editor.png'),
    });

    // Exit inline table and open Durga Saptashati Verse 1 in Side-by-Side 3-Language Desk + test AI Auto-Fill + Multilingual Words
    await page.locator('#btnToggleInlineTable').click();
    await page.locator('[data-action="cat"][data-code="PURANAS"]').click();
    await page.locator('[data-action="scripture"][data-id="durga_saptashati"]').click();
    await page.waitForSelector('[data-open-ch="durga_saptashati_ch1"]');
    await page.locator('[data-open-ch="durga_saptashati_ch1"]').click();
    await page.waitForSelector('[data-open-v="durga_saptashati_1_1"]');
    await page.locator('[data-open-v="durga_saptashati_1_1"]').click();

    await page.waitForSelector('#vEnMeaning');
    await page.waitForSelector('#vNeMeaning');
    await page.waitForSelector('#vHiMeaning');
    await page.waitForSelector('#btnAiFillAll_verse');

    // Clear Nepali meaning, click AI Fill Empty Languages, verify mocked AI auto-fills DOM cleanly!
    await page.locator('#vNeMeaning').fill('');
    await page.locator('#btnAiFillEmpty_verse').click();
    await page.waitForFunction(() => document.querySelector('#vNeMeaning')?.value.includes('सम्पूर्ण प्राणीहरूमा'));

    // Capture Side-by-Side 3-Language Verse Writing Desk screenshot
    await page.screenshot({
      path: path.join(ARTIFACT_DIR, 'studio_v2_verse_multilang.png'),
    });

    // Switch to Word-by-Word EN·NE·HI subtab and verify 3-language word columns
    await page.locator('[data-vtab="words"]').click();
    await page.waitForSelector('#wordRowsList .word-row .w-mn-ne');
    assert.ok((await page.locator('#wordRowsList .word-row .w-mn-ne').nth(1).inputValue()).includes('देवी'));
    assert.ok((await page.locator('#wordRowsList .word-row .w-mn-hi').nth(1).inputValue()).includes('देवी'));

    assert.deepEqual(pageErrors, []);
    await page.close();
  });
});
