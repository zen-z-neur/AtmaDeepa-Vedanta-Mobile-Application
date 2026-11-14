'use strict';
// Isolated UI verification only. No Firebase initialization or live credentials.
const express = require('express');
const path = require('node:path');
const { COLLECTIONS, normalizeRecord, validateRecord, auditCorpus } = require('../../backend/content_schema');
const fixture = require('../../atmadeepa/assets/content/ui_fixture.json');

function createFixtureApp() {
  const app = express();
  const corpus = Object.fromEntries(COLLECTIONS.map(name => [name,fixture[name].map(row => ({...normalizeRecord(name,row),revision:3}))]));
  const state = { corpus, mutations:[], failSave:false, failStats:false, failRollback:false, role:'admin' };
  app.use(express.json());
  app.get('/api/config', (req,res) => res.json({localLoginEnabled:true}));
  app.get('/api/session', (req,res) => res.json({uid:'fixture-operator',role:state.role}));
  app.post('/api/session',(req,res) => res.json({success:true}));
  app.delete('/api/session',(req,res) => res.json({success:true}));
  app.get('/api/stats', (req,res) => {
    if (state.failStats) return res.status(503).json({error:'Database temporarily unavailable.'});
    res.json({...Object.fromEntries(COLLECTIONS.map(c => [`${c}Count`,corpus[c].length])),latestVersion:'1.2.0',lastPublished:'2026-10-18T06:30:00Z'});
  });
  app.get('/api/audit', (req,res) => { const {corpus:ignored,...report} = auditCorpus(corpus); res.json(report); });
  app.post('/api/releases/rollback',(req,res) => state.failRollback ? res.status(409).json({error:'Published release not found.'}) : res.json({success:true}));
  app.post('/api/releases/publish',(req,res) => res.json({success:true}));
  app.post('/api/batch-commit',(req,res) => {
    const changes = req.body.changes || [];
    try {
      for (const change of changes) {
        const rows = corpus[change.collection];
        const index = rows?.findIndex(row => row.id === change.id) ?? -1;
        const before = index >= 0 ? rows[index] : null;
        if (change.expectedRevision !== (before?.revision || 0)) throw new Error('Incorrect expected revision.');
        if (change.action === 'delete') {
          if (!before) throw new Error('Record not found.');
          before.isDeleted = true;
          before.revision++;
        } else {
          const {revision:ignored,...original} = before || {};
          const row = validateRecord(change.collection,{...original,...change.data,id:change.id});
          row.revision = change.expectedRevision + 1;
          if (index >= 0) rows[index] = row; else rows.push(row);
        }
        state.mutations.push(change);
      }
      res.json({success:true,count:changes.length});
    } catch (error) { res.status(400).json({error:error.message}); }
  });
  app.post('/api/query/run', async (req,res) => {
    const script = req.body.script || '';
    const dryRun = req.body.dryRun || false;
    let parsed = null;
    try {
      const cleanScript = script.replace(/\/\/.*$/gm, '').replace(/\/\*[\s\S]*?\*\//g, '').trim();
      parsed = JSON.parse(cleanScript);
    } catch {}
    const col = parsed?.collection || 'verses';
    const action = parsed?.action || 'query';
    let rows = (corpus[col] || []).filter(r => !r.isDeleted);

    if (action === 'update') {
      const idx = (corpus[col] || []).findIndex(r => r.id === parsed.id);
      if (idx >= 0 && !dryRun) {
        corpus[col][idx] = { ...corpus[col][idx], ...parsed.data };
      }
      return res.json({ success: true, count: 1, action: 'update', id: parsed.id, dryRun, executionTimeMs: 5 });
    }
    if (action === 'insert') {
      const docId = parsed.id || 'new_doc';
      if (!dryRun) {
        corpus[col].push({ id: docId, ...parsed.data });
      }
      return res.json({ success: true, count: 1, action: 'insert', id: docId, dryRun, executionTimeMs: 5 });
    }
    if (action === 'batchUpdate') {
      let targets = [...rows];
      if (Array.isArray(parsed?.where)) {
        for (const [field, op, val] of parsed.where) {
          if (op === '==' || op === '=') targets = targets.filter(r => r[field] === val);
          else if (op === '!=') targets = targets.filter(r => r[field] !== val);
        }
      }
      if (!dryRun) {
        for (const t of targets) {
          const idx = (corpus[col] || []).findIndex(r => r.id === t.id);
          if (idx >= 0) corpus[col][idx] = { ...corpus[col][idx], ...parsed.data };
        }
      }
      return res.json({ success: true, count: targets.length, action: 'batchUpdate', dryRun, executionTimeMs: 5 });
    }
    if (action === 'delete') {
      const idx = (corpus[col] || []).findIndex(r => r.id === parsed.id);
      if (idx >= 0 && !dryRun) {
        if (parsed.soft !== false) corpus[col][idx].isDeleted = true;
        else corpus[col].splice(idx, 1);
      }
      return res.json({ success: true, count: 1, action: 'delete', id: parsed.id, dryRun, executionTimeMs: 5 });
    }

    if (parsed && Array.isArray(parsed.where)) {
      for (const [field, op, val] of parsed.where) {
        if (op === '==' || op === '=') rows = rows.filter(r => r[field] === val);
        else if (op === '!=') rows = rows.filter(r => r[field] !== val);
        else if (op === '>') rows = rows.filter(r => r[field] > val);
        else if (op === '>=') rows = rows.filter(r => r[field] >= val);
        else if (op === '<') rows = rows.filter(r => r[field] < val);
        else if (op === '<=') rows = rows.filter(r => r[field] <= val);
        else if (op === 'array-contains') rows = rows.filter(r => Array.isArray(r[field]) && r[field].includes(val));
        else if (op === 'in') rows = rows.filter(r => Array.isArray(val) && val.includes(r[field]));
      }
    }

    if (parsed?.search) {
      const s = parsed.search.toLowerCase();
      rows = rows.filter(r => JSON.stringify(r).toLowerCase().includes(s));
    }
    res.json({success:true,dryRun:dryRun||undefined,count:rows.length,rows:rows.slice(0,50),executionTimeMs:5});
  });
  app.post('/api/ai/query-assist',(req,res) => {
    res.json({
      success:true,
      script:`{\n  "collection": "verses",\n  "search": "${(req.body.prompt || '').slice(0, 30)}",\n  "limit": 20\n}`,
      explanation:`Generated query based on prompt: ${req.body.prompt}`,
      type:'query'
    });
  });
  app.post('/api/reviews/verses/:id',(req,res) => {
    const verse = corpus.verses.find(row => row.id === req.params.id);
    if (verse.revision !== req.body.expectedRevision) return res.status(409).json({error:'This record changed. Reload it before saving.'});
    verse.translations[req.body.locale].reviewStatus = 'reviewed'; verse.revision++;
    res.json({success:true,id:verse.id,revision:verse.revision});
  });
  for (const collection of COLLECTIONS) {
    app.get(`/api/${collection}`, (req,res) => {
      let rows = corpus[collection].filter(row => !row.isDeleted);
      if (req.query.scriptureId) rows = rows.filter(row => row.scriptureId === req.query.scriptureId);
      if (req.query.chapterNumber) rows = rows.filter(row => row.chapterNumber === Number(req.query.chapterNumber));
      if (req.query.search) rows = rows.filter(row => JSON.stringify(row).toLowerCase().includes(req.query.search.toLowerCase()));
      rows = [...rows].sort((a,b) => a.id < b.id ? -1 : 1);
      if (req.query.after) rows = rows.filter(row => row.id > req.query.after);
      const limit = Number(req.query.limit || 200);
      res.set('X-Next-Cursor',rows.length > limit ? rows[limit-1].id : '');
      res.json(rows.slice(0,limit));
    });
    app.get(`/api/${collection}/:id`,(req,res) => {
      const row = corpus[collection].find(row => row.id === req.params.id);
      row ? res.json(row) : res.status(404).json({error:'Record not found.'});
    });
    app.delete(`/api/${collection}/:id`,(req,res) => {
      const row = corpus[collection].find(row => row.id === req.params.id);
      if (!row) return res.status(404).json({error:'Record not found.'});
      if (req.body.expectedRevision !== row.revision) return res.status(409).json({error:'Incorrect expected revision.'});
      row.isDeleted = true; row.revision++;
      res.json({success:true,id:row.id,revision:row.revision});
    });
    app.post(`/api/${collection}`, (req,res) => {
      state.mutations.push({collection,...req.body});
      if (state.failSave) return res.status(409).json({error:'This record changed. Reload it before saving.'});
      const {expectedRevision,...input} = req.body;
      const index = corpus[collection].findIndex(row => row.id === input.id);
      const before = corpus[collection][index];
      if (expectedRevision !== (before?.revision || 0)) return res.status(409).json({error:'Incorrect expected revision.'});
      try {
        const {revision:ignored,...original} = before || {};
        const row = validateRecord(collection,{...original,...input}); row.revision = expectedRevision + 1;
        if (index >= 0) corpus[collection][index] = row; else corpus[collection].push(row);
        res.json({success:true,id:input.id,revision:row.revision});
      } catch (error) { res.status(400).json({error:error.message}); }
    });
  }
  app.use(express.static(path.join(__dirname,'../public')));
  return { app,state };
}
if (require.main === module) {
  const {app} = createFixtureApp();
  app.listen(3101,'127.0.0.1',() => console.log('Isolated fixture preview: http://127.0.0.1:3101 (no live database)'));
}
module.exports = {createFixtureApp};
