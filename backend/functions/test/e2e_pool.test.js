'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');

const backend = require('../index.js');

test('KeyPool initialized from .env has all 5 keys active', () => {
  assert.equal(backend.keyPool.keyCount, 5);
  assert.equal(backend.DEFAULT_GEMINI_MODEL, 'gemini-3.6-flash');
  const health = backend.keyPool.getHealthSummary();
  assert.equal(health.length, 5);
  health.forEach(k => {
    assert.equal(k.status, 'active');
  });
  console.log('Verified 5 active keys loaded from .env:');
  console.log(health.map(h => `  • ${h.id}: status=${h.status}`).join('\n'));
});

test('Round-robin rotates through all 5 keys', () => {
  const seen = [];
  for (let i = 0; i < 5; i++) {
    seen.push(backend.keyPool.getNextAvailableKey());
  }
  const uniqueKeys = new Set(seen);
  assert.equal(uniqueKeys.size, 5, 'Should have cycled through all 5 unique keys');
});

