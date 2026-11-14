'use strict';
const fs = require('node:fs');
const path = require('node:path');
const { auditCorpus } = require('../content_schema');
const file = process.argv[2] || path.join(__dirname, '../../atmadeepa/assets/content/ui_fixture.json');
const { corpus, ...report } = auditCorpus(JSON.parse(fs.readFileSync(file, 'utf8')));
console.log(JSON.stringify(report, null, 2));
if (report.errors.length) process.exitCode = 1;
