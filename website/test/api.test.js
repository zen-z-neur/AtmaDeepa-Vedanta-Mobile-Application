'use strict';
const { test } = require('node:test');
const assert = require('node:assert/strict');
const { createApp } = require('../server');
const schema = require('../shared/content_schema');
const originalPath = require('node:path').join(__dirname, '../../backend/content_schema.js');
const originalSchema = require('node:fs').existsSync(originalPath) ? require(originalPath) : schema;
test('web schema preserves the mobile content contract', () => {
  const seed = require('../shared/seed.json');
  const web = schema.auditCorpus(seed), mobile = originalSchema.auditCorpus(seed);
  assert.deepEqual(web, mobile);
  assert.equal(web.errors.length, 0);
  assert.equal(web.counts.scriptures, 23);
  assert.equal(web.counts.verses, 4321);
});
test('sessions, roles, CSRF, production configuration, and operational access are enforced', async t => {
  const auth = { verifySessionCookie: async session => { if (!session) throw new Error(); return { uid: 'qa', role: session }; }, verifyIdToken: async () => ({ uid: 'qa', role: 'reader', auth_time: Date.now() / 1000 }) };
  const app = createApp({ db: { doc: () => ({}) }, auth, admin: {}, env: { ADMIN_ORIGIN: 'http://localhost:3000' } });
  const server = app.listen(0, '127.0.0.1'); await new Promise(r => server.once('listening', r)); t.after(() => new Promise(r => server.close(r)));
  const base = `http://127.0.0.1:${server.address().port}`;
  const request = (p, method = 'GET', role, body) => fetch(base + p, { method, headers: { ...(role ? { Cookie: `ad_session=${role}` } : {}), Origin: 'http://localhost:3000', 'X-Requested-With': 'AtmaDeepaAdmin', 'Content-Type': 'application/json' }, ...(body ? { body: JSON.stringify(body) } : {}) });
  assert.equal((await request('/api/stats')).status, 401);
  assert.equal((await request('/api/stats', 'GET', 'reader')).status, 403);
  assert.equal((await request('/api/session', 'POST', null, { idToken: 'reader' })).status, 403);
  assert.equal((await request('/api/releases/publish', 'POST', 'editor', {})).status, 403);
  assert.equal((await request('/api/reviews/verses/test', 'POST', 'editor', {})).status, 403);
  assert.equal((await request('/api/browser', 'GET', 'editor')).status, 403);
  assert.equal((await request('/api/users', 'GET', 'publisher')).status, 403);
  assert.equal((await fetch(`${base}/api/scripts`, { method: 'POST', headers: { Cookie: 'ad_session=admin', 'Content-Type': 'application/json', Origin: 'https://other.test' }, body: '{}' })).status, 403);
  assert.equal((await request('/api/script/run', 'POST', 'admin', { code: 'process.exit()' })).status, 410);
  assert.equal((await request('/api/browser?path=unapproved', 'GET', 'admin')).status, 400);
  assert.equal((await request('/api/browser?path=users/../../secret', 'GET', 'admin')).status, 400);
  assert.equal((await request('/api/scripts', 'POST', 'admin', { operations: [{ action: 'save', collection: 'users', id: 'admin', data: { role: 'admin' } }] })).status, 400);
  assert.equal((await request('/api/ai', 'POST', null, { prompt: 'question' })).status, 503);
  assert.equal((await request('/api/unknown', 'GET', 'admin')).status, 404);
  assert.ok((await request('/api/config')).headers.get('content-security-policy').includes("object-src 'none'"));
  const env = { NODE_ENV: 'production', ADMIN_ORIGIN: 'https://example.com' };
  assert.throws(() => createApp({ db: { doc: () => ({}) }, auth, admin: {}, env: { ...env, ADMIN_LOCAL_TOKEN: 'x'.repeat(32) } }), /disabled in production/);
  assert.throws(() => createApp({ db: { doc: () => ({}) }, auth, admin: {}, env }), /Production requires/);
});

test('AI proxy forwards authentication and maps timeout, invalid JSON and empty provider responses', async t => {
  let mode = 'success';
  const app = createApp({ db: { doc: () => ({}) }, admin: {}, auth: { verifyIdToken: async () => ({ uid: 'qa' }) },
    env: { ADMIN_ORIGIN: 'http://localhost:3000', AI_ENDPOINT: 'https://ai.example.test' }, logger: { error() {} },
    fetchImpl: async (_, options) => {
      assert.equal(options.headers.Authorization, 'Bearer fake-user-token');
      if (mode === 'timeout') throw Object.assign(new Error('timeout'), { name: 'TimeoutError' });
      if (mode === 'invalid') return new Response('<html>bad gateway</html>', { status: 502 });
      if (mode === 'badjson') return new Response('invalid json');
      return Response.json({ text: mode === 'empty' ? '' : 'answer' });
    },
  });
  const server = app.listen(0, '127.0.0.1'); await new Promise(resolve => server.once('listening', resolve));
  t.after(() => new Promise(resolve => server.close(resolve)));
  for (const [scenario, status] of [['success', 200], ['timeout', 504], ['invalid', 502], ['badjson', 502], ['empty', 502]]) {
    mode = scenario;
    const res = await fetch(`http://127.0.0.1:${server.address().port}/api/ai`, { method: 'POST',
      headers: { Authorization: 'Bearer fake-user-token', Origin: 'http://localhost:3000', 'X-Requested-With': 'AtmaDeepaAdmin', 'Content-Type': 'application/json' }, body: JSON.stringify({ prompt: 'question' }) });
    assert.equal(res.status, status, scenario); assert.ok(await res.json());
  }
});

test('readiness detects database failure and coalesces repeated probes', async t => {
  for (const available of [true, false]) {
    let calls = 0;
    const app = createApp({ db: { doc: () => ({ get: async () => { calls++; if (!available) throw new Error('private diagnostic'); return {}; } }) },
      auth: {}, admin: {}, env: { ADMIN_ORIGIN: 'http://localhost:3000' } });
    const server = app.listen(0, '127.0.0.1'); await new Promise(resolve => server.once('listening', resolve));
    t.after(() => new Promise(resolve => server.close(resolve)));
    const url = `http://127.0.0.1:${server.address().port}/ready`;
    const results = await Promise.all([fetch(url), fetch(url)]);
    for (const res of results) { assert.equal(res.status, available ? 200 : 503); assert.equal((await res.json()).status, available ? 'ready' : 'unavailable'); }
    assert.equal(calls, 1);
  }
});
