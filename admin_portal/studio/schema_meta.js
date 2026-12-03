'use strict';

const fs = require('node:fs');
const path = require('node:path');
const { REPO_ROOT } = require('./store');

const CLOUD_DATA_DIR = path.join(REPO_ROOT, 'cloud_data');

const STUDIO_TABLES = [
  {
    name: 'categories',
    label: 'Categories',
    group: 'content_core',
    storage: 'Studio + Firestore + Bundle',
    primaryKey: 'code',
    illustrationDir: 'covers',
    description: 'Two-realm taxonomy (Core Vedanta & Sacred Heritage) organizing scriptures into 12+ streams.',
    columns: [
      { name: 'code', type: 'TEXT (PK)', required: true, desc: 'Unique uppercase key e.g. UPANISHADS, KATHA' },
      { name: 'realm', type: 'TEXT', required: true, desc: 'CORE_VEDANTA or SACRED_HERITAGE' },
      { name: 'titleEnglish', type: 'TEXT', required: true, desc: 'Display title in English' },
      { name: 'titleSanskrit', type: 'TEXT', required: false, desc: 'Original Devanagari name' },
      { name: 'stream', type: 'TEXT', required: false, desc: 'Philosophical / cultural stream label' },
      { name: 'titles / streams / descriptions', type: 'JSON Map', required: false, desc: 'Localized EN, NE, HI, SA maps' },
      { name: 'sortOrder', type: 'INTEGER', required: false, desc: 'Order in Library & Studio explorer' },
    ],
    relations: [{ to: 'scriptures', label: '1 : N (category)', type: 'hasMany' }],
  },
  {
    name: 'scriptures',
    label: 'Scriptures',
    group: 'content_core',
    storage: 'Drift + Firestore + Bundle',
    primaryKey: 'id',
    illustrationDir: 'covers',
    secondaryIllustrationDir: 'Scriptures',
    description: 'Master scripture catalog supporting Shloka Study, Direct Reading (Katha), and Ritual Vidhi engines.',
    columns: [
      { name: 'id', type: 'TEXT (PK)', required: true, desc: 'Snake-case ID e.g. katha, gita, swasthani_vrata_katha' },
      { name: 'category', type: 'TEXT (FK -> categories.code)', required: true, desc: 'Parent category code' },
      { name: 'realm', type: 'TEXT', required: true, desc: 'CORE_VEDANTA | SACRED_HERITAGE' },
      { name: 'contentEngine', type: 'TEXT', required: true, desc: 'SHLOKA_STUDY | DIRECT_READING | RITUAL_VIDHI' },
      { name: 'authenticityTier', type: 'TEXT', required: true, desc: 'CANONICAL_SHASTRIC | TRADITIONAL_PARAMPARA | FOLK_CULTURAL | MORAL_WISDOM' },
      { name: 'titleEnglish / titleSanskrit', type: 'TEXT', required: true, desc: 'Primary English & Sanskrit titles' },
      { name: 'titles / translations', type: 'JSON Map', required: false, desc: 'EN, NE, HI localized titles, themes, summaries' },
      { name: 'hasSanskrit / hasShlokas / hasChapters', type: 'BOOLEAN', required: false, desc: 'Engine & reader capability flags' },
      { name: 'regionOrigin / primaryLanguage', type: 'TEXT', required: false, desc: 'UNIVERSAL, NEPAL, INDIA / sa, ne, hi, en' },
      { name: 'coverAssetPath / thumbnailUrl', type: 'TEXT (Media)', required: false, desc: 'Linked book cover in cloud_data/covers/' },
    ],
    relations: [
      { to: 'chapters', label: '1 : N (scriptureId)', type: 'hasMany' },
      { to: 'verses', label: '1 : N (scriptureId)', type: 'hasMany' },
      { to: 'reading_blocks', label: '1 : N (scriptureId)', type: 'hasMany' },
      { to: 'vidhi_steps', label: '1 : N (scriptureId)', type: 'hasMany' },
    ],
  },
  {
    name: 'chapters',
    label: 'Chapters & Sections',
    group: 'content_core',
    storage: 'Drift + Firestore + Bundle',
    primaryKey: 'id',
    illustrationDir: 'audio',
    description: 'Ordered chapters and preliminary/concluding sections (Purvanga, Stuti, Phalashruti) within each scripture.',
    columns: [
      { name: 'id', type: 'TEXT (PK)', required: true, desc: 'e.g. gita_ch_1, isha_ch1' },
      { name: 'scriptureId', type: 'TEXT (FK -> scriptures.id)', required: true, desc: 'Parent scripture ID' },
      { name: 'chapterNumber', type: 'INTEGER', required: true, desc: 'Sequence slot number' },
      { name: 'is_chapter', type: 'BOOLEAN', required: true, desc: 'true = main numbered chapter; false = extra section' },
      { name: 'sectionType', type: 'TEXT', required: false, desc: 'CHAPTER | PURVANGA | MANGALACHARANA | STUTI | DHYANA | UTTARANGA | PHALASHRUTI' },
      { name: 'titleEnglish / titleSanskrit / titles', type: 'TEXT / JSON', required: true, desc: 'Multilingual chapter titles' },
      { name: 'summary / summaries / vedanticReflection', type: 'JSON Map', required: false, desc: 'EN, NE, HI summaries & Vedantic notes' },
      { name: 'chapterBody', type: 'JSON Map', required: false, desc: 'Direct-reading formatted body (<heading>, <shloka>, <dialogue>, <note>)' },
      { name: 'audioAssetUrl', type: 'TEXT (Media)', required: false, desc: 'Linked audio recitation URL' },
    ],
    relations: [
      { to: 'verses', label: '1 : N (chapterNumber)', type: 'hasMany' },
      { to: 'reading_blocks', label: '1 : N (chapterNumber)', type: 'hasMany' },
      { to: 'vidhi_steps', label: '1 : N (chapterNumber)', type: 'hasMany' },
    ],
  },
  {
    name: 'verses',
    label: 'Verses (Shlokas)',
    group: 'content_units',
    storage: 'Drift + Firestore + Split Bundle',
    primaryKey: 'id',
    illustrationDir: 'audio',
    description: 'Primary study units for SHLOKA_STUDY texts with Sanskrit, IAST, Anvaya, multilingual word breakdown, and commentary.',
    columns: [
      { name: 'id', type: 'TEXT (PK)', required: true, desc: 'e.g. gita_1_1, katha_1_1' },
      { name: 'scriptureId', type: 'TEXT (FK -> scriptures.id)', required: true, desc: 'Parent scripture ID' },
      { name: 'chapterNumber / verseNumber', type: 'INTEGER', required: true, desc: 'Chapter & verse index' },
      { name: 'sanskritVerse', type: 'TEXT', required: true, desc: 'Original Devanagari shloka or mantra' },
      { name: 'transliteration / anvaya', type: 'TEXT', required: false, desc: 'IAST & Sanskrit prose word order' },
      { name: 'asItIsMeaning / vedanticExplanation', type: 'TEXT', required: false, desc: 'English meaning & Advaita commentary' },
      { name: 'wordBreakdown', type: 'JSON Array', required: false, desc: 'Word-by-word tokens & grammatical roles' },
      { name: 'translations', type: 'JSON Map', required: false, desc: 'EN, NE, HI meanings, commentaries, contemplations & words' },
      { name: 'isMahavakya / mahavakyaText', type: 'BOOLEAN / TEXT', required: false, desc: 'Highlights great Upanishadic declarations' },
    ],
    relations: [
      { to: 'user_bookmarks', label: 'referenced by', type: 'referenced' },
      { to: 'user_reflections', label: 'referenced by', type: 'referenced' },
    ],
  },
  {
    name: 'reading_blocks',
    label: 'Reading Blocks',
    group: 'content_units',
    storage: 'Drift + Firestore + Split Bundle',
    primaryKey: 'id',
    description: 'Ordered narrative units for DIRECT_READING scriptures (Kathas, Lok Katha, prose Puranas).',
    columns: [
      { name: 'id', type: 'TEXT (PK)', required: true, desc: 'e.g. swasthani_ch1_b1' },
      { name: 'scriptureId', type: 'TEXT (FK -> scriptures.id)', required: true, desc: 'Parent scripture ID' },
      { name: 'chapterNumber / blockNumber', type: 'INTEGER', required: true, desc: 'Chapter & block order' },
      { name: 'blockType', type: 'TEXT', required: true, desc: 'PROSE | HEADING | DIALOGUE | EMBEDDED_SHLOKA | PHALASHRUTI | MORAL' },
      { name: 'primaryText', type: 'TEXT', required: true, desc: 'Default vernacular narrative text' },
      { name: 'sanskritText / transliteration', type: 'TEXT', required: false, desc: 'Optional embedded shloka' },
      { name: 'contentTranslations / vedanticExplanation', type: 'JSON Map', required: false, desc: 'EN, NE, HI narrative & optional reflection' },
    ],
    relations: [{ to: 'user_library_bookmarks', label: 'referenced by', type: 'referenced' }],
  },
  {
    name: 'vidhi_steps',
    label: 'Vidhi Steps',
    group: 'content_units',
    storage: 'Drift + Firestore + Split Bundle',
    primaryKey: 'id',
    description: 'Ordered ritual & Puja steps for RITUAL_VIDHI guides (Samagri, Sankalpa, Puja, Mantra, Aarti).',
    columns: [
      { name: 'id', type: 'TEXT (PK)', required: true, desc: 'e.g. nitya_puja_ch1_s1' },
      { name: 'scriptureId', type: 'TEXT (FK -> scriptures.id)', required: true, desc: 'Parent scripture ID' },
      { name: 'chapterNumber / stepNumber', type: 'INTEGER', required: true, desc: 'Chapter & step sequence' },
      { name: 'stepType', type: 'TEXT', required: true, desc: 'SAMAGRI | SANKALPA | PUJA_STEP | MANTRA | AARTI | VISARJANA' },
      { name: 'titleTranslations / instructionTranslations', type: 'JSON Map', required: true, desc: 'EN, NE, HI step titles & instructions' },
      { name: 'mantraSanskrit / mantraTransliteration', type: 'TEXT', required: false, desc: 'Optional Sanskrit ritual mantra' },
      { name: 'vedanticSymbolism', type: 'JSON Map', required: false, desc: 'EN, NE, HI inner spiritual symbolism' },
    ],
    relations: [{ to: 'user_library_bookmarks', label: 'referenced by', type: 'referenced' }],
  },
  {
    name: 'dictionary',
    label: 'Sanskrit Dictionary',
    group: 'knowledge',
    storage: 'Drift + Firestore + Bundle',
    primaryKey: 'id',
    description: 'Vedantic philosophical lexicon with etymology, grammar, literal/spiritual meanings, and classical analogies.',
    columns: [
      { name: 'id', type: 'TEXT (PK)', required: true, desc: 'Term slug e.g. atman, brahman, maya' },
      { name: 'sanskritWord / transliteration', type: 'TEXT', required: true, desc: 'Devanagari headword & IAST' },
      { name: 'rootAndBreakdown / category', type: 'TEXT', required: false, desc: 'Dhatu root & ontology group' },
      { name: 'literalMeaning / vedanticMeaning / classicalAnalogy', type: 'TEXT', required: false, desc: 'English glossary fields' },
      { name: 'translations', type: 'JSON Map', required: false, desc: 'EN, NE, HI full lexicon fields' },
      { name: 'keyVerses', type: 'JSON Array', required: false, desc: 'Linked verse IDs' },
    ],
    relations: [],
  },
  {
    name: 'concepts',
    label: 'Vedanta Concepts',
    group: 'knowledge',
    storage: 'Drift + Firestore + Bundle',
    primaryKey: 'id',
    illustrationDir: 'concepts',
    description: 'Core Advaita Prakriyas & teachings paired with bespoke concept illustrations in cloud_data/concepts/.',
    columns: [
      { name: 'id', type: 'TEXT (PK)', required: true, desc: 'Concept slug e.g. atman, adhyasa, pancha_koshas' },
      { name: 'titleEnglish / titleSanskrit', type: 'TEXT', required: true, desc: 'Concept titles' },
      { name: 'coreDefinition / analogy / deepExplanation / practicalInsight', type: 'TEXT', required: false, desc: 'Structured teaching layers' },
      { name: 'translations', type: 'JSON Map', required: false, desc: 'EN, NE, HI full concept layers' },
      { name: 'relatedVerseIds', type: 'JSON Array', required: false, desc: 'Cross-referenced shlokas' },
    ],
    relations: [],
  },
  {
    name: 'faqs',
    label: 'Acharya FAQs',
    group: 'knowledge',
    storage: 'Drift + Firestore + Bundle',
    primaryKey: 'id',
    description: 'Curated Q&A dialogues addressing seeker questions on Vedanta, practice, and daily life.',
    columns: [
      { name: 'id', type: 'TEXT (PK)', required: true, desc: 'FAQ slug' },
      { name: 'category / scriptureReference', type: 'TEXT', required: false, desc: 'Topic & scriptural citation' },
      { name: 'questionEnglish / quickAnswerEnglish', type: 'TEXT', required: true, desc: 'English Q&A' },
      { name: 'questionNepali / quickAnswerNepali', type: 'TEXT', required: false, desc: 'Nepali Q&A' },
      { name: 'questionHindi / quickAnswerHindi', type: 'TEXT', required: false, desc: 'Hindi Q&A' },
    ],
    relations: [],
  },
  {
    name: 'canon',
    label: '108 Upanishad Canon',
    group: 'knowledge',
    storage: 'Studio + Firestore + Bundle',
    primaryKey: 'id',
    description: 'Muktika 108 Upanishad directory linking Veda origins and available full-text scriptures.',
    columns: [
      { name: 'id / number', type: 'TEXT / INTEGER', required: true, desc: 'Canonical index (1..108)' },
      { name: 'nameEnglish / nameSanskrit', type: 'TEXT', required: true, desc: 'Upanishad name' },
      { name: 'veda', type: 'TEXT', required: true, desc: 'Rigveda, Shukla/Krishna Yajurveda, Samaveda, Atharvaveda' },
      { name: 'availableScriptureId', type: 'TEXT (FK -> scriptures.id)', required: false, desc: 'Links to full scripture when available' },
      { name: 'briefTheme / translations', type: 'TEXT / JSON', required: false, desc: 'Central Mahavakya/theme in EN, NE, HI' },
    ],
    relations: [{ to: 'scriptures', label: 'links to', type: 'references' }],
  },
  {
    name: 'calendar_events',
    label: 'Sacred Calendar Events',
    group: 'time_media',
    storage: 'Drift + Firestore + Bundle',
    primaryKey: 'id',
    description: 'Nepal, India, and Universal Vedanta occasions governed by Solar (BS/AD) or Lunar (Tithi) calendars with 7d/3d/1d reminders & recommended scriptures.',
    columns: [
      { name: 'id', type: 'TEXT (PK)', required: true, desc: 'Event slug e.g. gita_jayanti, maghe_makar_sankranti' },
      { name: 'titleEn / titleNe / titleHi / titleSanskrit', type: 'TEXT', required: true, desc: 'Multilingual event titles' },
      { name: 'category / region', type: 'TEXT', required: true, desc: 'FESTIVAL, VRATA, JAYANTI, EKADASHI, PURNIMA, SANKRANTI... | NEPAL, INDIA, BOTH, UNIVERSAL' },
      { name: 'calendarSystem / dateType', type: 'TEXT', required: true, desc: 'LUNAR (LUNAR_TITHI) | SOLAR (FIXED_BS, FIXED_AD, EXACT_AD)' },
      { name: 'lunarMonth / lunarPaksha / lunarTithi', type: 'INT / TEXT', required: false, desc: 'Panchanga lunar recurrence rule (Amanta 0..12, SHUKLA/KRISHNA/ANY, 1..15)' },
      { name: 'bsMonth / bsDay / adMonth / adDay', type: 'INT', required: false, desc: 'Solar BS or Gregorian AD recurring month & day' },
      { name: 'recommendedScriptureIds', type: 'JSON Array', required: false, desc: 'Scriptures highlighted for this occasion' },
      { name: 'showOnHome / notifyPhone / notifyInApp / earlyReminderDays', type: 'BOOL / INT', required: false, desc: 'Home spotlight & 7d/3d/1d/day-of notification controls' },
    ],
    relations: [{ to: 'scriptures', label: 'recommends', type: 'references' }],
  },
];

