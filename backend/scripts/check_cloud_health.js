'use strict';
// Read-only metadata audit. Never prints tokens, key documents, or private user data.
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const auth = require('firebase-tools/lib/auth');
async function main() {
  const project = process.env.GCLOUD_PROJECT;
  if (!project || !/^[a-z][a-z0-9-]+$/.test(project)) throw Error('Set GCLOUD_PROJECT explicitly.');
  const account = auth.getGlobalDefaultAccount();
  if (!account) throw Error('Firebase CLI login unavailable.');
  const token = await auth.getAccessToken(account.tokens.refresh_token, ['https://www.googleapis.com/auth/cloud-platform']);
  async function read(url) {
    const response = await fetch(url, { headers: { Authorization: `Bearer ${token.access_token}` }, signal: AbortSignal.timeout(15000) });
    return { status: response.status, data: response.ok ? await response.json() : null };
  }
  const base = `https://firestore.googleapis.com/v1/projects/${project}/databases/(default)`;
  const [release, indexes, functions, database] = await Promise.all([
    read(`https://firebaserules.googleapis.com/v1/projects/${project}/releases/cloud.firestore`),
    read(`${base}/collectionGroups/-/indexes`),
    read(`https://cloudfunctions.googleapis.com/v2/projects/${project}/locations/-/functions`),
    read(base),
  ]);
  const rules = release.data ? await read(`https://firebaserules.googleapis.com/v1/${release.data.rulesetName}`) : null;
  const source = rules?.data?.source?.files?.find(f => f.name.endsWith('.rules'))?.content;
  const normalize = s => s.replace(/\r\n/g, '\n');
  const localRules = fs.readFileSync(path.join(__dirname, '../firestore.sangha-live.rules'), 'utf8');
  const publicChecks = {};
  for (const document of ['content_releases/latest', 'scriptures/gita', 'system_config/ai_keys', 'users/backend-health-probe', 'sanghaMembers/backend-health-probe']) {
    const response = await fetch(`${base}/documents/${document}`, { signal: AbortSignal.timeout(15000) });
    publicChecks[document] = response.status;
    await response.body?.cancel();
  }
  const result = { project, checkedAt: new Date().toISOString(),
    metadataStatus: { rules: release.status, indexes: indexes.status, functions: functions.status, database: database.status },
    rulesMatchLocal: source ? normalize(source) === normalize(localRules) : null,
    rulesSha256: source ? crypto.createHash('sha256').update(source).digest('hex') : null,
    database: database.data ? { locationId: database.data.locationId, type: database.data.type, pointInTimeRecoveryEnablement: database.data.pointInTimeRecoveryEnablement, deleteProtectionState: database.data.deleteProtectionState } : null,
    indexes: (indexes.data?.indexes || []).map(i => ({ name: i.name, state: i.state, fields: i.fields })),
    functions: (functions.data?.functions || []).map(f => ({ name: f.name, state: f.state, runtime: f.buildConfig?.runtime, uri: f.serviceConfig?.uri, timeoutSeconds: f.serviceConfig?.timeoutSeconds })),
    publicChecks,
  };
  const folder = path.join(__dirname, '../artifacts/backend_audit');
  fs.mkdirSync(folder, { recursive: true });
  fs.writeFileSync(path.join(folder, 'cloud-health.json'), JSON.stringify(result, null, 2));
  console.log(JSON.stringify(result, null, 2));
}
main().catch(error => { console.error(`Cloud health check unavailable (${error.status || error.code || 'authentication/network failure'}).`); process.exitCode = 1; });
