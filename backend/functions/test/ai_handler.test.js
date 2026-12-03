'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { createAiHandler, createQuotaLimiter } = require('../ai_handler');
const { KeyPoolManager } = require('../key_pool');
const response = () => ({ statusCode: 200, headers: {}, setHeader(k, v) { this.headers[k] = v; }, status(code) { this.statusCode = code; return this; }, json(body) { this.body = body; return this; }, send() { return this; } });
const request = body => ({ method: 'POST', headers: { authorization: 'Bearer fake-token' }, body });
function setup(overrides = {}) {
  const pool = new KeyPoolManager(['first', 'second']);
  return { pool, handler: createAiHandler({ pool, verifyIdToken: async () => ({ uid: 'alice' }), consumeQuota: async () => {}, generate: async () => ({ text: 'answer' }), ...overrides }) };
}
test('AI rejects malformed and oversized payloads before provider calls', async () => {
  let calls = 0;
  const { handler } = setup({ generate: async () => { calls++; } });
  for (const body of [null, [], {}, { prompt: 5 }, { instruction: [], prompt: 'x' }, { messages: [null] }, { messages: [{ role: 'system', content: 'x' }] }, { prompt: 'x'.repeat(131072) }]) {
    const res = response(); await handler(request(body), res);
    assert.ok([400, 413].includes(res.statusCode));
  }
  assert.equal(calls, 0);
});
test('AI authenticates and enforces quota before charging provider', async () => {
  let calls = 0;
  const { handler } = setup({ generate: async () => { calls++; } });
  const req = request({ prompt: 'x' }); req.headers = {};
  const res = response(); await handler(req, res); assert.equal(res.statusCode, 401);
  const limited = setup({ consumeQuota: async () => { throw Object.assign(new Error('limited'), { status: 429 }); }, generate: async () => { calls++; } });
  const result = response(); await limited.handler(request({ prompt: 'x' }), result);
  assert.equal(result.statusCode, 429); assert.equal(result.headers['Retry-After'], '60'); assert.equal(calls, 0);
});
test('AI fails over invalid/rate-limited keys once and preserves conversation roles', async () => {
  const calls = [];
  const { handler } = setup({ generate: async (key, input) => {
    calls.push(key);
    assert.equal(input.config.httpOptions.retryOptions.attempts, 1);
    assert.equal(input.contents[0].role, 'model');
    if (key === 'first') throw Object.assign(new Error('secret-provider-detail'), { status: '403' });
    return { text: ' answer ' };
  } });
  const res = response(); await handler(request({ messages: [{ role: 'assistant', content: 'previous' }], prompt: 'next' }), res);
  assert.equal(res.statusCode, 200); assert.equal(res.body.text, 'answer'); assert.deepEqual(calls, ['first', 'second']);
});
test('AI has one cancellable deadline across the full failover loop', async () => {
  let signal, calls = 0;
  const { handler } = setup({ timeoutMs: 20, generate: async (key, input) => {
    calls++; signal = input.config.abortSignal;
    if (key === 'first') throw Object.assign(new Error('busy'), { status: 503 });
    return new Promise(() => {});
  } });
  const res = response(); await handler(request({ prompt: 'x' }), res);
  assert.equal(res.statusCode, 504); assert.equal(signal.aborted, true); assert.equal(calls, 2);
});
test('authentication and quota outages also obey the request deadline', async () => {
  for (const dependency of ['verifyIdToken', 'consumeQuota']) {
    const { handler } = setup({ timeoutMs: 10, [dependency]: () => new Promise(() => {}) });
    const res = response(); await handler(request({ prompt: 'x' }), res); assert.equal(res.statusCode, 504);
  }
});
test('provider errors are sanitized and empty responses never return success', async () => {
  const { handler } = setup({ generate: async () => { throw Object.assign(new Error('secret api key'), { status: 400 }); } });
  const res = response(); await handler(request({ prompt: 'x' }), res);
  assert.equal(res.statusCode, 502); assert.ok(!JSON.stringify(res.body).includes('secret'));
  const empty = setup({ generate: async () => ({ text: ' ' }) });
  const result = response(); await empty.handler(request({ prompt: 'x' }), result); assert.equal(result.statusCode, 503);
});
test('AI attaches explicit safetySettings and rejects safety-blocked outputs without failing over keys', async () => {
  let calls = 0;
  let capturedSettings;
  const { handler } = setup({
    generate: async (_key, input) => {
      calls++;
      capturedSettings = input.config.safetySettings;
      return { candidates: [{ finishReason: 'SAFETY' }], text: '' };
    },
  });
  const res = response();
  await handler(request({ prompt: 'harmful prompt' }), res);
  assert.equal(res.statusCode, 422);
  assert.equal(calls, 1);
  assert.equal(capturedSettings.length, 4);
  assert.ok(capturedSettings.every(s => s.threshold === 'BLOCK_MEDIUM_AND_ABOVE'));
});
test('duplicate keys do not multiply retries', () => {
  assert.equal(new KeyPoolManager(['a', ' a ', '', null]).keyCount, 1);
});
test('distributed quota persists its window and resets on expiry', async () => {
  let data, time = 100;
  const db = { collection: () => ({ doc: () => ({}) }), runTransaction: fn => fn({ get: async () => ({ data: () => data }), set: (_, value) => { data = value; } }) };
  const quota = createQuotaLimiter(() => db, { limit: 2, windowMs: 1000, now: () => time });
  await quota('alice'); await quota('alice'); await assert.rejects(quota('alice'), { status: 429 });
  time = 1100; await quota('alice'); assert.equal(data.count, 1);
});