const MOBILE_USER_TABLES = [
  { name: 'user_bookmarks', label: 'User Bookmarks', desc: 'Local user verse bookmarks & personal notes (FK -> verses.id)', columns: ['verseId (PK)', 'createdAt', 'tagsJson', 'note'] },
  { name: 'user_reading_positions', label: 'Verse Reading Positions', desc: 'Last read verse & scroll position per scripture (FK -> scriptures.id, verses.id)', columns: ['scriptureId (PK)', 'verseId', 'chapterNumber', 'scrollOffset', 'updatedAt'] },
  { name: 'user_reflections', label: 'User Reflections', desc: 'Personal contemplation journal notes linked to verses (FK -> verses.id)', columns: ['id (PK)', 'verseId', 'noteText', 'createdAt', 'updatedAt'] },
  { name: 'user_library_bookmarks', label: 'Library Bookmarks', desc: 'Bookmarks for DIRECT_READING blocks and RITUAL_VIDHI steps', columns: ['unitId (PK)', 'scriptureId', 'contentEngine', 'chapterNumber', 'note'] },
  { name: 'user_library_positions', label: 'Library Reading Positions', desc: 'Resume position for Kathas & Puja guides', columns: ['scriptureId (PK)', 'contentEngine', 'unitId', 'chapterNumber', 'scrollOffset'] },
  { name: 'user_calendar_events', label: 'Personal Calendar Events', desc: 'User-created 1-day or multi-day Parayana/Vrata/Sankalpa schedules', columns: ['id (PK)', 'title', 'eventType', 'startDate', 'endDate', 'linkedScriptureId'] },
  { name: 'content_sync_metadata', label: 'Content Sync Metadata', desc: 'Tracks installed release version, checksums, and delta sync timestamps', columns: ['keyName (PK)', 'contentVersion', 'checksum', 'lastSyncedAt'] },
];

