'use strict';

const { test } = require('node:test');
const assert = require('node:assert/strict');
const os = require('node:os');
const path = require('node:path');
const fs = require('node:fs/promises');
const { chromium } = require('playwright');
const { createApp } = require('../studio/server');
const { StudioStore } = require('../studio/store');
const firebaseSync = require('../studio/firebase_sync');

function createNestedFakeFirestore() {
  const docs = new Map();

  function deepMerge(target, source) {
    const out = { ...target };
    for (const [k, v] of Object.entries(source)) {
      if (v && typeof v === 'object' && !Array.isArray(v) && out[k] && typeof out[k] === 'object' && !Array.isArray(out[k])) {
        out[k] = deepMerge(out[k], v);
      } else {
        out[k] = structuredClone(v);
      }
    }
    return out;
  }

  function makeColRef(prefix) {
    return {
      doc(id) {
        return makeDocRef(`${prefix}/${id}`);
      },
      where() {
        return {
          count() {
            return { async get() { return { data: () => ({ count: 0 }) }; } };
          },
        };
      },
      count() {
        return {
          async get() {
            const pfx = `${prefix}/`;
            let count = 0;
            for (const k of docs.keys()) {
              if (k.startsWith(pfx) && !k.slice(pfx.length).includes('/')) count++;
            }
            return { data: () => ({ count }) };
          },
        };
      },
      select() {
        return {
          async get() {
            return { docs: [] };
          },
        };
      },
    };
  }

  function makeDocRef(docPath) {
    return {
      _path: docPath,
      async set(data, opts) {
        if (opts?.merge && docs.has(docPath)) {
          docs.set(docPath, deepMerge(docs.get(docPath), data));
        } else {
          docs.set(docPath, structuredClone(data));
        }
      },
    };
  }

  return {
    docs,
    collection(name) { return makeColRef(name); },
    doc(docPath) { return makeDocRef(docPath); },
    batch() {
      const ops = [];
      return {
        set(ref, data, opts) { ops.push({ ref, data, opts }); },
        async commit() {
          for (const op of ops) await op.ref.set(op.data, op.opts);
        },
      };
    },
  };
}

