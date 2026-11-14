'use strict';
const express = require('express');
const path = require('node:path');
const { timingSafeEqual, randomUUID } = require('node:crypto');
const { FieldPath, FieldValue } = require('firebase-admin/firestore');
const { COLLECTIONS, DomainError, validId } = require('../backend/content_schema');
const { createContentStore } = require('./lib/content_store');
const { initializeFirebase } = require('./lib/firebase');

function createApp({ db, auth, admin, env = process.env, logger = console }) {
  const app = express();
  app.disable('x-powered-by');
  const store = createContentStore(db, admin);
  const localToken = env.ADMIN_LOCAL_TOKEN;
  if (env.NODE_ENV === 'production' && localToken) throw new Error('ADMIN_LOCAL_TOKEN is disabled in production. Use Firebase sessions.');
  if (localToken && localToken.length < 32) throw new Error('ADMIN_LOCAL_TOKEN must contain at least 32 characters.');
  const publicOrigin = env.ADMIN_ORIGIN || `http://localhost:${env.PORT || 3000}`;
  const secure = new URL(publicOrigin).protocol === 'https:';
  if (env.NODE_ENV === 'production' && !secure) throw new Error('ADMIN_ORIGIN must use HTTPS in production.');
  const localSessions = new Map();
  const attempts = new Map();
  const asyncRoute = fn => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);
  const isLoopback = req => ['127.0.0.1', '::1', '::ffff:127.0.0.1'].includes(req.socket.remoteAddress);
  const equal = (a, b) => typeof a === 'string' && typeof b === 'string' && Buffer.byteLength(a) === Buffer.byteLength(b) && timingSafeEqual(Buffer.from(a), Buffer.from(b));
  function cookie(req) {
    const value = (req.headers.cookie || '').split(';').map(s => s.trim()).find(s => s.startsWith('ad_session='));
    return value ? value.slice('ad_session='.length) : '';
  }
  function setCookie(res, value, age) {
    res.setHeader('Set-Cookie', `ad_session=${value}; HttpOnly; SameSite=Strict; Path=/; Max-Age=${age}${secure ? '; Secure' : ''}`);
  }
  app.use((req, res, next) => {
    req.requestId = randomUUID();
    res.set({ 'X-Request-Id': req.requestId, 'X-Content-Type-Options': 'nosniff', 'Referrer-Policy': 'no-referrer', 'X-Frame-Options': 'DENY', 'Cache-Control': 'no-store',
      'Content-Security-Policy': "default-src 'self'; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline' https://fonts.googleapis.com; font-src 'self' https://fonts.gstatic.com; img-src 'self' data:; connect-src 'self' https://identitytoolkit.googleapis.com; frame-ancestors 'none'; base-uri 'none'; form-action 'self'; object-src 'none'" });
    if (secure) res.setHeader('Strict-Transport-Security', 'max-age=31536000');
    if (req.path.startsWith('/api/') && !['GET', 'HEAD', 'OPTIONS'].includes(req.method)) {
      if (req.get('Origin') !== publicOrigin || req.get('X-Requested-With') !== 'AtmaDeepaAdmin') return res.status(403).json({ error: 'Same-origin admin request required.' });
    }
    next();
  });
  app.use(express.json({ limit: '750kb', strict: true }));
  app.get('/api/config', (req, res) => res.json({ apiKey: env.FIREBASE_WEB_API_KEY || null, localLoginEnabled: !!localToken && isLoopback(req) }));
  app.post('/api/session', asyncRoute(async (req, res) => {
    const now = Date.now(), ip = req.socket.remoteAddress;
    for (const [key, entry] of attempts) if (entry.until < now) attempts.delete(key);
    const rate = attempts.get(ip) || { count: 0, until: now + 60000 };
    if (++rate.count > 10) return res.status(429).json({ error: 'Too many login attempts. Try again in one minute.' });
    attempts.set(ip, rate);
    if (isLoopback(req) && localToken && equal(req.body.localToken, localToken)) {
      for (const [key, expiry] of localSessions) if (expiry < now) localSessions.delete(key);
      const session = randomUUID();
      localSessions.set(session, now + 3600000);
      setCookie(res, session, 3600);
      return res.json({ success: true });
    }
    if (typeof req.body.idToken !== 'string') throw new DomainError(401, 'Valid administrator credentials required.');
    let decoded;
    try { decoded = await auth.verifyIdToken(req.body.idToken, true); } catch { throw new DomainError(401, 'Invalid or revoked sign-in.'); }
    if (!['editor', 'publisher', 'admin'].includes(decoded.role)) throw new DomainError(403, 'Editorial role required.');
    if (Date.now() / 1000 - decoded.auth_time > 300) throw new DomainError(401, 'Sign in again to start an admin session.');
    const session = await auth.createSessionCookie(req.body.idToken, { expiresIn: 3600000 });
    setCookie(res, session, 3600);
    res.json({ success: true });
  }));
  app.use('/api', asyncRoute(async (req, res, next) => {
    const session = cookie(req);
    if (localToken && isLoopback(req) && localSessions.get(session) > Date.now()) req.actor = { uid: 'local-operator', role: 'admin' };
    else {
      try { req.actor = await auth.verifySessionCookie(session, true); }
      catch { throw new DomainError(401, 'Sign in to the admin portal.'); }
    }
    if (!['editor', 'publisher', 'admin'].includes(req.actor.role)) throw new DomainError(403, 'Editorial role required.');
    if (!['GET', 'HEAD'].includes(req.method) && req.path.startsWith('/releases/') && !['publisher', 'admin'].includes(req.actor.role)) throw new DomainError(403, 'Publishing role required.');
    next();
  }));
  app.get('/api/session', (req, res) => res.json({ uid: req.actor.uid, role: req.actor.role }));
  app.delete('/api/session', (req, res) => {
    localSessions.delete(cookie(req)); setCookie(res, '', 0); res.json({ success: true });
  });
  app.get('/api/stats', asyncRoute(async (req, res) => {
    const counts = await Promise.all(COLLECTIONS.map(c => db.collection(c).count().get()));
    const latest = await db.doc('content_releases/latest').get();
    const data = latest.data() || {};
    res.json({ scripturesCount: counts[0].data().count, chaptersCount: counts[1].data().count, versesCount: counts[2].data().count, dictionaryCount: counts[3].data().count, conceptsCount: counts[4].data().count, faqsCount: counts[5].data().count, canonCount: counts[6].data().count, latestVersion: data.version || null, lastPublished: data.published_at?.toDate?.().toISOString() || null });
  }));
  app.get('/api/audit', asyncRoute(async (req, res) => res.json(await store.audit())));
  app.post('/api/reviews/:collection/:id', asyncRoute(async (req, res) => {
    if (!['publisher', 'admin'].includes(req.actor.role)) throw new DomainError(403, 'Reviewer role required.');
    if (!COLLECTIONS.includes(req.params.collection) || !['en', 'hi', 'ne'].includes(req.body.locale)) throw new DomainError(400, 'Unknown collection or locale.');
    const ref = await db.collection(req.params.collection).doc(validId(req.params.id)).get();
    if (!ref.exists || !ref.data().translations?.[req.body.locale]) throw new DomainError(404, 'Translation not found.');
    res.json(await store.mutate(req.params.collection, req.params.id, { translations: { [req.body.locale]: { reviewStatus: 'reviewed' } } }, req.body.expectedRevision, req.actor, false, true));
  }));
  for (const collection of COLLECTIONS) {
    app.get(`/api/${collection}`, asyncRoute(async (req, res) => {
      let query = db.collection(collection);
      if (req.query.scriptureId) query = query.where('scriptureId', '==', validId(req.query.scriptureId));
      if (req.query.chapterNumber) {
        const number = Number(req.query.chapterNumber);
        if (!Number.isSafeInteger(number) || number < 1) throw new DomainError(400, 'Invalid chapter number.');
        query = query.where('chapterNumber', '==', number);
      }
      const limit = Number(req.query.limit || 200);
      if (!Number.isSafeInteger(limit) || limit < 1 || limit > 500) throw new DomainError(400, 'Limit must be between 1 and 500.');
      if (req.query.page && req.query.page !== '1') throw new DomainError(400, 'Use the after cursor for pagination.');
      query = query.orderBy(FieldPath.documentId());
      if (req.query.after) query = query.startAfter(validId(req.query.after));
      const snap = await query.limit(limit + 1).get();
      const page = snap.docs.slice(0, limit);
      res.setHeader('X-Next-Cursor', snap.size > limit ? page.at(-1).id : '');
      let rows = page.map(d => ({ ...d.data(), id: d.id, revision: d.data().revision || 0 })).filter(r => !r.isDeleted);
      if (req.query.search) {
        const search = String(req.query.search).toLocaleLowerCase();
        rows = rows.filter(r => JSON.stringify(r).toLocaleLowerCase().includes(search));
      }
      if (req.query.category) rows = rows.filter(r => r.category === req.query.category);
      res.json(rows);
    }));
    app.get(`/api/${collection}/:id`, asyncRoute(async (req, res) => {
      const record = await db.collection(collection).doc(validId(req.params.id)).get();
      if (!record.exists) throw new DomainError(404, 'Record not found.');
      res.json({ ...record.data(), id: record.id, revision: record.data().revision || 0 });
    }));
    app.post(`/api/${collection}`, asyncRoute(async (req, res) => {
      const { id, expectedRevision, ...input } = req.body;
      res.json(await store.mutate(collection, id, input, expectedRevision, req.actor));
    }));
    app.delete(`/api/${collection}/:id`, asyncRoute(async (req, res) => {
      res.json(await store.mutate(collection, req.params.id, {}, req.body.expectedRevision, req.actor, true));
    }));
  }
  app.post('/api/releases/publish', asyncRoute(async (req, res) => res.json(await store.publish(req.body, req.actor))));
  app.post('/api/releases/rollback', asyncRoute(async (req, res) => res.json(await store.rollback(req.body.version, req.actor))));
  app.post('/api/batch-commit', asyncRoute(async (req, res) => {
    const changes = Array.isArray(req.body.changes) ? req.body.changes : [];
    if (!changes.length) throw new DomainError(400, 'No changes provided for batch commit.');
    if (changes.length > 100) throw new DomainError(400, 'Batch size exceeds maximum limit of 100 changes.');
    const results = [];
    for (const change of changes) {
      const { collection, id, action, data = {}, expectedRevision = 0 } = change;
      if (!COLLECTIONS.includes(collection)) throw new DomainError(400, `Unknown collection: ${collection}`);
      validId(id);
      const isDelete = action === 'delete' || action === 'DELETE';
      const resMutation = await store.mutate(collection, id, isDelete ? {} : data, expectedRevision, req.actor, isDelete);
      results.push({ id, collection, action, success: true, revision: resMutation.revision });
    }
    res.json({ success: true, count: results.length, results });
  }));
  app.post('/api/query/run', asyncRoute(async (req, res) => {
    const startTime = Date.now();
    const { script, mode = 'query', dryRun = false } = req.body;
    if (!script || typeof script !== 'string') throw new DomainError(400, 'Script text is required.');
    let parsedJson = null;
    try {
      const cleanJson = script.replace(/\/\/.*$/gm, '').replace(/\/\*[\s\S]*?\*\//g, '').trim();
      parsedJson = JSON.parse(cleanJson);
    } catch {}
    let rows = [];

    if (parsedJson && parsedJson.collection) {
      if (!COLLECTIONS.includes(parsedJson.collection)) throw new DomainError(400, `Unknown collection: ${parsedJson.collection}`);
      const action = String(parsedJson.action || parsedJson.operation || 'query').toLowerCase();
      const colRef = db.collection(parsedJson.collection);

      // 1. UPDATE / PATCH ACTION
      if (action === 'update' || action === 'patch') {
        const updateData = parsedJson.data || {};
        if (typeof updateData !== 'object' || Array.isArray(updateData)) {
          throw new DomainError(400, 'Update "data" payload must be an object.');
        }
        if (parsedJson.id) {
          const docRef = colRef.doc(parsedJson.id);
          const docSnap = await docRef.get();
          if (!docSnap.exists) throw new DomainError(404, `Document "${parsedJson.id}" not found in ${parsedJson.collection}.`);
          const before = { id: docSnap.id, ...docSnap.data() };
          if (dryRun) {
            return res.json({
              success: true,
              dryRun: true,
              action: 'update',
              collection: parsedJson.collection,
              id: parsedJson.id,
              before,
              patch: updateData,
              message: `[Dry Run Preview] Document "${parsedJson.id}" would be updated with specified fields. No changes made.`,
              executionTimeMs: Date.now() - startTime
            });
          }
          const payload = {
            ...updateData,
            updatedAt: FieldValue.serverTimestamp(),
            lastModifiedBy: req.actor?.email || 'admin'
          };
          await docRef.set(payload, { merge: true });
          const afterSnap = await docRef.get();
          const updatedDoc = { id: parsedJson.id, ...afterSnap.data() };
          return res.json({
            success: true,
            action: 'update',
            collection: parsedJson.collection,
            id: parsedJson.id,
            count: 1,
            result: [updatedDoc],
            rows: [updatedDoc],
            message: `Successfully updated document "${parsedJson.id}" in ${parsedJson.collection}.`,
            executionTimeMs: Date.now() - startTime
          });
        } else if (Array.isArray(parsedJson.where) && parsedJson.where.length > 0) {
          let q = colRef;
          for (const [field, op, val] of parsedJson.where) {
            q = q.where(field, op, val);
          }
          const snap = await q.limit(100).get();
          const targetDocs = snap.docs.filter(d => !d.data().isDeleted);
          if (dryRun) {
            return res.json({
              success: true,
              dryRun: true,
              action: 'batchUpdate',
              collection: parsedJson.collection,
              matchedCount: targetDocs.length,
              affectedIds: targetDocs.map(d => d.id),
              patch: updateData,
              message: `[Dry Run Preview] ${targetDocs.length} matching document(s) would be updated. No changes made.`,
              executionTimeMs: Date.now() - startTime
            });
          }
          const batch = db.batch();
          for (const doc of targetDocs) {
            batch.set(doc.ref, {
              ...updateData,
              updatedAt: FieldValue.serverTimestamp(),
              lastModifiedBy: req.actor?.email || 'admin'
            }, { merge: true });
          }
          await batch.commit();
          return res.json({
            success: true,
            action: 'batchUpdate',
            collection: parsedJson.collection,
            count: targetDocs.length,
            affectedIds: targetDocs.map(d => d.id),
            message: `Successfully batch updated ${targetDocs.length} document(s) in ${parsedJson.collection}.`,
            executionTimeMs: Date.now() - startTime
          });
        } else {
          throw new DomainError(400, 'Update requires an "id" or a "where" filter condition array.');
        }
      }

      // 2. INSERT / CREATE ACTION
      if (action === 'insert' || action === 'add' || action === 'create') {
        const insertData = parsedJson.data || {};
        if (typeof insertData !== 'object' || Array.isArray(insertData)) {
          throw new DomainError(400, 'Insert "data" payload must be an object.');
        }
        const docId = parsedJson.id || insertData.id || colRef.doc().id;
        const docRef = colRef.doc(docId);
        if (dryRun) {
          return res.json({
            success: true,
            dryRun: true,
            action: 'insert',
            collection: parsedJson.collection,
            id: docId,
            simulatedRecord: { id: docId, ...insertData },
            message: `[Dry Run Preview] New document with ID "${docId}" would be inserted into ${parsedJson.collection}. No changes made.`,
            executionTimeMs: Date.now() - startTime
          });
        }
        const payload = {
          ...insertData,
          id: docId,
          isDeleted: false,
          createdAt: FieldValue.serverTimestamp(),
          updatedAt: FieldValue.serverTimestamp(),
          createdBy: req.actor?.email || 'admin'
        };
        await docRef.set(payload, { merge: true });
        const createdSnap = await docRef.get();
        const createdDoc = { id: docId, ...createdSnap.data() };
        return res.json({
          success: true,
          action: 'insert',
          collection: parsedJson.collection,
          id: docId,
          count: 1,
          result: [createdDoc],
          rows: [createdDoc],
          message: `Successfully created document "${docId}" in ${parsedJson.collection}.`,
          executionTimeMs: Date.now() - startTime
        });
      }

      // 3. DELETE / REMOVE ACTION
      if (action === 'delete' || action === 'remove') {
        if (!parsedJson.id) throw new DomainError(400, 'Delete requires a document "id".');
        const docRef = colRef.doc(parsedJson.id);
        const docSnap = await docRef.get();
        if (!docSnap.exists) throw new DomainError(404, `Document "${parsedJson.id}" not found in ${parsedJson.collection}.`);
        const soft = parsedJson.soft !== false;
        if (dryRun) {
          return res.json({
            success: true,
            dryRun: true,
            action: 'delete',
            collection: parsedJson.collection,
            id: parsedJson.id,
            mode: soft ? 'soft-delete (isDeleted: true)' : 'permanent deletion',
            message: `[Dry Run Preview] Document "${parsedJson.id}" in ${parsedJson.collection} would be ${soft ? 'soft-deleted' : 'permanently deleted'}. No changes made.`,
            executionTimeMs: Date.now() - startTime
          });
        }
        if (soft) {
          await docRef.set({ isDeleted: true, updatedAt: FieldValue.serverTimestamp(), deletedBy: req.actor?.email || 'admin' }, { merge: true });
        } else {
          await docRef.delete();
        }
        return res.json({
          success: true,
          action: 'delete',
          collection: parsedJson.collection,
          id: parsedJson.id,
          count: 1,
          message: `Successfully ${soft ? 'soft-deleted' : 'permanently deleted'} document "${parsedJson.id}" from ${parsedJson.collection}.`,
          executionTimeMs: Date.now() - startTime
        });
      }

      // 4. READ QUERY ACTION (Default)
      let q = colRef;
      if (Array.isArray(parsedJson.where)) {
        for (const [field, op, val] of parsedJson.where) {
          q = q.where(field, op, val);
        }
      }
      if (parsedJson.orderBy) q = q.orderBy(parsedJson.orderBy);
      const limit = Math.min(Number(parsedJson.limit || 50), 200);
      const snap = await q.limit(limit).get();
      rows = snap.docs.map(d => ({ ...d.data(), id: d.id })).filter(r => !r.isDeleted);
      if (parsedJson.search) {
        const s = String(parsedJson.search).toLowerCase();
        rows = rows.filter(r => JSON.stringify(r).toLowerCase().includes(s));
      }
      return res.json({ success: true, count: rows.length, rows, executionTimeMs: Date.now() - startTime });
    }

    // JAVASCRIPT ASYNC RUNNER
    const AsyncFunction = Object.getPrototypeOf(async function(){}).constructor;
    const runner = new AsyncFunction('db', 'store', 'FieldPath', 'FieldValue', 'COLLECTIONS', 'actor', 'mode', 'dryRun', script);
    const result = await runner(db, store, FieldPath, FieldValue, COLLECTIONS, req.actor, mode, dryRun);
    if (Array.isArray(result)) rows = result;
    else if (result && typeof result === 'object' && result.docs) rows = result.docs.map(d => ({ ...d.data(), id: d.id }));
    else rows = result;
    res.json({ success: true, count: Array.isArray(rows) ? rows.length : (rows ? 1 : 0), result: rows, rows, executionTimeMs: Date.now() - startTime });
  }));
  app.post('/api/ai/query-assist', asyncRoute(async (req, res) => {
    const { prompt } = req.body;
    if (!prompt || typeof prompt !== 'string') throw new DomainError(400, 'Prompt description is required.');
    const apiKey = env.GEMINI_API_KEY || process.env.GEMINI_API_KEY;
    if (!apiKey) {
      return res.json({
        success: true,
        script: `{\n  "collection": "verses",\n  "where": [\n    ["chapterNumber", "==", 1]\n  ],\n  "limit": 20\n}`,
        explanation: 'Default query template for: ' + prompt,
        type: 'query'
      });
    }
    const systemPrompt = `You are an expert database script generator for AtmaDeepa, an Advaita Vedanta scripture platform.
Database collections available in Firestore:
- 'scriptures': titleSanskrit, titleEnglish, category (UPANISHADS, BHAGAVAD_GITA, BRAHMA_SUTRAS, PRAKARANA_GRANTHAS), vedaOrigin, summary, centralTheme, totalChapters, totalVerses, sortOrder
- 'chapters': scriptureId, chapterNumber, titleSanskrit, titleEnglish, summary, verseCount
- 'verses': scriptureId, chapterNumber, verseNumber, reference, sanskritVerse, transliteration, anvaya, asItIsMeaning, vedanticExplanation, contemplationQuestion, isMahavakya, mahavakyaText, wordBreakdown, translations (en, ne, hi)
- 'dictionary': sanskritWord, transliteration, grammaticalCategory, rootAndBreakdown, literalMeaning, vedanticMeaning, classicalAnalogy, category
- 'concepts': titleSanskrit, titleEnglish, subtitle, coreDefinition, analogy, deepExplanation, practicalInsight, relatedVerseIds
- 'faqs': category, questionEnglish, questionNepali, questionHindi, quickAnswerEnglish, quickAnswerNepali, quickAnswerHindi, primaryVerseId
- 'canon': number, nameSanskrit, nameEnglish, veda, isMajorOrAvailable

You can output:
1. A Declarative JSON Query:
{
  "action": "query",
  "collection": "verses",
  "where": [["chapterNumber", "==", 1]],
  "search": "keyword",
  "limit": 50
}
2. A Declarative JSON Update:
{
  "action": "update",
  "collection": "verses",
  "id": "kapil_1_1",
  "data": {
    "translations": {
      "ne": { "meaning": "नेपाली अर्थ...", "commentary": "नेपाली भाष्य..." }
    }
  }
}
3. A Declarative JSON Insert:
{
  "action": "insert",
  "collection": "scriptures",
  "id": "kapil",
  "data": {
    "titleEnglish": "Kapil Upanishad",
    "titleSanskrit": "कपिलोपनिषत्",
    "category": "UPANISHADS",
    "totalChapters": 1,
    "totalVerses": 1
  }
}
4. An async JavaScript Script for complex operations or batching:
const snap = await db.collection('verses').where('scriptureId', '==', 'gita').limit(25).get();
return snap.docs.map(d => ({ id: d.id, ...d.data() }));

Return ONLY a valid JSON object with keys:
{
  "script": "<JSON or JS code>",
  "explanation": "<short clear explanation of what this script does>",
  "type": "query" | "mutation"
}`;
    try {
      const response = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/gemini-3.8-flash:generateContent?key=${apiKey}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          contents: [{ parts: [{ text: `${systemPrompt}\n\nUser Request: ${prompt}` }] }],
          generationConfig: { responseMimeType: 'application/json', temperature: 0.2 }
        })
      });
      const data = await response.json();
      const rawText = data.candidates?.[0]?.content?.parts?.[0]?.text;
      if (!rawText) throw new Error('No AI response received.');
      const parsed = JSON.parse(rawText);
      res.json({ success: true, ...parsed });
    } catch (err) {
      res.json({
        success: true,
        script: `{\n  "collection": "verses",\n  "search": "${prompt.replace(/["\\]/g, '')}",\n  "limit": 25\n}`,
        explanation: 'Auto-generated fallback query: ' + err.message,
        type: 'query'
      });
    }
  }));
  app.post('/api/script/run', (req, res) => res.status(410).json({ error: 'Web script execution was removed. Use the reviewed operator CLI or /api/query/run.' }));
  app.use('/api', (req, res) => res.status(404).json({ error: 'API route not found.' }));
  app.use(express.static(path.join(__dirname, 'public'), { etag: false }));
  app.use((error, req, res, next) => {
    const status = error.status || (error.type === 'entity.too.large' ? 413 : 500);
    if (status >= 500) logger.error({ requestId: req.requestId, code: error.code, message: error.message });
    res.status(status).json({ error: status < 500 ? error.message : 'Database operation failed. Check the server log with this request ID.', requestId: req.requestId });
  });
  return app;
}
if (require.main === module) {
  // Keep direct Node startup consistent with npm start. Hosting can supply
  // environment variables without a local .env file; existing values win.
  try { process.loadEnvFile(path.join(__dirname, '.env')); }
  catch (error) { if (error.code !== 'ENOENT') throw error; }
  const app = createApp(initializeFirebase());
  const host = process.env.HOST || '127.0.0.1';
  app.listen(process.env.PORT || 3000, host, () => console.log(`Admin portal listening on ${host}:${process.env.PORT || 3000}`));
}
module.exports = { createApp };
