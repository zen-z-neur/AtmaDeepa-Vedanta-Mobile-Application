'use strict';
const { initializeFirebase } = require('../lib/firebase');
async function main() {
  const [uid, role, project] = process.argv.slice(2);
  if (!uid || !['editor', 'publisher', 'admin', 'none'].includes(role) || !project || project !== process.env.GCLOUD_PROJECT) throw new Error('Usage: node scripts/set_role.js <firebase-uid> <editor|publisher|admin|none> <GCLOUD_PROJECT>');
  const { auth, admin } = initializeFirebase();
  try {
    const user = await auth.getUser(uid);
    const claims = { ...user.customClaims };
    if (role === 'none') delete claims.role; else claims.role = role;
    await auth.setCustomUserClaims(uid, claims);
    await auth.revokeRefreshTokens(uid);
    console.log('Role updated; existing sessions revoked. Sign in again.');
  } finally { await admin.deleteApp(admin.getApp()); }
}
main().catch(error => { console.error(error.message); process.exitCode = 1; });
