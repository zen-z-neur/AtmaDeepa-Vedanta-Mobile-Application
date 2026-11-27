'use strict';

const { initializeFirebase } = require('../lib/firebase');

const obviousArtifacts = [
  /गैर[- ]द्वैत/u,
  /को लागी/u,
  /निष्क्रियता मा/u,
  /तपाइँलाई तपाइँको/u,
  /अध्याय\s*\d+[^।?!]{0,35}(?:पद|श्लोक)\s*\d+[^।?!]{0,60}वास्तविक प्रकृति/u,
];

function normalized(value) {
  return String(value || '').normalize('NFC').replace(/\s+/g, ' ').trim();
}

async function main() {
  const { db, admin } = initializeFirebase();
  try {
    const snapshot = await db.collection('verses').get();
    const rows = snapshot.docs.map(doc => ({ id: doc.id, ...doc.data() })).filter(row => row.isDeleted !== true);
    const duplicateMeaning = new Map();
    const duplicateCommentary = new Map();
    for (const row of rows) {
      const ne = row.translations?.ne || {};
      for (const [map, value] of [[duplicateMeaning, ne.meaning], [duplicateCommentary, ne.commentary]]) {
        const text = normalized(value);
        if (text.length < 45) continue;
        const ids = map.get(text) || [];
        ids.push(row.id);
        map.set(text, ids);
      }
    }

    const flagged = [];
    const byScripture = {};
    for (const row of rows) {
      const ne = row.translations?.ne || {};
      const reasons = [];
      for (const field of ['meaning', 'commentary', 'contemplation']) {
        const text = normalized(ne[field]);
        if (!text) reasons.push(`missing_${field}`);
        else {
          if (!/[\u0900-\u097f]/u.test(text)) reasons.push(`${field}_not_devanagari`);
          if (/[A-Za-z]{3,}/u.test(text)) reasons.push(`${field}_latin_text`);
          if (obviousArtifacts.some(pattern => pattern.test(text))) reasons.push(`${field}_translation_artifact`);
        }
      }
      if (ne.reviewStatus !== 'reviewed') reasons.push('not_reviewed');
      if (!normalized(ne.source)) reasons.push('missing_source');
      const meaning = normalized(ne.meaning), commentary = normalized(ne.commentary);
      if ((duplicateMeaning.get(meaning) || []).length > 1) reasons.push('duplicate_meaning');
      if ((duplicateCommentary.get(commentary) || []).length > 1) reasons.push('duplicate_commentary');
      if (reasons.length) {
        flagged.push({ id: row.id, scriptureId: row.scriptureId, reference: row.reference, reasons: [...new Set(reasons)] });
        byScripture[row.scriptureId] = (byScripture[row.scriptureId] || 0) + 1;
      }
    }
    console.log(JSON.stringify({
      totalVerses: rows.length,
      passed: rows.length - flagged.length,
      flagged: flagged.length,
      byScripture,
      records: flagged,
    }, null, 2));
  } finally {
    await db.terminate();
    await admin.deleteApp(admin.getApp());
  }
}

main().catch(error => {
  console.error(error.stack || error.message);
  process.exitCode = 1;
});
