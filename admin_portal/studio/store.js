'use strict';

const fs = require('node:fs');
const path = require('node:path');
const zlib = require('node:zlib');
const { createHash } = require('node:crypto');

const COLLECTIONS = ['scriptures', 'chapters', 'verses', 'dictionary', 'concepts', 'faqs', 'canon'];

const DEFAULT_CATEGORIES = [
  {
    code: 'UPANISHADS',
    titleEnglish: 'Major Upanishads',
    titleSanskrit: 'उपनिषदः',
    stream: 'Śruti Prasthāna',
    description: 'Revelations of the Self and pure consciousness.',
    sortOrder: 1,
  },
  {
    code: 'BHAGAVAD_GITA',
    titleEnglish: 'Bhagavad Gita',
    titleSanskrit: 'भगवद्गीता',
    stream: 'Smṛti Prasthāna',
    description: 'Krishna and Arjuna’s dialogue on action, devotion and Self-knowledge.',
    sortOrder: 2,
  },
  {
    code: 'BRAHMA_SUTRAS',
    titleEnglish: 'Brahma Sutras',
    titleSanskrit: 'ब्रह्मसूत्राणि',
    stream: 'Nyāya Prasthāna',
    description: 'Badarayana’s systematic inquiry into the teachings of the Upanishads.',
    sortOrder: 3,
  },
  {
    code: 'PRAKARANA_GRANTHAS',
    titleEnglish: 'Prakarana Granthas',
    titleSanskrit: 'प्रकरणग्रन्थाः',
    stream: 'Foundational manuals',
    description: 'Treatises introducing discrimination, inquiry and the foundations of Vedanta.',
    sortOrder: 4,
  },
];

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

function ensureDirs() {
  fs.mkdirSync(DATA_DIR, { recursive: true });
  fs.mkdirSync(BACKUP_DIR, { recursive: true });
  fs.mkdirSync(CLOUD_COVERS_DIR, { recursive: true });
}

