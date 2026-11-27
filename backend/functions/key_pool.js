'use strict';

class KeyPoolManager {
  constructor(keys = []) {
    this.keys = [...new Set(keys.filter(k => typeof k === 'string').map(k => k.trim()).filter(Boolean))];
    this.currentIndex = 0;
    // Map of key -> timestamp (ms) when it can be used again
    this.cooldowns = new Map();
    // Stats for telemetry & health monitoring
    this.stats = new Map();

    this.keys.forEach(key => {
      this.stats.set(key, { requests: 0, successes: 0, rateLimits: 0, errors: 0 });
    });
  }

  get keyCount() {
    return this.keys.length;
  }

  /**
   * Finds the next usable key that is not in a cooldown window.
   */
  getNextAvailableKey(excluded = new Set()) {
    if (this.keys.length === 0) return null;

    const now = Date.now();
    for (let i = 0; i < this.keys.length; i++) {
      const index = (this.currentIndex + i) % this.keys.length;
      const key = this.keys[index];
      const coolUntil = this.cooldowns.get(key) || 0;

      if (now >= coolUntil && !excluded.has(key)) {
        this.currentIndex = (index + 1) % this.keys.length;
        return key;
      }
    }

    return null; // All keys are currently in cooldown
  }

  markRateLimited(key, cooldownSeconds = 60) {
    const until = Date.now() + cooldownSeconds * 1000;
    this.cooldowns.set(key, until);

    const s = this.stats.get(key) || { requests: 0, successes: 0, rateLimits: 0, errors: 0 };
    s.rateLimits += 1;
    this.stats.set(key, s);
  }

  markSuccess(key) {
    const s = this.stats.get(key) || { requests: 0, successes: 0, rateLimits: 0, errors: 0 };
    s.successes += 1;
    this.stats.set(key, s);
  }

  markError(key) {
    const s = this.stats.get(key) || { requests: 0, successes: 0, rateLimits: 0, errors: 0 };
    s.errors += 1;
    this.stats.set(key, s);
  }

  getHealthSummary() {
    const now = Date.now();
    return this.keys.map((key, index) => {
      const coolUntil = this.cooldowns.get(key) || 0;
      const isCooling = now < coolUntil;
      const s = this.stats.get(key) || { requests: 0, successes: 0, rateLimits: 0, errors: 0 };
      return {
        id: `key_${index + 1}`,
        status: isCooling ? 'cooldown' : 'active',
        secondsRemaining: isCooling ? Math.ceil((coolUntil - now) / 1000) : 0,
        requests: s.requests,
        successes: s.successes,
        rateLimits: s.rateLimits,
      };
    });
  }
}

module.exports = { KeyPoolManager };
