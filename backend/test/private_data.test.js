'use strict';
const {test,after}=require('node:test');
const fs=require('node:fs');
const {initializeTestEnvironment,assertSucceeds,assertFails}=require('@firebase/rules-unit-testing');
const {doc,setDoc,getDoc,serverTimestamp}=require('firebase/firestore');
if(!process.env.FIRESTORE_EMULATOR_HOST) throw Error('Demo emulator required');
let env;
after(async()=>env?.cleanup());
for(const file of ['firestore.rules','firestore.sangha-live.rules']) {
 test(`private ownership including legacy paths: ${file}`,async()=>{
  env=await initializeTestEnvironment({projectId:'demo-private-data',firestore:{rules:fs.readFileSync(require.resolve('../'+file),'utf8')}});
  await env.clearFirestore();
  const owner=env.authenticatedContext('alice',{firebase:{sign_in_provider:'password'}}).firestore();
  const others=[env.unauthenticatedContext().firestore(),env.authenticatedContext('bob',{firebase:{sign_in_provider:'password'}}).firestore(),env.authenticatedContext('alice',{firebase:{sign_in_provider:'anonymous'}}).firestore()];
  const records={
   'users/alice':{displayName:'Seeker',dipaBalance:25},
   'users/alice/dipaTransactions/tx_1':{id:'tx_1',actionName:'Daily Check-in',amount:15,balanceAfter:25,timestamp:'2026-11-03T00:00:00Z'},
   'users/alice/chatHistory/chat':{message:'private'},
   'users/alice/userData/sync':{schemaVersion:1,userId:'alice',bookmarks:['bg_2_47'],positions:{gita:'bg_2_47'},settings:{verseNotes:{gita_1_1:'reflection'},userCalendarEvents:{ev_1:{id:'ev_1',title:'Gita Parayana',eventType:'PARAYANA',startDate:'2026-12-05',endDate:'2026-12-11',reminderEnabled:true,earlyReminderDays:2}},dipa:{balance:25,history:[],practiceBadges:{sadhana_1:'2026-11-03'}},preferences:{theme:'dark',uiLanguage:'ne',sadhanaSound:{track:'moonlight',music:false,bells:true,volume:0.35}},fontScale:1.1,sanskritFont:'Noto Serif Devanagari',readingLanguage:'en',layerOrder:['original'],visibleLayers:['original'],speechEngine:'device',speechVoice:'default',vagdhenuVoice:'default',tanpuraEnabled:true,granthaVaaniShowMeaning:true,granthaVaaniPauseSeconds:2,heritageFilters:{},pace:'Quick',sadhanaLog:{},chatHistory:[],seekerTitle:'Sadhaka',spiritualIntent:'Peace',avatarUrl:'preset:lotus',gender:'male',age:'31',occupation:'Developer'},revision:1,updatedAt:serverTimestamp()},
   'users/alice/milestones/sadhana_1':{badgeId:'sadhana_1',earnedDay:'2026-11-03',path:'sadhana',target:1,reward:5}
  };
  for(const [path,data] of Object.entries(records)) {
   await assertSucceeds(setDoc(doc(owner,path),data));
   await assertSucceeds(getDoc(doc(owner,path)));
   for(const other of others) {
    await assertFails(getDoc(doc(other,path)));
    await assertFails(setDoc(doc(other,path),data));
   }
  }
  await env.cleanup();env=null;
 });
}
