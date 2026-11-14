'use strict';
const fs = require('fs');
const fixture = JSON.parse(fs.readFileSync('atmadeepa/assets/content/ui_fixture.json', 'utf8'));
const inventory = JSON.parse(fs.readFileSync('backend/scripture_inventory.json', 'utf8'));

const versesByScripture = {};
for (const v of fixture.verses) {
  if (!versesByScripture[v.scriptureId]) versesByScripture[v.scriptureId] = [];
  versesByScripture[v.scriptureId].push(v);
}

console.log('Scripture Completeness Audit:');
for (const item of inventory.scriptures) {
  const verses = versesByScripture[item.id] || [];
  const target = item.targetUnits;
  const count = verses.length;
  
  let missingSanskrit = 0;
  let missingTranslit = 0;
  let missingMeaning = 0;
  let missingExpl = 0;
  let missingHi = 0;
  let missingNe = 0;
  let missingAnvaya = 0;
  let missingWords = 0;
  
  for (const v of verses) {
    if (!v.sanskritVerse || !v.sanskritVerse.trim()) missingSanskrit++;
    if (!v.transliteration || !v.transliteration.trim()) missingTranslit++;
    if (!v.asItIsMeaning || !v.asItIsMeaning.trim()) missingMeaning++;
    if (!v.vedanticExplanation || !v.vedanticExplanation.trim()) missingExpl++;
    if (!v.anvaya || !v.anvaya.trim()) missingAnvaya++;
    if (!v.wordBreakdown || v.wordBreakdown.length === 0) missingWords++;
    
    const hi = v.translations && v.translations.hi;
    if (!hi || !hi.meaning || !hi.meaning.trim()) missingHi++;
    
    const ne = v.translations && v.translations.ne;
    if (!ne || !ne.meaning || !ne.meaning.trim()) missingNe++;
  }
  
  const statusParts = [];
  if (count !== target) statusParts.push(`UNITS: ${count}/${target}`);
  if (missingSanskrit > 0) statusParts.push(`missing sanskrit: ${missingSanskrit}`);
  if (missingMeaning > 0) statusParts.push(`missing EN meaning: ${missingMeaning}`);
  if (missingExpl > 0) statusParts.push(`missing explanation: ${missingExpl}`);
  if (missingHi > 0) statusParts.push(`missing HI: ${missingHi}`);
  if (missingNe > 0) statusParts.push(`missing NE: ${missingNe}`);
  if (missingTranslit > 0) statusParts.push(`missing translit: ${missingTranslit}`);
  if (missingAnvaya > 0) statusParts.push(`missing anvaya: ${missingAnvaya}`);
  if (missingWords > 0) statusParts.push(`missing words: ${missingWords}`);
  
  const statusStr = statusParts.length === 0 ? 'COMPLETE (all fields present)' : statusParts.join(' | ');
  console.log(`[${item.id}] (${count}/${target}): ${statusStr}`);
}
