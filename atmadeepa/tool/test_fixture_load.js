const fs = require('fs');
const path = require('path');

const fixturePath = path.join(__dirname, '../assets/content/ui_fixture.json');
const fixture = JSON.parse(fs.readFileSync(fixturePath, 'utf8'));
const verseMap = new Map();
fixture.verses.forEach(v => verseMap.set(v.id, v));

console.log('Loaded fixture with ' + verseMap.size + ' verses.');

