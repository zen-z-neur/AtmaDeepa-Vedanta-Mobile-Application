'use strict';
const fs = require('fs');
const path = require('path');
const { GoogleGenAI } = require('@google/genai');

const envPath = path.join(__dirname, '..', '.env');
const content = fs.readFileSync(envPath, 'utf8');
const match = content.match(/GEMINI_API_KEYS\s*=\s*["']?([^"'\r\n]+)["']?/);
const keys = match[1].split(',').map(k => k.trim()).filter(Boolean);

async function testKey(key, index) {
  const label = `Key #${index + 1} (${key.slice(0, 14)}...)`;
  try {
    const ai = new GoogleGenAI({ apiKey: key });
    const res = await ai.models.generateContent({
      model: 'gemini-3.6-flash',
      contents: 'Respond with: "AtmaDeepa Key is active"',
    });
    console.log(`[PASS] ${label} -> ${res.text.trim()}`);
  } catch (err) {
    console.error(`[FAIL] ${label} -> ${err.message}`);
  }
}

async function run() {
  console.log(`Verifying all ${keys.length} keys with gemini-3.6-flash...`);
  for (let i = 0; i < keys.length; i++) {
    await testKey(keys[i], i);
  }
  console.log('All keys tested.');
}
run();

