'use strict';
const { spawn } = require('node:child_process');
const path = require('node:path');
const fs = require('node:fs');
const root = path.join(__dirname, '..');
const firebase = require.resolve('firebase-tools/lib/bin/firebase.js', { paths: [root, path.join(root, '..')] });
const javaCandidates = ['C:/Program Files/Android/Android Studio/jbr', process.env.JAVA_HOME].filter(Boolean);
const javaHome = javaCandidates.find(dir => fs.existsSync(path.join(dir, 'bin', process.platform === 'win32' ? 'java.exe' : 'java')));
const env = { ...process.env, GCLOUD_PROJECT: 'demo-atmadeepa-web', ...(javaHome ? { JAVA_HOME: javaHome } : {}) };
if (javaHome) {
  const originalPath = process.env.PATH || process.env.Path || '';
  for (const key of Object.keys(env)) if (key.toLowerCase() === 'path') delete env[key];
  env.PATH = `${path.join(javaHome, 'bin')}${path.delimiter}${originalPath}`;
}
console.log('Starting a disposable local Firebase environment. No production database is used.');
const child = spawn(process.execPath, [firebase, 'emulators:exec', '--project', 'demo-atmadeepa-web', '--config', 'firebase.preview.json', '--only', 'auth,firestore', 'node scripts/seed-preview.js'], { cwd: root, env, stdio: 'inherit' });
child.on('exit', code => { process.exitCode = code || 0; });
for (const signal of ['SIGINT', 'SIGTERM']) process.on(signal, () => child.kill(signal));
