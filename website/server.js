'use strict';
const express = require('express');
const path = require('node:path');
const { randomUUID, timingSafeEqual, createHash } = require('node:crypto');
const { FieldPath, FieldValue } = require('firebase-admin/firestore');
const { COLLECTIONS, FIELDS, REQUIRED, DomainError, validId, validateRecord, publicRecord, canonicalJson, auditCorpus } = require('./shared/content_schema');
const { createContentStore } = require('./lib/content_store');
const { initializeFirebase } = require('./lib/firebase');
const asyncRoute = fn => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);
const ROLES = ['editor', 'publisher', 'admin'];
const ROOTS = [...COLLECTIONS, 'content_releases', 'audit_logs', '_system', 'users', 'sanghaMembers', 'sanghaProfiles', 'sanghaPosts', 'sanghaReports', 'sanghaActivity'];

function createApp({ db, auth, admin, env = process.env, logger = console, fetchImpl = fetch }) {
  const app = express();
  app.disable('x-powered-by');
  const store = createContentStore(db, admin);
  const publicOrigin = env.ADMIN_ORIGIN || `http://localhost:${env.PORT || 3000}`;
  const secure = new URL(publicOrigin).protocol === 'https:';
  const localToken = env.ADMIN_LOCAL_TOKEN;
  if (env.NODE_ENV === 'production' && localToken) throw new Error('ADMIN_LOCAL_TOKEN is disabled in production.');
  if (env.NODE_ENV === 'production' && (!secure || !env.GCLOUD_PROJECT || !env.FIREBASE_WEB_API_KEY)) throw new Error('Production requires HTTPS, GCLOUD_PROJECT and FIREBASE_WEB_API_KEY.');
  if (localToken && localToken.length < 32) throw new Error('ADMIN_LOCAL_TOKEN requires at least 32 characters.');
  const sessions = new Map(), rates = new Map();
  const loopback = req => ['127.0.0.1', '::1', '::ffff:127.0.0.1'].includes(req.socket.remoteAddress);
  const cookie = req => (req.headers.cookie || '').split(';').map(s => s.trim()).find(s => s.startsWith('ad_session='))?.slice(11) || '';
  const setCookie = (res, value, age) => res.setHeader('Set-Cookie', `ad_session=${value}; HttpOnly; SameSite=Strict; Path=/; Max-Age=${age}${secure ? '; Secure' : ''}`);
  function throttle(key, max, ms = 60000) {
    const now = Date.now();
    for (const [id, entry] of rates) if (entry.until < now) rates.delete(id);
    const entry = rates.get(key) || { count: 0, until: now + ms };
    rates.set(key, entry);
    if (++entry.count > max) throw new DomainError(429, 'Too many requests. Please try again in a minute.');
  }
  app.use((req, res, next) => {
    req.requestId = randomUUID();
    res.set({ 'X-Request-Id': req.requestId, 'X-Content-Type-Options': 'nosniff', 'Referrer-Policy': 'strict-origin-when-cross-origin', 'X-Frame-Options': 'DENY',
      'Content-Security-Policy': `default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; font-src 'self'; img-src 'self' data: https:; connect-src 'self' https://*.googleapis.com https://*.firebaseio.com wss://*.firebaseio.com https://*.cloudfunctions.net https://*.run.app${env.GCLOUD_PROJECT?.startsWith('demo-') && env.FIRESTORE_EMULATOR_HOST ? ` http://${env.FIRESTORE_EMULATOR_HOST} ws://${env.FIRESTORE_EMULATOR_HOST} http://${env.FIREBASE_AUTH_EMULATOR_HOST}` : ''}; frame-src https://*.firebaseapp.com; frame-ancestors 'none'; base-uri 'self'; form-action 'self'; object-src 'none'` });
    if (secure) res.setHeader('Strict-Transport-Security', 'max-age=31536000');
    if (req.path.startsWith('/api/')) {
      res.setHeader('Cache-Control', 'no-store');
      if (!['GET', 'HEAD', 'OPTIONS'].includes(req.method) && (req.get('Origin') !== publicOrigin || req.get('X-Requested-With') !== 'AtmaDeepaAdmin')) return res.status(403).json({ error: 'Same-origin admin request required.' });
    }
    next();
  });
  app.use(express.json({ limit: '750kb', strict: true }));
  app.get('/health', (req, res) => res.json({ status: 'ok' }));
  let readiness, readinessUntil = 0;
  app.get('/ready', asyncRoute(async (req, res) => {
    res.setHeader('Cache-Control', 'no-store');
    if (!readiness || Date.now() >= readinessUntil) {
      readinessUntil = Date.now() + 5000;
      readiness = (async () => {
        let timer;
        try {
          await Promise.race([db.doc('_system/content').get(), new Promise((_, reject) => {
            timer = setTimeout(() => reject(new Error('Database readiness timeout')), 4000);
          })]);
          return true;
        } catch { return false; } finally { clearTimeout(timer); }
      })();
    }
    const ready = await readiness;
    res.status(ready ? 200 : 503).json({ status: ready ? 'ready' : 'unavailable' });
  }));
  app.get('/api/config', (req, res) => res.json({
    firebase: env.FIREBASE_WEB_API_KEY ? { apiKey: env.FIREBASE_WEB_API_KEY, projectId: env.GCLOUD_PROJECT, appId: env.FIREBASE_WEB_APP_ID || '', authDomain: `${env.GCLOUD_PROJECT}.firebaseapp.com` } : null,
    emulator: env.FIRESTORE_EMULATOR_HOST && env.GCLOUD_PROJECT?.startsWith('demo-') ? { firestore: env.FIRESTORE_EMULATOR_HOST, auth: env.FIREBASE_AUTH_EMULATOR_HOST } : null,
    localLoginEnabled: !!localToken && loopback(req), aiEnabled: !!env.AI_ENDPOINT, preview: env.GCLOUD_PROJECT?.startsWith('demo-') || false, server: true
  }));
  app.post('/api/ai', asyncRoute(async (req, res) => {
    if (!env.AI_ENDPOINT) throw new DomainError(503, 'Dipa is not connected yet. Scripture study and guided contemplation are available.');
    let user;
    try { user = await auth.verifyIdToken((req.get('Authorization') || '').replace(/^Bearer /, ''), true); } catch { throw new DomainError(401, 'Sign in to speak with Dipa.'); }
    throttle(`ai:${user.uid}`, 10);
    if (typeof req.body.prompt !== 'string' || !req.body.prompt.trim() || req.body.prompt.length > 4000) throw new DomainError(400, 'Write a question of up to 4,000 characters.');
    let result, data;
    try {
      result = await fetchImpl(env.AI_ENDPOINT, { method: 'POST', headers: { 'Content-Type': 'application/json', Authorization: req.get('Authorization') }, signal: AbortSignal.timeout(28000), body: JSON.stringify({ prompt: req.body.prompt, instruction: 'You are Dipa, a thoughtful Vedanta study companion. Explain clearly and compassionately. Distinguish scriptural quotations from your explanations. Never invent verse references. Encourage reflection and reading original sources.' }) });
      if (!result.ok) throw new DomainError(result.status === 429 ? 429 : 502, 'Dipa is temporarily unavailable. Please try again.');
      data = await result.json();
      if (typeof data?.text !== 'string' || !data.text.trim()) throw new DomainError(502, 'Dipa returned an empty response. Please try again.');
    } catch (error) {
      if (error instanceof DomainError) throw error;
      throw new DomainError(['TimeoutError', 'AbortError'].includes(error.name) ? 504 : 502, 'Dipa is temporarily unavailable. Please try again.');
    }
    res.json({ text: data.text });
  }));
  app.post('/api/session', asyncRoute(async (req, res) => {
    throttle(`login:${req.socket.remoteAddress}`, 10);
    const provided = req.body.localToken;
    if (loopback(req) && localToken && typeof provided === 'string' && Buffer.byteLength(provided) === Buffer.byteLength(localToken) && timingSafeEqual(Buffer.from(provided), Buffer.from(localToken))) {
      for (const [key, expiry] of sessions) if (expiry < Date.now()) sessions.delete(key);
      const value = randomUUID(); sessions.set(value, Date.now() + 3600000); setCookie(res, value, 3600);
      return res.json({ success: true });
    }
    let decoded;
    try { decoded = await auth.verifyIdToken(req.body.idToken, true); } catch { throw new DomainError(401, 'Invalid sign-in. Please sign in again.'); }
    if (!ROLES.includes(decoded.role)) throw new DomainError(403, 'This account does not have an editorial role.');
    if (!decoded.auth_time || Math.abs(Date.now() / 1000 - decoded.auth_time) > 300) throw new DomainError(401, 'Sign in again to start an admin session.');
    setCookie(res, await auth.createSessionCookie(req.body.idToken, { expiresIn: 3600000 }), 3600);
    res.json({ success: true });
  }));
  app.use('/api', asyncRoute(async (req, res, next) => {
    if (localToken && loopback(req) && sessions.get(cookie(req)) > Date.now()) req.actor = { uid: 'local-operator', role: 'admin' };
    else { try { req.actor = await auth.verifySessionCookie(cookie(req), true); } catch { throw new DomainError(401, 'Sign in to the admin workspace.'); } }
    if (!ROLES.includes(req.actor.role)) throw new DomainError(403, 'Editorial role required.');
    if (req.method !== 'GET' && (req.path.startsWith('/releases/') || req.path.startsWith('/reviews/')) && !['publisher', 'admin'].includes(req.actor.role)) throw new DomainError(403, 'Publishing role required.');
    next();
  }));
  const adminOnly = (req, res, next) => req.actor.role === 'admin' ? next() : next(new DomainError(403, 'Administrator role required.'));
  app.get('/api/session', (req, res) => res.json({ uid: req.actor.uid, role: req.actor.role }));
  app.delete('/api/session', (req, res) => { sessions.delete(cookie(req)); setCookie(res, '', 0); res.json({ success: true }); });
  app.get('/api/schema', (req, res) => res.json({ collections: COLLECTIONS, fields: FIELDS, required: REQUIRED }));
  app.get('/api/stats', asyncRoute(async (req, res) => {
    const counts = await Promise.all(COLLECTIONS.map(c => db.collection(c).count().get()));
    const latest = (await db.doc('content_releases/latest').get()).data();
    res.json({ counts: Object.fromEntries(COLLECTIONS.map((c, i) => [c, counts[i].data().count])), latestVersion: latest?.version || null });
  }));
  app.get('/api/audit', asyncRoute(async (req, res) => res.json(await store.audit())));
  app.get('/api/export', asyncRoute(async (req, res) => { res.attachment('atmadeepa-drafts.json').json(await store.readCorpus()); }));
  app.get('/api/releases', asyncRoute(async (req, res) => {
    const snap = await db.collection('content_releases').orderBy(FieldPath.documentId()).limit(200).get();
    res.json(snap.docs.filter(d => d.id !== 'latest').map(d => ({ ...d.data(), id: d.id })));
  }));
  app.post('/api/releases/publish', asyncRoute(async (req, res) => res.json(await store.publish(req.body, req.actor))));
  app.post('/api/releases/rollback', asyncRoute(async (req, res) => res.json(await store.rollback(req.body.version, req.actor))));
  app.post('/api/reviews/:collection/:id', asyncRoute(async (req, res) => {
    const { collection, id } = req.params;
    if (!COLLECTIONS.includes(collection) || !['en', 'hi', 'ne'].includes(req.body.locale)) throw new DomainError(400, 'Unknown collection or locale.');
    const ref = await db.collection(collection).doc(validId(id)).get();
    if (!ref.exists || !ref.data().translations?.[req.body.locale]) throw new DomainError(404, 'Translation not found.');
    res.json(await store.mutate(collection, id, { translations: { [req.body.locale]: { reviewStatus: 'reviewed' } } }, req.body.expectedRevision, req.actor, false, true));
  }));
  for (const collection of COLLECTIONS) {
    app.get(`/api/${collection}`, asyncRoute(async (req, res) => {
      let query = db.collection(collection);
      if (req.query.scriptureId) query = query.where('scriptureId', '==', validId(req.query.scriptureId));
      if (req.query.chapterNumber) {
        const n = Number(req.query.chapterNumber);
        if (!Number.isSafeInteger(n) || n < 1) throw new DomainError(400, 'Invalid chapter number.');
        query = query.where('chapterNumber', '==', n);
      }
      const limit = Number(req.query.limit || 200);
      if (!Number.isSafeInteger(limit) || limit < 1 || limit > 500) throw new DomainError(400, 'Limit must be between 1 and 500.');
      query = query.orderBy(FieldPath.documentId());
      if (req.query.after) query = query.startAfter(validId(req.query.after));
      const snap = await query.limit(limit + 1).get(), page = snap.docs.slice(0, limit);
      res.setHeader('X-Next-Cursor', snap.size > limit ? page.at(-1).id : '');
      let rows = page.map(d => ({ ...d.data(), id: d.id, revision: d.data().revision || 0 })).filter(r => req.query.deleted === 'true' || !r.isDeleted);
      if (req.query.search) rows = rows.filter(r => JSON.stringify(r).toLocaleLowerCase().includes(String(req.query.search).toLocaleLowerCase()));
      if (req.query.category) rows = rows.filter(r => r.category === req.query.category);
      res.json(rows);
    }));
    app.get(`/api/${collection}/:id`, asyncRoute(async (req, res) => {
      const snap = await db.collection(collection).doc(validId(req.params.id)).get();
      if (!snap.exists) throw new DomainError(404, 'Record not found.');
      res.json({ ...snap.data(), id: snap.id, revision: snap.data().revision || 0 });
    }));
    app.post(`/api/${collection}`, asyncRoute(async (req, res) => {
      const { id, expectedRevision, ...input } = req.body;
      res.json(await store.mutate(collection, id, input, expectedRevision, req.actor));
    }));
    app.delete(`/api/${collection}/:id`, asyncRoute(async (req, res) => res.json(await store.mutate(collection, req.params.id, {}, req.body.expectedRevision, req.actor, true))));
  }
  // Declarative scripts use exactly the same validated mutations as the form editor.
  // No JavaScript evaluation, arbitrary queries or direct privileged writes.
  app.post('/api/scripts', asyncRoute(async (req, res) => {
    const { operations, dryRun = true, previewHash } = req.body;
    if (!Array.isArray(operations) || !operations.length || operations.length > 50) throw new DomainError(400, 'Provide 1–50 operations.');
    const seen = new Set(), checks = [];
    for (const op of operations) {
      if (!op || !COLLECTIONS.includes(op.collection) || !['save', 'delete'].includes(op.action)) throw new DomainError(400, 'Use a supported collection and save/delete action.');
      validId(op.id);
      if (seen.has(`${op.collection}/${op.id}`)) throw new DomainError(400, 'Each record may appear only once per script.');
      seen.add(`${op.collection}/${op.id}`);
      if (!Number.isSafeInteger(op.expectedRevision) || op.expectedRevision < 0) throw new DomainError(428, 'Every operation needs expectedRevision.');
      if (op.action === 'save') validateRecord(op.collection, { ...op.data, id: op.id }, { partial: true });
      const snap = await db.collection(op.collection).doc(op.id).get();
      if ((snap.data()?.revision || 0) !== op.expectedRevision) throw new DomainError(409, `Revision changed: ${op.collection}/${op.id}.`);
      if (op.action === 'delete' && !snap.exists) throw new DomainError(404, `Record not found: ${op.id}.`);
      checks.push({ ...op, before: snap.exists ? publicRecord(op.collection, snap.data()) : null });
    }
    const candidate = await store.readCorpus();
    for (const op of checks) {
      const index = candidate[op.collection].findIndex(r => r.id === op.id);
      const row = op.action === 'delete' ? { ...op.before, id: op.id, isDeleted: true } : { ...op.before, ...op.data, id: op.id };
      if (index >= 0) candidate[op.collection][index] = row; else candidate[op.collection].push(row);
    }
    const report = auditCorpus(candidate);
    if (report.errors.length) throw new DomainError(422, report.errors.slice(0, 8).join('; '));
    const hash = createHash('sha256').update(canonicalJson(checks)).digest('hex');
    if (dryRun !== false) return res.json({ dryRun: true, previewHash: hash, operations: checks, warnings: report.warnings, message: 'Preview only. No records changed. Apply in parent-before-child order; deletions in child-before-parent order.' });
    if (previewHash !== hash) throw new DomainError(409, 'Run a fresh preview before applying this script.');
    const results = [];
    for (const op of operations) {
      try { results.push({ collection: op.collection, ...await store.mutate(op.collection, op.id, op.data || {}, op.expectedRevision, req.actor, op.action === 'delete') }); }
      catch (error) { return res.status(error.status || 500).json({ error: error.status ? error.message : 'Operation failed.', partial: results.length > 0, results, stoppedAt: `${op.collection}/${op.id}` }); }
    }
    res.json({ success: true, results });
  }));
  app.post('/api/script/run', (req, res) => res.status(410).json({ error: 'Arbitrary code execution is unavailable. Use declarative /api/scripts.' }));
  app.get('/api/browser', adminOnly, asyncRoute(async (req, res) => {
    const parts = String(req.query.path || 'content_releases').split('/');
    if (!ROOTS.includes(parts[0]) || parts.length > 7 || parts.some(p => p === '.' || p === '..' || !/^[\p{L}\p{M}\p{N}_@.\-]{1,160}$/u.test(p))) throw new DomainError(400, 'Unsupported database path.');
    const key = parts.join('/');
    if (parts.length % 2 === 0) {
      const ref = db.doc(key), snap = await ref.get();
      const children = await ref.listCollections();
      return res.json({ path: key, record: snap.exists ? { ...snap.data(), id: snap.id } : null, subcollections: children.map(c => c.id) });
    }
    let query = db.collection(key).orderBy(FieldPath.documentId());
    if (req.query.after) query = query.startAfter(String(req.query.after));
    const snap = await query.limit(101).get();
    res.json({ path: key, records: snap.docs.slice(0, 100).map(d => ({ ...d.data(), id: d.id })), after: snap.size > 100 ? snap.docs[99].id : null });
  }));
  app.get('/api/users', adminOnly, asyncRoute(async (req, res) => {
    const result = await auth.listUsers(100, req.query.after || undefined);
    res.json({ users: result.users.map(u => ({ uid: u.uid, email: u.email, displayName: u.displayName, disabled: u.disabled, role: u.customClaims?.role || 'reader' })), after: result.pageToken || null });
  }));
  app.post('/api/moderation', adminOnly, asyncRoute(async (req, res) => {
    const { id, action, replyId } = req.body; validId(id);
    if (!['pin', 'unpin', 'close', 'reopen', 'remove', 'resolve'].includes(action)) throw new DomainError(400, 'Unknown moderation action.');
    const ref = action === 'resolve' ? db.doc(`sanghaReports/${id}`) : replyId ? db.doc(`sanghaPosts/${id}/replies/${validId(replyId)}`) : db.doc(`sanghaPosts/${id}`);
    if (replyId && action !== 'remove') throw new DomainError(400, 'Only removal is supported for replies.');
    await db.runTransaction(async tx => {
      const snap = await tx.get(ref);
      if (!snap.exists) throw new DomainError(404, 'Contribution not found.');
      const changes = action === 'resolve' ? { status: 'resolved' } : action === 'remove' ? { removed: true, body: '', ...(replyId ? {} : { title: '', verseId: '', verseReference: '' }) } : ['pin', 'unpin'].includes(action) ? { pinned: action === 'pin' } : { locked: action === 'close' };
      tx.update(ref, { ...changes, updatedAt: FieldValue.serverTimestamp() });
      tx.create(db.collection('audit_logs').doc(), { action: `moderation_${action}`, recordId: ref.path, actor: req.actor.uid, at: FieldValue.serverTimestamp() });
    }); res.json({ success: true });
  }));
  app.use('/api', (req, res) => res.status(404).json({ error: 'API route not found.' }));
  app.use(express.static(path.join(__dirname, 'dist'), { index: false, maxAge: '1h' }));
  app.get('*', (req, res, next) => {
    if (req.path.includes('.')) return res.status(404).send('Not found');
    require('node:fs').readFile(path.join(__dirname, 'dist/index.html'), 'utf8', (error, html) => error ? next(error) : res.type('html').send(html.replace('<html lang="en">', '<html lang="en" data-server="true">')));
  });
  app.use((err, req, res, next) => {
    const status = err.status || (err.type === 'entity.parse.failed' ? 400 : 500);
    if (status >= 500) logger.error({ requestId: req.requestId, message: err.message });
    res.status(status).json({ error: status < 500 ? err.message : 'The request could not be completed. Please retry.', requestId: req.requestId });
  });
  return app;
}
if (require.main === module) {
  process.loadEnvFile && require('node:fs').existsSync(path.join(__dirname, '.env')) && process.loadEnvFile(path.join(__dirname, '.env'));
  const runtime = initializeFirebase();
  const server = createApp(runtime).listen(Number(process.env.PORT || 3000), process.env.HOST || '127.0.0.1', () => console.log(`AtmaDeepa is ready at ${process.env.ADMIN_ORIGIN || 'http://localhost:3000'}`));
  for (const signal of ['SIGINT', 'SIGTERM']) process.on(signal, () => server.close(async () => { await runtime.db.terminate(); process.exit(0); }));
}
module.exports = { createApp };
