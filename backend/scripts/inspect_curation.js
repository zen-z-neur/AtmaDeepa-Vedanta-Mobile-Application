'use strict';
const fs = require('fs');
const path = require('path');

const curationDir = 'backend/curation';
for (const file of fs.readdirSync(curationDir).sort()) {
  const full = path.join(curationDir, file);
  if (file.endsWith('.json')) {
    const d = JSON.parse(fs.readFileSync(full, 'utf8'));
    const vCount = d.verses ? Object.keys(d.verses).length : (Array.isArray(d) ? d.length : 0);
    console.log(`${file.padEnd(28)} scriptureId: ${(d.scriptureId || '').padEnd(20)} verses: ${vCount} reviewedLocales: ${JSON.stringify(d.reviewedLocales || [])}`);
  } else if (file.endsWith('.js')) {
    const d = require(path.resolve(full));
    const count = Object.keys(d).filter(k => k !== '__meta').length;
    console.log(`${file.padEnd(28)} (JS file) verses: ${count}`);
  }
}