function buildAssetFolderSummary() {
  const folders = [
    { key: 'covers', label: 'Book Covers', desc: 'Portrait scripture covers synced to app Home & Library', sampleDir: 'covers' },
    { key: 'concepts', label: 'Concept Illustrations', desc: 'Visual analogies for Advaita Vedanta concepts', sampleDir: 'concepts' },
    { key: 'inner_states', label: 'Inner State Cards', desc: 'Emotional & meditative guidance artwork (male/female/neutral)', sampleDir: 'inner_states' },
    { key: 'Scriptures', label: 'Scripture Banners', desc: 'Header banner cards for scripture detail pages', sampleDir: 'Scriptures' },
    { key: 'audio', label: 'Audio & Chants', desc: 'Shloka recitations (.ogg) and Sadhana ambient/classical tracks', sampleDir: 'audio' },
    { key: 'content', label: 'Offline Bundles', desc: 'Gzipped catalog_index, search_index, split scripture bundles & ui_fixture', sampleDir: 'content' },
  ];
  const imgExts = new Set(['.jpg', '.jpeg', '.png', '.webp', '.gif']);
  return folders.map(f => {
    const abs = path.join(CLOUD_DATA_DIR, f.sampleDir);
    const files = [];
    const walk = dir => {
      if (!fs.existsSync(dir)) return;
      for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
        const full = path.join(dir, e.name);
        if (e.isDirectory()) walk(full);
        else if (e.isFile() && !e.name.startsWith('.')) {
          files.push(path.relative(CLOUD_DATA_DIR, full).replace(/\\/g, '/'));
        }
      }
    };
    walk(abs);
    const samples = files
      .filter(rel => imgExts.has(path.extname(rel).toLowerCase()))
      .sort()
      .slice(0, 8)
      .map(rel => ({ relPath: rel, filename: path.basename(rel), url: `/cloud_data/${rel}` }));
    return { ...f, fileCount: files.length, samples };
  });
}

