'use strict';
const {test} = require('node:test');
const assert = require('node:assert/strict');
const {searchTokens, postSearchTokens} = require('../lib/sangha_search');

test('search backfill uses the Flutter Unicode word and verse-address contract', () => {
  assert.deepEqual(searchTokens('गीता ज्ञान 2.47 GITA gita'), ['गीता', 'ज्ञान', '2', '47', 'gita']);
  assert.deepEqual(postSearchTokens({removed: true}), []);
  assert.deepEqual(postSearchTokens({title: 'Care', body: 'Care in practice', nickname: 'Maitri', verseReference: 'Gita 2.47', verseId: 'gita_2_47'}),
    ['care', 'in', 'practice', 'maitri', 'gita', '2', '47']);
  assert.equal(searchTokens('a'.repeat(200))[0].length, 64);
});
