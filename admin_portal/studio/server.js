'use strict';

const express = require('express');
const path = require('node:path');
const { StudioStore, CLOUD_COVERS_DIR } = require('./store');
const firebaseSync = require('./firebase_sync');
const aiBot = require('./ai_bot');
const schemaMeta = require('./schema_meta');
const vagdhenuTts = require('./vagdhenu_tts');

const PORT = Number(process.env.STUDIO_PORT || process.env.PORT || 3456);
const HOST = '127.0.0.1';

function createApp(options = {}) {
  const app = express();
  const store = new StudioStore(options);

  app.use(express.json({ limit: '60mb' }));
  app.use('/covers', express.static(CLOUD_COVERS_DIR));
  app.use('/cloud_data', express.static(path.join(__dirname, '../../cloud_data')));
  app.use(express.static(path.join(__dirname, '../public_studio')));

  const wrap = fn => async (req, res) => {
    try {
      const data = await fn(req, res);
      if (!res.headersSent) res.json(data);
    } catch (err) {
      const status = err.status || 400;
      res.status(status).json({ error: err.message || 'Operation failed.' });
    }
  };

  // ---- Workspace, Dashboard & Tree ----
  app.get('/api/dashboard', wrap(async () => {
    const [stats, assetsInfo] = await Promise.all([
      Promise.resolve(store.getDashboardStats()),
      firebaseSync.listAssets(store, { folder: 'all' }),
    ]);
    const audit = store.audit();
    return {
      ...stats,
      audit: { ok: audit.ok, errorCount: audit.errorCount, warningCount: audit.warningCount },
      assets: {
        total: assetsInfo.foldersCount?.all || 0,
        covers: assetsInfo.foldersCount?.covers || 0,
        audio: assetsInfo.foldersCount?.audio || 0,
        pendingPushCount: assetsInfo.pendingPushCount || 0,
        missingCovers: assetsInfo.missingCovers || [],
      },
    };
  }));
  app.get('/api/tree', wrap(() => store.getTree()));
  app.get('/api/summary', wrap(() => store.getSummary()));
  app.get('/api/search', wrap(req => ({ results: store.searchAll(req.query.q || '') })));
  app.get('/api/audit', wrap(() => store.audit()));
  app.get('/api/backups', wrap(() => ({ backups: store.listBackups(), history: store.getHistoryState() })));
  app.get('/api/history', wrap(() => store.getHistoryState()));
  app.post('/api/undo', wrap(req => (req.body?.name ? store.restoreBackup(req.body.name) : store.undo())));
  app.post('/api/redo', wrap(() => store.redo()));

  // ---- Database Schema, ER Graph & Live Table Explorer ----
  app.get('/api/schema', wrap(() => schemaMeta.getDatabaseSchemaSnapshot(store)));
  app.get('/api/table/:name', wrap(req => schemaMeta.queryTableRows(store, req.params.name, {
    q: req.query.q || '',
    filterField: req.query.filterField || '',
    filterVal: req.query.filterVal || '',
    page: req.query.page || 1,
    pageSize: req.query.pageSize || 50,
    sortBy: req.query.sortBy || '',
    sortDir: req.query.sortDir || 'asc',
  })));

  // ---- Categories ----
  app.post('/api/categories', wrap(req => store.upsertCategory(req.body)));
  app.delete('/api/categories/:code', wrap(req => store.deleteCategory(req.params.code)));

  // ---- Scriptures ----
  app.get('/api/scriptures/:id', wrap(req => {
    const sc = store.getScripture(req.params.id);
    if (!sc) { const e = new Error('Scripture not found.'); e.status = 404; throw e; }
    return sc;
  }));
  app.post('/api/scriptures', wrap(req => store.upsertScripture(req.body)));
  app.delete('/api/scriptures/:id', wrap(req => store.deleteScripture(req.params.id)));
  app.post('/api/scriptures/:id/cover', wrap(req => {
    const res = store.saveCoverImage(req.params.id, req.body?.dataUrl, req.body?.filename);
    res.manifest = firebaseSync.rebuildAssetManifest();
    return res;
  }));

  // ---- Chapters ----
  app.get('/api/chapters/:id', wrap(req => {
    const ch = store.getChapter(req.params.id);
    if (!ch) { const e = new Error('Chapter not found.'); e.status = 404; throw e; }
    return ch;
  }));
  app.post('/api/chapters', wrap(req => store.upsertChapter(req.body)));
  app.post('/api/chapters/insert', wrap(req => store.insertSection(req.body || {})));
  app.post('/api/chapters/:id/move', wrap(req => store.moveChapter(req.params.id, req.body?.direction)));
  app.delete('/api/chapters/:id', wrap(req => store.deleteChapter(req.params.id)));

  // ---- Verses & Bulk Paste & CSV ----
  app.get('/api/verses/:id', wrap(req => {
    const v = store.getVerse(req.params.id);
    if (!v) { const e = new Error('Verse not found.'); e.status = 404; throw e; }
    return v;
  }));
  app.post('/api/verses', wrap(req => store.upsertVerse(req.body)));
  app.post('/api/verses/:id/move', wrap(req => store.moveVerse(req.params.id, req.body?.direction)));
  app.delete('/api/verses/:id', wrap(req => store.deleteVerse(req.params.id)));
  app.post('/api/verses/bulk-paste', wrap(req => store.bulkPasteVerses(req.body)));

  // Bulk delete content units (verses/reading_blocks/vidhi_steps/chapters) or knowledge/calendar records
  // Body: { scriptureId?, chapterNumber?, collection?, category?, filterQuery?, ids?, deleteAll? }
  app.post('/api/bulk-delete', wrap(req => store.bulkDeleteRecords(req.body || {})));

  // ---- Direct Reading Blocks & Vidhi Steps ----
  app.get('/api/reading-blocks/:id', wrap(req => {
    const b = store.getReadingBlock(req.params.id);
    if (!b) { const e = new Error('Reading block not found.'); e.status = 404; throw e; }
    return b;
  }));
  app.post('/api/reading-blocks', wrap(req => store.upsertReadingBlock(req.body)));
  app.delete('/api/reading-blocks/:id', wrap(req => store.deleteReadingBlock(req.params.id)));
  app.post('/api/reading-blocks/bulk-paste', wrap(req => store.bulkPasteReadingBlocks(req.body)));

  app.get('/api/vidhi-steps/:id', wrap(req => {
    const st = store.getVidhiStep(req.params.id);
    if (!st) { const e = new Error('Vidhi step not found.'); e.status = 404; throw e; }
    return st;
  }));
  app.post('/api/vidhi-steps', wrap(req => store.upsertVidhiStep(req.body)));
  app.delete('/api/vidhi-steps/:id', wrap(req => store.deleteVidhiStep(req.params.id)));

  app.get('/api/csv/export', wrap((req, res) => {
    const csv = store.exportVersesCsv({
      scriptureId: req.query.scriptureId,
      chapterNumber: req.query.chapterNumber ? Number(req.query.chapterNumber) : undefined,
    });
    const fname = `${req.query.scriptureId || 'scripture'}${req.query.chapterNumber ? `_ch${req.query.chapterNumber}` : ''}.csv`;
    res.setHeader('Content-Type', 'text/csv; charset=utf-8');
    res.setHeader('Content-Disposition', `attachment; filename="${fname}"`);
    res.send(csv);
  }));
  app.post('/api/csv/import', wrap(req => store.importVersesCsv(req.body)));

  // ---- Other Collections (dictionary, concepts, faqs, canon) ----
  app.get('/api/collection/:name', wrap(req => ({
    items: store.listCollection(req.params.name, req.query.q || ''),
  })));
  app.post('/api/collection/:name', wrap(req => store.upsertGeneric(req.params.name, req.body)));
  app.delete('/api/collection/:name/:id', wrap(req => store.deleteGeneric(req.params.name, req.params.id)));

  // ---- AI Assistant Bot ----
  app.get('/api/ai/status', wrap(() => aiBot.getAiStatus()));
  app.post('/api/ai/config', wrap(req => aiBot.saveAiConfig(req.body || {})));
  app.post('/api/ai/prompt', wrap(req => aiBot.runNaturalLanguagePrompt(store, req.body || {})));
  app.post('/api/ai/autofill-form', wrap(req => aiBot.runFormAutoFill(store, req.body || {})));
  app.post('/api/ai/chapter-body', wrap(req => aiBot.runChapterBodyAi(store, req.body || {})));
  app.post('/api/ai/source-import', wrap(req => aiBot.runSourceTextImport(store, req.body || {})));
  app.post('/api/ai/generate-chapter-outlines', wrap(req => aiBot.generateChapterOutlines(store, req.body || {})));
  app.post('/api/ai/apply-chapter-outlines', wrap(req => {
    const { scriptureId, chapters } = req.body || {};
    return store.addGeneratedChapters(String(scriptureId || ''), chapters || []);
  }));
  app.post('/api/ai/apply', wrap(req => store.applyChangeset(req.body?.changeset || {}, req.body?.label || 'ai_apply')));
  app.post('/api/batch-update', wrap(req => store.applyChangeset(req.body?.changeset || {}, req.body?.label || 'batch_inline_edit')));
  app.get('/api/ai/jobs', wrap(() => ({ jobs: aiBot.listJobs() })));
  app.post('/api/ai/jobs', wrap(req => aiBot.startMultiChapterJob(store, req.body || {})));
  app.get('/api/ai/jobs/:id', wrap(req => {
    const job = aiBot.getJob(req.params.id);
    if (!job) { const e = new Error('Job not found.'); e.status = 404; throw e; }
    return job;
  }));
  app.post('/api/ai/jobs/:id/cancel', wrap(req => aiBot.cancelJob(req.params.id)));
  app.post('/api/ai/jobs/:id/pause', wrap(req => aiBot.pauseJob(req.params.id)));
  app.post('/api/ai/jobs/:id/resume', wrap(req => aiBot.resumeJob(req.params.id)));
  app.post('/api/ai/jobs/:id/retry', wrap(req => aiBot.retryJob(store, req.params.id)));
  app.post('/api/ai/agent/plan', wrap(req => aiBot.planAgentMission(store, req.body || {})));
  app.post('/api/ai/agent/run', wrap(req => aiBot.startAgentPipelineJob(store, req.body || {})));

  // ---- Firebase Sync, Asset Manager & Bundle Publish ----
  app.get('/api/assets', wrap(req => firebaseSync.listAssets(store, { folder: req.query.folder || 'all', q: req.query.q || '' })));
  app.post('/api/assets/upload', wrap(req => firebaseSync.saveAssetFile(store, req.body || {})));
  app.post('/api/assets/delete', wrap(req => firebaseSync.deleteAssetFile(store, req.body || {})));

  app.get('/api/cloud/status', wrap(() => firebaseSync.getCloudStatus(store)));
  app.post('/api/cloud/pull', wrap(req => firebaseSync.pullFromFirestore(store, { mode: req.body?.mode || 'merge' })));
  app.post('/api/cloud/push-delta', wrap(req => firebaseSync.pushDeltaToFirestore(store, {
    pushAssets: req.body?.pushAssets ?? 'if_media_changed',
  })));
  app.post('/api/cloud/export-bundle', wrap(() => firebaseSync.exportOfflineBundle(store)));
  app.post('/api/cloud/push-github', wrap(req => firebaseSync.pushAssetsToGitHub({ store, ...(req.body || {}) })));
  app.post('/api/cloud/publish-release', wrap(req => firebaseSync.publishFirestoreRelease(store, req.body || {})));

  // ---- Vagdhenu Vaani Sanskrit TTS Studio ----
  app.get('/api/vaani/status', wrap(() => vagdhenuTts.getServerStatus()));
  app.post('/api/vaani/server/start', wrap(() => vagdhenuTts.startVagdhenuServer()));
  app.post('/api/vaani/server/stop', wrap(() => vagdhenuTts.stopVagdhenuServer()));
  app.get('/api/vaani/coverage', wrap(req => vagdhenuTts.getVaaniCoverage(store, req.query.scriptureId || '')));
  app.post('/api/vaani/synthesize', wrap(req => vagdhenuTts.synthesizeAndOptionallySave(store, req.body || {})));
  app.delete('/api/vaani/audio/:scriptureId/:filename', wrap(req => vagdhenuTts.deleteAudioFile(store, req.params.scriptureId, req.params.filename)));
  app.get('/api/vaani/jobs', wrap(() => ({ jobs: vagdhenuTts.listVaaniJobs() })));
  app.post('/api/vaani/jobs', wrap(req => vagdhenuTts.startVaaniBatchJob(store, req.body || {})));
  app.get('/api/vaani/jobs/:id', wrap(req => {
    const job = vagdhenuTts.getVaaniJob(req.params.id);
    if (!job) { const e = new Error('Vaani job not found.'); e.status = 404; throw e; }
    return job;
  }));
  app.post('/api/vaani/jobs/:id/pause', wrap(req => vagdhenuTts.pauseVaaniJob(req.params.id)));
  app.post('/api/vaani/jobs/:id/resume', wrap(req => vagdhenuTts.resumeVaaniJob(req.params.id)));
  app.post('/api/vaani/jobs/:id/cancel', wrap(req => vagdhenuTts.cancelVaaniJob(req.params.id)));
  app.post('/api/vaani/jobs/:id/retry', wrap(req => vagdhenuTts.retryVaaniJob(store, req.params.id)));

  return { app, store };
}

if (require.main === module) {
  const { app, store } = createApp();
  const s = store.getSummary();
  app.listen(PORT, HOST, () => {
    console.log('==============================================================');
    console.log('  AtmaDeepa Scripture Studio (Local Desktop Mode)');
    console.log(`  URL: http://${HOST}:${PORT}`);
    console.log(`  Loaded: ${s.counts.scriptures} scriptures, ${s.counts.chapters} chapters, ${s.counts.verses} verses`);
    console.log('==============================================================');
  });
}

module.exports = { createApp };