function resolveCoverMap() {
  const dirs = [
    { rel: 'covers', abs: path.join(CLOUD_DATA_DIR, 'covers') },
    { rel: 'Scriptures', abs: path.join(CLOUD_DATA_DIR, 'Scriptures') },
  ];
  const extRank = { '.webp': 3, '.jpg': 2, '.jpeg': 2, '.png': 1 };
  const map = new Map();
  const bestRank = new Map();
  for (const d of dirs) {
    if (!fs.existsSync(d.abs)) continue;
    for (const fname of fs.readdirSync(d.abs)) {
      const ext = path.extname(fname).toLowerCase();
      const rank = extRank[ext] || 0;
      if (!rank) continue;
      const stem = path.basename(fname, path.extname(fname));
      const folderBonus = d.rel === 'covers' ? 10 : 0;
      const score = folderBonus + rank;
      if (!map.has(stem) || score > (bestRank.get(stem) || 0)) {
        map.set(stem, `/cloud_data/${d.rel}/${fname}`);
        bestRank.set(stem, score);
      }
    }
  }
  return map;
}

function resolveConceptIllustrationMap() {
  const dir = path.join(CLOUD_DATA_DIR, 'concepts');
  const map = new Map();
  if (!fs.existsSync(dir)) return map;
  for (const fname of fs.readdirSync(dir)) {
    const stem = path.basename(fname, path.extname(fname)).toLowerCase();
    map.set(stem, `/cloud_data/concepts/${fname}`);
    if (stem.startsWith('concept_')) {
      map.set(stem.slice('concept_'.length), `/cloud_data/concepts/${fname}`);
    }
  }
  return map;
}

