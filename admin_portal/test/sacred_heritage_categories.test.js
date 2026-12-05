'use strict';

const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { StudioStore, DEFAULT_CATEGORIES } = require('../studio/store');

test('Sacred Heritage has exact 8 categories in canonical order and migrates scriptures cleanly', () => {
  const heritageDefs = DEFAULT_CATEGORIES.filter(c => c.realm === 'SACRED_HERITAGE');
  assert.deepEqual(
    heritageDefs.map(c => [c.code, c.titleEnglish, c.sortOrder]),
    [
      ['VEDAS', 'Vedas & Sūktas', 5],
      ['ITIHASA', 'Itihāsa (Epics)', 6],
      ['PURANAS', 'Purāṇas & Māhātmyas', 7],
      ['KATHA', 'Vrata & Kathā', 8],
      ['DARSHANA_YOGA', 'Darśana & Yoga', 9],
      ['NITI_DHARMA', 'Dharma & Nīti Śāstras', 10],
      ['AGAMA_PUJA', 'Āgama, Tantra & Pūjā', 11],
      ['STOTRAS', 'Stotras, Mantras & Bhakti', 12],
    ],
  );

  const dataDir = fs.mkdtempSync(path.join(os.tmpdir(), 'atmadeepa_cats_test_'));
  try {
    fs.writeFileSync(path.join(dataDir, 'workspace.json'), JSON.stringify({
      meta: { schemaVersion: 2 },
      categories: [
        { code: 'PURANAS_VRATA', titleEnglish: 'Puranas & Vrata Katha', realm: 'SACRED_HERITAGE', sortOrder: 5 },
        { code: 'KATHA', titleEnglish: 'Kathā (Sacred & Folk)', realm: 'SACRED_HERITAGE', sortOrder: 8 },
        { code: 'STOTRAS', titleEnglish: 'Stotras & Mantras', realm: 'SACRED_HERITAGE', sortOrder: 9 },
      ],
      scriptures: [
        { id: 'shree_swasthani_vrata_katha', titleEnglish: 'Shree Swasthani Vrata Katha', realm: 'SACRED_HERITAGE', category: 'PURANAS_VRATA' },
        { id: 'durga_saptashati_chandi_path', titleEnglish: 'Durga Saptashati / Chandi Path', realm: 'SACRED_HERITAGE', category: 'STOTRAS' },
        { id: 'devi_mahatmya', titleEnglish: 'Devi Mahatmya', realm: 'SACRED_HERITAGE', category: 'PURANAS' },
        { id: 'garuda_purana_saroddhara', titleEnglish: 'Garuda Purana Saroddhara', realm: 'SACRED_HERITAGE', category: 'PURANAS' },
        { id: 'patanjali_yoga_sutras', titleEnglish: 'Patanjali Yoga Sutras', realm: 'SACRED_HERITAGE', category: 'DARSHANA_YOGA' },
      ],
      chapters: [],
      verses: [],
      reading_blocks: [],
      vidhi_steps: [],
      dictionary: [],
      concepts: [],
      faqs: [],
      canon: [],
      calendar_events: [],
    }));

    const store = new StudioStore({ dataDir });
    const cats = store.data.categories.filter(c => c.realm === 'SACRED_HERITAGE');
    assert.equal(cats.some(c => c.code === 'PURANAS_VRATA'), false);
    assert.deepEqual(cats.map(c => c.code), [
      'VEDAS',
      'ITIHASA',
      'PURANAS',
      'KATHA',
      'DARSHANA_YOGA',
      'NITI_DHARMA',
      'AGAMA_PUJA',
      'STOTRAS',
    ]);
    assert.equal(cats.find(c => c.code === 'KATHA').titleEnglish, 'Vrata & Kathā');
    assert.equal(cats.find(c => c.code === 'NITI_DHARMA').titleEnglish, 'Dharma & Nīti Śāstras');
    assert.equal(cats.find(c => c.code === 'STOTRAS').titleEnglish, 'Stotras, Mantras & Bhakti');

    const byId = Object.fromEntries(store.data.scriptures.map(s => [s.id, s.category]));
    assert.equal(byId.shree_swasthani_vrata_katha, 'KATHA');
    assert.equal(byId.durga_saptashati_chandi_path, 'PURANAS');
    assert.equal(byId.devi_mahatmya, 'PURANAS');
    assert.equal(byId.garuda_purana_saroddhara, 'PURANAS');
    assert.equal(byId.patanjali_yoga_sutras, 'DARSHANA_YOGA');
  } finally {
    fs.rmSync(dataDir, { recursive: true, force: true });
  }
});
