'use strict';
const fs = require('node:fs');
const path = require('node:path');
const { initializeFirebase } = require('../lib/firebase');
async function main() {
  const scriptArg = process.argv[2];
  if (!scriptArg) throw new Error('Usage: npm run script -- <reviewed-script.js> --project <project-id>');
  const projectIndex = process.argv.indexOf('--project');
  const project = projectIndex >= 0 ? process.argv[projectIndex + 1] : null;
  if (!project || project !== process.env.GCLOUD_PROJECT) throw new Error('--project must explicitly match GCLOUD_PROJECT. Scripts run with privileged IAM access.');
  const fullPath = path.resolve(scriptArg);
  const source = fs.readFileSync(fullPath, 'utf8');
  const { db, admin } = initializeFirebase();
  // Trusted operator code only: this runner is deliberately unavailable over HTTP.
  const AsyncFunction = Object.getPrototypeOf(async function() {}).constructor;
  try { console.log(await new AsyncFunction('db', 'admin', 'console', source)(db, admin, console)); }
  finally { await db.terminate(); await admin.deleteApp(admin.getApp()); }
}
main().catch(error => { console.error(error.message); process.exitCode = 1; });