function normalizeCategory(code) {
  const c = String(code || '').trim().toUpperCase().replace(/\s+/g, '_');
  if (c === 'GITA' || c === 'BHAGAVADGITA') return 'BHAGAVAD_GITA';
  if (c === 'BRAHMASUTRA' || c === 'BRAHMASUTRAS') return 'BRAHMA_SUTRAS';
  if (c === 'UPANISHAD') return 'UPANISHADS';
  if (c === 'PRAKARANA') return 'PRAKARANA_GRANTHAS';
  return c || 'PRAKARANA_GRANTHAS';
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
  constructor() {
    ensureDirs();
    this.data = this._loadOrBootstrap();
    this._recomputeDerived();
  }

  _loadOrBootstrap() {
    if (fs.existsSync(WORKSPACE_FILE)) {
      try {
        const parsed = JSON.parse(fs.readFileSync(WORKSPACE_FILE, 'utf8'));
        return this._ensureShape(parsed);
      } catch (err) {
        console.error('[StudioStore] Failed to parse workspace.json, re-bootstrapping:', err.message);
      }
    }
    if (fs.existsSync(CLOUD_FIXTURE_GZ)) {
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
        schemaVersion: 1,
        updatedAt: new Date().toISOString(),
        source: input?.meta?.source || input?.source || 'AtmaDeepa Scripture Studio',
        lastPublishedVersion: input?.meta?.lastPublishedVersion || null,
      },
      categories: Array.isArray(input?.categories) && input.categories.length
        ? input.categories
        : structuredClone(DEFAULT_CATEGORIES),
    };
    for (const col of COLLECTIONS) {
      out[col] = Array.isArray(input?.[col]) ? input[col].filter(r => r && r.isDeleted !== true) : [];
    }
    // Ensure all categories referenced by scriptures exist in categories list
    const knownCodes = new Set(out.categories.map(c => c.code));
    for (const s of out.scriptures) {
      s.category = normalizeCategory(s.category);
      if (!knownCodes.has(s.category)) {
        knownCodes.add(s.category);
        out.categories.push({
          code: s.category,
          titleEnglish: s.category.replace(/_/g, ' ').replace(/\b\w/g, m => m.toUpperCase()),
          titleSanskrit: '',
          stream: 'Custom Category',
          description: '',
          sortOrder: out.categories.length + 1,
        });
      }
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
    for (const ch of this.data.chapters) {
      const key = `${ch.scriptureId}:${ch.chapterNumber}`;
      ch.verseCount = verseCountByChapter.get(key) || 0;
    }
    for (const s of this.data.scriptures) {
      const chCount = chapterCountByScripture.get(s.id) || 0;
      const vCount = verseCountByScripture.get(s.id) || 0;
      if (chCount > 0) s.totalChapters = chCount;
      s.totalVerses = vCount;
    }
  }

  _writeDisk(data = this.data) {
    data.meta.updatedAt = new Date().toISOString();
    const tmp = `${WORKSPACE_FILE}.tmp`;
    fs.writeFileSync(tmp, JSON.stringify(data, null, 2), 'utf8');
    fs.renameSync(tmp, WORKSPACE_FILE);
  }

  createBackup(label = 'auto') {
    const safeLabel = slugId(label, 'backup').slice(0, 32);
    const stamp = new Date().toISOString().replace(/[:.]/g, '-');
    const file = path.join(BACKUP_DIR, `${stamp}_${safeLabel}.json.gz`);
    const gz = zlib.gzipSync(Buffer.from(JSON.stringify(this.data), 'utf8'), { level: 6 });
    fs.writeFileSync(file, gz);
    // Prune older backups beyond 25
    const files = fs.readdirSync(BACKUP_DIR)
      .filter(f => f.endsWith('.json.gz'))
      .sort();
    while (files.length > 25) {
      const oldest = files.shift();
      try { fs.unlinkSync(path.join(BACKUP_DIR, oldest)); } catch {}
    }
    return path.basename(file);
  }

  listBackups() {
    if (!fs.existsSync(BACKUP_DIR)) return [];
    return fs.readdirSync(BACKUP_DIR)
      .filter(f => f.endsWith('.json.gz'))
      .sort()
      .reverse()
      .map(name => {
        const stat = fs.statSync(path.join(BACKUP_DIR, name));
        return { name, sizeBytes: stat.size, createdAt: stat.mtime.toISOString() };
      });
  }

  restoreBackup(name) {
    const backups = this.listBackups();
    const targetName = name || backups[0]?.name;
    if (!targetName) throw new Error('No backup available to undo/restore.');
    const safe = path.basename(targetName);
    const full = path.join(BACKUP_DIR, safe);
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
      versesByChapter.get(k).push({
        id: v.id,
        verseNumber: v.verseNumber,
        chapterNumber: v.chapterNumber,
        scriptureId: v.scriptureId,
        reference: v.reference || `${v.chapterNumber}.${v.verseNumber}`,
        preview: (v.sanskritVerse || '').split('\n')[0].slice(0, 48),
        hasNe: Boolean(v.translations?.ne?.meaning?.trim()),
        hasHi: Boolean(v.translations?.hi?.meaning?.trim()),
        hasEn: Boolean((v.asItIsMeaning || v.translations?.en?.meaning || '').trim()),
        isMahavakya: v.isMahavakya === true,
        reviewStatus: v.translations?.ne?.reviewStatus || v.translations?.en?.reviewStatus || 'reviewed',
      });
    }
    for (const arr of versesByChapter.values()) {
      arr.sort((a, b) => (a.verseNumber || 0) - (b.verseNumber || 0));
    }

    const scripturesByCat = new Map();
    for (const s of this.data.scriptures) {
      const cat = normalizeCategory(s.category);
      if (!scripturesByCat.has(cat)) scripturesByCat.set(cat, []);
      const chs = (chaptersByScripture.get(s.id) || []).map(ch => ({
        id: ch.id,
        scriptureId: ch.scriptureId,
        chapterNumber: ch.chapterNumber,
        titleEnglish: ch.titleEnglish,
        titleSanskrit: ch.titleSanskrit,
        verseCount: (versesByChapter.get(`${s.id}:${ch.chapterNumber}`) || []).length,
        verses: versesByChapter.get(`${s.id}:${ch.chapterNumber}`) || [],
      }));
      scripturesByCat.get(cat).push({
        id: s.id,
        titleEnglish: s.titleEnglish,
        titleSanskrit: s.titleSanskrit,
        category: cat,
        sortOrder: s.sortOrder ?? 999,
        totalChapters: chs.length,
        totalVerses: chs.reduce((sum, c) => sum + c.verseCount, 0),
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
    const record = {
      code,
      titleEnglish: String(input.titleEnglish || existing?.titleEnglish || code).trim(),
      titleSanskrit: String(input.titleSanskrit ?? existing?.titleSanskrit ?? '').trim(),
      stream: String(input.stream ?? existing?.stream ?? '').trim(),
      description: String(input.description ?? existing?.description ?? '').trim(),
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
    const record = {
      ...existing,
      id,
      titleEnglish: String(input.titleEnglish ?? existing.titleEnglish ?? '').trim(),
      titleSanskrit: String(input.titleSanskrit ?? existing.titleSanskrit ?? input.titleEnglish ?? '').trim(),
      category,
      vedaOrigin: String(input.vedaOrigin ?? existing.vedaOrigin ?? '').trim(),
      summary: String(input.summary ?? existing.summary ?? '').trim(),
      centralTheme: String(input.centralTheme ?? existing.centralTheme ?? '').trim(),
      badgeSymbol: String(input.badgeSymbol ?? existing.badgeSymbol ?? 'ॐ').trim() || 'ॐ',
      authorOrRishi: String(input.authorOrRishi ?? existing.authorOrRishi ?? '').trim(),
      sortOrder: Number.isFinite(Number(input.sortOrder)) ? Number(input.sortOrder) : (existing.sortOrder ?? this.data.scriptures.length + 1),
      coverAssetPath: String(input.coverAssetPath ?? existing.coverAssetPath ?? '').trim(),
      thumbnailUrl: String(input.thumbnailUrl ?? existing.thumbnailUrl ?? '').trim(),
      imageUrl: String(input.imageUrl ?? existing.imageUrl ?? '').trim(),
    };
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
        titleSanskrit: 'प्रथमः अध्यायः',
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
    this.data.chapters = this.data.chapters.filter(c => c.scriptureId !== id);
    this.data.scriptures = this.data.scriptures.filter(s => s.id !== id);
    this.save();
    return { deleted: id };
  }

  // ---- Chapters ----
  getChapter(id) {
    const ch = this.data.chapters.find(c => c.id === id);
    if (!ch) return null;
    const verses = this.data.verses
      .filter(v => v.scriptureId === ch.scriptureId && v.chapterNumber === ch.chapterNumber)
      .sort((a, b) => a.verseNumber - b.verseNumber);
    return { ...ch, verses };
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
    const record = {
      ...(target || {}),
      id,
      scriptureId,
      chapterNumber,
      titleEnglish: String(input.titleEnglish ?? target?.titleEnglish ?? `Chapter ${chapterNumber}`).trim(),
      titleSanskrit: String(input.titleSanskrit ?? target?.titleSanskrit ?? `अध्यायः ${chapterNumber}`).trim(),
      summary: String(input.summary ?? target?.summary ?? '').trim(),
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

    const translations = normalizeVerseTranslations({
      translations: {
        ...(target?.translations || {}),
        ...(input.translations || {}),
      },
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
      if (`${s.titleEnglish} ${s.titleSanskrit} ${s.id} ${s.category} ${s.summary}`.toLowerCase().includes(q)) {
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
    const applied = { categories: 0, scriptures: 0, chapters: 0, verses: 0, dictionary: 0, concepts: 0, faqs: 0, canon: 0 };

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
    const scIds = new Set();
    const chKeys = new Set();
    const vSlots = new Set();

    for (const s of this.data.scriptures) {
      if (scIds.has(s.id)) errors.push({ type: 'scripture', id: s.id, message: `Duplicate scripture ID: ${s.id}` });
      scIds.add(s.id);
      if (!s.titleEnglish?.trim()) errors.push({ type: 'scripture', id: s.id, message: `Scripture ${s.id} is missing English title` });
      if (!s.titleSanskrit?.trim()) warnings.push({ type: 'scripture', id: s.id, message: `Scripture ${s.titleEnglish} is missing Sanskrit title` });
    }
    for (const ch of this.data.chapters) {
      const k = `${ch.scriptureId}:${ch.chapterNumber}`;
      if (chKeys.has(k)) errors.push({ type: 'chapter', id: ch.id, message: `Duplicate chapter ${k}` });
      chKeys.add(k);
      if (!scIds.has(ch.scriptureId)) errors.push({ type: 'chapter', id: ch.id, message: `Chapter ${ch.id} references missing scripture ${ch.scriptureId}` });
    }
    for (const v of this.data.verses) {
      const slot = `${v.scriptureId}:${v.chapterNumber}:${v.verseNumber}`;
      if (vSlots.has(slot)) errors.push({ type: 'verse', id: v.id, message: `Duplicate verse address ${slot}` });
      vSlots.add(slot);
      if (!scIds.has(v.scriptureId)) errors.push({ type: 'verse', id: v.id, message: `Orphan verse ${v.id} (missing scripture)` });
      if (!chKeys.has(`${v.scriptureId}:${v.chapterNumber}`)) errors.push({ type: 'verse', id: v.id, message: `Orphan verse ${v.id} (missing chapter ${v.chapterNumber})` });
      if (!/[\u0900-\u097f]/u.test(v.sanskritVerse || '')) {
        errors.push({ type: 'verse', id: v.id, message: `Verse ${v.scriptureId} ${v.chapterNumber}.${v.verseNumber} is missing Devanagari Sanskrit text` });
      }
      if (!(v.asItIsMeaning || v.translations?.en?.meaning || '').trim()) {
        warnings.push({ type: 'verse', id: v.id, message: `Verse ${v.scriptureId} ${v.chapterNumber}.${v.verseNumber} is missing English meaning` });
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

  saveCoverImage(scriptureId, dataUrl) {
    const sc = this.data.scriptures.find(s => s.id === scriptureId);
    if (!sc) throw new Error('Scripture not found.');
    const match = String(dataUrl || '').match(/^data:image\/(png|jpeg|jpg|webp);base64,(.+)$/i);
    if (!match) throw new Error('Invalid image format. Upload PNG, JPG, or WEBP.');
    const ext = match[1].toLowerCase() === 'jpeg' ? 'jpg' : match[1].toLowerCase();
    const buf = Buffer.from(match[2], 'base64');
    if (buf.length > 5 * 1024 * 1024) throw new Error('Image must be under 5 MB.');
    const filename = `${scriptureId}.${ext}`;
    fs.writeFileSync(path.join(CLOUD_COVERS_DIR, filename), buf);
    const url = `${GITHUB_RAW_BASE}/covers/${filename}`;
    sc.coverAssetPath = url;
    sc.thumbnailUrl = url;
    this.save();
    return { filename, url, scripture: sc };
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
