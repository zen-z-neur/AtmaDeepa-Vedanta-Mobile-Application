'use strict';

const { onRequest } = require('firebase-functions/v2/https');
const admin = require('firebase-admin');
const { GoogleGenAI } = require('@google/genai');
const fs = require('node:fs');
const path = require('node:path');

const DEFAULT_GEMINI_MODEL = 'gemini-3.6-flash';
const AI_REQUEST_TIMEOUT_MS = 25_000;
const MAX_OUTPUT_TOKENS = 3072;

if (!admin.apps.length) {
  admin.initializeApp();
}

// Automatically load local .env if process.env.GEMINI_API_KEYS is not already set
function loadLocalEnv() {
  if (process.env.GEMINI_API_KEYS) return;
  const envPath = path.join(__dirname, '.env');
  if (fs.existsSync(envPath)) {
    const content = fs.readFileSync(envPath, 'utf8');
    const match = content.match(/GEMINI_API_KEYS\s*=\s*["']?([^"'\r\n]+)["']?/);
    if (match && match[1]) {
      process.env.GEMINI_API_KEYS = match[1].trim();
    }
  }
}
loadLocalEnv();

/**
 * KeyPoolManager
 * Manages an array of Google Gemini API keys with:
 * - Round-robin load distribution
 * - Intelligent rate-limit (429) & high-demand (503) detection & 60-second cooldown
 * - Automatic seamless failover to the next healthy key
 */
class KeyPoolManager {
  constructor(keys = []) {
    this.keys = keys.map(k => k.trim()).filter(Boolean);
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

    return null; // All keys are currently in cooldown
  }

  markRateLimited(key, cooldownSeconds = 60) {
    const until = Date.now() + cooldownSeconds * 1000;
    this.cooldowns.set(key, until);

    const s = this.stats.get(key) || { requests: 0, successes: 0, rateLimits: 0, errors: 0 };
    s.rateLimits += 1;
    this.stats.set(key, s);

    const maskedKey = key.slice(0, 8) + '...' + key.slice(-4);
    console.warn(`[KeyPool] Key ${maskedKey} temporarily restricted. Placed on ${cooldownSeconds}s cooldown.`);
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

function getPool() {
  const raw = process.env.GEMINI_API_KEYS || '';
  const keys = raw.split(',').map(s => s.trim()).filter(Boolean);
  return new KeyPoolManager(keys);
}

const keyPool = getPool();

/**
 * Cloud Function: /askGemini
 * Accepts POST JSON:
 * {
 *   "prompt": "What is the meaning of Tat Tvam Asi?",
 *   "instruction": "Optional system instruction",
 *   "model": "gemini-3.6-flash", // accepted for compatibility; managed AI is pinned below
 *   "messages": [ { "role": "user", "content": "..." } ] // optional multi-turn
 * }
 */
const askGemini = onRequest(
  { cors: true, maxInstances: 20, timeoutSeconds: 30 },
  async (req, res) => {
  if (req.method === 'OPTIONS') {
    return res.status(204).send('');
  }

  if (req.method !== 'POST') {
    return res.status(405).json({ error: 'Method Not Allowed. Use POST.' });
  }

  if (keyPool.keyCount === 0) {
    return res.status(500).json({
      error: 'No Gemini API keys are configured on the server. Please set GEMINI_API_KEYS.',
    });
  }

  const { prompt, instruction, model, messages } = req.body || {};

  if (!prompt && (!Array.isArray(messages) || messages.length === 0)) {
    return res.status(400).json({ error: 'Missing prompt or messages in request body.' });
  }

  // Keep every managed text-AI surface on the same stable, low-latency model.
  // The client field remains accepted so older builds do not fail validation,
  // but it must not silently select a different model.
  const targetModel = DEFAULT_GEMINI_MODEL;
  const maxAttempts = keyPool.keyCount;
  let attempts = 0;
  let lastError = null;

  while (attempts < maxAttempts) {
    const apiKey = keyPool.getNextAvailableKey();

    if (!apiKey) {
      return res.status(429).json({
        error: 'All configured Gemini API keys are temporarily busy. Please retry in 1 minute.',
        retryAfterSeconds: 60,
      });
    }

    const s = keyPool.stats.get(apiKey);
    if (s) s.requests += 1;

    try {
      const ai = new GoogleGenAI({ apiKey });

      let contents;
      if (Array.isArray(messages) && messages.length > 0) {
        contents = messages.map(m => ({
          role: m.role === 'assistant' ? 'model' : 'user',
          parts: [{ text: m.content || '' }],
        }));
        if (prompt) {
          contents.push({ role: 'user', parts: [{ text: prompt }] });
        }
      } else {
        contents = prompt;
      }

      const config = {};
      if (instruction) {
        config.systemInstruction = instruction;
      }

      let timeoutHandle;
      try {
        const generation = ai.models.generateContent({
          model: targetModel,
          contents,
          config: {
            ...config,
            maxOutputTokens: MAX_OUTPUT_TOKENS,
            thinkingConfig: { thinkingLevel: 'low' },
          },
        });
        const timeout = new Promise((_, reject) => {
          timeoutHandle = setTimeout(() => {
            const error = new Error('The AI request timed out. Please try again.');
            error.status = 504;
            reject(error);
          }, AI_REQUEST_TIMEOUT_MS);
        });
        const response = await Promise.race([generation, timeout]);
        clearTimeout(timeoutHandle);

        const text = typeof response?.text === 'string' ? response.text.trim() : '';
        if (!text) {
          throw Object.assign(
            new Error('The Gemini model returned no answer.'),
            { status: 502 },
          );
        }

        keyPool.markSuccess(apiKey);

        return res.status(200).json({
          text,
          model: targetModel,
        });
      } finally {
        if (timeoutHandle) clearTimeout(timeoutHandle);
      }
    } catch (err) {
      lastError = err;
      const status = err.status || err.statusCode || (err.message?.includes('429') ? 429 : 500);

      // Check if it's a rate limit or high demand spike (429 or 503)
      const isRetriable =
        status === 429 ||
        status === 503 ||
        status === 504 ||
        err.message?.includes('429') ||
        err.message?.includes('503') ||
        err.message?.includes('timed out') ||
        err.message?.includes('RESOURCE_EXHAUSTED') ||
        err.message?.includes('Quota exceeded') ||
        err.message?.includes('high demand') ||
        err.message?.includes('UNAVAILABLE');

      if (isRetriable) {
        keyPool.markRateLimited(apiKey, 60);
        attempts += 1;
        continue;
      }

      // If it's a non-retriable error, fail immediately
      keyPool.markError(apiKey);
      console.error('[KeyPool] Non-retriable error:', err);
      return res.status(status >= 400 && status < 600 ? status : 500).json({
        error: err.message || 'An error occurred while communicating with the Gemini model.',
      });
    }
  }

  // All keys attempted and hit retriable limits
  return res.status(429).json({
    error: 'All configured Gemini API keys reached their quota or demand limits during failover attempts.',
    detail: lastError?.message,
  });
  },
);

/**
 * Health check endpoint: /keyPoolStatus
 * Returns healthy status without leaking the private API keys
 */
exports.keyPoolStatus = onRequest({ cors: true }, (req, res) => {
  res.json({
    status: 'ok',
    totalKeys: keyPool.keyCount,
    pool: keyPool.getHealthSummary(),
  });
});

exports.KeyPoolManager = KeyPoolManager;
exports.keyPool = keyPool;
exports.askGemini = askGemini;
exports.DEFAULT_GEMINI_MODEL = DEFAULT_GEMINI_MODEL;
