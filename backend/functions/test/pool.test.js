'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');

// Minimal mock/standalone test of the pool logic
class KeyPoolManager {
  constructor(keys = []) {
    this.keys = keys.map(k => k.trim()).filter(Boolean);
    this.currentIndex = 0;
    this.cooldowns = new Map();
    this.stats = new Map();
    this.keys.forEach(key => {
      this.stats.set(key, { requests: 0, successes: 0, rateLimits: 0, errors: 0 });
    });
  }

  get keyCount() {
    return this.keys.length;
  }

  getNextAvailableKey() {
    if (this.keys.length === 0) return null;
    const now = Date.now();
    for (let i = 0; i < this.keys.length; i++) {
      const index = (this.currentIndex + i) % this.keys.length;
      const key = this.keys[index];
      const coolUntil = this.cooldowns.get(key) || 0;
      if (now >= coolUntil) {
        this.currentIndex = (index + 1) % this.keys.length;
        return key;
      }
    }
    return null;
  }

  markRateLimited(key, cooldownSeconds = 60) {
    this.cooldowns.set(key, Date.now() + cooldownSeconds * 1000);
    const s = this.stats.get(key) || { requests: 0, successes: 0, rateLimits: 0, errors: 0 };
    s.rateLimits += 1;
    this.stats.set(key, s);
  }

  markSuccess(key) {
    const s = this.stats.get(key) || { requests: 0, successes: 0, rateLimits: 0, errors: 0 };
    s.successes += 1;
    this.stats.set(key, s);
  }
}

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
