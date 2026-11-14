'use strict';
// Read-only cloud verification. Uses the existing Firebase CLI session in memory;
// credentials are never printed or written into an artifact.
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const auth = require('firebase-tools/lib/auth');

async function main() {
  const phase = process.argv.find(a => a.startsWith('--phase='))?.slice(8);
  if (!['before', 'after'].includes(phase)) throw new Error('Specify --phase=before or --phase=after.');
  const project = 'atmadipa-1b2a1';
  const account = auth.getGlobalDefaultAccount();
  if (!account) throw new Error('Firebase CLI sign-in is required.');
  const token = await auth.getAccessToken(account.tokens.refresh_token, ['https://www.googleapis.com/auth/cloud-platform']);
  async function read(url) {
    const response = await fetch(url, { headers: { Authorization: `Bearer ${token.access_token}` } });
    if (!response.ok) throw new Error(`Cloud verification failed (${response.status}).`);
    return response.json();
  }
  const release = await read(`https://firebaserules.googleapis.com/v1/projects/${project}/releases/cloud.firestore`);
  const ruleset = await read(`https://firebaserules.googleapis.com/v1/${release.rulesetName}`);
  const source = ruleset.source.files.find(f => f.name.endsWith('.rules')).content;
  const local = fs.readFileSync(path.join(__dirname, '../firestore.sangha-live.rules'), 'utf8');
  const marker = '    // Sangha keeps public pseudonyms separate from private account data.';
  if (source.slice(0, source.indexOf(marker)) !== local.slice(0, local.indexOf(marker))) {
    throw new Error('The live non-community rules differ. Review before any scoped deployment.');
  }
  const indexes = await read(`https://firestore.googleapis.com/v1/projects/${project}/databases/(default)/collectionGroups/-/indexes`);
  const folder = path.join(__dirname, '../artifacts');
  if (phase === 'before') {
    fs.writeFileSync(path.join(folder, 'sangha-refinement-before-live.rules'), source);
    fs.writeFileSync(path.join(folder, 'sangha-refinement-before-indexes.json'), JSON.stringify(indexes, null, 2));
  }
  const result = {
    project, phase, ruleset: release.rulesetName,
    sourceMatches: source.replace(/\r\n/g, '\n') === local.replace(/\r\n/g, '\n'),
    sha256: crypto.createHash('sha256').update(source).digest('hex'),
    indexes: (indexes.indexes || []).filter(i => i.name.includes('/sangha')).map(i => ({name: i.name, fields: i.fields, state: i.state})),
    legacyExpirationUnchanged: '2026-11-18',
  };
  if (phase === 'after') {
    result.unauthenticatedReads = {};
    for (const collection of ['sanghaPosts', 'sanghaMembers', 'sanghaProfiles']) {
      const response = await fetch(`https://firestore.googleapis.com/v1/projects/${project}/databases/(default)/documents/${collection}/verification-only`);
      result.unauthenticatedReads[collection] = response.status;
      if (![401, 403].includes(response.status)) throw new Error('Unauthenticated community access was not denied.');
    }
  }
  fs.writeFileSync(path.join(folder, `sangha-refinement-${phase}-verification.json`), JSON.stringify(result, null, 2));
  console.log(JSON.stringify({project, phase, sourceMatches: result.sourceMatches, indexes: result.indexes.map(i => i.state)}));
  if (phase === 'after' && !result.sourceMatches) throw new Error('Deployed rules do not match the reviewed source.');
}
main().catch(error => { console.error(error.message); process.exitCode = 1; });
