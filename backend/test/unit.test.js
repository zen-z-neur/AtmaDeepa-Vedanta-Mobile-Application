'use strict';
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const { validateRecord, validId, auditCorpus, canonicalJson } = require('../content_schema');
const { createApp } = require('../../website/server');
test('schema rejects invalid addresses, types, oversized and injected fields', () => {
  for (const id of ['../users', "bad');alert(1)//", '', '__proto__']) assert.throws(() => validId(id));
  assert.equal(validId('asambhāvana'), 'asambhāvana');
  const verse = { id: 'gita_1_1', scriptureId: 'gita', chapterNumber: 1, verseNumber: 1, sanskritVerse: 'धर्म' };
  assert.deepEqual(validateRecord('verses', verse), verse);
  for (const patch of [{ verseNumber: '1' }, { chapterNumber: -1 }, { isMahavakya: 'yes' }, { isPublished: true }, { sanskritVerse: 'a'.repeat(100001) }, { translations: { xx: {} } }, { wordBreakdown: [{ html: '<script>' }] }]) assert.throws(() => validateRecord('verses', { ...verse, ...patch }));
});
test('corpus audit finds duplicate addresses and orphan parents without changing text', () => {
  const report = auditCorpus({ scriptures: [{ id: 'gita', titleEnglish: 'Gita', titleSanskrit: 'गीता', category: 'GITA' }], chapters: [], verses: [{ id: 'gita_1_1', scriptureId: 'gita', chapterNumber: 1, verseNumber: 1, sanskritVerse: 'धर्म' }, { id: 'other', scriptureId: 'gita', chapterNumber: 1, verseNumber: 1, sanskritVerse: 'धर्म' }] });
  assert.ok(report.errors.some(s => s.includes('duplicate verse address')));
  assert.ok(report.errors.some(s => s.includes('missing chapter')));
  assert.equal(report.corpus.scriptures[0].category, 'BHAGAVAD_GITA');
});
test('bundled corpus validates structurally and reports completeness issues', () => {
  const report = auditCorpus(require('../../atmadeepa/assets/content/ui_fixture.json'));
  assert.equal(report.errors.length, 0, report.errors.join('\n'));
  assert.equal(report.counts.verses, 4321);
  assert.ok(report.warnings.some(s => s.includes('unresolved verse reference')));
});
test('canonical checksum serialization is stable for Unicode nested maps', () => {
  assert.equal(canonicalJson({ z: ['ॐ', { b: 1, a: 'ā' }], a: true }), '{"a":true,"z":["ॐ",{"a":"ā","b":1}]}');
});
test('React text rendering escapes authored HTML and attribute injection', () => {
  const runtimeRequire = require('node:module').createRequire(require.resolve('../../website/package.json'));
  const React = runtimeRequire('react');
  const { renderToStaticMarkup } = runtimeRequire('react-dom/server');
  const html = renderToStaticMarkup(React.createElement('p', { title: '\" onmouseover=alert(1)' }, '<img src=x onerror=alert(1)>'));
  assert.ok(html.includes('&lt;img'));
  assert.ok(html.includes('&quot;'));
  assert.ok(!html.includes('<img'));
});
test('HTTP boundary denies unauthenticated access, CSRF, ordinary readers, and editor publication', async t => {
  const auth = { verifySessionCookie: async cookie => {
    if (!cookie) throw new Error('missing');
    return { uid: 'test', role: cookie };
  }};
  const app = createApp({ db: { doc: () => ({}) }, auth, admin: {}, env: { ADMIN_ORIGIN: 'http://localhost:3000' } });
  const server = app.listen(0, '127.0.0.1');
  await new Promise(resolve => server.once('listening', resolve));
  t.after(() => new Promise(resolve => server.close(resolve)));
  const base = `http://127.0.0.1:${server.address().port}`;
  assert.equal((await fetch(`${base}/api/stats`)).status, 401);
  assert.equal((await fetch(`${base}/api/stats`, { headers: { Cookie: 'ad_session=reader' } })).status, 403);
  assert.equal((await fetch(`${base}/api/releases/publish`, { method: 'POST', headers: { Cookie: 'ad_session=admin' } })).status, 403);
  const headers = { Cookie: 'ad_session=editor', Origin: 'http://localhost:3000', 'X-Requested-With': 'AtmaDeepaAdmin', 'Content-Type': 'application/json' };
  assert.equal((await fetch(`${base}/api/releases/publish`, { method: 'POST', headers, body: '{}' })).status, 403);
  assert.equal((await fetch(`${base}/api/script/run`, { method: 'POST', headers, body: '{"code":"process.exit()"}' })).status, 410);
  assert.equal((await fetch(`${base}/api/nonexistent`, { headers: { Cookie: 'ad_session=admin' } })).status, 404);
});
test('local operator token cannot be enabled on a production server', () => {
  assert.throws(() => createApp({ db: { doc: () => ({}) }, auth: {}, admin: {}, env: { NODE_ENV: 'production', ADMIN_ORIGIN: 'https://admin.example.org', ADMIN_LOCAL_TOKEN: 'local-token-of-more-than-32-characters' } }), /disabled in production/);
});
