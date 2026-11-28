'use strict';

const fs = require('node:fs');
const path = require('node:path');
const zlib = require('node:zlib');
const { createHash } = require('node:crypto');

const COLLECTIONS = [
  'scriptures',
  'chapters',
  'verses',
  'reading_blocks',
  'vidhi_steps',
  'dictionary',
  'concepts',
  'faqs',
  'canon',
];

const DEFAULT_CATEGORIES = [
  {
    code: 'UPANISHADS',
    realm: 'CORE_VEDANTA',
    titleEnglish: 'Major Upanishads',
    titleSanskrit: 'उपनिषदः',
    stream: 'Śruti Prasthāna',
    description: 'Revelations of the Self and pure consciousness.',
    sortOrder: 1,
  },
  {
    code: 'BHAGAVAD_GITA',
    realm: 'CORE_VEDANTA',
    titleEnglish: 'Bhagavad Gita',
    titleSanskrit: 'भगवद्गीता',
    stream: 'Smṛti Prasthāna',
    description: 'Krishna and Arjuna’s dialogue on action, devotion and Self-knowledge.',
    sortOrder: 2,
  },
  {
    code: 'BRAHMA_SUTRAS',
    realm: 'CORE_VEDANTA',
    titleEnglish: 'Brahma Sutras',
    titleSanskrit: 'ब्रह्मसूत्राणि',
    stream: 'Nyāya Prasthāna',
    description: 'Badarayana’s systematic inquiry into the teachings of the Upanishads.',
    sortOrder: 3,
  },
  {
    code: 'PRAKARANA_GRANTHAS',
    realm: 'CORE_VEDANTA',
    titleEnglish: 'Prakarana Granthas',
    titleSanskrit: 'प्रकरणग्रन्थाः',
    stream: 'Foundational manuals',
    description: 'Treatises introducing discrimination, inquiry and the foundations of Vedanta.',
    sortOrder: 4,
  },
  {
    code: 'VEDAS',
    realm: 'SACRED_HERITAGE',
    titleEnglish: 'Vedas & Sūktas',
    titleSanskrit: 'वेदाः',
    stream: 'Śruti Saṃhitā',
    description: 'Vedic hymns, Śānti Mantras, and foundational Sūktas of Sanātana tradition.',
    sortOrder: 5,
  },
  {
    code: 'ITIHASA',
    realm: 'SACRED_HERITAGE',
    titleEnglish: 'Itihāsa (Epics)',
    titleSanskrit: 'इतिहासः',
    stream: 'Epic Heritage',
    description: 'Rāmāyaṇa, Mahābhārata, Bhānubhakta Rāmāyaṇa, and Yoga Vāsiṣṭha.',
    sortOrder: 6,
  },
  {
    code: 'PURANAS',
    realm: 'SACRED_HERITAGE',
    titleEnglish: 'Purāṇas & Māhātmyas',
    titleSanskrit: 'पुराणानि',
    stream: 'Paurāṇika Tradition',
    description: 'Devī Māhātmya (Durgā Saptaśatī), Bhāgavata, Nepāl Māhātmya, and sacred chronicles.',
    sortOrder: 7,
  },
  {
    code: 'KATHA',
    realm: 'SACRED_HERITAGE',
    titleEnglish: 'Kathā (Sacred & Folk)',
    titleSanskrit: 'कथाः',
    stream: 'Storytelling & Vrata',
    description: 'Swasthani Vrata Kathā, Satyanārāyaṇa, Nepali & Indian legends, and moral tales.',
    sortOrder: 8,
  },
  {
    code: 'STOTRAS',
    realm: 'SACRED_HERITAGE',
    titleEnglish: 'Stotras & Mantras',
    titleSanskrit: 'स्तोत्राणि',
    stream: 'Devotional Chants',
    description: 'Hanumān Chālīsā, Sahasranāmas, Aṣṭakams, Kavachas, and daily Āratīs.',
    sortOrder: 9,
  },
  {
    code: 'DARSHANA_YOGA',
    realm: 'SACRED_HERITAGE',
    titleEnglish: 'Darśana & Yoga',
    titleSanskrit: 'दर्शनं योगश्च',
    stream: 'Contemplative Philosophy',
    description: 'Patañjali Yoga Sūtras, Sāṃkhya, Bhakti Sūtras, and Eastern contemplative wisdom.',
    sortOrder: 10,
  },
  {
    code: 'AGAMA_PUJA',
    realm: 'SACRED_HERITAGE',
    titleEnglish: 'Āgama, Tantra & Pūjā',
    titleSanskrit: 'आगमः पूजा च',
    stream: 'Sacred Ritual & Practice',
    description: 'Śiva Sūtras, Vijñāna Bhairava, and festival Pūjā Vidhi guides.',
    sortOrder: 11,
  },
  {
    code: 'NITI_DHARMA',
    realm: 'SACRED_HERITAGE',
    titleEnglish: 'Nīti, Dharma & Śāstras',
    titleSanskrit: 'नीतिः शास्त्रं च',
    stream: 'Ethics & Classical Sciences',
    description: 'Chāṇakya Nīti, Vidura Nīti, Subhāṣitas, Saṃskāras, and classical sciences.',
    sortOrder: 12,
  },
];

const CORE_VEDANTA_CODES = new Set(['UPANISHADS', 'BHAGAVAD_GITA', 'BRAHMA_SUTRAS', 'PRAKARANA_GRANTHAS']);

const REPO_ROOT = path.resolve(__dirname, '../..');
const DATA_DIR = path.resolve(__dirname, '../studio_data');
const WORKSPACE_FILE = path.join(DATA_DIR, 'workspace.json');
const BACKUP_DIR = path.join(DATA_DIR, 'backups');
const CLOUD_FIXTURE_GZ = path.join(REPO_ROOT, 'cloud_data', 'content', 'ui_fixture.json.gz');
const CLOUD_COVERS_DIR = path.join(REPO_ROOT, 'cloud_data', 'covers');
const GITHUB_RAW_BASE = 'https://raw.githubusercontent.com/zen-z-neur/AtmaDeepa-Vedanta-Mobile-Application/main/cloud_data';

function canonicalJson(value) {
  if (Array.isArray(value)) return `[${value.map(canonicalJson).join(',')}]`;
  if (value && typeof value === 'object') {
    return `{${Object.keys(value)
      .sort()
      .map(k => `${JSON.stringify(k)}:${canonicalJson(value[k])}`)
      .join(',')}}`;
  }
  return JSON.stringify(value);
}

function hashRecord(row) {
  return createHash('sha256').update(canonicalJson(row)).digest('hex');
}