test('Studio backend & UI persist cleared/deleted fields reliably across reloads and Firestore sync', async t => {
  const tempDataDir = await fs.mkdtemp(path.join(os.tmpdir(), 'atmadeepa-studio-save-'));
  const { app, store } = createApp({ dataDir: tempDataDir });
  const server = app.listen(0, '127.0.0.1');
  await new Promise(resolve => server.once('listening', resolve));
  const base = `http://127.0.0.1:${server.address().port}`;

  const browser = await chromium.launch({
    headless: true,
    channel: process.env.PLAYWRIGHT_CHANNEL || 'msedge',
  });

  t.after(async () => {
    await browser.close();
    server.closeAllConnections();
    await new Promise(resolve => server.close(resolve));
    await store.flush();
    await fs.rm(tempDataDir, { recursive: true, force: true });
  });

  await t.test('clearing chapterBody, chapter metadata, scripture titles, reading blocks, and verses persists on disk', async () => {
    // Seed DIRECT_READING scripture + chapter
    let r = await fetch(`${base}/api/scriptures`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        id: 'swasthani_test',
        titleEnglish: 'Swasthani Test',
        titleSanskrit: 'स्वस्थानी',
        titles: { en: 'Swasthani Test', ne: 'स्वस्थानी कथा', hi: 'स्वस्थानी कथा' },
        translations: {
          en: { title: 'Swasthani Test', summary: 'Summary EN' },
          ne: { title: 'स्वस्थानी कथा', summary: 'सारांश' },
          hi: { title: 'स्वस्थानी कथा', summary: 'सारांश' },
        },
        category: 'KATHA',
        contentEngine: 'DIRECT_READING',
        primaryLanguage: 'ne',
        createFirstChapter: true,
      }),
    });
    assert.equal(r.status, 200);

    // Populate chapterBody + metadata
    r = await fetch(`${base}/api/chapters`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        id: 'swasthani_test_ch1',
        scriptureId: 'swasthani_test',
        chapterNumber: 1,
        titleEnglish: 'Chapter 1',
        titleSanskrit: 'प्रथम अध्याय',
        titles: { en: 'Chapter 1', sa: 'प्रथम अध्याय', ne: 'पहिलो अध्याय', hi: 'प्रथम अध्याय' },
        summary: 'English summary',
        summaries: { en: 'English summary', ne: 'नेपाली सारांश', hi: 'हिन्दी सारांश' },
        vedanticReflection: { en: 'Eng ref', ne: 'नेपाली चिन्तन', hi: 'हिन्दी चिन्तन' },
        chapterBody: { ne: 'पहिलो अनुच्छेद।\n\nदोस्रो अनुच्छेद।', en: 'First paragraph.', hi: 'प्रथम अनुच्छेद।' },
        replaceChapterBody: true,
      }),
    });
    assert.equal(r.status, 200);

    // Partial update without chapterBody must NOT wipe chapterBody
    r = await fetch(`${base}/api/chapters`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        id: 'swasthani_test_ch1',
        scriptureId: 'swasthani_test',
        chapterNumber: 1,
        titles: {},
      }),
    });
    let ch = await r.json();
    assert.equal(ch.chapterBody.ne, 'पहिलो अनुच्छेद।\n\nदोस्रो अनुच्छेद।');
    assert.equal(ch.titles.ne, 'पहिलो अध्याय');

    // Clear Nepali chapterBody + Nepali title/summary/reflection explicitly
    r = await fetch(`${base}/api/chapters`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        id: 'swasthani_test_ch1',
        scriptureId: 'swasthani_test',
        chapterNumber: 1,
        titles: { en: 'Chapter 1', sa: 'प्रथम अध्याय', ne: '', hi: 'प्रथम अध्याय' },
        summary: '',
        summaries: { en: '', ne: '', hi: 'हिन्दी सारांश' },
        vedanticReflection: { en: 'Eng ref', ne: '', hi: '' },
        chapterBody: { ne: '', en: 'First paragraph.', hi: '' },
        replaceChapterBody: true,
      }),
    });
    assert.equal(r.status, 200);
    ch = await r.json();
    assert.deepEqual(ch.chapterBody, { en: 'First paragraph.' });
    assert.equal(ch.titles.ne, undefined);
    assert.equal(ch.summaries.en, undefined);
    assert.equal(ch.summaries.ne, undefined);
    assert.equal(ch.vedanticReflection.ne, undefined);
    assert.equal(ch.vedanticReflection.hi, undefined);

    // Clear scripture Nepali title
    r = await fetch(`${base}/api/scriptures`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        id: 'swasthani_test',
        titleEnglish: 'Swasthani Test',
        titleSanskrit: 'स्वस्थानी',
        titles: { en: 'Swasthani Test', sa: 'स्वस्थानी', ne: '', hi: 'स्वस्थानी कथा' },
        translations: {
          en: { title: 'Swasthani Test', summary: 'Summary EN' },
          ne: { title: '', summary: 'सारांश' },
          hi: { title: 'स्वस्थानी कथा', summary: 'सारांश' },
        },
        category: 'KATHA',
      }),
    });
    assert.equal(r.status, 200);
    const sc = await r.json();
    assert.equal(sc.titles.ne, undefined);
    assert.equal(sc.translations.ne.title, undefined);

    // Reading block clear
    r = await fetch(`${base}/api/reading-blocks`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        id: 'rb_test_1',
        scriptureId: 'swasthani_test',
        chapterNumber: 1,
        blockNumber: 1,
        primaryText: 'Nepali block',
        contentTranslations: { ne: 'Nepali block', en: 'English block' },
      }),
    });
    assert.equal(r.status, 200);
    r = await fetch(`${base}/api/reading-blocks`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        id: 'rb_test_1',
        scriptureId: 'swasthani_test',
        chapterNumber: 1,
        blockNumber: 1,
        primaryText: 'English block',
        contentTranslations: { ne: '', en: 'English block', hi: '' },
      }),
    });
    const rb = await r.json();
    assert.deepEqual(rb.contentTranslations, { en: 'English block' });

    // Verse translation clear
    await fetch(`${base}/api/scriptures`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        id: 'gita_test',
        titleEnglish: 'Gita Test',
        titleSanskrit: 'गीता',
        category: 'BHAGAVAD_GITA',
        contentEngine: 'SHLOKA_STUDY',
        createFirstChapter: true,
      }),
    });
    r = await fetch(`${base}/api/verses`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        id: 'gita_test_1_1',
        scriptureId: 'gita_test',
        chapterNumber: 1,
        verseNumber: 1,
        sanskritVerse: 'धर्मक्षेत्रे कुरुक्षेत्रे॥',
        asItIsMeaning: 'In Dharmakshetra',
        translations: {
          en: { meaning: 'In Dharmakshetra' },
          ne: { meaning: 'धर्मक्षेत्रमा' },
        },
      }),
    });
    assert.equal(r.status, 200);
    r = await fetch(`${base}/api/verses`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        id: 'gita_test_1_1',
        scriptureId: 'gita_test',
        chapterNumber: 1,
        verseNumber: 1,
        sanskritVerse: 'धर्मक्षेत्रे कुरुक्षेत्रे॥',
        asItIsMeaning: 'In Dharmakshetra',
        translations: {
          en: { meaning: 'In Dharmakshetra' },
          ne: { meaning: '', commentary: '', contemplation: '', anvaya: '', words: [] },
        },
      }),
    });
    const verse = await r.json();
    assert.equal(verse.translations.ne, undefined);

    // Flush to disk and reload fresh StudioStore to verify persistence
    await store.flush();
    const reloaded = new StudioStore({ dataDir: tempDataDir });
    const reloadedCh = reloaded.getChapter('swasthani_test_ch1');
    assert.deepEqual(reloadedCh.chapterBody, { en: 'First paragraph.' });
    assert.equal(reloadedCh.titles.ne, undefined);
    assert.equal(reloadedCh.vedanticReflection.ne, undefined);
  });

  await t.test('Firestore pushDeltaToFirestore removes cleared nested map keys instead of deep-merging old ones', async () => {
    const fakeDb = createNestedFakeFirestore();
    await fetch(`${base}/api/chapters`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        id: 'swasthani_test_ch1',
        scriptureId: 'swasthani_test',
        chapterNumber: 1,
        chapterBody: { ne: 'पुरानो पाठ', en: 'First paragraph.' },
        replaceChapterBody: true,
      }),
    });
    await firebaseSync.pushDeltaToFirestore(store, { pushAssets: false, db: fakeDb });
    assert.equal(fakeDb.docs.get('chapters/swasthani_test_ch1').chapterBody.ne, 'पुरानो पाठ');

    // Now clear Nepali body and push delta again
    await fetch(`${base}/api/chapters`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        id: 'swasthani_test_ch1',
        scriptureId: 'swasthani_test',
        chapterNumber: 1,
        chapterBody: { ne: '', en: 'First paragraph.', hi: '' },
        replaceChapterBody: true,
      }),
    });
    await firebaseSync.pushDeltaToFirestore(store, { pushAssets: false, db: fakeDb });
    const cloudDoc = fakeDb.docs.get('chapters/swasthani_test_ch1');
    assert.equal(cloudDoc.chapterBody.ne, undefined);
    assert.equal(cloudDoc.chapterBody.en, 'First paragraph.');
  });

  await t.test('Studio UI deletes chapterBody contents, saves cleanly, flushes on navigate, and stays deleted after reload', async () => {
    await fetch(`${base}/api/chapters`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        id: 'swasthani_test_ch1',
        scriptureId: 'swasthani_test',
        chapterNumber: 1,
        chapterBody: { ne: 'प्रथम अनुच्छेद कथा पाठ।', en: 'English body' },
        replaceChapterBody: true,
      }),
    });

    const page = await browser.newPage({ viewport: { width: 1400, height: 900 } });
    const pageErrors = [];
    page.on('pageerror', err => pageErrors.push(err.message));

    await page.goto(base);
    await page.waitForSelector('[data-action="cat"][data-code="KATHA"]');
    await page.locator('[data-action="cat"][data-code="KATHA"]').click();
    await page.locator('[data-action="scripture"][data-id="swasthani_test"]').click();
    await page.waitForSelector('[data-open-ch="swasthani_test_ch1"]');
    await page.locator('[data-open-ch="swasthani_test_ch1"]').click();

    await page.waitForSelector('#chBodyNe');
    assert.equal(await page.locator('#chBodyNe').inputValue(), 'प्रथम अनुच्छेद कथा पाठ।');

    // Delete all text in chBodyNe and click Save
    await page.locator('#chBodyNe').fill('');
    await page.locator('#btnSaveCh').click();
    await page.waitForFunction(() => document.querySelector('#statusSave')?.textContent?.includes('Saved locally'));

    // Live tab badge should immediately show 0 ¶
    const neTabText = await page.locator('[data-body-lang="ne"]').textContent();
    assert.ok(neTabText.includes('0 ¶'), `Expected 0 ¶, got: ${neTabText}`);

    // Navigate away to scripture and back to chapter -> deleted text must NOT reappear!
    await page.locator('#bcScripture').click();
    await page.waitForSelector('[data-open-ch="swasthani_test_ch1"]');
    await page.locator('[data-open-ch="swasthani_test_ch1"]').click();
    await page.waitForSelector('#chBodyNe');
    assert.equal(await page.locator('#chBodyNe').inputValue(), '');

    // Also test flush-on-navigate: type and IMMEDIATELY click scripture breadcrumb before 650ms debounce!
    await page.locator('#chBodyNe').fill('तुरुन्तै सुरक्षित हुने पाठ।');
    await page.locator('#bcScripture').click();
    await page.waitForSelector('[data-open-ch="swasthani_test_ch1"]');
    await page.locator('[data-open-ch="swasthani_test_ch1"]').click();
    await page.waitForSelector('#chBodyNe');
    assert.equal(await page.locator('#chBodyNe').inputValue(), 'तुरुन्तै सुरक्षित हुने पाठ।');

    // Test Clear button in toolbar
    await page.locator('#chBodyBtnClear').click();
    await page.waitForFunction(() => document.querySelector('#statusSave')?.textContent?.includes('Saved locally'));
    await page.reload();
    await page.waitForSelector('#chBodyNe');
    assert.equal(await page.locator('#chBodyNe').inputValue(), '');

    // Test Section Role dropdown auto-updates titles, checkbox, hint, header, and persists
    await page.locator('#chSectionType').selectOption('MANGALACHARANA');
    assert.equal(await page.locator('#chIsChapter').isChecked(), false);
    assert.equal(await page.locator('#chSa').inputValue(), 'मङ्गलाचरणम्');
    assert.equal(await page.locator('#chEn').inputValue(), 'Invocation (Maṅgalācaraṇa)');
    assert.equal(await page.locator('#chTitleNe').inputValue(), 'मङ्गलाचरण');
    assert.equal(await page.locator('#chTitleHi').inputValue(), 'मंगलाचरण');
    assert.ok((await page.locator('#chRoleHint').textContent()).includes('excluded from main chapter counts'));

    await page.locator('#btnSaveCh').click();
    await page.waitForFunction(() => document.querySelector('#statusSave')?.textContent?.includes('Saved locally'));

    // Switch to PHALASHRUTI and verify fields update again
    await page.locator('#chSectionType').selectOption('PHALASHRUTI');
    assert.equal(await page.locator('#chSa').inputValue(), 'फलश्रुतिः');
    assert.equal(await page.locator('#chTitleNe').inputValue(), 'फलश्रुति');
    await page.locator('#btnSaveCh').click();
    await page.waitForFunction(() => document.querySelector('#statusSave')?.textContent?.includes('Saved locally'));

    // Reload page and confirm PHALASHRUTI role & titles persisted
    await page.reload();
    await page.waitForSelector('#chSectionType');
    assert.equal(await page.locator('#chSectionType').inputValue(), 'PHALASHRUTI');
    assert.equal(await page.locator('#chIsChapter').isChecked(), false);
    assert.equal(await page.locator('#chSa').inputValue(), 'फलश्रुतिः');

    assert.deepEqual(pageErrors, []);
    await page.close();
  });
});
