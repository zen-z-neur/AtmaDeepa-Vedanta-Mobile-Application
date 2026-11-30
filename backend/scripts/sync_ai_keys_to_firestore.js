'use strict';

/**
 * Syncs Gemini API keys from backend/functions/.env to Cloud Firestore:
 * Document: system_config/ai_keys
 *
 * Keeps keys completely out of Git/GitHub while keeping Cloud Firestore up to date.
 */

const fs = require('node:fs');
const path = require('node:path');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

const envPath = path.join(__dirname, '..', 'functions', '.env');
if (!fs.existsSync(envPath)) {
  console.error('Error: backend/functions/.env does not exist.');
  process.exit(1);
}

const content = fs.readFileSync(envPath, 'utf8');
const match = content.match(/GEMINI_API_KEYS\s*=\s*["']?([^"'\r\n]+)["']?/);
if (!match || !match[1]) {
  console.error('Error: No GEMINI_API_KEYS found in backend/functions/.env');
  process.exit(1);
}

const keys = match[1]
  .split(',')
  .map(k => k.trim())
  .filter(Boolean);

if (keys.length === 0) {
  console.error('Error: GEMINI_API_KEYS is empty.');
  process.exit(1);
}

initializeApp({ projectId: 'atmadipa-1b2a1' });
const db = getFirestore();

async function sync() {
  await db.collection('system_config').doc('ai_keys').set({
    keys,
    model: 'gemini-3.8-flash-lite',
    updatedAt: new Date().toISOString(),
  });
  console.log(`Successfully synced ${keys.length} keys to Firestore (system_config/ai_keys)!`);
}

sync().catch(err => {
  console.error('Failed to sync keys to Firestore:', err);
  process.exit(1);
});
