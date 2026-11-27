'use strict';
// Explicit, read-only provider check. This script is not part of npm test.
const fs = require('node:fs');
const path = require('node:path');
const { parseEnv } = require('node:util');
const { DEFAULT_GEMINI_MODEL } = require('../ai_handler');
async function main() {
  if (!process.argv.includes('--live')) throw new Error('Pass --live to check configured keys against the provider.');
  const envFile = path.join(__dirname, '..', '.env');
  const local = fs.existsSync(envFile) ? parseEnv(fs.readFileSync(envFile, 'utf8')) : {};
  const keys = [...new Set((process.env.GEMINI_API_KEYS || local.GEMINI_API_KEYS || '').split(',').map(key => key.trim()).filter(Boolean))];
  if (!keys.length) throw new Error('No provider keys configured.');
  const results = [];
  for (const [index, key] of keys.entries()) {
    try {
      const response = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${DEFAULT_GEMINI_MODEL}`, {
        headers: { 'x-goog-api-key': key }, signal: AbortSignal.timeout(10000),
      });
      const model = response.ok ? await response.json() : null;
      await response.body?.cancel().catch(() => {});
      results.push({ key: index + 1, status: response.status, generationSupported: model?.supportedGenerationMethods?.includes('generateContent') || false });
    } catch { results.push({ key: index + 1, status: 'network_error', generationSupported: false }); }
  }
  console.log(JSON.stringify({ model: DEFAULT_GEMINI_MODEL, results }, null, 2));
  if (results.some(result => !result.generationSupported)) process.exitCode = 1;
}
main().catch(error => { console.error(error.message); process.exitCode = 1; });