function getDatabaseSchemaSnapshot(store) {
  const summary = store.getSummary();
  const coverMap = resolveCoverMap();
  const conceptArtMap = resolveConceptIllustrationMap();

  const tables = STUDIO_TABLES.map(t => {
    let count = 0;
    if (t.name === 'categories') count = store.data.categories.length;
    else count = store.data[t.name]?.length || 0;
    return { ...t, rowCount: count };
  });

  const mediaBuckets = buildAssetFolderSummary();
  const conceptsWithArt = (store.data.concepts || []).map(c => ({
    id: c.id,
    titleEnglish: c.titleEnglish,
    titleSanskrit: c.titleSanskrit,
    illustrationUrl: conceptArtMap.get(String(c.id).toLowerCase()) || conceptArtMap.get(`concept_${String(c.id).toLowerCase()}`) || null,
  }));
  const scripturesWithArt = (store.data.scriptures || []).map(s => ({
    id: s.id,
    titleEnglish: s.titleEnglish,
    category: s.category,
    contentEngine: s.contentEngine,
    coverUrl: coverMap.get(s.id) || null,
  }));

  return {
    schemaVersion: summary.meta?.schemaVersion || 2,
    lastPublishedVersion: summary.meta?.lastPublishedVersion || null,
    tables,
    mobileUserTables: MOBILE_USER_TABLES,
    mediaBuckets,
    illustrationsPreview: {
      scriptures: scripturesWithArt,
      concepts: conceptsWithArt,
    },
  };
}

