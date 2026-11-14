'use strict';

const fs = require('node:fs');
const path = require('node:path');
const { auditRelease } = require('../../website/shared/release_audit');

const args = process.argv.slice(2);
const summaryOnly = args.includes('--summary');
const fixturePath = args.find(arg => !arg.startsWith('--'))
  || path.join(__dirname, '../../atmadeepa/assets/content/ui_fixture.json');
const inventoryPath = path.join(__dirname, '../scripture_inventory.json');
const corpus = JSON.parse(fs.readFileSync(fixturePath, 'utf8'));
const report = auditRelease(
  corpus,
  JSON.parse(fs.readFileSync(inventoryPath, 'utf8')),
);

function summarizeAudit(audit, input) {
  const verseById = new Map((input.verses || []).map(verse => [verse.id, verse]));
  const affectedVerseIds = new Set();
  const errorsByType = new Map();
  const errorsByScripture = new Map();

  for (const error of audit.errors) {
    const separator = error.indexOf(': ');
    const detail = separator === -1 ? error : error.slice(separator + 2);
    const verseMatch = error.match(/^verses\/([^:]+):/);
    const type = detail
      .replace(/^(hi|ne)\.(meaning|commentary|contemplation) /, '$1 locale content ')
      .replace(/^(hi|ne)\.(anvaya|words|source) /, '$1 locale field ')
      .replace(/^missing English\/original field /, 'missing original field ');
    errorsByType.set(type, (errorsByType.get(type) || 0) + 1);

    if (!verseMatch) continue;
    const verseId = verseMatch[1];
    affectedVerseIds.add(verseId);
    const scriptureId = verseById.get(verseId)?.scriptureId || 'unknown';
    errorsByScripture.set(scriptureId, (errorsByScripture.get(scriptureId) || 0) + 1);
  }

  const sortCounts = counts => Object.fromEntries([...counts.entries()]
    .sort((left, right) => right[1] - left[1] || left[0].localeCompare(right[0])));
  return {
    passages: {
      total: (input.verses || []).length,
      affected: affectedVerseIds.size,
      passing: (input.verses || []).length - affectedVerseIds.size,
    },
    failedChecks: audit.errors.length,
    warnings: audit.warnings.length,
    errorTypes: sortCounts(errorsByType),
    failedChecksByScripture: sortCounts(errorsByScripture),
  };
}

const output = summaryOnly
  ? { fixturePath, summary: summarizeAudit(report, corpus) }
  : { counts: report.counts, errors: report.errors, warnings: report.warnings };
console.log(JSON.stringify(output, null, 2));
if (report.errors.length) process.exitCode = 1;
