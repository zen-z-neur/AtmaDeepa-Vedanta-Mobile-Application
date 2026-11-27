'use strict';

const { onRequest } = require('firebase-functions/v2/https');
const { getApps, initializeApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore } = require('firebase-admin/firestore');
const { GoogleGenAI } = require('@google/genai');
const fs = require('node:fs');
const path = require('node:path');
const { KeyPoolManager } = require('./key_pool');
const { createAiHandler, createQuotaLimiter } = require('./ai_handler');
const { createVerifyDipaGpayHandler } = require('./dipa_payments');

// Hosted configuration is injected by Firebase. Local .env parsing is opt-in via
// the emulator, so importing this module in tests never loads real credentials.
if (process.env.FUNCTIONS_EMULATOR === 'true' && fs.existsSync(path.join(__dirname, '.env'))) {
  process.loadEnvFile(path.join(__dirname, '.env'));
}
if (!getApps().length) initializeApp();
const keyPool = new KeyPoolManager((process.env.GEMINI_API_KEYS || '').split(','));
const clients = new Map();
exports.askGemini = onRequest({ cors: true, maxInstances: 20, timeoutSeconds: 30 }, createAiHandler({
  pool: keyPool,
  verifyIdToken: token => getAuth().verifyIdToken(token, true),
  consumeQuota: createQuotaLimiter(getFirestore),
  generate: (key, request) => {
    if (!clients.has(key)) clients.set(key, new GoogleGenAI({ apiKey: key }));
    return clients.get(key).models.generateContent(request);
  },
}));
exports.keyPoolStatus = onRequest({ cors: true, maxInstances: 2 }, (req, res) => {
  res.setHeader('Cache-Control', 'no-store');
  const available = keyPool.getHealthSummary().some(key => key.status === 'active');
  res.status(available ? 200 : 503).json({ status: available ? 'ok' : 'unavailable' });
});
exports.verifyDipaGpayPurchase = onRequest(
  { cors: true, maxInstances: 10, timeoutSeconds: 20 },
  createVerifyDipaGpayHandler({
    verifyIdToken: token => getAuth().verifyIdToken(token, true),
    getFirestore,
  }),
);