function queryTableRows(store, tableName, { q = '', filterField = '', filterVal = '', page = 1, pageSize = 50, sortBy = '', sortDir = 'asc' } = {}) {
  const rowsRaw = tableName === 'categories' ? (store.data.categories || []) : store.data[tableName];
  if (!Array.isArray(rowsRaw)) {
    const err = new Error(`Unknown database table "${tableName}".`);
    err.status = 404;
    throw err;
  }

  const coverMap = resolveCoverMap();
  const conceptArtMap = resolveConceptIllustrationMap();

  let rows = rowsRaw.map(r => {
    if (tableName === 'scriptures') {
      return { ...r, _coverUrl: coverMap.get(r.id) || null };
    }
    if (tableName === 'concepts') {
      const art = conceptArtMap.get(String(r.id).toLowerCase()) || null;
      return { ...r, _illustrationUrl: art };
    }
    return r;
  });

  const needle = String(q || '').trim().toLowerCase();
  if (needle) {
    rows = rows.filter(r => JSON.stringify(r).toLowerCase().includes(needle));
  }
  if (filterField && filterVal) {
    rows = rows.filter(r => String(r[filterField] ?? '').toLowerCase() === String(filterVal).toLowerCase());
  }

  if (sortBy) {
    const dir = sortDir === 'desc' ? -1 : 1;
    rows = [...rows].sort((a, b) => {
      const av = a[sortBy];
      const bv = b[sortBy];
      if (typeof av === 'number' && typeof bv === 'number') return (av - bv) * dir;
      return String(av ?? '').localeCompare(String(bv ?? '')) * dir;
    });
  }

  const total = rows.length;
  const safeSize = Math.min(200, Math.max(10, Number(pageSize) || 50));
  const totalPages = Math.max(1, Math.ceil(total / safeSize));
  const safePage = Math.min(totalPages, Math.max(1, Number(page) || 1));
  const start = (safePage - 1) * safeSize;
  const slice = rows.slice(start, start + safeSize);

  return {
    table: tableName,
    total,
    page: safePage,
    pageSize: safeSize,
    totalPages,
    rows: slice,
  };
}

module.exports = {
  STUDIO_TABLES,
  MOBILE_USER_TABLES,
  getDatabaseSchemaSnapshot,
  queryTableRows,
  resolveCoverMap,
  resolveConceptIllustrationMap,
};
