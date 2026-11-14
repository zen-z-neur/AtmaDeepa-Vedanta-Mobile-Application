'use strict';
// Dry run by default. Updates derived metadata only, with a revision precondition
// so a concurrent edit can never be replaced by stale search words.
const { initializeApp, applicationDefault } = require('firebase-admin/app');
const { getFirestore, FieldPath } = require('firebase-admin/firestore');
const { postSearchTokens } = require('../lib/sangha_search');

async function main() {
  const args = process.argv.slice(2);
  const project = args.find(a => a.startsWith('--project='))?.slice(10);
  if (!project || !['demo-atmadeepa', 'atmadipa-1b2a1'].includes(project)) {
    throw new Error('Explicit supported --project is required.');
  }
  if (process.env.FIRESTORE_EMULATOR_HOST && project !== 'demo-atmadeepa') {
    throw new Error('Emulator operations require the demo project.');
  }
  if (project === 'demo-atmadeepa' && !process.env.FIRESTORE_EMULATOR_HOST) {
    throw new Error('Demo indexing requires an emulator.');
  }
  const apply = args.includes('--apply');
  if (args.includes('--firebase-cli')) {
    if (process.env.FIRESTORE_EMULATOR_HOST) throw new Error('CLI indexing is for the explicit live project only.');
    await indexWithCli(project, apply);
    return;
  }
  initializeApp({ projectId: project, ...(project === 'demo-atmadeepa' ? {} : {credential: applicationDefault()}) });
  const db = getFirestore();
  let cursor, examined = 0, changed = 0;
  while (true) {
    let query = db.collection('sanghaPosts').orderBy(FieldPath.documentId()).limit(100);
    if (cursor) query = query.startAfter(cursor);
    const page = await query.get();
    for (const doc of page.docs) {
      ++examined;
      const tokens = postSearchTokens(doc.data());
      if (JSON.stringify(doc.data().searchTokens) === JSON.stringify(tokens)) continue;
      ++changed;
      if (apply) await doc.ref.update({ searchTokens: tokens }, { lastUpdateTime: doc.updateTime });
    }
    if (page.size < 100) break;
    cursor = page.docs.at(-1);
  }
  console.log(JSON.stringify({ project, apply, examined, changed }));
}
async function indexWithCli(project, apply) {
  const auth = require('firebase-tools/lib/auth');
  const account = auth.getGlobalDefaultAccount();
  if (!account) throw new Error('Firebase CLI sign-in is required.');
  async function request(url, options = {}) {
    const token = await auth.getAccessToken(account.tokens.refresh_token, ['https://www.googleapis.com/auth/cloud-platform']);
    const response = await fetch(url, {...options, headers: {Authorization: `Bearer ${token.access_token}`, 'Content-Type': 'application/json'}});
    if (!response.ok) throw new Error(`Search indexing failed (${response.status}); rerun after reviewing concurrent edits.`);
    return response.json();
  }
  let pageToken = '', examined = 0, changed = 0;
  do {
    const url = new URL(`https://firestore.googleapis.com/v1/projects/${project}/databases/(default)/documents/sanghaPosts`);
    url.searchParams.set('pageSize', '100');
    if (pageToken) url.searchParams.set('pageToken', pageToken);
    const page = await request(url);
    for (const doc of page.documents || []) {
      ++examined;
      const f = doc.fields || {};
      const post = Object.fromEntries(['title', 'body', 'nickname', 'verseReference', 'verseId'].map(k => [k, f[k]?.stringValue || '']));
      post.removed = f.removed?.booleanValue === true;
      const tokens = postSearchTokens(post);
      const existing = f.searchTokens?.arrayValue?.values?.map(v => v.stringValue);
      if (JSON.stringify(existing) === JSON.stringify(tokens)) continue;
      ++changed;
      if (apply) {
        const target = new URL(`https://firestore.googleapis.com/v1/${doc.name}`);
        target.searchParams.set('updateMask.fieldPaths', 'searchTokens');
        target.searchParams.set('currentDocument.updateTime', doc.updateTime);
        await request(target, {method: 'PATCH', body: JSON.stringify({fields: {searchTokens: {arrayValue: {values: tokens.map(stringValue => ({stringValue}))}}}})});
      }
    }
    pageToken = page.nextPageToken || '';
  } while (pageToken);
  console.log(JSON.stringify({project, apply, examined, changed}));
}
main().catch(error => { console.error(error.message); process.exitCode = 1; });
