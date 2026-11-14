'use strict';
const fs = require('node:fs');
const path = require('node:path');
const auth = require('firebase-tools/lib/auth');
async function main() {
 const project = 'atmadipa-1b2a1';
 const phase = process.argv.includes('--after') ? 'after' : 'before';
 const account = auth.getGlobalDefaultAccount();
 if (!account) throw Error('Firebase CLI login unavailable');
 const token = await auth.getAccessToken(account.tokens.refresh_token, ['https://www.googleapis.com/auth/cloud-platform']);
 async function read(url, optional=false) {
  const r = await fetch(url,{headers:{Authorization:`Bearer ${token.access_token}`}});
  if(optional && r.status===404) return {};
  if(!r.ok) throw Error(`Cloud audit HTTP ${r.status}`);
  return r.json();
 }
 const release=await read(`https://firebaserules.googleapis.com/v1/projects/${project}/releases/cloud.firestore`);
 const rules=await read(`https://firebaserules.googleapis.com/v1/${release.rulesetName}`);
 const source=rules.source.files.find(f=>f.name.endsWith('.rules')).content;
 const folder=path.join(__dirname,'../artifacts');
 if(phase==='before') fs.writeFileSync(path.join(folder,'private-data-before-live.rules'),source);
 const local=fs.readFileSync(path.join(__dirname,'../firestore.sangha-live.rules'),'utf8');
 const stats={project,phase,sourceMatches:source.replace(/\r\n/g,'\n')===local.replace(/\r\n/g,'\n'),users:0,canonicalSnapshots:0,legacyWallets:0,canonicalWallets:0,accountsWithCloudNotes:0,accountsWithCloudChats:0};
 const base=`https://firestore.googleapis.com/v1/projects/${project}/databases/(default)/documents`;
 let page='';
 do {
  const users=await read(`${base}/users?pageSize=100${page?'&pageToken='+encodeURIComponent(page):''}`);
  for(const user of users.documents||[]) {
   stats.users++;
   if(user.fields?.dipaData || user.fields?.dipaBalance) stats.legacyWallets++;
   const sync=await read(`https://firestore.googleapis.com/v1/${user.name}/userData/sync`,true);
   if(sync.name) stats.canonicalSnapshots++;
   const settings=sync.fields?.settings?.mapValue?.fields||{};
   if(settings.dipa) stats.canonicalWallets++;
   if(Object.keys(settings.verseNotes?.mapValue?.fields||{}).length) stats.accountsWithCloudNotes++;
   if(settings.chatHistory?.arrayValue?.values?.length) stats.accountsWithCloudChats++;
  }
  page=users.nextPageToken||'';
 } while(page);
 if(phase==='after') {
  stats.guestChecks={};
  for(const p of ['users/verification-only','users/verification-only/userData/sync','users/verification-only/chatHistory/verification-only','sanghaMembers/verification-only']) {
   const r=await fetch(`${base}/${p}`);stats.guestChecks[p]=r.status;
   if(![401,403].includes(r.status)) throw Error('Guest access not denied');
  }
  if(!stats.sourceMatches) throw Error('Released rules differ from source');
 }
 fs.writeFileSync(path.join(folder,`private-data-${phase}-audit.json`),JSON.stringify(stats,null,2));
 console.log(JSON.stringify(stats));
}
main().catch(e=>{console.error(e.message);process.exitCode=1;});
