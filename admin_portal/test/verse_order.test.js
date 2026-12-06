'use strict';

const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const os = require('node:os');
const path = require('node:path');
const { StudioStore } = require('../studio/store');

test('Ashtavakra Gita verses follow verse numbers despite stale sort order', async t => {
  const dataDir = await fs.mkdtemp(path.join(os.tmpdir(), 'atmadeepa-verse-order-'));
  t.after(() => fs.rm(dataDir, { recursive: true, force: true }));

  const store = new StudioStore({ dataDir });
  const category = store.data.categories[0];
  store.data.scriptures.push({
    id: 'ashtavakra_gita',
    category: category.code,
    titleEnglish: 'Ashtavakra Gita',
  });
  store.data.chapters.push({
    id: 'ashtavakra_gita_ch_1',
    scriptureId: 'ashtavakra_gita',
    chapterNumber: 1,
    titleEnglish: 'Witness of All',
  });
  store.data.verses.push(
    { id: 'ashtavakra_gita_1_6', scriptureId: 'ashtavakra_gita', chapterNumber: 1, verseNumber: 6, sortOrder: 100 },
    { id: 'ashtavakra_gita_1_1', scriptureId: 'ashtavakra_gita', chapterNumber: 1, verseNumber: 1, sortOrder: 200 },
    { id: 'ashtavakra_gita_1_3', scriptureId: 'ashtavakra_gita', chapterNumber: 1, verseNumber: 3, sortOrder: 300 },
    { id: 'ashtavakra_gita_1_2', scriptureId: 'ashtavakra_gita', chapterNumber: 1, verseNumber: 2, sortOrder: 400 },
  );

  const reloadDir = await fs.mkdtemp(path.join(os.tmpdir(), 'atmadeepa-verse-order-reload-'));
  t.after(() => fs.rm(reloadDir, { recursive: true, force: true }));
  await fs.writeFile(path.join(reloadDir, 'workspace.json'), JSON.stringify(store.data));
  const loadedStore = new StudioStore({ dataDir: reloadDir });
  assert.deepEqual(
    loadedStore.data.verses.map(verse => verse.sortOrder),
    [1006, 1001, 1003, 1002],
  );

  const chapter = loadedStore.getTree().categories
    .find(item => item.code === category.code)
    .scriptures.find(item => item.id === 'ashtavakra_gita')
    .chapters[0];
  assert.deepEqual(chapter.verses.map(verse => verse.verseNumber), [1, 2, 3, 6]);
  assert.deepEqual(
    loadedStore.getChapter('ashtavakra_gita_ch_1').verses.map(verse => verse.verseNumber),
    [1, 2, 3, 6],
  );

  const savedVerse = loadedStore.upsertVerse({
    id: 'ashtavakra_gita_1_6',
    scriptureId: 'ashtavakra_gita',
    chapterNumber: 1,
    verseNumber: 6,
    sortOrder: 1,
  });
  assert.equal(savedVerse.sortOrder, 1006);
  assert.throws(
    () => loadedStore.moveVerse('ashtavakra_gita_1_6', -1),
    /canonical numeric order/,
  );
  assert.deepEqual(
    loadedStore.getTree().categories
      .find(item => item.code === category.code)
      .scriptures.find(item => item.id === 'ashtavakra_gita')
      .chapters[0].verses.map(verse => verse.verseNumber),
    [1, 2, 3, 6],
  );
});

test('other scriptures retain their configured verse ordering', async t => {
  const dataDir = await fs.mkdtemp(path.join(os.tmpdir(), 'atmadeepa-verse-order-'));
  t.after(() => fs.rm(dataDir, { recursive: true, force: true }));

  const store = new StudioStore({ dataDir });
  const category = store.data.categories[0];
  store.data.scriptures.push({
    id: 'custom_order_test',
    category: category.code,
    titleEnglish: 'Custom Order Test',
  });
  store.data.chapters.push({
    id: 'custom_order_test_ch_1',
    scriptureId: 'custom_order_test',
    chapterNumber: 1,
    titleEnglish: 'Chapter 1',
  });
  store.data.verses.push(
    { id: 'custom_order_test_1_2', scriptureId: 'custom_order_test', chapterNumber: 1, verseNumber: 2, sortOrder: 100 },
    { id: 'custom_order_test_1_1', scriptureId: 'custom_order_test', chapterNumber: 1, verseNumber: 1, sortOrder: 200 },
  );

  const chapter = store.getTree().categories
    .find(item => item.code === category.code)
    .scriptures.find(item => item.id === 'custom_order_test')
    .chapters[0];
  assert.deepEqual(chapter.verses.map(verse => verse.verseNumber), [2, 1]);
});
