'use strict';
const {test} = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const fs = require('node:fs/promises');
const {chromium} = require('playwright');
const {createFixtureApp} = require('./fixture-server');

test('parent-first scripture editing', async t => {
  const {app,state} = createFixtureApp();
  const server = app.listen(0,'127.0.0.1');
  await new Promise(resolve => server.once('listening',resolve));
  const browserServer = await chromium.launchServer({headless:true,
    ...(process.env.PLAYWRIGHT_CHANNEL ? {channel:process.env.PLAYWRIGHT_CHANNEL} : {})});
  t.after(async () => {
    server.closeAllConnections();
    await new Promise(resolve => server.close(resolve));
    await Promise.race([browserServer.kill(),new Promise(resolve => setTimeout(resolve,5000))]);
  });
  const browser = await chromium.connect(browserServer.wsEndpoint());
  const page = await browser.newPage({viewport:{width:1440,height:1000},reducedMotion:'reduce'});
  page.setDefaultTimeout(10000);
  const errors = [], requests = [];
  page.on('pageerror', e => errors.push(e.message));
  page.on('request', r => { if(r.method()==='GET' && new URL(r.url()).pathname.startsWith('/api/')) requests.push(new URL(r.url())); });
  await page.route('https://**',r => r.abort());
  const base = `http://127.0.0.1:${server.address().port}`;
  const artifacts = path.join(__dirname,'../artifacts/ui');
  await fs.mkdir(artifacts,{recursive:true});
  await page.goto(base);
  await page.waitForSelector('.connection-chip.connected');
  const action = (name,id) => page.locator(`[data-library-action="${name}"]${id ? `[data-id="${id}"]` : ''}`);

  await t.test('root exposes four categories without fetching chapters or verses', async () => {
    await page.getByRole('button',{name:'Browse scripture library'}).click();
    await page.waitForSelector('.library-category');
    assert.equal(await page.locator('.library-category').count(),4);
    assert.equal(requests.filter(r => /\/api\/(chapters|verses)/.test(r.pathname)).length,0);
    assert.equal(await page.locator('[data-tab="verses"],[data-tab="chapters"]').count(),0);
    await page.screenshot({path:path.join(artifacts,'library-categories-desktop.png')});
  });
  await t.test('direct shloka entry and out-of-context writes are blocked', async () => {
    const before = state.mutations.length;
    await page.evaluate(() => openFullPageVerseEditor('gita_2_47'));
    assert.ok(await page.locator('#tab-library.active').isVisible());
    const failure = await page.evaluate(async () => {
      try { await fetch('/api/verses',{method:'POST',body:JSON.stringify({id:'gita_2_47',sanskritVerse:'ॐ'})}); }
      catch(error) { return error.message; }
    });
    assert.match(failure,/parent/);
    assert.equal(state.mutations.length,before);
    assert.equal(requests.filter(r => /\/api\/verses/.test(r.pathname)).length,0);
  });
  await t.test('category opens scriptures, then scripture details with only its chapters', async () => {
    await action('category','BHAGAVAD_GITA').click();
    await page.waitForSelector('#libraryScopeTitle');
    assert.equal(await page.locator('#libraryRows .library-record').count(),1);
    await page.evaluate(() => navigateLibrary('chapter','gita_ch_2'));
    assert.equal(await page.evaluate(() => libraryState.level),'category');
    await action('scripture','gita').click();
    await page.waitForFunction(() => document.getElementById('libraryCount')?.textContent.includes('18 records'));
    assert.equal(await page.locator('#libraryRows .library-record').count(),18);
    assert.ok(requests.some(r => r.pathname==='/api/chapters' && r.searchParams.get('scriptureId')==='gita'));
    assert.equal(requests.filter(r => r.pathname==='/api/verses').length,0);
    await action('edit-scripture').click();
    assert.equal(await page.locator('#fpsCategory').isDisabled(),true);
    await page.locator('#fpsSummary').fill('A scripture summary edited from its parent page.');
    await page.locator('#tab-scripture-editor .editor-header-right .btn-primary').click();
    await page.waitForSelector('#tab-library.active #libraryRows .library-record');
    assert.equal(state.mutations.at(-1).expectedRevision,3);
    assert.equal(await page.evaluate(() => libraryState.scripture.id),'gita');
    assert.match(await page.locator('.library-summary').textContent(),/edited from its parent/);
  });
  await t.test('chapter details stay above a scoped, numerically ordered shloka list', async () => {
    await action('chapter','gita_ch_2').click();
    await page.waitForFunction(() => document.getElementById('libraryCount')?.textContent.includes('72 records'));
    assert.equal(await action('edit-verse').count(),20);
    assert.equal(await action('edit-verse').first().getAttribute('data-id'),'gita_2_1');
    assert.equal(await action('edit-verse').nth(9).getAttribute('data-id'),'gita_2_10');
    assert.ok(requests.some(r => r.pathname==='/api/verses' && r.searchParams.get('scriptureId')==='gita' && r.searchParams.get('chapterNumber')==='2'));
    await action('edit-chapter').click();
    assert.equal(await page.locator('#fpcScriptureId').isDisabled(),true);
    await page.locator('#fpcSummary').fill('Chapter details remain with their own shlokas.');
    await page.locator('#tab-chapter-editor .editor-header-right .btn-primary').click();
    await page.waitForSelector('#tab-library.active #libraryRows .library-record');
    assert.equal(await page.evaluate(() => libraryState.chapter.id),'gita_ch_2');
    await page.screenshot({path:path.join(artifacts,'library-chapter-desktop.png')});
  });
  await t.test('saving returns to the same chapter page; dirty navigation asks before discarding', async () => {
    await action('next').click();
    assert.match(await page.locator('#libraryCount').textContent(),/^21–40/);
    const id = await action('edit-verse').first().getAttribute('data-id');
    await action('edit-verse',id).click();
    await page.waitForFunction(id => document.getElementById('fpvId').value === id,id);
    await page.locator('#fpvMeaningEn').fill('Saved from the correct parent chapter.');
    page.once('dialog',dialog => dialog.dismiss());
    await page.locator('[data-tab="database"]').click();
    assert.ok(await page.locator('#tab-verse-editor.active').isVisible());
    await page.locator('#tab-verse-editor .editor-header-right .btn-primary').click();
    await page.waitForSelector('#tab-library.active #libraryRows .library-record');
    assert.match(await page.locator('#libraryCount').textContent(),/^21–40/);
    assert.equal(state.mutations.at(-1).scriptureId,'gita');
    assert.equal(state.mutations.at(-1).chapterNumber,2);
    assert.equal(state.mutations.at(-1).translations.en.meaning,'Saved from the correct parent chapter.');
    await page.locator('#librarySearch').fill('gita_2_47');
    await action('edit-verse','gita_2_47').click();
    await page.waitForFunction(() => document.getElementById('fpvId').value==='gita_2_47');
    await page.locator('#fpvMeaningEn').fill('Discard this draft.');
    page.once('dialog',dialog => dialog.accept());
    await page.locator('#tab-verse-editor .back-btn').click();
    await page.waitForSelector('#tab-library.active #librarySearch');
    assert.equal(await page.locator('#librarySearch').inputValue(),'gita_2_47');
    assert.equal(await action('edit-verse').count(),1);
  });
  await t.test('a shloka from another chapter cannot open or replace the selected parent', async () => {
    await page.evaluate(() => openFullPageVerseEditor('gita_3_1'));
    assert.ok(await page.locator('#tab-library.active').isVisible());
    await action('edit-verse','gita_2_47').click();
    await page.waitForFunction(() => document.getElementById('fpvId').value==='gita_2_47');
    const before = state.mutations.length;
    assert.equal(await page.locator('#fpvScriptureId').isDisabled(),true);
    assert.equal(await page.locator('#fpvChapterNumber').getAttribute('readonly'),'');
    await page.evaluate(() => document.getElementById('fpvChapterNumber').value='3');
    await page.locator('#tab-verse-editor .editor-header-right .btn-primary').click();
    await page.waitForFunction(() => document.getElementById('notificationBanner').textContent.includes('selected library path'));
    assert.equal(state.mutations.length,before);
    await page.evaluate(() => document.getElementById('fpvChapterNumber').value='2');
    await page.locator('#tab-verse-editor .back-btn').click();
  });
  await t.test('new child creation inherits its parent and uses revision zero', async () => {
    await page.waitForSelector('#tab-library.active #librarySearch');
    await action('add').click();
    await page.waitForSelector('#tab-verse-editor.active');
    assert.equal(await page.locator('#fpvScriptureId').inputValue(),'gita');
    assert.equal(await page.locator('#fpvChapterNumber').inputValue(),'2');
    assert.equal(await page.locator('#fpvVerseNumber').inputValue(),'73');
    await page.locator('#fpvReference').fill('Editorial test passage');
    await page.locator('#fpvSanskrit').fill('ॐ');
    await page.locator('#tab-verse-editor .editor-header-right .btn-primary').click();
    await page.waitForSelector('#tab-library.active #librarySearch');
    assert.equal(state.mutations.at(-1).id,'gita_2_73');
    assert.equal(state.mutations.at(-1).expectedRevision,0);
    assert.equal(state.corpus.verses.find(r=>r.id==='gita_2_73').chapterNumber,2);
    assert.equal(await page.locator('#librarySearch').inputValue(),'');
    assert.ok(await action('edit-verse','gita_2_73').isVisible());
  });
  await t.test('new scripture, chapter and shloka are built in order, including empty parents', async () => {
    await action('category','BHAGAVAD_GITA').click();
    await page.waitForSelector('#libraryScopeTitle');
    await action('add').click();
    await page.locator('#fpsId').fill('editorial_text');
    await page.locator('#fpsTitleEn').fill('Editorial text');
    await page.locator('#fpsTitleSa').fill('वेदान्त');
    await page.locator('#tab-scripture-editor .editor-header-right .btn-primary').click();
    await page.waitForFunction(() => document.querySelector('#libraryScopeTitle')?.textContent==='Editorial text');
    assert.equal(await page.locator('#libraryCount').textContent(),'0 records');
    await action('add').click();
    assert.equal(await page.locator('#fpcScriptureId').inputValue(),'editorial_text');
    await page.locator('#fpcTitleEn').fill('Opening chapter');
    await page.locator('#fpcTitleSa').fill('प्रथमः');
    await page.locator('#tab-chapter-editor .editor-header-right .btn-primary').click();
    await page.waitForFunction(() => document.querySelector('#libraryScopeTitle')?.textContent.includes('Opening chapter'));
    assert.equal(await page.locator('#libraryCount').textContent(),'0 records');
    await action('add').click();
    assert.equal(await page.locator('#fpvScriptureId').inputValue(),'editorial_text');
    assert.equal(await page.locator('#fpvChapterNumber').inputValue(),'1');
    await page.locator('#fpvReference').fill('Opening 1.1');
    await page.locator('#fpvSanskrit').fill('ॐ');
    await page.locator('#tab-verse-editor .editor-header-right .btn-primary').click();
    await page.waitForSelector('#tab-library.active #librarySearch');
    assert.equal(state.mutations.at(-1).id,'editorial_text_1_1');
    assert.equal(state.mutations.at(-1).expectedRevision,0);
  });
  await t.test('a staged scripture commits from its parent view with a controlled Vedic origin', async () => {
    await page.evaluate(() => {
      StagingManager.setMode('staged');
      openLibrary(true);
    });
    await page.waitForSelector('.library-category');
    await action('category','UPANISHADS').click();
    await action('add').click();
    await page.locator('#fpsId').fill('staged_upanishad');
    await page.locator('#fpsTitleEn').fill('Staged Upanishad');
    await page.locator('#fpsTitleSa').fill('उपनिषद्');
    await page.locator('#fpsVeda').selectOption('Rig Veda');
    await page.locator('#tab-scripture-editor .editor-header-right .btn-primary').click();
    await page.waitForFunction(() => libraryState.level === 'category' && libraryState.loaded);
    assert.equal(await page.locator('#fpsVeda option').count() > 5,true);
    const staged = await page.evaluate(() => StagingManager.getAll()[0]);
    assert.equal(staged.data.vedaOrigin,'Rig Veda');
    assert.ok(Number.isSafeInteger(staged.data.sortOrder));
    await page.evaluate(() => StagingManager.openModal());
    await page.locator('#commitAllBtn').click();
    await page.waitForSelector('#stagedReviewModal',{state:'hidden'});
    assert.equal(await page.evaluate(() => StagingManager.getAll().length),0);
    assert.equal(state.corpus.scriptures.find(row => row.id === 'staged_upanishad').vedaOrigin,'Rig Veda');
    assert.ok(await action('scripture','staged_upanishad').isVisible());
    await page.evaluate(() => {
      StagingManager.setMode('direct');
      openLibrary(true);
    });
    await page.waitForSelector('.library-category');
    await action('category','BHAGAVAD_GITA').click();
  });
  await t.test('breadcrumbs, reference navigation and narrow layouts preserve a readable path', async () => {
    for (const width of [390,768,1440]) {
      await page.setViewportSize({width,height:1000});
      assert.ok(await page.evaluate(() => document.querySelector('.main-content').scrollWidth <= document.querySelector('.main-content').clientWidth),`overflow at ${width}`);
    }
    await page.setViewportSize({width:390,height:1000});
    await page.evaluate(() => document.getElementById('notificationBanner').classList.add('hidden'));
    await page.screenshot({path:path.join(artifacts,'library-chapter-mobile.png')});
    await action('scripture','editorial_text').click();
    await page.waitForFunction(() => libraryState.level==='scripture' && libraryState.loaded);
    await page.evaluate(() => loadDatabase('verses'));
    await page.waitForSelector('.library-category');
    assert.equal(await page.locator('.library-category').count(),4);
    await page.evaluate(() => openCollection('concepts'));
    await page.waitForSelector('#databaseRows .record-title');
    assert.ok(await page.locator('#tab-database.active').isVisible());
    assert.ok(requests.filter(r => r.pathname==='/api/verses').every(r=>r.searchParams.has('scriptureId') && r.searchParams.has('chapterNumber')));
  });
  assert.deepEqual(errors,[]);
});
