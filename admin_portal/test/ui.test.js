'use strict';
const {test} = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const fs = require('node:fs/promises');
const {chromium} = require('playwright');
const {createFixtureApp} = require('./fixture-server');

test('editorial workspace: browsing, edits, conflict recovery, publishing controls and responsive layouts',async t => {
  const {app,state} = createFixtureApp();
  const server = app.listen(0,'127.0.0.1');
  await new Promise(resolve => server.once('listening',resolve));
  const browserServer = await chromium.launchServer({headless:true,args:['--no-proxy-server','--renderer-process-limit=1','--disable-gpu'],...(process.env.PLAYWRIGHT_CHANNEL ? {channel:process.env.PLAYWRIGHT_CHANNEL} : {})});
  t.after(async () => {
    server.closeAllConnections();
    await new Promise(resolve => server.close(resolve));
    // Process termination is immediate; Windows profile cleanup can lag behind it.
    // Bound that cleanup so a busy filesystem cannot stall completed UI checks.
    await Promise.race([browserServer.kill(),new Promise(resolve => setTimeout(resolve,5000))]);
  });
  const browser = await chromium.connect(browserServer.wsEndpoint());
  const page = await browser.newPage({viewport:{width:1440,height:1100},deviceScaleFactor:1,reducedMotion:'reduce'});
  // The portal uses only bundled fonts; keep verification network-independent.
  await page.route('https://**',route => route.abort());
  page.setDefaultNavigationTimeout(60000);
  const errors = []; page.on('pageerror',error => errors.push(error.message));
  const base = `http://127.0.0.1:${server.address().port}`;
  const artifacts = path.join(__dirname,'../artifacts/ui'); await fs.mkdir(artifacts,{recursive:true});
  await page.goto(base,{waitUntil:'domcontentloaded'}); await page.waitForFunction(() => document.getElementById('statVerses').textContent === '1,970');
  await page.evaluate(() => document.fonts.ready);

  await t.test('overview uses server counts across all seven collections',async () => {
    assert.equal(await page.locator('#overviewCollections tr').count(),7);
    assert.equal(await page.locator('#overviewVersion').textContent(),'v1.2.0');
    assert.equal(await page.locator('#connectionLabel').textContent(),'Database connected');
    await page.screenshot({path:path.join(artifacts,'overview-desktop.png')});
  });
  await t.test('all collections load, pagination follows server cursors, search and export work',async () => {
    await page.locator('[data-tab="database"]').click();
    await page.waitForFunction(() => document.getElementById('databaseCount').textContent.includes('192 records'));
    await page.locator('#databaseNext').click(); assert.match(await page.locator('#databaseCount').textContent(),/16–30/);
    await page.locator('#databaseSearch').fill('adhyaropa'); assert.equal(await page.locator('#databaseRows .record-title').count(),1);
    const [download] = await Promise.all([page.waitForEvent('download'),page.locator('#exportRecords').click()]);
    assert.match(download.suggestedFilename(),/dictionary.*json/);
    assert.equal(await page.locator('#collectionPicker button').filter({hasText:'Verses & mantras'}).count(),0);
    for (const collection of ['dictionary','concepts','faqs','canon']) {
      await page.evaluate(c => loadDatabase(c),collection);
      assert.ok(await page.locator('#databaseRows .record-title').count() > 0,collection);
    }
    await page.screenshot({path:path.join(artifacts,'database-desktop.png')});
  });
  await t.test('concept editor protects unsaved work and sends the loaded revision',async () => {
    await page.evaluate(() => openCollection('concepts'));
    await page.locator('#databaseRows .record-title').first().click();
    await page.locator('#record-titleEnglish').fill('A considered editorial update');
    page.once('dialog',dialog => dialog.dismiss()); await page.locator('[data-tab="dashboard"]').click();
    assert.ok(await page.locator('#tab-record-editor').isVisible());
    await page.locator('#recordForm button[type="submit"]').click();
    await page.waitForSelector('#tab-database.active');
    const mutation = state.mutations.at(-1); assert.equal(mutation.expectedRevision,3); assert.equal(mutation.titleEnglish,'A considered editorial update');
  });
  await t.test('revision conflicts retain input and re-enable saving',async () => {
    await page.locator('#databaseRows .record-title').first().click();
    await page.locator('#record-coreDefinition').fill('Preserve this unsaved text.'); state.failSave = true;
    await page.locator('#recordForm button[type="submit"]').click();
    await page.waitForSelector('#notificationBanner.error');
    assert.equal(await page.locator('#record-coreDefinition').inputValue(),'Preserve this unsaved text.');
    assert.equal(await page.locator('#recordForm button[type="submit"]').isDisabled(),false);
    state.failSave = false;
    page.once('dialog',dialog => dialog.accept()); await page.locator('[data-tab="database"]').click();
  });
  await t.test('new records cannot overwrite a previously browsed ID',async () => {
    await page.locator('#tab-database .panel-header .btn-primary').click();
    await page.locator('#record-id').fill('brahman');
    await page.locator('#record-titleEnglish').fill('Duplicate ID attempt');
    await page.locator('#record-coreDefinition').fill('Must not overwrite the existing record.');
    await page.locator('#recordForm button[type="submit"]').click();
    await page.waitForFunction(() => document.getElementById('notificationBanner').textContent === 'Incorrect expected revision.');
    assert.equal(state.mutations.at(-1).expectedRevision,0);
    assert.notEqual(state.corpus.concepts.find(row => row.id === 'brahman').titleEnglish,'Duplicate ID attempt');
    page.once('dialog',dialog => dialog.accept()); await page.locator('[data-tab="database"]').click();
  });
  await t.test('canon supports typed record creation',async () => {
    await page.evaluate(() => loadDatabase('canon')); await page.locator('#tab-database .panel-header .btn-primary').click();
    await page.locator('#record-id').fill('editorial_canon'); await page.locator('#record-number').fill('109');
    await page.locator('#record-nameEnglish').fill('Editorial test'); await page.locator('#record-nameSanskrit').fill('वेदान्त'); await page.locator('#record-veda').fill('Rigveda');
    await page.locator('#recordForm button[type="submit"]').click(); await page.waitForSelector('#tab-database.active');
    assert.equal(state.mutations.at(-1).number,109); assert.equal(state.mutations.at(-1).isMajorOrAvailable,false);
  });
  await t.test('deletion uses the loaded revision and returns to the collection',async () => {
    await page.locator('#databaseSearch').fill('editorial_canon');
    await page.locator('#databaseRows .record-title').click();
    page.once('dialog',dialog => dialog.accept()); await page.locator('#recordForm .delete-record-button').click();
    await page.waitForSelector('#tab-database.active');
    assert.equal(state.corpus.canon.find(r => r.id === 'editorial_canon').isDeleted,true);
  });
  await t.test('scripture editing follows category and selected parent',async () => {
    await page.locator('[data-tab="library"]').click(); await page.waitForSelector('.library-category');
    await page.locator('[data-library-action="category"][data-id="BHAGAVAD_GITA"]').click();
    await page.locator('[data-library-action="scripture"][data-id="gita"]').click();
    await page.locator('[data-library-action="edit-scripture"]').click();
    assert.equal(await page.locator('#fpsCategory').inputValue(),'BHAGAVAD_GITA');
    assert.equal(await page.locator('#fpsCategory').isDisabled(),true);
    await page.locator('#tab-scripture-editor .back-btn').click();
  });
  await t.test('chapter navigation scopes verses before the editor opens',async () => {
    await page.locator('[data-library-action="chapter"][data-id="gita_ch_2"]').click();
    await page.waitForSelector('[data-library-action="edit-verse"]');
    assert.match(await page.locator('#libraryCount').textContent(),/of 72 records/);
    assert.equal(await page.locator('#libraryRows .library-record').count(),20);
    await page.locator('[data-library-action="edit-verse"]').first().click();
    await page.waitForFunction(() => document.getElementById('fpvId').readOnly);
    assert.equal(await page.locator('#fpvScriptureId').isDisabled(),true);
    await page.locator('#fpvMeaningEn').fill('A verified editorial translation.');
    await page.screenshot({path:path.join(artifacts,'verse-editor-desktop.png')});
    await page.locator('#tab-verse-editor .editor-header-right .btn-primary').click();
    await page.waitForSelector('#tab-library.active');
    assert.equal(state.mutations.at(-1).translations.en.meaning,'A verified editorial translation.');
  });
  await t.test('saved translations can be reviewed with their current revision',async () => {
    await page.waitForSelector('[data-library-action="edit-verse"]');
    await page.locator('[data-library-action="edit-verse"]').first().click();
    await page.waitForFunction(() => document.getElementById('fpvMeaningEn').value === 'A verified editorial translation.');
    await page.locator('#verseReviewTools button').filter({hasText:'English'}).click();
    await page.waitForFunction(() => document.querySelector('#verseReviewTools button').textContent.includes('Reviewed'));
    assert.equal(await page.locator('#verseReviewTools button').first().isDisabled(),true);
  });
  await t.test('content audit renders readable findings and publishing recovery reports failures',async () => {
    await page.locator('[data-tab="scripts"]').click(); await page.locator('#runAuditButton').click();
    await page.waitForSelector('.audit-stat'); assert.equal(await page.locator('.audit-stat').count(),3);
    await page.screenshot({path:path.join(artifacts,'content-health-desktop.png')});
    await page.locator('[data-tab="publisher"]').click(); await page.waitForFunction(() => document.getElementById('pubCurrentVersion').textContent === 'v1.2.0');
    assert.equal(await page.locator('#nextReleaseVersion').inputValue(),'1.2.1');
    await page.locator('.release-tools summary').click(); await page.locator('#restoreReleaseVersion').fill('9.9.9'); state.failRollback = true;
    page.once('dialog',dialog => dialog.accept()); await page.locator('#restoreReleaseButton').click();
    await page.waitForFunction(() => document.getElementById('notificationBanner').textContent === 'Published release not found.');
    assert.ok(await page.locator('#notificationBanner.error').isVisible());
  });
  await t.test('light and dark themes persist and unavailable data is reported honestly',async () => {
    await page.locator('#sidebarThemeBtn').click(); assert.equal(await page.locator('html').getAttribute('data-theme'),'dark');
    await page.locator('[data-tab="dashboard"]').click(); await page.screenshot({path:path.join(artifacts,'overview-dark.png')});
    await page.reload(); await page.waitForSelector('.connection-chip.connected'); assert.equal(await page.locator('html').getAttribute('data-theme'),'dark');
    await page.locator('#sidebarThemeBtn').click(); state.failStats = true;
    await page.getByRole('button',{name:'Refresh current view'}).click(); await page.waitForSelector('.connection-chip.failed');
    state.failStats = false; await page.getByRole('button',{name:'Refresh current view'}).click(); await page.waitForSelector('.connection-chip.connected');
  });
  await t.test('mobile layouts keep navigation and forms accessible without page overflow',async () => {
    for (const width of [390,768]) {
      await page.setViewportSize({width,height:900}); await page.evaluate(() => switchTab('dashboard'));
      assert.ok(await page.evaluate(() => document.querySelector('.main-content').scrollWidth <= document.querySelector('.main-content').clientWidth),`overview overflow at ${width}`);
      if (width === 390) {
        await page.getByRole('button',{name:'Open navigation',exact:true}).click(); await page.locator('[data-tab="database"]').click();
        assert.equal(await page.locator('body').evaluate(el => el.classList.contains('nav-open')),false);
      } else await page.evaluate(() => switchTab('database'));
      await page.waitForSelector('#databaseRows .record-title');
      assert.ok(await page.evaluate(() => document.querySelector('.main-content').scrollWidth <= document.querySelector('.main-content').clientWidth),`explorer overflow at ${width}`);
    }
    await page.setViewportSize({width:390,height:1000}); await page.evaluate(() => switchTab('dashboard'));
    await page.evaluate(() => document.getElementById('notificationBanner').classList.add('hidden'));
    await page.screenshot({path:path.join(artifacts,'overview-mobile.png')});
    await page.goto(`${base}/login.html`,{waitUntil:'domcontentloaded'}); await page.waitForFunction(() => !document.getElementById('signInButton').disabled);
    await page.screenshot({path:path.join(artifacts,'login-mobile.png')});
    assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth));
  });
  await t.test('editor accounts cannot publish or restore from the interface',async () => {
    state.role = 'editor'; await page.setViewportSize({width:1440,height:1100}); await page.goto(base,{waitUntil:'domcontentloaded'}); await page.waitForFunction(() => document.getElementById('operatorRole').textContent === 'Editor');
    await page.locator('[data-tab="publisher"]').click();
    assert.equal(await page.locator('#publishForm button[type="submit"]').isDisabled(),true);
    assert.equal(await page.locator('#restoreReleaseButton').isDisabled(),true);
  });
  await t.test('query console executes structured queries and visual builder syncs to script editor', async () => {
    state.role = 'admin';
    await page.locator('.nav-item[data-tab="query"]').click();
    await page.waitForSelector('#tab-query.active');
    const inputVal = await page.locator('#queryScriptInput').inputValue();
    assert.ok(inputVal.length > 0);
    
    await page.locator('#btnRunQuery').click();
    await page.waitForSelector('#queryResultsOutput pre');
    assert.ok((await page.locator('#queryStatusText').textContent()).includes('Query successful'));
    
    // Test visual builder Sync to Script
    await page.locator('#qbCollection').selectOption('scriptures');
    await page.locator('.qb-header-actions button').click();
    const syncedVal = await page.locator('#queryScriptInput').inputValue();
    assert.ok(syncedVal.includes('"collection": "scriptures"'));
  });

  await t.test('staged commit mode holds changes until batch commit is triggered', async () => {
    await page.evaluate(() => StagingManager.setMode('staged'));
    assert.equal(await page.evaluate(() => StagingManager.isStagingEnabled()), true);

    await page.evaluate(() => openCollection('concepts'));
    await page.locator('#databaseRows .record-title').first().click();
    await page.waitForSelector('#tab-record-editor.active');
    await page.locator('#record-titleEnglish').fill('Staged Concept Update');
    await page.locator('#recordForm button[type="submit"]').click();
    await page.waitForSelector('#tab-database.active');

    const stagedCount = await page.evaluate(() => StagingManager.getAll().length);
    assert.equal(stagedCount, 1);

    await page.evaluate(() => StagingManager.openModal());
    await page.waitForSelector('#stagedReviewModal:not(.hidden)');
    assert.ok((await page.locator('#stagedReviewList').textContent()).includes('Staged Concept Update'));

    page.once('dialog', dialog => dialog.accept());
    await page.locator('#commitAllBtn').click();
    await page.waitForSelector('#stagedReviewModal', { state: 'hidden' });
    assert.equal(await page.evaluate(() => StagingManager.getAll().length), 0);
    assert.equal(state.mutations.at(-1)?.data?.titleEnglish, 'Staged Concept Update');

    await page.evaluate(() => StagingManager.setMode('direct'));
  });

  await t.test('browser back and forward navigation updates view without leaving portal', async () => {
    // Ensure no unsaved-changes dialog will block browser history events
    await page.evaluate(() => { if (typeof editorDirty !== 'undefined') editorDirty = false; });

    await page.locator('[data-tab="dashboard"]').click();
    await page.waitForFunction(() => location.hash === '#dashboard');
    assert.equal(await page.evaluate(() => location.hash), '#dashboard');

    await page.locator('[data-tab="database"]').click();
    await page.waitForFunction(() => location.hash === '#database');
    assert.equal(await page.evaluate(() => location.hash), '#database');

    // Wait for internal navigation lock to clear before triggering browser history
    await page.waitForFunction(() => typeof AppRouter !== 'undefined', { timeout: 5000 }).catch(() => {});
    await page.waitForTimeout(100);

    await page.goBack();
    await page.waitForFunction(() => document.getElementById('tab-dashboard').classList.contains('active') && location.hash === '#dashboard', { timeout: 10000 });
    assert.equal(await page.evaluate(() => location.hash), '#dashboard');

    await page.waitForTimeout(100);
    await page.goForward();
    await page.waitForFunction(() => document.getElementById('tab-database').classList.contains('active') && location.hash === '#database', { timeout: 10000 });
    assert.equal(await page.evaluate(() => location.hash), '#database');
  });

  await t.test('database explorer allows direct editing of chapters and scriptures without parent context errors', async () => {
    await page.locator('[data-tab="database"]').click();
    await page.waitForSelector('#tab-database.active');
    
    // Select scripture in hierarchical tree to view chapters table
    await page.evaluate(() => selectDbScripture('gita'));
    await page.waitForFunction(() => document.getElementById('explorerTitle').textContent.includes('Bhagavad Gita — Chapters'));
    await page.waitForSelector('#databaseRows .record-title');

    // Click Edit on the first chapter row
    await page.locator('#databaseRows .text-button').first().click();
    await page.waitForSelector('#tab-chapter-editor.active');

    // Verify NO error banner was triggered
    const errorBanner = await page.locator('#notificationBanner.error');
    assert.equal(await errorBanner.count(), 0);

    // Verify back button text and functionality
    assert.equal(await page.locator('#tab-chapter-editor .back-btn').textContent(), '← Database');
    await page.locator('#tab-chapter-editor .back-btn').click();
    await page.waitForSelector('#tab-database.active');

    // Clean up state to prevent contamination across subsequent tests
    await page.evaluate(() => {
      if (typeof editorDirty !== 'undefined') editorDirty = false;
      if (typeof editorOrigin !== 'undefined') editorOrigin = 'library';
    });
  });

  await t.test('query console executes queries with comments, dry-run previews, and switches views', async () => {
    await page.locator('[data-tab="query"]').click();
    await page.waitForSelector('#tab-query.active');

    // Load template with comments
    await page.evaluate(() => QueryConsole.loadTemplate('verses_by_chapter'));
    const scriptVal = await page.locator('#queryScriptInput').inputValue();
    assert.ok(scriptVal.includes('// Find all verses'));

    // Test Dry-Run preview
    await page.locator('#tab-query button').filter({ hasText: 'Dry Run Preview' }).click();
    await page.waitForFunction(() => document.getElementById('queryStatusText')?.textContent.includes('DRY-RUN PREVIEW'));

    // Test Run Query
    await page.locator('#btnRunQuery').click();
    await page.waitForFunction(() => document.getElementById('queryStatusText')?.textContent.includes('Query successful'));

    // Test Table View Toggle
    await page.locator('#btnViewTable').click();
    await page.waitForSelector('#queryResultsOutput table');
    assert.ok(await page.locator('#queryResultsOutput table.data-table').isVisible());

    // Switch back to JSON view
    await page.locator('#btnViewJson').click();
    await page.waitForSelector('#queryResultsOutput pre');
    assert.ok(await page.locator('#queryResultsOutput pre.query-json-code').isVisible());
  });

  await t.test('query builder visual operations and script runner recognize updates, mutations, and dry runs', async () => {
    await page.locator('.nav-item[data-tab="query"]').click();
    await page.waitForSelector('#tab-query.active');

    // Verify visual builder and script console are visible
    assert.ok(await page.locator('.query-builder-panel').isVisible());
    assert.ok(await page.locator('.query-console-panel').isVisible());

    // Switch operation in visual builder to update
    await page.locator('#qbOperation').selectOption('update');
    assert.ok(await page.locator('#qbIdGroup').isVisible());
    assert.ok(await page.locator('#qbPayloadGroup').isVisible());

    // Switch back to query operation
    await page.locator('#qbOperation').selectOption('query');
    assert.ok(await page.locator('#qbFiltersGroup').isVisible());

    // Load update template in query runner
    await page.locator('#queryTemplateSelect').selectOption('update_verse_ne_hi');

    // Verify script content contains update action
    const scriptVal = await page.locator('#queryScriptInput').inputValue();
    assert.ok(scriptVal.includes('"action": "update"'));

    // Verify script detector recognized the mutation
    assert.ok((await page.locator('#scriptModeBadge').textContent()).includes('DATABASE UPDATE / MUTATION DETECTED'));
    assert.ok((await page.locator('#btnRunQuery').textContent()).includes('Execute Update on Database'));

    // Run Dry-Run Preview of update mutation
    await page.locator('#tab-query button').filter({ hasText: 'Dry Run Preview' }).click();
    await page.waitForFunction(() => document.getElementById('queryStatusText')?.textContent.includes('DRY-RUN PREVIEW'));
    assert.ok((await page.locator('#queryResultsOutput').textContent()).includes('"dryRun": true'));

    // Take screenshot of clean minimal Query Builder
    await page.evaluate(() => {
      window.scrollTo(0, 0);
      const main = document.querySelector('.main-content');
      if (main) main.scrollTop = 0;
    });
    await page.screenshot({ path: path.join(artifacts, 'query-builder-desktop.png') });
    await page.screenshot({ path: path.join(artifacts, 'query-builder-full.png'), fullPage: true });
  });

  assert.deepEqual(errors,[],'browser JavaScript errors');
});
