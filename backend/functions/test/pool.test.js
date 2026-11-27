'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');

const { KeyPoolManager } = require('../key_pool');

test('KeyPoolManager balances across keys in round-robin', () => {
  const pool = new KeyPoolManager(['key1', 'key2', 'key3']);
  assert.equal(pool.getNextAvailableKey(), 'key1');
  assert.equal(pool.getNextAvailableKey(), 'key2');
  assert.equal(pool.getNextAvailableKey(), 'key3');
  assert.equal(pool.getNextAvailableKey(), 'key1');
});

test('KeyPoolManager automatically skips keys in cooldown and fails over', () => {
  const pool = new KeyPoolManager(['key1', 'key2', 'key3']);
  
  // Mark key1 as rate limited (429)
  pool.markRateLimited('key1', 60);

  // Next requests should bypass key1 and use key2 and key3
  assert.equal(pool.getNextAvailableKey(), 'key2');
  assert.equal(pool.getNextAvailableKey(), 'key3');
  assert.equal(pool.getNextAvailableKey(), 'key2');
});

test('KeyPoolManager returns null when all keys are exhausted', () => {
  const pool = new KeyPoolManager(['key1', 'key2']);
  pool.markRateLimited('key1', 60);
  pool.markRateLimited('key2', 60);

  assert.equal(pool.getNextAvailableKey(), null);
});