function slugId(text, fallback = 'item') {
  const cleaned = String(text || '')
    .normalize('NFKD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '_')
    .replace(/^_+|_+$/g, '')
    .slice(0, 80);
  return cleaned || `${fallback}_${Date.now().toString(36)}`;
}

function categoryCode(text) {
  const cleaned = String(text || '')
    .normalize('NFKD')
    .replace(/[\u0300-\u036f]/g, '')
    .toUpperCase()
    .replace(/[^A-Z0-9]+/g, '_')
    .replace(/^_+|_+$/g, '')
    .slice(0, 60);
  return cleaned || 'CUSTOM_CATEGORY';
}

function ensureDirs(dataDir = DATA_DIR, backupDir = BACKUP_DIR) {
  fs.mkdirSync(dataDir, { recursive: true });
  fs.mkdirSync(backupDir, { recursive: true });
  fs.mkdirSync(CLOUD_COVERS_DIR, { recursive: true });
}

function normalizeCategory(code) {
  const c = String(code || '').trim().toUpperCase().replace(/\s+/g, '_');
  if (c === 'GITA' || c === 'BHAGAVADGITA') return 'BHAGAVAD_GITA';
  if (c === 'BRAHMASUTRA' || c === 'BRAHMASUTRAS') return 'BRAHMA_SUTRAS';
  if (c === 'UPANISHAD') return 'UPANISHADS';
  if (c === 'PRAKARANA') return 'PRAKARANA_GRANTHAS';
  if (c === 'VEDA' || c === 'SAMHITA' || c === 'SUKTA') return 'VEDAS';
  if (c === 'EPICS' || c === 'RAMAYANA' || c === 'MAHABHARATA') return 'ITIHASA';
  if (c === 'PURANA' || c === 'MAHATMYA' || c === 'CHANDI') return 'PURANAS';
  if (c === 'KATHAS' || c === 'VRATA_KATHA' || c === 'LOK_KATHA' || c === 'STORY' || c === 'STORIES') return 'KATHA';
  if (c === 'STOTRA' || c === 'CHALISA' || c === 'MANTRA' || c === 'MANTRAS') return 'STOTRAS';
  if (c === 'YOGA' || c === 'DARSHANA') return 'DARSHANA_YOGA';
  if (c === 'AGAMA' || c === 'TANTRA' || c === 'PUJA' || c === 'VIDHI') return 'AGAMA_PUJA';
  if (c === 'NITI' || c === 'DHARMA' || c === 'SHASTRA' || c === 'SHASTRA_VIDYA') return 'NITI_DHARMA';
  return c || 'PRAKARANA_GRANTHAS';
}

function defaultRealmForCategory(catCode) {
  return CORE_VEDANTA_CODES.has(catCode) ? 'CORE_VEDANTA' : 'SACRED_HERITAGE';
}

function normalizeScriptureMetadata(s) {
  s.category = normalizeCategory(s.category);
  s.realm = String(s.realm || defaultRealmForCategory(s.category)).trim().toUpperCase();
  if (s.realm !== 'CORE_VEDANTA' && s.realm !== 'SACRED_HERITAGE') {
    s.realm = defaultRealmForCategory(s.category);
  }
  s.contentEngine = String(s.contentEngine || 'SHLOKA_STUDY').trim().toUpperCase();
  if (!['SHLOKA_STUDY', 'DIRECT_READING', 'RITUAL_VIDHI'].includes(s.contentEngine)) {
    s.contentEngine = 'SHLOKA_STUDY';
  }
  s.authenticityTier = String(s.authenticityTier || 'CANONICAL_SHASTRIC').trim().toUpperCase();
  if (!['CANONICAL_SHASTRIC', 'TRADITIONAL_PARAMPARA', 'FOLK_CULTURAL', 'MORAL_WISDOM'].includes(s.authenticityTier)) {
    s.authenticityTier = 'CANONICAL_SHASTRIC';
  }
  s.hasSanskrit = s.hasSanskrit !== undefined ? Boolean(s.hasSanskrit) : (s.contentEngine === 'SHLOKA_STUDY');
  s.hasShlokas = s.hasShlokas !== undefined ? Boolean(s.hasShlokas) : (s.contentEngine === 'SHLOKA_STUDY');
  s.hasChapters = s.hasChapters !== undefined ? Boolean(s.hasChapters) : true;
  s.isLocalized = s.isLocalized !== undefined ? Boolean(s.isLocalized) : false;
  s.regionOrigin = String(s.regionOrigin || 'UNIVERSAL').trim().toUpperCase();
  s.primaryLanguage = String(s.primaryLanguage || (s.hasSanskrit ? 'sa' : 'ne')).trim().toLowerCase();
  s.availableLanguages = Array.isArray(s.availableLanguages) && s.availableLanguages.length
    ? s.availableLanguages.map(l => String(l).trim().toLowerCase()).filter(Boolean)
    : ['en', 'hi', 'ne'];
  s.enabledLayers = s.enabledLayers && typeof s.enabledLayers === 'object' ? s.enabledLayers : {};
  s.titles = s.titles && typeof s.titles === 'object' ? s.titles : {};
  s.translations = s.translations && typeof s.translations === 'object' ? s.translations : {};
  for (const loc of ['en', 'ne', 'hi']) {
    if (!s.translations[loc] || typeof s.translations[loc] !== 'object') {
      s.translations[loc] = {};
    }
  }
  if (s.titles.ne && !s.translations.ne.title) s.translations.ne.title = s.titles.ne;
  if (s.titles.hi && !s.translations.hi.title) s.translations.hi.title = s.titles.hi;
  if (s.translations.ne.title && !s.titles.ne) s.titles.ne = s.translations.ne.title;
  if (s.translations.hi.title && !s.titles.hi) s.titles.hi = s.translations.hi.title;
  return s;
}

function normalizeVerseTranslations(row) {
  const translations = row.translations && typeof row.translations === 'object'
    ? structuredClone(row.translations)
    : {};
  for (const [loc, t] of Object.entries(translations)) {
    if (!['en', 'hi', 'ne'].includes(loc) || !t || typeof t !== 'object') {
      delete translations[loc];
      continue;
    }
    if (t.wordBreakdown !== undefined && t.words === undefined) {
      t.words = t.wordBreakdown;
      delete t.wordBreakdown;
    }
    if (!t.reviewStatus) t.reviewStatus = 'reviewed';
  }
  return translations;
}

class StudioStore {
  constructor(options = {}) {
    this.dataDir = options.dataDir ? path.resolve(options.dataDir) : DATA_DIR;
    this.workspaceFile = options.workspaceFile
      ? path.resolve(options.workspaceFile)
      : path.join(this.dataDir, 'workspace.json');
    this.backupDir = options.backupDir
      ? path.resolve(options.backupDir)
      : path.join(this.dataDir, 'backups');
    ensureDirs(this.dataDir, this.backupDir);
    this.data = this._loadOrBootstrap();
    this._recomputeDerived();
  }

  _loadOrBootstrap() {
    if (fs.existsSync(this.workspaceFile)) {
      try {
        const parsed = JSON.parse(fs.readFileSync(this.workspaceFile, 'utf8'));
        return this._ensureShape(parsed);
      } catch (err) {
        console.error('[StudioStore] Failed to parse workspace.json, re-bootstrapping:', err.message);
      }
    }
    if (this.workspaceFile === WORKSPACE_FILE && fs.existsSync(CLOUD_FIXTURE_GZ)) {
      const raw = zlib.gunzipSync(fs.readFileSync(CLOUD_FIXTURE_GZ)).toString('utf8');
      const parsed = JSON.parse(raw);
      const shaped = this._ensureShape(parsed);
      this._writeDisk(shaped);
      return shaped;
    }
    const empty = this._ensureShape({});
    this._writeDisk(empty);
    return empty;
  }

  _ensureShape(input) {
    const out = {
      meta: {
        schemaVersion: 2,
        updatedAt: new Date().toISOString(),
        source: input?.meta?.source || input?.source || 'AtmaDeepa Scripture Studio',
        lastPublishedVersion: input?.meta?.lastPublishedVersion || null,
      },
      categories: Array.isArray(input?.categories) && input.categories.length
        ? input.categories
        : structuredClone(DEFAULT_CATEGORIES),
    };
    // Merge any missing default categories (e.g. upgrading v1 workspace -> v2) without overwriting user edits
    const existingCatCodes = new Set(out.categories.map(c => c.code));
    for (const def of DEFAULT_CATEGORIES) {
      if (!existingCatCodes.has(def.code)) {
        out.categories.push(structuredClone(def));
        existingCatCodes.add(def.code);
      } else {
        const match = out.categories.find(c => c.code === def.code);
        if (match && !match.realm) match.realm = def.realm;
      }
    }
    for (const cat of out.categories) {
      if (!cat.realm) {
        cat.realm = defaultRealmForCategory(categoryCode(cat.code));
      }
    }
    for (const col of COLLECTIONS) {
      out[col] = Array.isArray(input?.[col]) ? input[col].filter(r => r && r.isDeleted !== true) : [];
    }
    // Ensure all categories referenced by scriptures exist in categories list
    const knownCodes = new Set(out.categories.map(c => c.code));
    for (const s of out.scriptures) {
      normalizeScriptureMetadata(s);
      if (!knownCodes.has(s.category)) {
        knownCodes.add(s.category);
        out.categories.push({
          code: s.category,
          realm: s.realm,
          titleEnglish: s.category.replace(/_/g, ' ').replace(/\b\w/g, m => m.toUpperCase()),
          titleSanskrit: '',
          stream: 'Custom Category',
          description: '',
          sortOrder: out.categories.length + 1,
        });
      }
    }
    for (const ch of out.chapters) {
      ch.titles = ch.titles && typeof ch.titles === 'object' ? ch.titles : {};
      ch.summaries = ch.summaries && typeof ch.summaries === 'object' ? ch.summaries : {};
      if (ch.summary && !ch.summaries.en) ch.summaries.en = ch.summary;
      ch.vedanticReflection = ch.vedanticReflection && typeof ch.vedanticReflection === 'object' ? ch.vedanticReflection : {};
    }
    // Normalize canon IDs & verse translations
    for (const c of out.canon) {
      if (c.id == null && c.number != null) c.id = String(c.number);
    }
    for (const v of out.verses) {
      if (v.isMahavakya === undefined && v.ismahavakyam !== undefined) {
        v.isMahavakya = v.ismahavakyam === true;
      }
      delete v.ismahavakyam;
      if (v.translations) v.translations = normalizeVerseTranslations(v);
    }
    return out;
  }

  _recomputeDerived() {
    const scriptureById = new Map(this.data.scriptures.map(s => [s.id, s]));
    const chaptersByKey = new Map();
    const chapterCountByScripture = new Map();
    const verseCountByScripture = new Map();
    const verseCountByChapter = new Map();
    const blockCountByScripture = new Map();
    const blockCountByChapter = new Map();
    const stepCountByScripture = new Map();
    const stepCountByChapter = new Map();

    for (const ch of this.data.chapters) {
      const key = `${ch.scriptureId}:${ch.chapterNumber}`;
      chaptersByKey.set(key, ch);
      chapterCountByScripture.set(ch.scriptureId, (chapterCountByScripture.get(ch.scriptureId) || 0) + 1);
    }
    for (const v of this.data.verses) {
      verseCountByScripture.set(v.scriptureId, (verseCountByScripture.get(v.scriptureId) || 0) + 1);
      const key = `${v.scriptureId}:${v.chapterNumber}`;
      verseCountByChapter.set(key, (verseCountByChapter.get(key) || 0) + 1);
      const sc = scriptureById.get(v.scriptureId);
      const ch = chaptersByKey.get(key);
      if (sc && !v.scriptureTitle) v.scriptureTitle = sc.titleSanskrit || sc.titleEnglish;
      if (ch && !v.chapterTitle) v.chapterTitle = ch.titleSanskrit || ch.titleEnglish;
      if (!v.reference) v.reference = `${v.chapterNumber}.${v.verseNumber}`;
    }
    for (const b of this.data.reading_blocks) {
      blockCountByScripture.set(b.scriptureId, (blockCountByScripture.get(b.scriptureId) || 0) + 1);
      const key = `${b.scriptureId}:${b.chapterNumber || 1}`;
      blockCountByChapter.set(key, (blockCountByChapter.get(key) || 0) + 1);
    }
    for (const st of this.data.vidhi_steps) {
      stepCountByScripture.set(st.scriptureId, (stepCountByScripture.get(st.scriptureId) || 0) + 1);
      const key = `${st.scriptureId}:${st.chapterNumber || 1}`;
      stepCountByChapter.set(key, (stepCountByChapter.get(key) || 0) + 1);
    }
    for (const ch of this.data.chapters) {
      const key = `${ch.scriptureId}:${ch.chapterNumber}`;
      ch.verseCount = verseCountByChapter.get(key) || 0;
      ch.blockCount = blockCountByChapter.get(key) || 0;
      ch.stepCount = stepCountByChapter.get(key) || 0;
      ch.unitCount = ch.verseCount || ch.blockCount || ch.stepCount || 0;
    }
    for (const s of this.data.scriptures) {
      const chCount = chapterCountByScripture.get(s.id) || 0;
      const vCount = verseCountByScripture.get(s.id) || 0;
      const bCount = blockCountByScripture.get(s.id) || 0;
      const stCount = stepCountByScripture.get(s.id) || 0;
      if (chCount > 0) s.totalChapters = chCount;
      s.totalVerses = vCount;
      s.totalBlocks = bCount;
      s.totalSteps = stCount;
      s.totalUnits = vCount || bCount || stCount || 0;
    }
  }

  _writeDisk(data = this.data) {
    data.meta.updatedAt = new Date().toISOString();
    const tmp = `${this.workspaceFile}.tmp`;
    fs.writeFileSync(tmp, JSON.stringify(data, null, 2), 'utf8');
    fs.renameSync(tmp, this.workspaceFile);
  }

  createBackup(label = 'auto') {
    const safeLabel = slugId(label, 'backup').slice(0, 32);
    const stamp = new Date().toISOString().replace(/[:.]/g, '-');
    const file = path.join(this.backupDir, `${stamp}_${safeLabel}.json.gz`);
    const gz = zlib.gzipSync(Buffer.from(JSON.stringify(this.data), 'utf8'), { level: 6 });
    fs.writeFileSync(file, gz);
    const files = fs.readdirSync(this.backupDir)
      .filter(f => f.endsWith('.json.gz'))
      .sort();
    while (files.length > 25) {
      const oldest = files.shift();
      try { fs.unlinkSync(path.join(this.backupDir, oldest)); } catch {}
    }
    return path.basename(file);
  }

  listBackups() {
    if (!fs.existsSync(this.backupDir)) return [];
    return fs.readdirSync(this.backupDir)
      .filter(f => f.endsWith('.json.gz'))
      .sort()
      .reverse()
      .map(name => {
        const stat = fs.statSync(path.join(this.backupDir, name));
        return { name, sizeBytes: stat.size, createdAt: stat.mtime.toISOString() };
      });
  }

  restoreBackup(name) {
    const backups = this.listBackups();
    const targetName = name || backups[0]?.name;
    if (!targetName) throw new Error('No backup available to undo/restore.');
    const safe = path.basename(targetName);
    const full = path.join(this.backupDir, safe);
    if (!fs.existsSync(full)) throw new Error('Backup not found.');
    const restored = JSON.parse(zlib.gunzipSync(fs.readFileSync(full)).toString('utf8'));
    this.data = this._ensureShape(restored);
    this._recomputeDerived();
    this._writeDisk();
    return { restoredFrom: safe, summary: this.getSummary() };
  }

  save() {
    this._recomputeDerived();
    this._writeDisk();
  }

  getSummary() {
    return {
      meta: this.data.meta,
      categoriesCount: this.data.categories.length,
      counts: Object.fromEntries(COLLECTIONS.map(c => [c, this.data[c].length])),
      backupsCount: this.listBackups().length,
    };
  }

  getDashboardStats() {
    const totalVerses = this.data.verses.length;
    let enVerses = 0, neVerses = 0, hiVerses = 0;
    for (const v of this.data.verses) {
      if ((v.asItIsMeaning || v.translations?.en?.meaning || '').trim()) enVerses++;
      if ((v.translations?.ne?.meaning || '').trim()) neVerses++;
      if ((v.translations?.hi?.meaning || '').trim()) hiVerses++;
    }
    const pct = (n, d) => (d > 0 ? Math.round((n / d) * 100) : 0);

    const coverFiles = new Set(fs.existsSync(CLOUD_COVERS_DIR) ? fs.readdirSync(CLOUD_COVERS_DIR) : []);
    const findLocalCover = id => {
      for (const f of coverFiles) {
        if (f.startsWith(`${id}.`)) return `/cloud_data/covers/${f}`;
      }
      return null;
    };

    const missingMetadata = [];
    const bookshelf = [...this.data.scriptures]
      .sort((a, b) => (a.sortOrder ?? 999) - (b.sortOrder ?? 999))
      .map(s => {
        const titles = s.titles || {};
        const trNe = s.translations?.ne || {};
        const trHi = s.translations?.hi || {};
        const hasNeMeta = Boolean((titles.ne || trNe.title || '').trim() && (trNe.summary || '').trim());
        const hasHiMeta = Boolean((titles.hi || trHi.title || '').trim() && (trHi.summary || '').trim());
        if (!hasNeMeta || !hasHiMeta) {
          missingMetadata.push({ id: s.id, titleEnglish: s.titleEnglish, hasNeMeta, hasHiMeta });
        }
        return {
          id: s.id,
          titleEnglish: s.titleEnglish,
          titleSanskrit: s.titleSanskrit,
          titles: s.titles || {},
          category: s.category,
          contentEngine: s.contentEngine || 'SHLOKA_STUDY',
          totalChapters: s.totalChapters || 0,
          totalUnits: s.totalUnits ?? s.totalVerses ?? 0,
          badgeSymbol: s.badgeSymbol || 'ॐ',
          coverUrl: findLocalCover(s.id),
          hasNeMeta,
          hasHiMeta,
        };
      });

    return {
      summary: this.getSummary(),
      coverage: {
        totalVerses,
        en: { count: enVerses, pct: pct(enVerses, totalVerses) },
        ne: { count: neVerses, pct: pct(neVerses, totalVerses) },
        hi: { count: hiVerses, pct: pct(hiVerses, totalVerses) },
      },
      missingMetadataCount: missingMetadata.length,
      missingMetadata: missingMetadata.slice(0, 10),
      bookshelf,
    };
  }

  getTree() {
    const chaptersByScripture = new Map();
    for (const ch of this.data.chapters) {
      if (!chaptersByScripture.has(ch.scriptureId)) chaptersByScripture.set(ch.scriptureId, []);
      chaptersByScripture.get(ch.scriptureId).push(ch);
    }
    for (const arr of chaptersByScripture.values()) {
      arr.sort((a, b) => (a.chapterNumber || 0) - (b.chapterNumber || 0));
    }

    const versesByChapter = new Map();
    for (const v of this.data.verses) {
      const k = `${v.scriptureId}:${v.chapterNumber}`;
      if (!versesByChapter.has(k)) versesByChapter.set(k, []);
      const enM = (v.asItIsMeaning || v.translations?.en?.meaning || '').trim();
      const neM = (v.translations?.ne?.meaning || '').trim();
      const hiM = (v.translations?.hi?.meaning || '').trim();
      const saM = (v.sanskritVerse || '').split('\n')[0].trim();
      versesByChapter.get(k).push({
        id: v.id,
        verseNumber: v.verseNumber,
        chapterNumber: v.chapterNumber,
        scriptureId: v.scriptureId,
        reference: v.reference || `${v.chapterNumber}.${v.verseNumber}`,
        preview: saM.slice(0, 48),
        previewByLang: {
          sa: saM.slice(0, 56),
          en: (enM || saM).slice(0, 56),
          ne: (neM || saM).slice(0, 56),
          hi: (hiM || saM).slice(0, 56),
        },
        hasNe: Boolean(neM),
        hasHi: Boolean(hiM),
        hasEn: Boolean(enM),
        hasWordsEn: Array.isArray(v.wordBreakdown) && v.wordBreakdown.length > 0,
        hasWordsNe: Array.isArray(v.translations?.ne?.words) && v.translations.ne.words.length > 0,
        hasWordsHi: Array.isArray(v.translations?.hi?.words) && v.translations.hi.words.length > 0,
        isMahavakya: v.isMahavakya === true,
        reviewStatus: v.translations?.ne?.reviewStatus || v.translations?.en?.reviewStatus || 'reviewed',
      });
    }
    for (const arr of versesByChapter.values()) {
      arr.sort((a, b) => (a.verseNumber || 0) - (b.verseNumber || 0));
    }

    const blocksByChapter = new Map();
    for (const b of this.data.reading_blocks) {
      const k = `${b.scriptureId}:${b.chapterNumber || 1}`;
      if (!blocksByChapter.has(k)) blocksByChapter.set(k, []);
      const enT = (b.contentTranslations?.en || '').trim();
      const neT = (b.contentTranslations?.ne || '').trim();
      const hiT = (b.contentTranslations?.hi || '').trim();
      const firstText = b.primaryText || neT || enT || hiT || b.sanskritText || '';
      blocksByChapter.get(k).push({
        id: b.id,
        blockNumber: b.blockNumber,
        chapterNumber: b.chapterNumber || 1,
        scriptureId: b.scriptureId,
        blockType: b.blockType || 'PROSE',
        preview: String(firstText).split('\n')[0].slice(0, 48),
        previewByLang: {
          en: String(enT || firstText).split('\n')[0].slice(0, 56),
          ne: String(neT || firstText).split('\n')[0].slice(0, 56),
          hi: String(hiT || firstText).split('\n')[0].slice(0, 56),
          sa: String(b.sanskritText || firstText).split('\n')[0].slice(0, 56),
        },
        hasEn: Boolean(enT),
        hasNe: Boolean(neT),
        hasHi: Boolean(hiT),
      });
    }
    for (const arr of blocksByChapter.values()) {
      arr.sort((a, b) => (a.blockNumber || 0) - (b.blockNumber || 0));
    }

    const stepsByChapter = new Map();
    for (const st of this.data.vidhi_steps) {
      const k = `${st.scriptureId}:${st.chapterNumber || 1}`;
      if (!stepsByChapter.has(k)) stepsByChapter.set(k, []);
      const enT = (st.titleTranslations?.en || st.instructionTranslations?.en || '').trim();
      const neT = (st.titleTranslations?.ne || st.instructionTranslations?.ne || '').trim();
      const hiT = (st.titleTranslations?.hi || st.instructionTranslations?.hi || '').trim();
      const title = enT || neT || hiT || `Step ${st.stepNumber}`;
      stepsByChapter.get(k).push({
        id: st.id,
        stepNumber: st.stepNumber,
        chapterNumber: st.chapterNumber || 1,
        scriptureId: st.scriptureId,
        stepType: st.stepType || 'PUJA_STEP',
        preview: String(title).slice(0, 48),
        previewByLang: {
          en: String(enT || title).slice(0, 56),
          ne: String(neT || title).slice(0, 56),
          hi: String(hiT || title).slice(0, 56),
          sa: String(st.mantraSanskrit || title).slice(0, 56),
        },
        hasEn: Boolean(enT),
        hasNe: Boolean(neT),
        hasHi: Boolean(hiT),
      });
    }
    for (const arr of stepsByChapter.values()) {
      arr.sort((a, b) => (a.stepNumber || 0) - (b.stepNumber || 0));
    }

    const scripturesByCat = new Map();
    for (const s of this.data.scriptures) {
      const cat = normalizeCategory(s.category);
      if (!scripturesByCat.has(cat)) scripturesByCat.set(cat, []);
      const chs = (chaptersByScripture.get(s.id) || []).map(ch => {
        const key = `${s.id}:${ch.chapterNumber}`;
        const chVerses = versesByChapter.get(key) || [];
        const chBlocks = blocksByChapter.get(key) || [];
        const chSteps = stepsByChapter.get(key) || [];
        return {
          id: ch.id,
          scriptureId: ch.scriptureId,
          chapterNumber: ch.chapterNumber,
          titleEnglish: ch.titleEnglish,
          titleSanskrit: ch.titleSanskrit,
          titles: ch.titles || {},
          summaries: ch.summaries || {},
          verseCount: chVerses.length,
          blockCount: chBlocks.length,
          stepCount: chSteps.length,
          unitCount: chVerses.length || chBlocks.length || chSteps.length,
          verses: chVerses,
          readingBlocks: chBlocks,
          vidhiSteps: chSteps,
        };
      });
      scripturesByCat.get(cat).push({
        id: s.id,
        titleEnglish: s.titleEnglish,
        titleSanskrit: s.titleSanskrit,
        titles: s.titles || {},
        translations: s.translations || {},
        category: cat,
        realm: s.realm || defaultRealmForCategory(cat),
        contentEngine: s.contentEngine || 'SHLOKA_STUDY',
        authenticityTier: s.authenticityTier || 'CANONICAL_SHASTRIC',
        hasSanskrit: s.hasSanskrit !== false,
        hasShlokas: s.hasShlokas !== false,
        hasChapters: s.hasChapters !== false,
        isLocalized: Boolean(s.isLocalized),
        regionOrigin: s.regionOrigin || 'UNIVERSAL',
        primaryLanguage: s.primaryLanguage || 'sa',
        availableLanguages: s.availableLanguages || ['en', 'hi', 'ne'],
        sortOrder: s.sortOrder ?? 999,
        totalChapters: chs.length,
        totalVerses: chs.reduce((sum, c) => sum + c.verseCount, 0),
        totalBlocks: chs.reduce((sum, c) => sum + c.blockCount, 0),
        totalSteps: chs.reduce((sum, c) => sum + c.stepCount, 0),
        totalUnits: chs.reduce((sum, c) => sum + c.unitCount, 0),
        chapters: chs,
      });
    }
    for (const arr of scripturesByCat.values()) {
      arr.sort((a, b) => (a.sortOrder - b.sortOrder) || a.titleEnglish.localeCompare(b.titleEnglish));
    }

    const categories = [...this.data.categories]
      .sort((a, b) => (a.sortOrder || 99) - (b.sortOrder || 99))
      .map(cat => ({
        ...cat,
        realm: cat.realm || defaultRealmForCategory(cat.code),
        scriptures: scripturesByCat.get(cat.code) || [],
      }));

    return {
      categories,
      summary: this.getSummary(),
    };
  }

  // ---- Categories ----
  upsertCategory(input) {
    const code = categoryCode(input.code || input.titleEnglish);
    const idx = this.data.categories.findIndex(c => c.code === code);
    const existing = idx >= 0 ? this.data.categories[idx] : null;
    const titles = {
      ...(existing?.titles || {}),
      ...(input.titles && typeof input.titles === 'object' ? input.titles : {}),
    };
    const streams = {
      ...(existing?.streams || {}),
      ...(input.streams && typeof input.streams === 'object' ? input.streams : {}),
    };
    const descriptions = {
      ...(existing?.descriptions || {}),
      ...(input.descriptions && typeof input.descriptions === 'object' ? input.descriptions : {}),
    };
    const record = {
      ...(existing || {}),
      code,
      realm: String(input.realm || existing?.realm || defaultRealmForCategory(code)).trim().toUpperCase(),
      titleEnglish: String(input.titleEnglish || titles.en || existing?.titleEnglish || code).trim(),
      titleSanskrit: String(input.titleSanskrit ?? titles.sa ?? existing?.titleSanskrit ?? '').trim(),
      stream: String(input.stream ?? streams.en ?? existing?.stream ?? '').trim(),
      description: String(input.description ?? descriptions.en ?? existing?.description ?? '').trim(),
      titles,
      streams,
      descriptions,
      sortOrder: Number.isFinite(Number(input.sortOrder)) ? Number(input.sortOrder) : (existing?.sortOrder ?? this.data.categories.length + 1),
    };
    if (idx >= 0) this.data.categories[idx] = record;
    else this.data.categories.push(record);
    this.save();
    return record;
  }

  deleteCategory(code) {
    const used = this.data.scriptures.some(s => s.category === code);
    if (used) throw new Error('Move or delete scriptures inside this category first.');
    this.data.categories = this.data.categories.filter(c => c.code !== code);
    this.save();
    return { deleted: code };
  }

  // ---- Scriptures ----
  getScripture(id) {
    const sc = this.data.scriptures.find(s => s.id === id);
    if (!sc) return null;
    const chapters = this.data.chapters
      .filter(c => c.scriptureId === id)
      .sort((a, b) => a.chapterNumber - b.chapterNumber);
    return { ...sc, chapters };
  }

  upsertScripture(input) {
    const isNew = !input.id || !this.data.scriptures.some(s => s.id === input.id);
    const id = input.id ? slugId(input.id, 'scripture') : this._uniqueId('scriptures', slugId(input.titleEnglish || input.titleSanskrit, 'scripture'));
    const category = normalizeCategory(input.category);
    if (!this.data.categories.some(c => c.code === category)) {
      this.upsertCategory({ code: category, titleEnglish: category.replace(/_/g, ' ') });
    }
    const idx = this.data.scriptures.findIndex(s => s.id === id);
    const existing = idx >= 0 ? this.data.scriptures[idx] : {};
    const mergedTitles = {
      ...(existing.titles || {}),
      ...(input.titles && typeof input.titles === 'object' ? input.titles : {}),
    };
    const mergedTranslations = {
      en: { ...(existing.translations?.en || {}), ...(input.translations?.en || {}) },
      ne: { ...(existing.translations?.ne || {}), ...(input.translations?.ne || {}) },
      hi: { ...(existing.translations?.hi || {}), ...(input.translations?.hi || {}) },
    };
    if (mergedTitles.ne) mergedTranslations.ne.title = mergedTitles.ne;
    if (mergedTitles.hi) mergedTranslations.hi.title = mergedTitles.hi;
    if (mergedTranslations.ne.title) mergedTitles.ne = mergedTranslations.ne.title;
    if (mergedTranslations.hi.title) mergedTitles.hi = mergedTranslations.hi.title;

    const record = normalizeScriptureMetadata({
      ...existing,
      id,
      titleEnglish: String(input.titleEnglish ?? mergedTranslations.en?.title ?? existing.titleEnglish ?? '').trim(),
      titleSanskrit: String(input.titleSanskrit ?? existing.titleSanskrit ?? input.titleEnglish ?? '').trim(),
      category,
      realm: input.realm ?? existing.realm ?? defaultRealmForCategory(category),
      contentEngine: input.contentEngine ?? existing.contentEngine ?? 'SHLOKA_STUDY',
      authenticityTier: input.authenticityTier ?? existing.authenticityTier ?? 'CANONICAL_SHASTRIC',
      hasSanskrit: input.hasSanskrit !== undefined ? Boolean(input.hasSanskrit) : existing.hasSanskrit,
      hasShlokas: input.hasShlokas !== undefined ? Boolean(input.hasShlokas) : existing.hasShlokas,
      hasChapters: input.hasChapters !== undefined ? Boolean(input.hasChapters) : existing.hasChapters,
      isLocalized: input.isLocalized !== undefined ? Boolean(input.isLocalized) : existing.isLocalized,
      regionOrigin: input.regionOrigin ?? existing.regionOrigin ?? 'UNIVERSAL',
      primaryLanguage: input.primaryLanguage ?? existing.primaryLanguage,
      availableLanguages: input.availableLanguages ?? existing.availableLanguages,
      enabledLayers: input.enabledLayers ?? existing.enabledLayers,
      titles: mergedTitles,
      translations: mergedTranslations,
      vedaOrigin: String(input.vedaOrigin ?? mergedTranslations.en?.vedaOrigin ?? existing.vedaOrigin ?? '').trim(),
      summary: String(input.summary ?? mergedTranslations.en?.summary ?? existing.summary ?? '').trim(),
      centralTheme: String(input.centralTheme ?? mergedTranslations.en?.centralTheme ?? existing.centralTheme ?? '').trim(),
      badgeSymbol: String(input.badgeSymbol ?? existing.badgeSymbol ?? 'ॐ').trim() || 'ॐ',
      authorOrRishi: String(input.authorOrRishi ?? mergedTranslations.en?.authorOrRishi ?? existing.authorOrRishi ?? '').trim(),
      sortOrder: Number.isFinite(Number(input.sortOrder)) ? Number(input.sortOrder) : (existing.sortOrder ?? this.data.scriptures.length + 1),
      coverAssetPath: String(input.coverAssetPath ?? existing.coverAssetPath ?? '').trim(),
      thumbnailUrl: String(input.thumbnailUrl ?? existing.thumbnailUrl ?? '').trim(),
      imageUrl: String(input.imageUrl ?? existing.imageUrl ?? '').trim(),
    });
    if (!record.titleEnglish) throw new Error('English title is required.');
    if (!record.titleSanskrit) record.titleSanskrit = record.titleEnglish;
    if (idx >= 0) this.data.scriptures[idx] = record;
    else this.data.scriptures.push(record);

    // If new scripture and createFirstChapter requested (default true for manual UI)
    if (isNew && input.createFirstChapter !== false && !this.data.chapters.some(c => c.scriptureId === id)) {
      this.data.chapters.push({
        id: `${id}_ch1`,
        scriptureId: id,
        chapterNumber: 1,
        titleEnglish: 'Chapter 1',
        titleSanskrit: record.hasSanskrit ? 'प्रथमः अध्यायः' : record.titleEnglish,
        titles: {},
        vedanticReflection: {},
        summary: '',
        verseCount: 0,
      });
    }
    this.save();
    return this.getScripture(id);
  }

  deleteScripture(id) {
    this.createBackup(`del_${id}`);
    this.data.verses = this.data.verses.filter(v => v.scriptureId !== id);
    this.data.reading_blocks = this.data.reading_blocks.filter(b => b.scriptureId !== id);
    this.data.vidhi_steps = this.data.vidhi_steps.filter(st => st.scriptureId !== id);
    this.data.chapters = this.data.chapters.filter(c => c.scriptureId !== id);
    this.data.scriptures = this.data.scriptures.filter(s => s.id !== id);
    this.save();
    return { deleted: id };
  }

  // ---- Chapters ----
  getChapter(id) {
    const ch = this.data.chapters.find(c => c.id === id);
    if (!ch) return null;
    const sc = this.data.scriptures.find(s => s.id === ch.scriptureId);
    const verses = this.data.verses
      .filter(v => v.scriptureId === ch.scriptureId && v.chapterNumber === ch.chapterNumber)
      .sort((a, b) => a.verseNumber - b.verseNumber);
    const readingBlocks = this.data.reading_blocks
      .filter(b => b.scriptureId === ch.scriptureId && (b.chapterNumber || 1) === ch.chapterNumber)
      .sort((a, b) => a.blockNumber - b.blockNumber);
    const vidhiSteps = this.data.vidhi_steps
      .filter(st => st.scriptureId === ch.scriptureId && (st.chapterNumber || 1) === ch.chapterNumber)
      .sort((a, b) => a.stepNumber - b.stepNumber);
    return {
      ...ch,
      scripture: sc || null,
      verses,
      readingBlocks,
      vidhiSteps,
    };
  }

  upsertChapter(input) {
    const scriptureId = input.scriptureId;
    const scripture = this.data.scriptures.find(s => s.id === scriptureId);
    if (!scripture) throw new Error(`Scripture "${scriptureId}" not found.`);
    const existingById = input.id ? this.data.chapters.find(c => c.id === input.id) : null;
    const maxNum = this.data.chapters
      .filter(c => c.scriptureId === scriptureId)
      .reduce((m, c) => Math.max(m, c.chapterNumber || 0), 0);
    const chapterNumber = Number.isSafeInteger(Number(input.chapterNumber)) && Number(input.chapterNumber) >= 1
      ? Number(input.chapterNumber)
      : (existingById?.chapterNumber ?? maxNum + 1);
    const existingByNum = this.data.chapters.find(c => c.scriptureId === scriptureId && c.chapterNumber === chapterNumber);
    const target = existingById || existingByNum;
    const id = target?.id || (input.id ? slugId(input.id, 'ch') : this._uniqueId('chapters', `${scriptureId}_ch${chapterNumber}`));
    const mergedSummaries = input.summaries && typeof input.summaries === 'object'
      ? { ...(target?.summaries || {}), ...input.summaries }
      : { ...(target?.summaries || {}) };
    const summaryEn = String(input.summary ?? mergedSummaries.en ?? target?.summary ?? '').trim();
    if (summaryEn) mergedSummaries.en = summaryEn;
    const record = {
      ...(target || {}),
      id,
      scriptureId,
      chapterNumber,
      titleEnglish: String(input.titleEnglish ?? target?.titleEnglish ?? `Chapter ${chapterNumber}`).trim(),
      titleSanskrit: String(input.titleSanskrit ?? target?.titleSanskrit ?? `अध्यायः ${chapterNumber}`).trim(),
      titles: input.titles && typeof input.titles === 'object' ? { ...(target?.titles || {}), ...input.titles } : (target?.titles || {}),
      summary: summaryEn,
      summaries: mergedSummaries,
      vedanticReflection: input.vedanticReflection && typeof input.vedanticReflection === 'object'
        ? { ...(target?.vedanticReflection || {}), ...input.vedanticReflection }
        : (target?.vedanticReflection || {}),
      audioAssetUrl: String(input.audioAssetUrl ?? target?.audioAssetUrl ?? '').trim(),
      verseCount: target?.verseCount || 0,
    };
    const idx = this.data.chapters.findIndex(c => c.id === id);
    if (idx >= 0) this.data.chapters[idx] = record;
    else this.data.chapters.push(record);
    this.save();
    return this.getChapter(id);
  }

  deleteChapter(id) {
    const ch = this.data.chapters.find(c => c.id === id);
    if (!ch) throw new Error('Chapter not found.');
    this.createBackup(`del_${id}`);
    this.data.verses = this.data.verses.filter(v => !(v.scriptureId === ch.scriptureId && v.chapterNumber === ch.chapterNumber));
    this.data.reading_blocks = this.data.reading_blocks.filter(b => !(b.scriptureId === ch.scriptureId && (b.chapterNumber || 1) === ch.chapterNumber));
    this.data.vidhi_steps = this.data.vidhi_steps.filter(st => !(st.scriptureId === ch.scriptureId && (st.chapterNumber || 1) === ch.chapterNumber));
    this.data.chapters = this.data.chapters.filter(c => c.id !== id);
    this.save();
    return { deleted: id };
  }

  // ---- Verses ----
  getVerse(id) {
    return this.data.verses.find(v => v.id === id) || null;
  }

  upsertVerse(input) {
    const scriptureId = input.scriptureId;
    const scripture = this.data.scriptures.find(s => s.id === scriptureId);
    if (!scripture) throw new Error(`Scripture "${scriptureId}" not found.`);
    const chapterNumber = Number(input.chapterNumber) || 1;
    let chapter = this.data.chapters.find(c => c.scriptureId === scriptureId && c.chapterNumber === chapterNumber);
    if (!chapter) {
      chapter = this.upsertChapter({ scriptureId, chapterNumber });
    }
    const existingById = input.id ? this.data.verses.find(v => v.id === input.id) : null;
    const chapterVerses = this.data.verses.filter(v => v.scriptureId === scriptureId && v.chapterNumber === chapterNumber);
    const maxV = chapterVerses.reduce((m, v) => Math.max(m, v.verseNumber || 0), 0);
    const verseNumber = Number.isSafeInteger(Number(input.verseNumber)) && Number(input.verseNumber) >= 1
      ? Number(input.verseNumber)
      : (existingById?.verseNumber ?? maxV + 1);
    const existingBySlot = this.data.verses.find(v => v.scriptureId === scriptureId && v.chapterNumber === chapterNumber && v.verseNumber === verseNumber);
    const target = existingById || existingBySlot;
    const id = target?.id || (input.id ? slugId(input.id, 'v') : this._uniqueId('verses', `${scriptureId}_${chapterNumber}_${verseNumber}`));

    const mergedRawTranslations = {};
    for (const loc of ['en', 'ne', 'hi']) {
      const prevLoc = target?.translations?.[loc];
      const nextLoc = input.translations?.[loc];
      if (prevLoc || nextLoc) {
        mergedRawTranslations[loc] = {
          ...(prevLoc && typeof prevLoc === 'object' ? prevLoc : {}),
          ...(nextLoc && typeof nextLoc === 'object' ? nextLoc : {}),
        };
      }
    }
    const translations = normalizeVerseTranslations({
      translations: mergedRawTranslations,
    });
    // Keep English top-level fields and translations.en gently in sync
    const asItIsMeaning = String(input.asItIsMeaning ?? translations.en?.meaning ?? target?.asItIsMeaning ?? '').trim();
    const vedanticExplanation = String(input.vedanticExplanation ?? translations.en?.commentary ?? target?.vedanticExplanation ?? '').trim();
    const contemplationQuestion = String(input.contemplationQuestion ?? translations.en?.contemplation ?? target?.contemplationQuestion ?? '').trim();
    const anvaya = String(input.anvaya ?? translations.en?.anvaya ?? target?.anvaya ?? '').trim();

    const wordBreakdown = Array.isArray(input.wordBreakdown)
      ? input.wordBreakdown
          .filter(w => w && (w.sanskritWord || w.directMeaning))
          .map(w => ({
            sanskritWord: String(w.sanskritWord || '').trim(),
            transliteration: String(w.transliteration || '').trim(),
            grammaticalRole: String(w.grammaticalRole || '').trim(),
            directMeaning: String(w.directMeaning || '').trim(),
          }))
      : (target?.wordBreakdown || []);

    const keyConcepts = Array.isArray(input.keyConcepts)
      ? input.keyConcepts.map(s => String(s).trim()).filter(Boolean)
      : (typeof input.keyConcepts === 'string'
        ? input.keyConcepts.split(',').map(s => s.trim()).filter(Boolean)
        : (target?.keyConcepts || []));

    const record = {
      ...(target || {}),
      id,
      scriptureId,
      scriptureTitle: String(input.scriptureTitle ?? target?.scriptureTitle ?? scripture.titleSanskrit ?? scripture.titleEnglish).trim(),
      chapterNumber,
      verseNumber,
      chapterTitle: String(input.chapterTitle ?? target?.chapterTitle ?? chapter.titleSanskrit ?? chapter.titleEnglish).trim(),
      reference: String(input.reference ?? target?.reference ?? `${scripture.titleEnglish} ${chapterNumber}.${verseNumber}`).trim(),
      sanskritVerse: String(input.sanskritVerse ?? target?.sanskritVerse ?? '').trim(),
      transliteration: String(input.transliteration ?? target?.transliteration ?? '').trim(),
      anvaya,
      wordBreakdown,
      asItIsMeaning,
      vedanticExplanation,
      keyConcepts,
      isMahavakya: input.isMahavakya !== undefined ? Boolean(input.isMahavakya) : Boolean(target?.isMahavakya),
      mahavakyaText: String(input.mahavakyaText ?? target?.mahavakyaText ?? '').trim(),
      contemplationQuestion,
      audioAssetUrl: String(input.audioAssetUrl ?? target?.audioAssetUrl ?? '').trim(),
      sortOrder: Number.isSafeInteger(Number(input.sortOrder)) ? Number(input.sortOrder) : (target?.sortOrder ?? (chapterNumber * 1000 + verseNumber)),
      translations,
    };

    const idx = this.data.verses.findIndex(v => v.id === id);
    if (idx >= 0) this.data.verses[idx] = record;
    else this.data.verses.push(record);
    this.save();
    return record;
  }

  deleteVerse(id) {
    this.data.verses = this.data.verses.filter(v => v.id !== id);
    this.save();
    return { deleted: id };
  }

  // ---- Direct Reading Blocks (DIRECT_READING Engine) ----
  getReadingBlock(id) {
    return this.data.reading_blocks.find(b => b.id === id) || null;
  }

  upsertReadingBlock(input) {
    const scriptureId = input.scriptureId;
    const scripture = this.data.scriptures.find(s => s.id === scriptureId);
    if (!scripture) throw new Error(`Scripture "${scriptureId}" not found.`);
    const chapterNumber = Number(input.chapterNumber) || 1;
    if (!this.data.chapters.some(c => c.scriptureId === scriptureId && c.chapterNumber === chapterNumber)) {
      this.upsertChapter({ scriptureId, chapterNumber });
    }
    const existingById = input.id ? this.data.reading_blocks.find(b => b.id === input.id) : null;
    const chapterBlocks = this.data.reading_blocks.filter(b => b.scriptureId === scriptureId && (b.chapterNumber || 1) === chapterNumber);
    const maxB = chapterBlocks.reduce((m, b) => Math.max(m, b.blockNumber || 0), 0);
    const blockNumber = Number.isSafeInteger(Number(input.blockNumber)) && Number(input.blockNumber) >= 1
      ? Number(input.blockNumber)
      : (existingById?.blockNumber ?? maxB + 1);
    const existingBySlot = this.data.reading_blocks.find(
      b => b.scriptureId === scriptureId && (b.chapterNumber || 1) === chapterNumber && b.blockNumber === blockNumber
    );
    const target = existingById || existingBySlot;
    const id = target?.id || (input.id ? slugId(input.id, 'rb') : this._uniqueId('reading_blocks', `${scriptureId}_ch${chapterNumber}_b${blockNumber}`));

    const blockType = String(input.blockType ?? target?.blockType ?? 'PROSE').trim().toUpperCase();
    const contentTranslations = {
      ...(target?.contentTranslations || {}),
      ...(input.contentTranslations && typeof input.contentTranslations === 'object' ? input.contentTranslations : {}),
    };
    const vedanticExplanation = {
      ...(target?.vedanticExplanation || {}),
      ...(input.vedanticExplanation && typeof input.vedanticExplanation === 'object' ? input.vedanticExplanation : {}),
    };

    const record = {
      ...(target || {}),
      id,
      scriptureId,
      chapterNumber,
      blockNumber,
      blockType: ['PROSE', 'EMBEDDED_SHLOKA', 'HEADING', 'DIALOGUE', 'PHALASHRUTI', 'MORAL'].includes(blockType)
        ? blockType
        : 'PROSE',
      primaryText: String(input.primaryText ?? target?.primaryText ?? '').trim(),
      sanskritText: String(input.sanskritText ?? target?.sanskritText ?? '').trim(),
      transliteration: String(input.transliteration ?? target?.transliteration ?? '').trim(),
      contentTranslations,
      vedanticExplanation,
      audioAssetUrl: String(input.audioAssetUrl ?? target?.audioAssetUrl ?? '').trim(),
      sortOrder: Number.isSafeInteger(Number(input.sortOrder)) ? Number(input.sortOrder) : (target?.sortOrder ?? (chapterNumber * 1000 + blockNumber)),
    };

    const idx = this.data.reading_blocks.findIndex(b => b.id === id);
    if (idx >= 0) this.data.reading_blocks[idx] = record;
    else this.data.reading_blocks.push(record);
    this.save();
    return record;
  }

  deleteReadingBlock(id) {
    this.data.reading_blocks = this.data.reading_blocks.filter(b => b.id !== id);
    this.save();
    return { deleted: id };
  }

  bulkPasteReadingBlocks({ scriptureId, chapterNumber, language = 'ne', rawText, blockType = 'PROSE', startBlockNumber }) {
    const scripture = this.data.scriptures.find(s => s.id === scriptureId);
    if (!scripture) throw new Error('Scripture not found.');
    const chNum = Number(chapterNumber) || 1;
    if (!this.data.chapters.some(c => c.scriptureId === scriptureId && c.chapterNumber === chNum)) {
      this.upsertChapter({ scriptureId, chapterNumber: chNum });
    }
    const text = String(rawText || '').replace(/\r\n/g, '\n').trim();
    if (!text) throw new Error('Paste story paragraphs first.');

    const chunks = text.split(/\n\s*\n+/).map(s => s.trim()).filter(Boolean);
    this.createBackup(`bulk_story_${scriptureId}_ch${chNum}`);
    const existingMax = this.data.reading_blocks
      .filter(b => b.scriptureId === scriptureId && (b.chapterNumber || 1) === chNum)
      .reduce((m, b) => Math.max(m, b.blockNumber || 0), 0);
    let nextNum = Number.isSafeInteger(Number(startBlockNumber)) && Number(startBlockNumber) >= 1
      ? Number(startBlockNumber)
      : existingMax + 1;

    const lang = String(language || scripture.primaryLanguage || 'ne').trim().toLowerCase();
    const created = [];
    for (const chunk of chunks) {
      const b = this.upsertReadingBlock({
        scriptureId,
        chapterNumber: chNum,
        blockNumber: nextNum++,
        blockType,
        primaryText: chunk,
        contentTranslations: { [lang]: chunk },
      });
      created.push(b);
    }
    return { count: created.length, readingBlocks: created };
  }

  // ---- Ritual Vidhi Steps (RITUAL_VIDHI Engine) ----
  getVidhiStep(id) {
    return this.data.vidhi_steps.find(st => st.id === id) || null;
  }

  upsertVidhiStep(input) {
    const scriptureId = input.scriptureId;
    const scripture = this.data.scriptures.find(s => s.id === scriptureId);
    if (!scripture) throw new Error(`Scripture "${scriptureId}" not found.`);
    const chapterNumber = Number(input.chapterNumber) || 1;
    if (!this.data.chapters.some(c => c.scriptureId === scriptureId && c.chapterNumber === chapterNumber)) {
      this.upsertChapter({ scriptureId, chapterNumber });
    }
    const existingById = input.id ? this.data.vidhi_steps.find(st => st.id === input.id) : null;
    const chapterSteps = this.data.vidhi_steps.filter(st => st.scriptureId === scriptureId && (st.chapterNumber || 1) === chapterNumber);
    const maxS = chapterSteps.reduce((m, st) => Math.max(m, st.stepNumber || 0), 0);
    const stepNumber = Number.isSafeInteger(Number(input.stepNumber)) && Number(input.stepNumber) >= 1
      ? Number(input.stepNumber)
      : (existingById?.stepNumber ?? maxS + 1);
    const existingBySlot = this.data.vidhi_steps.find(
      st => st.scriptureId === scriptureId && (st.chapterNumber || 1) === chapterNumber && st.stepNumber === stepNumber
    );
    const target = existingById || existingBySlot;
    const id = target?.id || (input.id ? slugId(input.id, 'vs') : this._uniqueId('vidhi_steps', `${scriptureId}_ch${chapterNumber}_s${stepNumber}`));

    const stepType = String(input.stepType ?? target?.stepType ?? 'PUJA_STEP').trim().toUpperCase();
    const record = {
      ...(target || {}),
      id,
      scriptureId,
      chapterNumber,
      stepNumber,
      stepType: ['SAMAGRI', 'SANKALPA', 'PUJA_STEP', 'MANTRA', 'AARTI', 'VISARJANA'].includes(stepType)
        ? stepType
        : 'PUJA_STEP',
      titleTranslations: {
        ...(target?.titleTranslations || {}),
        ...(input.titleTranslations && typeof input.titleTranslations === 'object' ? input.titleTranslations : {}),
      },
      instructionTranslations: {
        ...(target?.instructionTranslations || {}),
        ...(input.instructionTranslations && typeof input.instructionTranslations === 'object' ? input.instructionTranslations : {}),
      },
      mantraSanskrit: String(input.mantraSanskrit ?? target?.mantraSanskrit ?? '').trim(),
      mantraTransliteration: String(input.mantraTransliteration ?? target?.mantraTransliteration ?? '').trim(),
      mantraMeaningTranslations: {
        ...(target?.mantraMeaningTranslations || {}),
        ...(input.mantraMeaningTranslations && typeof input.mantraMeaningTranslations === 'object' ? input.mantraMeaningTranslations : {}),
      },
      vedanticSymbolism: {
        ...(target?.vedanticSymbolism || {}),
        ...(input.vedanticSymbolism && typeof input.vedanticSymbolism === 'object' ? input.vedanticSymbolism : {}),
      },
      audioAssetUrl: String(input.audioAssetUrl ?? target?.audioAssetUrl ?? '').trim(),
      sortOrder: Number.isSafeInteger(Number(input.sortOrder)) ? Number(input.sortOrder) : (target?.sortOrder ?? (chapterNumber * 1000 + stepNumber)),
    };

    const idx = this.data.vidhi_steps.findIndex(st => st.id === id);
    if (idx >= 0) this.data.vidhi_steps[idx] = record;
    else this.data.vidhi_steps.push(record);
    this.save();
    return record;
  }

  deleteVidhiStep(id) {
    this.data.vidhi_steps = this.data.vidhi_steps.filter(st => st.id !== id);
    this.save();
    return { deleted: id };
  }

  // ---- Bulk Paste Shlokas ----
  bulkPasteVerses({ scriptureId, chapterNumber, rawText, startVerseNumber }) {
    const scripture = this.data.scriptures.find(s => s.id === scriptureId);
    if (!scripture) throw new Error('Scripture not found.');
    const chNum = Number(chapterNumber) || 1;
    if (!this.data.chapters.some(c => c.scriptureId === scriptureId && c.chapterNumber === chNum)) {
      this.upsertChapter({ scriptureId, chapterNumber: chNum });
    }
    const text = String(rawText || '').replace(/\r\n/g, '\n').trim();
    if (!text) throw new Error('Paste some shlokas first.');

    // Split by double newlines first; if only 1 block, try splitting by ॥<digits>॥
    let chunks = text.split(/\n\s*\n+/).map(s => s.trim()).filter(Boolean);
    if (chunks.length === 1 && /॥[०-९0-9.\s]+॥/.test(chunks[0])) {
      chunks = chunks[0].split(/(?<=॥[०-९0-9.\s]+॥)\s*/).map(s => s.trim()).filter(Boolean);
    }

    this.createBackup(`bulk_paste_${scriptureId}_ch${chNum}`);
    const existingMax = this.data.verses
      .filter(v => v.scriptureId === scriptureId && v.chapterNumber === chNum)
      .reduce((m, v) => Math.max(m, v.verseNumber || 0), 0);
    let nextNum = Number.isSafeInteger(Number(startVerseNumber)) && Number(startVerseNumber) >= 1
      ? Number(startVerseNumber)
      : existingMax + 1;

    const created = [];
    for (const chunk of chunks) {
      const v = this.upsertVerse({
        scriptureId,
        chapterNumber: chNum,
        verseNumber: nextNum++,
        sanskritVerse: chunk,
      });
      created.push(v);
    }
    return { count: created.length, verses: created };
  }

  // ---- Generic Collection CRUD (dictionary, concepts, faqs, canon) ----
  listCollection(collection, query = '') {
    if (!COLLECTIONS.includes(collection)) throw new Error('Unknown collection.');
    let rows = this.data[collection];
    const q = String(query || '').trim().toLowerCase();
    if (q) {
      rows = rows.filter(r => JSON.stringify(r).toLowerCase().includes(q));
    }
    return rows;
  }

  upsertGeneric(collection, input) {
    if (!['dictionary', 'concepts', 'faqs', 'canon'].includes(collection)) {
      throw new Error('Use dedicated endpoints for scriptures/chapters/verses.');
    }
    let id = input.id;
    if (collection === 'canon' && !id && input.number != null) id = String(input.number);
    if (!id) {
      const seed = input.sanskritWord || input.titleEnglish || input.questionEnglish || input.nameEnglish || collection;
      id = this._uniqueId(collection, slugId(seed, collection));
    }
    const idx = this.data[collection].findIndex(r => r.id === id);
    const existing = idx >= 0 ? this.data[collection][idx] : {};
    const record = { ...existing, ...input, id };
    if (collection === 'canon') {
      record.number = Number(record.number) || (this.data.canon.length + 1);
      record.isMajorOrAvailable = Boolean(record.isMajorOrAvailable);
    }
    if (idx >= 0) this.data[collection][idx] = record;
    else this.data[collection].push(record);
    this.save();
    return record;
  }

  deleteGeneric(collection, id) {
    if (!['dictionary', 'concepts', 'faqs', 'canon'].includes(collection)) {
      throw new Error('Unknown collection.');
    }
    this.data[collection] = this.data[collection].filter(r => r.id !== id);
    this.save();
    return { deleted: id };
  }

  // ---- Global Search ----
  searchAll(query, limit = 60) {
    const q = String(query || '').trim().toLowerCase();
    if (!q) return [];
    const results = [];
    const push = (type, id, title, subtitle, extra = {}) => {
      if (results.length < limit) results.push({ type, id, title, subtitle, ...extra });
    };
    for (const s of this.data.scriptures) {
      const titlesHay = Object.values(s.titles || {}).join(' ');
      if (`${s.titleEnglish} ${s.titleSanskrit} ${titlesHay} ${s.id} ${s.category} ${s.summary}`.toLowerCase().includes(q)) {
        push('scripture', s.id, s.titleEnglish, `${s.titleSanskrit} • ${s.category}`);
      }
    }
    for (const ch of this.data.chapters) {
      if (`${ch.titleEnglish} ${ch.titleSanskrit} ${ch.scriptureId} ch ${ch.chapterNumber}`.toLowerCase().includes(q)) {
        push('chapter', ch.id, `${ch.scriptureId} • Ch ${ch.chapterNumber}: ${ch.titleEnglish}`, ch.titleSanskrit, { scriptureId: ch.scriptureId });
      }
    }
    for (const v of this.data.verses) {
      const hay = `${v.reference} ${v.sanskritVerse} ${v.transliteration} ${v.asItIsMeaning} ${v.translations?.ne?.meaning || ''} ${v.translations?.hi?.meaning || ''}`.toLowerCase();
      if (hay.includes(q)) {
        push('verse', v.id, `${v.scriptureId} ${v.chapterNumber}.${v.verseNumber}`, (v.sanskritVerse || v.asItIsMeaning || '').slice(0, 80), {
          scriptureId: v.scriptureId,
          chapterNumber: v.chapterNumber,
        });
      }
    }
    for (const b of this.data.reading_blocks) {
      const hay = `${b.primaryText} ${b.sanskritText || ''} ${Object.values(b.contentTranslations || {}).join(' ')}`.toLowerCase();
      if (hay.includes(q)) {
        push('reading_block', b.id, `${b.scriptureId} Ch ${b.chapterNumber} • Block ${b.blockNumber}`, (b.primaryText || b.contentTranslations?.ne || b.contentTranslations?.en || '').slice(0, 80), {
          scriptureId: b.scriptureId,
          chapterNumber: b.chapterNumber,
        });
      }
    }
    for (const st of this.data.vidhi_steps) {
      const hay = `${Object.values(st.titleTranslations || {}).join(' ')} ${Object.values(st.instructionTranslations || {}).join(' ')} ${st.mantraSanskrit || ''}`.toLowerCase();
      if (hay.includes(q)) {
        push('vidhi_step', st.id, `${st.scriptureId} Step ${st.stepNumber}`, (st.titleTranslations?.en || st.titleTranslations?.ne || '').slice(0, 80), {
          scriptureId: st.scriptureId,
          chapterNumber: st.chapterNumber,
        });
      }
    }
    for (const d of this.data.dictionary) {
      if (`${d.sanskritWord} ${d.transliteration} ${d.literalMeaning} ${d.vedanticMeaning}`.toLowerCase().includes(q)) {
        push('dictionary', d.id, `${d.sanskritWord} (${d.transliteration})`, d.literalMeaning || '');
      }
    }
    for (const c of this.data.concepts) {
      if (`${c.titleEnglish} ${c.titleSanskrit} ${c.coreDefinition}`.toLowerCase().includes(q)) {
        push('concepts', c.id, c.titleEnglish, c.titleSanskrit || '');
      }
    }
    for (const f of this.data.faqs) {
      if (`${f.questionEnglish} ${f.questionNepali || ''} ${f.quickAnswerEnglish}`.toLowerCase().includes(q)) {
        push('faqs', f.id, f.questionEnglish, f.category || '');
      }
    }
    return results;
  }

  // ---- CSV Export & Import for Verses ----
  exportVersesCsv({ scriptureId, chapterNumber }) {
    let rows = this.data.verses.filter(v => v.scriptureId === scriptureId);
    if (chapterNumber) rows = rows.filter(v => v.chapterNumber === Number(chapterNumber));
    rows.sort((a, b) => (a.chapterNumber - b.chapterNumber) || (a.verseNumber - b.verseNumber));

    const headers = [
      'id', 'scriptureId', 'chapterNumber', 'verseNumber', 'reference',
      'sanskritVerse', 'transliteration', 'anvaya',
      'englishMeaning', 'englishCommentary', 'englishContemplation',
      'nepaliMeaning', 'nepaliCommentary', 'nepaliContemplation',
      'hindiMeaning', 'hindiCommentary', 'hindiContemplation',
      'keyConcepts', 'isMahavakya', 'mahavakyaText',
    ];
    const esc = val => {
      const s = String(val ?? '');
      return /[",\r\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
    };
    const lines = [headers.join(',')];
    for (const v of rows) {
      lines.push([
        v.id,
        v.scriptureId,
        v.chapterNumber,
        v.verseNumber,
        v.reference || '',
        v.sanskritVerse || '',
        v.transliteration || '',
        v.anvaya || '',
        v.asItIsMeaning || v.translations?.en?.meaning || '',
        v.vedanticExplanation || v.translations?.en?.commentary || '',
        v.contemplationQuestion || v.translations?.en?.contemplation || '',
        v.translations?.ne?.meaning || '',
        v.translations?.ne?.commentary || '',
        v.translations?.ne?.contemplation || '',
        v.translations?.hi?.meaning || '',
        v.translations?.hi?.commentary || '',
        v.translations?.hi?.contemplation || '',
        (v.keyConcepts || []).join('; '),
        v.isMahavakya ? 'true' : 'false',
        v.mahavakyaText || '',
      ].map(esc).join(','));
    }
    // UTF-8 BOM so Excel opens Devanagari/Nepali/Hindi properly!
    return '\uFEFF' + lines.join('\r\n');
  }

  importVersesCsv({ scriptureId, csvText }) {
    const rows = parseCsv(String(csvText || '').replace(/^\uFEFF/, ''));
    if (rows.length < 2) throw new Error('CSV must have a header row and at least 1 data row.');
    const headers = rows[0].map(h => h.trim());
    const idxOf = name => headers.indexOf(name);
    const get = (row, name) => {
      const i = idxOf(name);
      return i >= 0 ? (row[i] ?? '').trim() : '';
    };

    this.createBackup(`csv_import_${scriptureId}`);
    let imported = 0;
    for (let r = 1; r < rows.length; r++) {
      const row = rows[r];
      if (!row || row.every(cell => !cell.trim())) continue;
      const scId = scriptureId || get(row, 'scriptureId');
      if (!scId) continue;
      const chNum = Number(get(row, 'chapterNumber')) || 1;
      const vNum = Number(get(row, 'verseNumber')) || undefined;
      const sanskritVerse = get(row, 'sanskritVerse');
      if (!sanskritVerse) continue;

      const translations = {};
      const enM = get(row, 'englishMeaning');
      const enC = get(row, 'englishCommentary');
      const enQ = get(row, 'englishContemplation');
      if (enM || enC || enQ) translations.en = { meaning: enM, commentary: enC, contemplation: enQ, reviewStatus: 'reviewed' };
      const neM = get(row, 'nepaliMeaning');
      const neC = get(row, 'nepaliCommentary');
      const neQ = get(row, 'nepaliContemplation');
      if (neM || neC || neQ) translations.ne = { meaning: neM, commentary: neC, contemplation: neQ, reviewStatus: 'reviewed' };
      const hiM = get(row, 'hindiMeaning');
      const hiC = get(row, 'hindiCommentary');
      const hiQ = get(row, 'hindiContemplation');
      if (hiM || hiC || hiQ) translations.hi = { meaning: hiM, commentary: hiC, contemplation: hiQ, reviewStatus: 'reviewed' };

      this.upsertVerse({
        id: get(row, 'id') || undefined,
        scriptureId: scId,
        chapterNumber: chNum,
        verseNumber: vNum,
        reference: get(row, 'reference') || undefined,
        sanskritVerse,
        transliteration: get(row, 'transliteration'),
        anvaya: get(row, 'anvaya'),
        asItIsMeaning: enM,
        vedanticExplanation: enC,
        contemplationQuestion: enQ,
        keyConcepts: get(row, 'keyConcepts') ? get(row, 'keyConcepts').split(/[;,]/).map(s => s.trim()).filter(Boolean) : undefined,
        isMahavakya: get(row, 'isMahavakya').toLowerCase() === 'true',
        mahavakyaText: get(row, 'mahavakyaText'),
        translations,
      });
      imported++;
    }
    return { imported };
  }

  // ---- Apply AI Changeset (Atomic + Backup) ----
  applyChangeset(changeset, label = 'ai_apply') {
    this.createBackup(label);
    const applied = {
      categories: 0,
      scriptures: 0,
      chapters: 0,
      verses: 0,
      reading_blocks: 0,
      vidhi_steps: 0,
      dictionary: 0,
      concepts: 0,
      faqs: 0,
      canon: 0,
    };

    if (Array.isArray(changeset.categories)) {
      for (const cat of changeset.categories) {
        this.upsertCategory(cat);
        applied.categories++;
      }
    }
    if (Array.isArray(changeset.scriptures)) {
      for (const sc of changeset.scriptures) {
        this.upsertScripture({ ...sc, createFirstChapter: false });
        applied.scriptures++;
      }
    }
    if (Array.isArray(changeset.chapters)) {
      for (const ch of changeset.chapters) {
        this.upsertChapter(ch);
        applied.chapters++;
      }
    }
    if (Array.isArray(changeset.verses)) {
      for (const v of changeset.verses) {
        this.upsertVerse(v);
        applied.verses++;
      }
    }
    if (Array.isArray(changeset.reading_blocks)) {
      for (const b of changeset.reading_blocks) {
        this.upsertReadingBlock(b);
        applied.reading_blocks++;
      }
    }
    if (Array.isArray(changeset.vidhi_steps)) {
      for (const st of changeset.vidhi_steps) {
        this.upsertVidhiStep(st);
        applied.vidhi_steps++;
      }
    }
    for (const col of ['dictionary', 'concepts', 'faqs', 'canon']) {
      if (Array.isArray(changeset[col])) {
        for (const item of changeset[col]) {
          this.upsertGeneric(col, item);
          applied[col]++;
        }
      }
    }
    return { applied, summary: this.getSummary() };
  }

  // ---- Health Audit ----
  audit() {
    const errors = [];
    const warnings = [];
    const scById = new Map();
    const chKeys = new Set();
    const vSlots = new Set();
    const rbSlots = new Set();
    const vsSlots = new Set();

    for (const s of this.data.scriptures) {
      if (scById.has(s.id)) errors.push({ type: 'scripture', id: s.id, message: `Duplicate scripture ID: ${s.id}` });
      scById.set(s.id, s);
      if (!s.titleEnglish?.trim()) errors.push({ type: 'scripture', id: s.id, message: `Scripture ${s.id} is missing English title` });
      if (s.hasSanskrit !== false && !s.titleSanskrit?.trim()) {
        warnings.push({ type: 'scripture', id: s.id, message: `Scripture ${s.titleEnglish} is missing Sanskrit title` });
      }
    }
    for (const ch of this.data.chapters) {
      const k = `${ch.scriptureId}:${ch.chapterNumber}`;
      if (chKeys.has(k)) errors.push({ type: 'chapter', id: ch.id, message: `Duplicate chapter ${k}` });
      chKeys.add(k);
      if (!scById.has(ch.scriptureId)) errors.push({ type: 'chapter', id: ch.id, message: `Chapter ${ch.id} references missing scripture ${ch.scriptureId}` });
    }
    for (const v of this.data.verses) {
      const slot = `${v.scriptureId}:${v.chapterNumber}:${v.verseNumber}`;
      if (vSlots.has(slot)) errors.push({ type: 'verse', id: v.id, message: `Duplicate verse address ${slot}` });
      vSlots.add(slot);
      const parent = scById.get(v.scriptureId);
      if (!parent) errors.push({ type: 'verse', id: v.id, message: `Orphan verse ${v.id} (missing scripture)` });
      if (!chKeys.has(`${v.scriptureId}:${v.chapterNumber}`)) errors.push({ type: 'verse', id: v.id, message: `Orphan verse ${v.id} (missing chapter ${v.chapterNumber})` });
      const requiresDevanagari = !parent || (parent.contentEngine !== 'DIRECT_READING' && parent.hasSanskrit !== false);
      if (requiresDevanagari && !/[\u0900-\u097f]/u.test(v.sanskritVerse || '')) {
        errors.push({ type: 'verse', id: v.id, message: `Verse ${v.scriptureId} ${v.chapterNumber}.${v.verseNumber} is missing Devanagari Sanskrit text` });
      }
      if (!(v.asItIsMeaning || v.translations?.en?.meaning || v.translations?.ne?.meaning || '').trim()) {
        warnings.push({ type: 'verse', id: v.id, message: `Verse ${v.scriptureId} ${v.chapterNumber}.${v.verseNumber} is missing meaning` });
      }
    }
    for (const b of this.data.reading_blocks) {
      const chNum = b.chapterNumber || 1;
      const slot = `${b.scriptureId}:${chNum}:${b.blockNumber}`;
      if (rbSlots.has(slot)) errors.push({ type: 'reading_block', id: b.id, message: `Duplicate reading block address ${slot}` });
      rbSlots.add(slot);
      if (!scById.has(b.scriptureId)) errors.push({ type: 'reading_block', id: b.id, message: `Orphan reading block ${b.id} (missing scripture)` });
      if (!chKeys.has(`${b.scriptureId}:${chNum}`)) errors.push({ type: 'reading_block', id: b.id, message: `Orphan reading block ${b.id} (missing chapter ${chNum})` });
      const hasAnyText = Boolean(
        (b.primaryText || '').trim() ||
        (b.sanskritText || '').trim() ||
        Object.values(b.contentTranslations || {}).some(val => String(val || '').trim())
      );
      if (!hasAnyText) {
        errors.push({ type: 'reading_block', id: b.id, message: `Reading block ${slot} has no narrative text` });
      }
    }
    for (const st of this.data.vidhi_steps) {
      const chNum = st.chapterNumber || 1;
      const slot = `${st.scriptureId}:${chNum}:${st.stepNumber}`;
      if (vsSlots.has(slot)) errors.push({ type: 'vidhi_step', id: st.id, message: `Duplicate vidhi step address ${slot}` });
      vsSlots.add(slot);
      if (!scById.has(st.scriptureId)) errors.push({ type: 'vidhi_step', id: st.id, message: `Orphan vidhi step ${st.id} (missing scripture)` });
      if (!chKeys.has(`${st.scriptureId}:${chNum}`)) errors.push({ type: 'vidhi_step', id: st.id, message: `Orphan vidhi step ${st.id} (missing chapter ${chNum})` });
      const hasInstruction = Object.values(st.instructionTranslations || {}).some(val => String(val || '').trim())
        || Object.values(st.titleTranslations || {}).some(val => String(val || '').trim());
      if (!hasInstruction) {
        errors.push({ type: 'vidhi_step', id: st.id, message: `Vidhi step ${slot} is missing title/instruction` });
      }
    }

    return {
      ok: errors.length === 0,
      errorCount: errors.length,
      warningCount: warnings.length,
      errors: errors.slice(0, 200),
      warnings: warnings.slice(0, 200),
      counts: Object.fromEntries(COLLECTIONS.map(c => [c, this.data[c].length])),
    };
  }

  _uniqueId(collection, base) {
    const existing = new Set(this.data[collection].map(r => r.id));
    if (!existing.has(base)) return base;
    let i = 2;
    while (existing.has(`${base}_${i}`)) i++;
    return `${base}_${i}`;
  }

  saveCoverImage(scriptureId, dataUrl, originalName = '') {
    const sc = this.data.scriptures.find(s => s.id === scriptureId);
    if (!sc) throw new Error('Scripture not found.');
    const match = String(dataUrl || '').match(/^data:image\/([a-z0-9.+-]+);base64,(.+)$/i);
    if (!match) throw new Error('Invalid image file. Please select any valid image.');
    const subtype = match[1].toLowerCase();
    const extMap = {
      jpeg: 'jpg',
      jpg: 'jpg',
      png: 'png',
      webp: 'webp',
      gif: 'gif',
      avif: 'avif',
      bmp: 'bmp',
      'x-ms-bmp': 'bmp',
      'svg+xml': 'svg',
      tiff: 'tif',
      'x-icon': 'ico',
      'vnd.microsoft.icon': 'ico',
      heic: 'heic',
      heif: 'heif',
    };
    const fallbackExt = path.extname(String(originalName || '')).replace(/^\./, '').toLowerCase().replace(/[^a-z0-9]/g, '');
    const ext = extMap[subtype] || fallbackExt || subtype.replace(/[^a-z0-9]/g, '') || 'img';
    const buf = Buffer.from(match[2], 'base64');
    if (buf.length > 10 * 1024 * 1024) throw new Error('Image must be under 10 MB.');
    // Remove any previous cover file with a different extension for this scripture
    for (const existingFile of fs.readdirSync(CLOUD_COVERS_DIR)) {
      if (existingFile.startsWith(`${scriptureId}.`) && existingFile !== `${scriptureId}.${ext}`) {
        try { fs.unlinkSync(path.join(CLOUD_COVERS_DIR, existingFile)); } catch {}
      }
    }
    const filename = `${scriptureId}.${ext}`;
    fs.writeFileSync(path.join(CLOUD_COVERS_DIR, filename), buf);
    const shortHash = createHash('sha256').update(buf).digest('hex').slice(0, 8);
    const url = `${GITHUB_RAW_BASE}/covers/${filename}?v=${shortHash}`;
    sc.coverAssetPath = url;
    sc.thumbnailUrl = url;
    sc.imageUrl = url;
    this.save();
    return { filename, url, sizeBytes: buf.length, scripture: sc };
  }
}

function parseCsv(text) {
  const rows = [];
  let row = [], cell = '', inQuotes = false;
  for (let i = 0; i < text.length; i++) {
    const ch = text[i];
    if (inQuotes) {
      if (ch === '"' && text[i + 1] === '"') { cell += '"'; i++; }
      else if (ch === '"') inQuotes = false;
      else cell += ch;
    } else {
      if (ch === '"') inQuotes = true;
      else if (ch === ',') { row.push(cell); cell = ''; }
      else if (ch === '\r') { /* skip */ }
      else if (ch === '\n') { row.push(cell); rows.push(row); row = []; cell = ''; }
      else cell += ch;
    }
  }
  if (cell.length > 0 || row.length > 0) {
    row.push(cell);
    rows.push(row);
  }
  return rows;
}

module.exports = {
  StudioStore,
  COLLECTIONS,
  DEFAULT_CATEGORIES,
  REPO_ROOT,
  DATA_DIR,
  CLOUD_FIXTURE_GZ,
  CLOUD_COVERS_DIR,
  canonicalJson,
  hashRecord,
  slugId,
  categoryCode,
};
