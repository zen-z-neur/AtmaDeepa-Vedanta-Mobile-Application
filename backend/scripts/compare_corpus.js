'use strict';
const fs = require('fs');
const fixture = JSON.parse(fs.readFileSync('atmadeepa/assets/content/ui_fixture.json', 'utf8'));
const draft = JSON.parse(fs.readFileSync('backend/artifacts/corpus_draft.json', 'utf8'));

const fixVersesByScripture = {};
for (const v of fixture.verses || []) {
  fixVersesByScripture[v.scriptureId] = (fixVersesByScripture[v.scriptureId] || 0) + 1;
}

const draftVersesByScripture = {};
for (const v of draft.verses || []) {
  draftVersesByScripture[v.scriptureId] = (draftVersesByScripture[v.scriptureId] || 0) + 1;
}

console.log('Scripture comparison (Fixture vs Draft):');
let totalFixture = 0;
let totalDraft = 0;
for (const s of draft.scriptures) {
  const fCount = fixVersesByScripture[s.id] || 0;
  const dCount = draftVersesByScripture[s.id] || 0;
  totalFixture += fCount;
  totalDraft += dCount;
  console.log(`${s.id.padEnd(25)} Fixture: ${String(fCount).padStart(4)} | Draft: ${String(dCount).padStart(4)} | Diff: ${dCount - fCount}`);
}
console.log(`TOTAL: Fixture: ${totalFixture} | Draft: ${totalDraft} | Diff: ${totalDraft - totalFixture}`);
