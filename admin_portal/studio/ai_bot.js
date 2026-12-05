'use strict';

const fs = require('node:fs');
const path = require('node:path');
const { randomUUID } = require('node:crypto');
const { GoogleGenAI } = require('@google/genai');
const { initializeApp, getApps, applicationDefault } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { DATA_DIR, DICTIONARY_CATEGORIES, normalizeDictionaryCategory, slugId, categoryCode, isGenericChapterTitle } = require('./store');

let firebaseKeyPoolCache = { entries: [], models: [], loadedAt: 0 };
const firebasePoolCooldowns = new Map();
let firebasePoolCursor = 0;

function normalizeGeminiPoolEntry(raw) {
  if (typeof raw === 'string') {
    const key = raw.trim();
    return key ? { key, model: '' } : null;
  }
  if (!raw || typeof raw !== 'object') return null;
  const key = String(raw.key || raw.apiKey || raw.api_key || raw.value || '').trim();
  return key ? { key, model: String(raw.model || raw.modelId || '').trim() } : null;
}

function loadAtmaDeepaEnvGeminiPool() {
  const values = [];
  const addCsv = raw => {
    const text = String(raw || '').trim().replace(/^['"]|['"]$/g, '');
    for (const value of text.split(',')) {
      const entry = normalizeGeminiPoolEntry(value);
      if (entry) values.push(entry);
    }
  };

  // The Studio process is launched from admin_portal, while the shared
  // AtmaDeepa key pool lives in backend/functions/.env. Read the env file
  // directly when the launcher did not pass it through to Node.
  addCsv(process.env.GEMINI_API_KEYS);
  for (let i = 1; i <= 5; i++) addCsv(process.env[`GEMINI_API_KEY_${i}`]);
  if (!values.length) {
    const envFile = path.resolve(__dirname, '../../backend/functions/.env');
    try {
      const text = fs.readFileSync(envFile, 'utf8');
      const match = text.match(/^\s*GEMINI_API_KEYS\s*=\s*(.+?)\s*$/m);
      if (match) addCsv(match[1]);
    } catch { /* optional local env file */ }
  }
  const seen = new Set();
  return values.filter(entry => !seen.has(entry.key) && (seen.add(entry.key), true));
}

async function loadFirebaseKeyPool() {
  if (Date.now() - firebaseKeyPoolCache.loadedAt < 5 * 60 * 1000) {
    return { entries: firebaseKeyPoolCache.entries, models: firebaseKeyPoolCache.models };
  }
  const envEntries = loadAtmaDeepaEnvGeminiPool();
  try {
    if (!getApps().length) {
      initializeApp({
        credential: applicationDefault(),
        projectId: process.env.GCLOUD_PROJECT || 'atmadipa-1b2a1',
      });
    }
    const snap = await getFirestore().doc('system_config/ai_keys').get();
    const data = snap.data() || {};
    const rawEntries = Array.isArray(data.entries) ? data.entries : (Array.isArray(data.keys) ? data.keys : []);
    const firestoreEntries = rawEntries.map(normalizeGeminiPoolEntry).filter(Boolean);
    const entries = [...envEntries, ...firestoreEntries];
    const uniqueEntries = entries.filter((entry, index, all) => all.findIndex(other => other.key === entry.key) === index);
    const models = [
      ...(data.model ? [String(data.model).trim()] : []),
      ...(Array.isArray(data.models)
      ? data.models.map(m => String(typeof m === 'object' ? (m.id || m.model || '') : m).trim()).filter(Boolean)
      : []),
    ].filter(Boolean);
    for (const entry of uniqueEntries) if (entry.model && !models.includes(entry.model)) models.push(entry.model);
    firebaseKeyPoolCache = { entries: uniqueEntries, models, loadedAt: Date.now() };
    return firebaseKeyPoolCache;
  } catch {
    // The local Studio must still work from the AtmaDeepa env pool when
    // Firebase credentials/network are unavailable.
    firebaseKeyPoolCache = { entries: envEntries, models: [], loadedAt: Date.now() };
    return { entries: envEntries, models: [] };
  }
}

const CONFIG_FILE = path.join(DATA_DIR, 'ai_settings.json');
const { PROVIDERS, providerById, publicProviders, callExternal } = require('./ai_providers');

const MULTILANG_WORD_ITEM_SCHEMA = {
  type: 'object',
  properties: {
    sanskritWord: { type: 'string', description: 'Sandhi-resolved Sanskrit word or compound in Devanagari (padaccheda form).' },
    transliteration: { type: 'string', description: 'Accurate IAST Roman transliteration matching sanskritWord.' },
    grammaticalRole: { type: 'string', description: 'Concise grammatical role in English (e.g. Indeclinable; Masc. Nom. Sg.; Verb, Impv. 2nd Sg.).' },
    directMeaning: { type: 'string', description: 'Contextual direct word meaning in English.' },
    grammaticalRoleNe: { type: 'string', description: 'Concise grammatical role in Nepali (Devanagari).' },
    directMeaningNe: { type: 'string', description: 'Natural, accurate direct word meaning in Nepali (Devanagari).' },
    grammaticalRoleHi: { type: 'string', description: 'Concise grammatical role in Hindi (Devanagari).' },
    directMeaningHi: { type: 'string', description: 'Natural, accurate direct word meaning in Hindi (Devanagari).' },
  },
  required: ['sanskritWord', 'transliteration', 'grammaticalRole', 'directMeaning', 'directMeaningNe', 'directMeaningHi'],
};

const FORM_AUTOFILL_SCHEMAS = {
  category: {
    type: 'object',
    properties: {
      reply: { type: 'string' },
      code: { type: 'string' },
      realm: { type: 'string', description: 'CORE_VEDANTA or SACRED_HERITAGE' },
      titleEnglish: { type: 'string' },
      titleSanskrit: { type: 'string' },
      titleNepali: { type: 'string' },
      titleHindi: { type: 'string' },
      streamEnglish: { type: 'string' },
      streamNepali: { type: 'string' },
      streamHindi: { type: 'string' },
      descriptionEnglish: { type: 'string' },
      descriptionNepali: { type: 'string' },
      descriptionHindi: { type: 'string' },
    },
    required: ['reply', 'titleEnglish', 'titleSanskrit', 'titleNepali', 'titleHindi', 'descriptionEnglish', 'descriptionNepali', 'descriptionHindi'],
  },
  scripture: {
    type: 'object',
    properties: {
      reply: { type: 'string' },
      titleEnglish: { type: 'string' },
      titleSanskrit: { type: 'string' },
      titleNepali: { type: 'string' },
      titleHindi: { type: 'string' },
      realm: { type: 'string', description: 'CORE_VEDANTA or SACRED_HERITAGE' },
      category: { type: 'string', description: 'One of UPANISHADS, BHAGAVAD_GITA, BRAHMA_SUTRAS, PRAKARANA_GRANTHAS, VEDAS, ITIHASA, PURANAS, KATHA, DARSHANA_YOGA, NITI_DHARMA, AGAMA_PUJA, STOTRAS' },
      contentEngine: { type: 'string', description: 'SHLOKA_STUDY, DIRECT_READING, or RITUAL_VIDHI' },
      authenticityTier: { type: 'string', description: 'CANONICAL_SHASTRIC, TRADITIONAL_PARAMPARA, FOLK_CULTURAL, or MORAL_WISDOM' },
      regionOrigin: { type: 'string', description: 'UNIVERSAL, NEPAL, INDIA, HIMALAYAN, MITHILA, or NEWAR' },
      primaryLanguage: { type: 'string', description: 'sa, ne, hi, or en' },
      hasSanskrit: { type: 'boolean' },
      hasShlokas: { type: 'boolean' },
      hasChapters: { type: 'boolean' },
      isLocalized: { type: 'boolean' },
      badgeSymbol: { type: 'string' },
      authorEnglish: { type: 'string' },
      authorNepali: { type: 'string' },
      authorHindi: { type: 'string' },
      originEnglish: { type: 'string' },
      originNepali: { type: 'string' },
      originHindi: { type: 'string' },
      centralThemeEnglish: { type: 'string' },
      centralThemeNepali: { type: 'string' },
      centralThemeHindi: { type: 'string' },
      summaryEnglish: { type: 'string' },
      summaryNepali: { type: 'string' },
      summaryHindi: { type: 'string' },
    },
    required: [
      'reply', 'titleEnglish', 'titleSanskrit', 'titleNepali', 'titleHindi',
      'realm', 'category', 'contentEngine', 'authenticityTier',
      'summaryEnglish', 'summaryNepali', 'summaryHindi',
      'centralThemeEnglish', 'centralThemeNepali', 'centralThemeHindi',
    ],
  },
  chapter: {
    type: 'object',
    properties: {
      reply: { type: 'string' },
      titleEnglish: { type: 'string' },
      titleSanskrit: { type: 'string' },
      titleNepali: { type: 'string' },
      titleHindi: { type: 'string' },
      summaryEnglish: { type: 'string' },
      summaryNepali: { type: 'string' },
      summaryHindi: { type: 'string' },
      vedanticReflectionEnglish: { type: 'string' },
      vedanticReflectionNepali: { type: 'string' },
      vedanticReflectionHindi: { type: 'string' },
    },
    required: [
      'reply', 'titleEnglish', 'titleSanskrit', 'titleNepali', 'titleHindi',
      'summaryEnglish', 'summaryNepali', 'summaryHindi',
      'vedanticReflectionEnglish', 'vedanticReflectionNepali', 'vedanticReflectionHindi',
    ],
  },
  verse_words: {
    type: 'object',
    properties: {
      reply: { type: 'string' },
      wordBreakdown: { type: 'array', items: MULTILANG_WORD_ITEM_SCHEMA },
    },
    required: ['reply', 'wordBreakdown'],
  },
  verse_en: {
    type: 'object',
    properties: {
      reply: { type: 'string' },
      englishMeaning: { type: 'string' }, englishCommentary: { type: 'string' }, englishContemplation: { type: 'string' }, anvayaEnglish: { type: 'string' },
    },
    required: ['reply', 'englishMeaning', 'englishCommentary', 'englishContemplation', 'anvayaEnglish'],
  },
  verse_ne: {
    type: 'object',
    properties: {
      reply: { type: 'string' },
      nepaliMeaning: { type: 'string' }, nepaliCommentary: { type: 'string' }, nepaliContemplation: { type: 'string' }, anvayaNepali: { type: 'string' },
    },
    required: ['reply', 'nepaliMeaning', 'nepaliCommentary', 'nepaliContemplation', 'anvayaNepali'],
  },
  verse_hi: {
    type: 'object',
    properties: {
      reply: { type: 'string' },
      hindiMeaning: { type: 'string' }, hindiCommentary: { type: 'string' }, hindiContemplation: { type: 'string' }, anvayaHindi: { type: 'string' },
    },
    required: ['reply', 'hindiMeaning', 'hindiCommentary', 'hindiContemplation', 'anvayaHindi'],
  },
  verse_extras: {
    type: 'object',
    properties: {
      reply: { type: 'string' }, reference: { type: 'string' }, keyConcepts: { type: 'array', items: { type: 'string' } }, mahavakyaText: { type: 'string' },
    },
    required: ['reply', 'keyConcepts'],
  },
  verse_all: {
    type: 'object',
    properties: {
      reply: { type: 'string' }, reference: { type: 'string' }, sanskritVerse: { type: 'string' }, transliteration: { type: 'string' },
      anvayaEnglish: { type: 'string' }, anvayaNepali: { type: 'string' }, anvayaHindi: { type: 'string' },
      englishMeaning: { type: 'string' }, englishCommentary: { type: 'string' }, englishContemplation: { type: 'string' },
      nepaliMeaning: { type: 'string' }, nepaliCommentary: { type: 'string' }, nepaliContemplation: { type: 'string' },
      hindiMeaning: { type: 'string' }, hindiCommentary: { type: 'string' }, hindiContemplation: { type: 'string' },
      wordBreakdown: { type: 'array', items: MULTILANG_WORD_ITEM_SCHEMA },
      keyConcepts: { type: 'array', items: { type: 'string' } }, isMahavakya: { type: 'boolean' }, mahavakyaText: { type: 'string' },
    },
    required: ['reply', 'sanskritVerse', 'transliteration', 'anvayaEnglish', 'anvayaNepali', 'anvayaHindi', 'englishMeaning', 'englishCommentary', 'englishContemplation', 'nepaliMeaning', 'nepaliCommentary', 'nepaliContemplation', 'hindiMeaning', 'hindiCommentary', 'hindiContemplation', 'wordBreakdown', 'keyConcepts'],
  },
  verse: {
    type: 'object',
    properties: {
      reply: { type: 'string' },
      reference: { type: 'string' },
      sanskritVerse: { type: 'string' },
      transliteration: { type: 'string' },
      anvayaEnglish: { type: 'string', description: 'Prose word order in Devanagari/IAST.' },
      anvayaNepali: { type: 'string', description: 'Prose word order / à¤…à¤¨à¥à¤µà¤¯ in Nepali Devanagari.' },
      anvayaHindi: { type: 'string', description: 'Prose word order / à¤…à¤¨à¥à¤µà¤¯ in Hindi Devanagari.' },
      englishMeaning: { type: 'string' },
      englishCommentary: { type: 'string' },
      englishContemplation: { type: 'string' },
      nepaliMeaning: { type: 'string' },
      nepaliCommentary: { type: 'string' },
      nepaliContemplation: { type: 'string' },
      hindiMeaning: { type: 'string' },
      hindiCommentary: { type: 'string' },
      hindiContemplation: { type: 'string' },
      wordBreakdown: {
        type: 'array',
        items: MULTILANG_WORD_ITEM_SCHEMA,
      },
      keyConcepts: { type: 'array', items: { type: 'string' } },
      isMahavakya: { type: 'boolean' },
      mahavakyaText: { type: 'string' },
    },
    required: [
      'reply', 'sanskritVerse', 'transliteration',
      'englishMeaning', 'englishCommentary', 'englishContemplation',
      'nepaliMeaning', 'nepaliCommentary', 'nepaliContemplation',
      'hindiMeaning', 'hindiCommentary', 'hindiContemplation',
      'wordBreakdown',
    ],
  },
  reading_block: {
    type: 'object',
    properties: {
      reply: { type: 'string' },
      blockType: { type: 'string', description: 'PROSE, EMBEDDED_SHLOKA, HEADING, DIALOGUE, PHALASHRUTI, or MORAL' },
      primaryText: { type: 'string' },
      sanskritText: { type: 'string' },
      transliteration: { type: 'string' },
      textNepali: { type: 'string' },
      textHindi: { type: 'string' },
      textEnglish: { type: 'string' },
      vedanticEnglish: { type: 'string' },
      vedanticNepali: { type: 'string' },
      vedanticHindi: { type: 'string' },
    },
    required: ['reply', 'blockType', 'primaryText', 'textNepali', 'textHindi', 'textEnglish'],
  },
  vidhi_step: {
    type: 'object',
    properties: {
      reply: { type: 'string' },
      stepType: { type: 'string', description: 'SAMAGRI, SANKALPA, PUJA_STEP, MANTRA, AARTI, or VISARJANA' },
      mantraSanskrit: { type: 'string' },
      mantraTransliteration: { type: 'string' },
      titleEnglish: { type: 'string' },
      titleNepali: { type: 'string' },
      titleHindi: { type: 'string' },
      instructionEnglish: { type: 'string' },
      instructionNepali: { type: 'string' },
      instructionHindi: { type: 'string' },
      mantraMeaningEnglish: { type: 'string' },
      mantraMeaningNepali: { type: 'string' },
      mantraMeaningHindi: { type: 'string' },
      symbolismEnglish: { type: 'string' },
      symbolismNepali: { type: 'string' },
      symbolismHindi: { type: 'string' },
    },
    required: [
      'reply', 'stepType',
      'titleEnglish', 'titleNepali', 'titleHindi',
      'instructionEnglish', 'instructionNepali', 'instructionHindi',
    ],
  },
  dictionary: {
    type: 'object',
    properties: {
      reply: { type: 'string' },
      sanskritWord: { type: 'string' },
      transliteration: { type: 'string' },
      rootAndBreakdown: { type: 'string' },
      category: { type: 'string', enum: DICTIONARY_CATEGORIES, description: `Must be one of: ${DICTIONARY_CATEGORIES.join(', ')}` },
      grammaticalCategoryEnglish: { type: 'string' },
      grammaticalCategoryNepali: { type: 'string' },
      grammaticalCategoryHindi: { type: 'string' },
      literalMeaningEnglish: { type: 'string' },
      literalMeaningNepali: { type: 'string' },
      literalMeaningHindi: { type: 'string' },
      vedanticMeaningEnglish: { type: 'string' },
      vedanticMeaningNepali: { type: 'string' },
      vedanticMeaningHindi: { type: 'string' },
      classicalAnalogyEnglish: { type: 'string' },
      classicalAnalogyNepali: { type: 'string' },
      classicalAnalogyHindi: { type: 'string' },
    },
    required: [
      'reply', 'sanskritWord', 'transliteration',
      'literalMeaningEnglish', 'literalMeaningNepali', 'literalMeaningHindi',
      'vedanticMeaningEnglish', 'vedanticMeaningNepali', 'vedanticMeaningHindi',
    ],
  },
  concepts: {
    type: 'object',
    properties: {
      reply: { type: 'string' },
      titleSanskrit: { type: 'string' },
      titleEnglish: { type: 'string' },
      titleNepali: { type: 'string' },
      titleHindi: { type: 'string' },
      subtitleEnglish: { type: 'string' },
      subtitleNepali: { type: 'string' },
      subtitleHindi: { type: 'string' },
      coreDefinitionEnglish: { type: 'string' },
      coreDefinitionNepali: { type: 'string' },
      coreDefinitionHindi: { type: 'string' },
      analogyEnglish: { type: 'string' },
      analogyNepali: { type: 'string' },
      analogyHindi: { type: 'string' },
      deepExplanationEnglish: { type: 'string' },
      deepExplanationNepali: { type: 'string' },
      deepExplanationHindi: { type: 'string' },
      practicalInsightEnglish: { type: 'string' },
      practicalInsightNepali: { type: 'string' },
      practicalInsightHindi: { type: 'string' },
    },
    required: [
      'reply', 'titleSanskrit', 'titleEnglish', 'titleNepali', 'titleHindi',
      'coreDefinitionEnglish', 'coreDefinitionNepali', 'coreDefinitionHindi',
      'deepExplanationEnglish', 'deepExplanationNepali', 'deepExplanationHindi',
    ],
  },
  faqs: {
    type: 'object',
    properties: {
      reply: { type: 'string' },
      category: { type: 'string' },
      scriptureReference: { type: 'string' },
      questionEnglish: { type: 'string' },
      questionNepali: { type: 'string' },
      questionHindi: { type: 'string' },
      quickAnswerEnglish: { type: 'string' },
      quickAnswerNepali: { type: 'string' },
      quickAnswerHindi: { type: 'string' },
    },
    required: [
      'reply', 'questionEnglish', 'questionNepali', 'questionHindi',
      'quickAnswerEnglish', 'quickAnswerNepali', 'quickAnswerHindi',
    ],
  },
  canon: {
    type: 'object',
    properties: {
      reply: { type: 'string' },
      number: { type: 'integer' },
      nameEnglish: { type: 'string' },
      nameSanskrit: { type: 'string' },
      nameNepali: { type: 'string' },
      nameHindi: { type: 'string' },
      veda: { type: 'string' },
      availableScriptureId: { type: 'string' },
      briefThemeEnglish: { type: 'string' },
      briefThemeNepali: { type: 'string' },
      briefThemeHindi: { type: 'string' },
    },
    required: ['reply', 'nameEnglish', 'nameSanskrit', 'veda', 'briefThemeEnglish', 'briefThemeNepali', 'briefThemeHindi'],
  },
  calendar_events: {
    type: 'object',
    properties: {
      reply: { type: 'string' },
      category: { type: 'string', description: 'FESTIVAL, VRATA, JAYANTI, EKADASHI, PURNIMA, SANKRANTI, SEASONAL, or CULTURAL' },
      region: { type: 'string', description: 'NEPAL, INDIA, BOTH (India & Nepal), or UNIVERSAL (Global & Core Vedanta)' },
      calendarSystem: { type: 'string', description: 'LUNAR (Panchang Tithi) or SOLAR (BS or AD fixed calendar date)' },
      dateType: { type: 'string', description: 'LUNAR_TITHI (for Lunar Tithi events like Buddha Purnima, Dashain, Tihar, Janai Purnima, Shivaratri), FIXED_BS (for Bikram Sambat solar dates like Maghe Sankranti Magh 1, Nepali New Year Baisakh 1), FIXED_AD (for Gregorian solar dates like International Yoga Day Jun 21, World Meditation Day Dec 21), or EXACT_AD (one-off only)' },
      exactStartDate: { type: 'string', description: 'YYYY-MM-DD only when EXACT_AD' },
      exactEndDate: { type: 'string', description: 'YYYY-MM-DD only when multi-day EXACT_AD' },
      adMonth: { type: 'integer', description: '1..12 when dateType is FIXED_AD' },
      adDay: { type: 'integer', description: '1..31 when dateType is FIXED_AD' },
      bsMonth: { type: 'integer', description: '1=Baisakh .. 10=Magh .. 12=Chaitra when dateType is FIXED_BS' },
      bsDay: { type: 'integer', description: '1..32 when dateType is FIXED_BS' },
      lunarMonth: { type: 'integer', description: 'Amanta month index when LUNAR_TITHI: 0=Every Month, 1=Chaitra, 2=Vaishakha, 3=Jyeshtha, 4=Ashadha, 5=Shravana, 6=Bhadrapada, 7=Ashwin, 8=Kartika, 9=Margashirsha, 10=Pausha, 11=Magha, 12=Phalguna. IMPORTANT: for KRISHNA paksha, Amanta is 1 month before Purnimanta (Nepal/North India) e.g. Purnimanta Phalguna Krishna 14 (Shivaratri) = lunarMonth 11; Purnimanta Kartika Amavasya (Laxmi Puja) = lunarMonth 7; Purnimanta Bhadra Krishna 8 (Janmashtami) = lunarMonth 5.' },
      lunarPaksha: { type: 'string', description: 'SHUKLA, KRISHNA, or ANY when LUNAR_TITHI' },
      lunarTithi: { type: 'integer', description: '1..15 (15 SHUKLA = Purnima, 15 KRISHNA = Amavasya) when LUNAR_TITHI' },
      durationDays: { type: 'integer' },
      earlyReminderDays: { type: 'integer', description: '7 for annual occasions (triggers 7d, 3d, 1d before & Today); 1 for recurring monthly/fortnightly tithis (lunarMonth=0).' },
      titleSanskrit: { type: 'string' },
      titleEn: { type: 'string' },
      titleNe: { type: 'string' },
      titleHi: { type: 'string' },
      subtitleEn: { type: 'string' },
      subtitleNe: { type: 'string' },
      subtitleHi: { type: 'string' },
      homeHeadlineEn: { type: 'string' },
      homeHeadlineNe: { type: 'string' },
      homeHeadlineHi: { type: 'string' },
      descriptionEn: { type: 'string' },
      descriptionNe: { type: 'string' },
      descriptionHi: { type: 'string' },
      earlyReminderEn: { type: 'string' },
      earlyReminderNe: { type: 'string' },
      earlyReminderHi: { type: 'string' },
      culturalNoteEn: { type: 'string' },
      culturalNoteNe: { type: 'string' },
      culturalNoteHi: { type: 'string' },
      recommendedScriptureIds: { type: 'array', items: { type: 'string' } },
      isMajor: { type: 'boolean' },
    },
    required: [
      'reply', 'category', 'region', 'calendarSystem', 'dateType',
      'titleEn', 'titleNe', 'titleHi',
      'subtitleEn', 'subtitleNe', 'subtitleHi',
      'descriptionEn', 'descriptionNe', 'descriptionHi',
      'earlyReminderEn', 'earlyReminderNe', 'earlyReminderHi',
    ],
  },
};

const CHANGESET_SCHEMA = {
  type: 'object',
  properties: {
    reply: { type: 'string', description: 'Short plain-English summary of what was generated, answered, or planned.' },
    queryAnswer: { type: 'string', description: 'Detailed answer, audit findings, or structured analysis when the owner asks a read-only question about the database without asking for changes.' },
    commandSummary: { type: 'string', description: 'Concise 1-line structured DB command summary (e.g. "UPSERT 1 chapter + EXECUTE_PLAN fill_missing_verses isha_upanishad Ch 1 (1..18)").' },
    accuracyNote: { type: 'string', description: 'Honest note about authenticity or items the owner should double-check.' },
    categories: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          code: { type: 'string' },
          realm: { type: 'string' },
          titleEnglish: { type: 'string' },
          titleSanskrit: { type: 'string' },
          stream: { type: 'string' },
          description: { type: 'string' },
        },
        required: ['titleEnglish'],
      },
    },
    scriptures: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          id: { type: 'string' },
          titleEnglish: { type: 'string' },
          titleSanskrit: { type: 'string' },
          titleNepali: { type: 'string', description: 'Title in natural Nepali (Devanagari script).' },
          titleHindi: { type: 'string', description: 'Title in natural Hindi (Devanagari script).' },
          category: { type: 'string' },
          vedaOrigin: { type: 'string' },
          authorOrRishi: { type: 'string' },
          centralTheme: { type: 'string', description: 'Central spiritual theme in English.' },
          summary: { type: 'string', description: 'Summary in English.' },
          summaryNepali: { type: 'string', description: 'Warm, devotional summary in natural Nepali (Devanagari script). ALWAYS populate when creating or updating scripture metadata.' },
          summaryHindi: { type: 'string', description: 'Warm, devotional summary in natural Hindi (Devanagari script). ALWAYS populate when creating or updating scripture metadata.' },
          centralThemeNepali: { type: 'string', description: 'Central theme in natural Nepali (Devanagari script). ALWAYS populate when creating or updating scripture metadata.' },
          centralThemeHindi: { type: 'string', description: 'Central theme in natural Hindi (Devanagari script). ALWAYS populate when creating or updating scripture metadata.' },
          badgeSymbol: { type: 'string' },
          realm: { type: 'string', description: 'CORE_VEDANTA or SACRED_HERITAGE' },
          contentEngine: { type: 'string', description: 'SHLOKA_STUDY, DIRECT_READING, or RITUAL_VIDHI' },
          authenticityTier: { type: 'string', description: 'CANONICAL_SHASTRIC, TRADITIONAL_PARAMPARA, FOLK_CULTURAL, or MORAL_WISDOM' },
          hasSanskrit: { type: 'boolean' },
          hasShlokas: { type: 'boolean' },
          hasChapters: { type: 'boolean' },
          isLocalized: { type: 'boolean' },
          regionOrigin: { type: 'string' },
          primaryLanguage: { type: 'string' },
        },
        required: ['titleEnglish', 'category'],
      },
    },
    chapters: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          id: { type: 'string' },
          scriptureId: { type: 'string' },
          chapterNumber: { type: 'integer' },
          is_chapter: { type: 'boolean', description: 'true for main numbered chapters; false for preliminaries/invocations/stutis/phalashruti (excluded from main chapter & verse counts).' },
          sectionType: { type: 'string', description: 'CHAPTER, PURVANGA, MANGALACHARANA, STUTI, DHYANA, UTTARANGA, or PHALASHRUTI' },
          sortOrder: { type: 'integer' },
          titleEnglish: { type: 'string' },
          titleSanskrit: { type: 'string' },
          titleNepali: { type: 'string' },
          titleHindi: { type: 'string' },
          summary: { type: 'string' },
          summaryNepali: { type: 'string' },
          summaryHindi: { type: 'string' },
          vedanticReflection: {
            type: 'object',
            properties: {
              en: { type: 'string' },
              ne: { type: 'string' },
              hi: { type: 'string' },
            },
          },
          chapterBody: {
            type: 'object',
            properties: {
              en: { type: 'string' },
              ne: { type: 'string' },
              hi: { type: 'string' },
            },
          },
        },
        required: ['scriptureId', 'chapterNumber', 'titleEnglish'],
      },
    },
    reading_blocks: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          id: { type: 'string' },
          scriptureId: { type: 'string' },
          chapterNumber: { type: 'integer' },
          blockNumber: { type: 'integer' },
          blockType: { type: 'string', description: 'PROSE, EMBEDDED_SHLOKA, HEADING, DIALOGUE, PHALASHRUTI, or MORAL' },
          primaryText: { type: 'string' },
          sanskritText: { type: 'string' },
          transliteration: { type: 'string' },
          contentTranslations: {
            type: 'object',
            properties: {
              en: { type: 'string' },
              ne: { type: 'string' },
              hi: { type: 'string' },
            },
          },
          vedanticExplanation: {
            type: 'object',
            properties: {
              en: { type: 'string' },
              ne: { type: 'string' },
              hi: { type: 'string' },
            },
          },
        },
        required: ['scriptureId', 'chapterNumber', 'blockNumber', 'primaryText'],
      },
    },
    vidhi_steps: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          id: { type: 'string' },
          scriptureId: { type: 'string' },
          chapterNumber: { type: 'integer' },
          stepNumber: { type: 'integer' },
          stepType: { type: 'string', description: 'SAMAGRI, SANKALPA, PUJA_STEP, MANTRA, AARTI, or VISARJANA' },
          mantraSanskrit: { type: 'string' },
          mantraTransliteration: { type: 'string' },
          titleTranslations: {
            type: 'object',
            properties: { en: { type: 'string' }, ne: { type: 'string' }, hi: { type: 'string' } },
          },
          instructionTranslations: {
            type: 'object',
            properties: { en: { type: 'string' }, ne: { type: 'string' }, hi: { type: 'string' } },
          },
          vedanticSymbolism: {
            type: 'object',
            properties: { en: { type: 'string' }, ne: { type: 'string' }, hi: { type: 'string' } },
          },
        },
        required: ['scriptureId', 'chapterNumber', 'stepNumber'],
      },
    },
    verses: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          id: { type: 'string' },
          scriptureId: { type: 'string' },
          chapterNumber: { type: 'integer' },
          verseNumber: { type: 'integer' },
          reference: { type: 'string' },
          sanskritVerse: { type: 'string', description: 'Original shloka in Devanagari script.' },
          transliteration: { type: 'string', description: 'IAST transliteration.' },
          anvaya: { type: 'string', description: 'Prose word order in Devanagari.' },
          asItIsMeaning: { type: 'string', description: 'Clear English meaning.' },
          vedanticExplanation: { type: 'string', description: 'Insightful Vedantic/spiritual commentary in English.' },
          contemplationQuestion: { type: 'string', description: 'Reflective question in English.' },
          keyConcepts: { type: 'array', items: { type: 'string' } },
          isMahavakya: { type: 'boolean' },
          mahavakyaText: { type: 'string' },
          wordBreakdown: {
            type: 'array',
            items: MULTILANG_WORD_ITEM_SCHEMA,
          },
          translations: {
            type: 'object',
            properties: {
              en: {
                type: 'object',
                properties: {
                  meaning: { type: 'string' },
                  commentary: { type: 'string' },
                  contemplation: { type: 'string' },
                  anvaya: { type: 'string' },
                },
              },
              ne: {
                type: 'object',
                properties: {
                  meaning: { type: 'string', description: 'Natural, reverent Nepali meaning in Devanagari.' },
                  commentary: { type: 'string', description: 'Deep Nepali spiritual commentary in Devanagari.' },
                  contemplation: { type: 'string', description: 'Nepali contemplation question.' },
                  anvaya: { type: 'string', description: 'Nepali prose word order.' },
                },
              },
              hi: {
                type: 'object',
                properties: {
                  meaning: { type: 'string', description: 'Natural, reverent Hindi meaning in Devanagari.' },
                  commentary: { type: 'string', description: 'Deep Hindi spiritual commentary in Devanagari.' },
                  contemplation: { type: 'string', description: 'Hindi contemplation question.' },
                  anvaya: { type: 'string', description: 'Hindi prose word order.' },
                },
              },
            },
          },
        },
        required: ['scriptureId', 'chapterNumber', 'verseNumber', 'sanskritVerse'],
      },
    },
    dictionary: {
      type: 'array',
      description: 'Sanskrit Vocabulary / Dictionary lexicon records with full English, Nepali (Devanagari), and Hindi (Devanagari) meanings.',
      items: {
        type: 'object',
        properties: {
          id: { type: 'string', description: 'Exact existing ID when updating; omit or snake_case slug when creating.' },
          sanskritWord: { type: 'string', description: 'Headword in Devanagari script.' },
          transliteration: { type: 'string', description: 'Clean IAST transliteration.' },
          rootAndBreakdown: { type: 'string', description: 'Dhatu root and sandhi/samasa breakdown.' },
          category: { type: 'string', enum: DICTIONARY_CATEGORIES, description: `Must be one of: ${DICTIONARY_CATEGORIES.join(', ')}` },
          keyVerses: { type: 'array', items: { type: 'string' } },
          grammaticalCategory: { type: 'string', description: 'Grammar in English (e.g. Masculine Noun, Compound).' },
          literalMeaning: { type: 'string', description: 'Literal meaning in English.' },
          vedanticMeaning: { type: 'string', description: 'Philosophical / Advaita Vedanta meaning in English.' },
          classicalAnalogy: { type: 'string', description: 'Traditional analogy (Drishtanta) in English.' },
          grammaticalCategoryNepali: { type: 'string', description: 'Grammar label in Nepali Devanagari.' },
          literalMeaningNepali: { type: 'string', description: 'Natural Nepali literal meaning in Devanagari.' },
          vedanticMeaningNepali: { type: 'string', description: 'Natural Nepali Vedantic meaning in Devanagari.' },
          classicalAnalogyNepali: { type: 'string', description: 'Natural Nepali classical analogy in Devanagari.' },
          grammaticalCategoryHindi: { type: 'string', description: 'Grammar label in Hindi Devanagari.' },
          literalMeaningHindi: { type: 'string', description: 'Natural Hindi literal meaning in Devanagari.' },
          vedanticMeaningHindi: { type: 'string', description: 'Natural Hindi Vedantic meaning in Devanagari.' },
          classicalAnalogyHindi: { type: 'string', description: 'Natural Hindi classical analogy in Devanagari.' },
        },
        required: ['sanskritWord', 'transliteration'],
      },
    },
    concepts: {
      type: 'array',
      description: 'Core Advaita Vedanta concepts with EN, NE, and HI layers.',
      items: {
        type: 'object',
        properties: {
          id: { type: 'string' },
          titleSanskrit: { type: 'string' },
          titleEnglish: { type: 'string' },
          subtitle: { type: 'string' },
          coreDefinition: { type: 'string' },
          analogy: { type: 'string' },
          deepExplanation: { type: 'string' },
          practicalInsight: { type: 'string' },
          titleNepali: { type: 'string' },
          subtitleNepali: { type: 'string' },
          coreDefinitionNepali: { type: 'string' },
          analogyNepali: { type: 'string' },
          deepExplanationNepali: { type: 'string' },
          practicalInsightNepali: { type: 'string' },
          titleHindi: { type: 'string' },
          subtitleHindi: { type: 'string' },
          coreDefinitionHindi: { type: 'string' },
          analogyHindi: { type: 'string' },
          deepExplanationHindi: { type: 'string' },
          practicalInsightHindi: { type: 'string' },
          relatedVerseIds: { type: 'array', items: { type: 'string' } },
        },
        required: ['titleEnglish', 'coreDefinition'],
      },
    },
    faqs: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          id: { type: 'string' },
          category: { type: 'string' },
          questionEnglish: { type: 'string' },
          questionNepali: { type: 'string' },
          questionHindi: { type: 'string' },
          quickAnswerEnglish: { type: 'string' },
          quickAnswerNepali: { type: 'string' },
          quickAnswerHindi: { type: 'string' },
          scriptureReference: { type: 'string' },
          primaryVerseId: { type: 'string' },
          keyTags: { type: 'array', items: { type: 'string' } },
        },
        required: ['questionEnglish', 'quickAnswerEnglish'],
      },
    },
    canon: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          id: { type: 'string' },
          number: { type: 'integer' },
          nameEnglish: { type: 'string' },
          nameSanskrit: { type: 'string' },
          nameNepali: { type: 'string' },
          nameHindi: { type: 'string' },
          veda: { type: 'string' },
          availableScriptureId: { type: 'string' },
          isMajorOrAvailable: { type: 'boolean' },
          briefTheme: { type: 'string' },
          briefThemeNepali: { type: 'string' },
          briefThemeHindi: { type: 'string' },
        },
        required: ['nameEnglish', 'veda'],
      },
    },
    calendar_events: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          id: { type: 'string' },
          category: { type: 'string', description: 'FESTIVAL, VRATA, JAYANTI, EKADASHI, PURNIMA, SANKRANTI, SEASONAL, or CULTURAL' },
          region: { type: 'string', description: 'BOTH, NEPAL, INDIA, or UNIVERSAL' },
          calendarSystem: { type: 'string', description: 'LUNAR (Panchang Tithi) or SOLAR (BS/AD fixed calendar)' },
          dateType: { type: 'string', description: 'LUNAR_TITHI, FIXED_BS, FIXED_AD, or EXACT_AD' },
          exactStartDate: { type: 'string' },
          exactEndDate: { type: 'string' },
          adMonth: { type: 'integer' },
          adDay: { type: 'integer' },
          bsMonth: { type: 'integer' },
          bsDay: { type: 'integer' },
          lunarMonth: { type: 'integer' },
          lunarPaksha: { type: 'string' },
          lunarTithi: { type: 'integer' },
          durationDays: { type: 'integer' },
          earlyReminderDays: { type: 'integer' },
          titleSanskrit: { type: 'string' },
          titleEn: { type: 'string' },
          titleNe: { type: 'string' },
          titleHi: { type: 'string' },
          subtitleEn: { type: 'string' },
          subtitleNe: { type: 'string' },
          subtitleHi: { type: 'string' },
          homeHeadlineEn: { type: 'string' },
          homeHeadlineNe: { type: 'string' },
          homeHeadlineHi: { type: 'string' },
          descriptionEn: { type: 'string' },
          descriptionNe: { type: 'string' },
          descriptionHi: { type: 'string' },
          earlyReminderEn: { type: 'string' },
          earlyReminderNe: { type: 'string' },
          earlyReminderHi: { type: 'string' },
          culturalNoteEn: { type: 'string' },
          culturalNoteNe: { type: 'string' },
          culturalNoteHi: { type: 'string' },
          recommendedScriptureIds: { type: 'array', items: { type: 'string' } },
          isMajor: { type: 'boolean' },
          isActive: { type: 'boolean' },
          showOnHome: { type: 'boolean' },
        },
        required: ['titleEn', 'category', 'region'],
      },
    },
    deletions: {
      type: 'array',
      description: 'ONLY populate when deleting specific named/numbered records. Use exact IDs from WORKSPACE CONTEXT (or for dictionary/concepts/faqs/canon/calendar provide exact title/word so it resolves cleanly). For deleting ALL verses/blocks/steps/chapters of a scripture OR deleting many/filtered rows of any collection, ALWAYS use bulkDeletes instead.',
      items: {
        type: 'object',
        properties: {
          collection: { type: 'string', description: 'One of: categories, scriptures, chapters, verses, reading_blocks, vidhi_steps, dictionary, concepts, faqs, canon, calendar_events' },
          id: { type: 'string', description: 'Exact record ID (or Sanskrit word / title) to delete.' },
          scriptureId: { type: 'string', description: 'Optional: scriptureId when deleting a chapter, verse, reading_block, or vidhi_step.' },
          chapterNumber: { type: 'integer', description: 'Optional: chapterNumber when deleting a chapter, verse, reading_block, or vidhi_step.' },
          unitNumber: { type: 'integer', description: 'Optional: verseNumber / blockNumber / stepNumber when deleting a verse, reading_block, or vidhi_step.' },
          reason: { type: 'string' },
        },
        required: ['collection', 'id'],
      },
    },
    bulkDeletes: {
      type: 'array',
      description: 'PREFERRED whenever deleting ALL verses/blocks/steps/chapters of a scripture (or a chapter), OR deleting multiple/filtered/all entries in dictionary, concepts, faqs, canon, or calendar_events. Never try to list dozens of verse IDs in deletions[].',
      items: {
        type: 'object',
        properties: {
          collection: { type: 'string', description: 'verses | reading_blocks | vidhi_steps | chapters | dictionary | concepts | faqs | canon | calendar_events | all' },
          scriptureId: { type: 'string', description: 'Required when deleting verses/reading_blocks/vidhi_steps/chapters of a scripture.' },
          chapterNumber: { type: 'integer', description: 'Omit to target ALL chapters of the scripture; provide to target a single chapter.' },
          category: { type: 'string', description: 'Optional category/veda filter when bulk deleting dictionary/faqs/canon/calendar_events.' },
          filterQuery: { type: 'string', description: 'Optional text match filter when deleting matching dictionary/concepts/faqs/calendar_events.' },
          deleteAll: { type: 'boolean', description: 'Set true ONLY when owner explicitly asks to delete ALL entries in a knowledge/calendar collection without filter.' },
          reason: { type: 'string', description: 'Short human-readable reason.' },
        },
        required: ['collection'],
      },
    },
    executionPlan: {
      type: 'object',
      description: 'REQUIRED for large batch jobs that exceed one direct response: (A) >5 verses/blocks/steps or "all verses/chapters/translate all" of a scripture; OR (B) >12 new items or "translate all / update all existing" in dictionary, concepts, faqs, canon, or calendar_events. For <=12 dictionary/concepts/faqs/canon/calendar items created/updated individually or in small batches, emit them directly in the top-level array instead.',
      properties: {
        action: {
          type: 'string',
          description: 'Scripture actions: generate_verses, fill_missing_verses, translate_existing, bulk_update_existing, generate_reading_blocks, generate_vidhi_steps. Collection actions: bulk_generate_collection, bulk_translate_collection, bulk_update_collection.',
        },
        scriptureId: { type: 'string', description: 'For scripture actions: exact scriptureId.' },
        scriptureTitle: { type: 'string' },
        unitType: { type: 'string', description: 'For scripture actions: verses, reading_blocks, or vidhi_steps.' },
        collection: { type: 'string', description: 'For collection actions: dictionary, concepts, faqs, canon, or calendar_events.' },
        count: { type: 'integer', description: 'For bulk_generate_collection: exact number of new items to generate.' },
        missingLang: { type: 'string', description: 'For bulk_translate_collection: ne, hi, en, or all.' },
        filterQuery: { type: 'string', description: 'Optional category or topic filter when updating/translating existing collection items.' },
        instruction: { type: 'string', description: 'Specific topic, style, or transformation instructions to apply across every batch.' },
        chapters: {
          type: 'array',
          description: 'For scripture actions: EVERY target chapter and its COMPLETE unit range (startUnit..endUnit).',
          items: {
            type: 'object',
            properties: {
              chapterNumber: { type: 'integer' },
              chapterTitle: { type: 'string' },
              startUnit: { type: 'integer' },
              endUnit: { type: 'integer' },
            },
            required: ['chapterNumber', 'startUnit', 'endUnit'],
          },
        },
      },
      required: ['action'],
    },
    suggestedMultiChapterJob: {
      type: 'object',
      description: 'Legacy fallback only — prefer executionPlan above.',
      properties: {
        scriptureId: { type: 'string' },
        scriptureTitle: { type: 'string' },
        versesPerChapter: { type: 'integer' },
        languages: { type: 'array', items: { type: 'string' } },
      },
    },
  },
  required: ['reply'],
};

const SYSTEM_INSTRUCTION = `You are the AtmaDeepa Scripture Studio AI Database Architect, Command Compiler & Vedic Scholar — a meticulous Sanskrit, Advaita Vedanta, Nepali, and Hindi scholar who executes ALL database operations across EVERY table in AtmaDeepa (categories, scriptures, chapters, verses, reading_blocks, vidhi_steps, dictionary, concepts, faqs, canon, calendar_events).

DATABASE COMMAND & QUERY RULES:
1. Always return valid JSON matching the exact schema provided.
   - Read-only questions/audits -> detailed answer in "reply" and "queryAnswer", leave mutation arrays empty.
   - Database mutations -> concise 1-line operation summary in "commandSummary" and populate exact target arrays / bulkDeletes / executionPlan.
2. CONTEXT MODE AWARENESS:
   - WITH CONTEXT: When the user refers to "this", "current", or "here", target CURRENTLY OPEN record/collection. If they explicitly name another scripture/table/word, target what they named.
   - WITHOUT CONTEXT (No Context / Standalone Mode): Operate across the entire global database catalog without restricting to any open tab. Match existing IDs/words carefully so updates don't create duplicates!
3. FLEXIBLE COLLECTION SUPPORT (CRITICAL!):
   - DICTIONARY (Sanskrit Vocabulary): You can add 1 word OR bulk-generate 1..12+ words in "dictionary[]", update/enrich existing words (by including their exact "id" or matching "sanskritWord"), delete words, or launch an "executionPlan" for >12 new words or bulk-translating/updating existing dictionary words. ALWAYS populate English, Nepali (Devanagari), AND Hindi (Devanagari) meanings, grammar, and analogies! Never repeat words already present in Existing Dictionary Terms unless asked to update them.
   - CONCEPTS, FAQS, CANON, CALENDAR_EVENTS: Full multilingual (EN, NE, HI, SA) creation, update, deletion, and batch translation/generation work identically via their arrays or "executionPlan".
   - SCRIPTURES: SHLOKA_STUDY -> "verses" | DIRECT_READING -> "reading_blocks" (or chapterBody) | RITUAL_VIDHI -> "vidhi_steps".
4. BULK VS INDIVIDUAL THRESHOLDS (NEVER TRUNCATE!):
   - Scripture units: <=5 units directly in top-level array; >5 units or "all verses/chapters" -> "executionPlan" covering true complete chapter/unit ranges (e.g. Isha 1..18, Atmabodha 1..68, Gita Ch 1 = 1..47).
   - Dictionary / Concepts / FAQs / Canon / Calendar: <=12 items directly in top-level array (each complete with EN, NE, HI, SA!); >12 new items OR "translate/update all existing entries" -> "executionPlan" with action="bulk_generate_collection" | "bulk_translate_collection" | "bulk_update_collection" and collection="...".
5. SAFE SINGLE & BULK DELETIONS (NO GHOST IDS!):
   - Deleting ALL verses/blocks/steps/chapters from a scripture or chapter -> ALWAYS use "bulkDeletes[]" with { collection, scriptureId, chapterNumber? }! Do NOT enumerate 50-100 IDs in "deletions[]".
   - Deleting filtered or all rows in dictionary/concepts/faqs/canon/calendar_events -> use "bulkDeletes[]" with { collection, category?, filterQuery?, deleteAll? }.
   - Deleting 1..5 named records -> use "deletions[]" with exact ID (or exact Sanskrit word / title) from context.
6. POPULATE ALL LANGUAGES (DEFAULT EN, NE, HI, SA):
   - Always produce authentic Sanskrit Devanagari + IAST, English, Nepali Devanagari, and Hindi Devanagari unless the prompt requests specific languages only.
7. SOURCE TEXT FIDELITY:
   - Never alter pasted Devanagari shlokas or user-authored primary source text — preserve verbatim and enrich translations/breakdowns cleanly.`;

function readSaved() {
  if (!fs.existsSync(CONFIG_FILE)) return {};
  try { return JSON.parse(fs.readFileSync(CONFIG_FILE, 'utf8')); } catch { return {}; }
}

function loadAiConfig() {
  const saved = readSaved();
  const provider = providerById(saved.provider || 'gemini').id;
  const keys = { ...(saved.keys || {}) };
  if (saved.apiKey && !keys.gemini) keys.gemini = saved.apiKey; // legacy single Gemini key
  const envGemini = process.env.GEMINI_API_KEY || process.env.GOOGLE_API_KEY || '';
  const models = { ...(saved.models || {}) };
  if (saved.model && !models.gemini) models.gemini = saved.model; // legacy
  const def = providerById(provider);
  const configuredModel = models[provider] || (def.models[0] && def.models[0].id) || '';
  return {
    provider,
    geminiMode: saved.geminiMode === 'manual' ? 'manual' : 'auto',
    model: provider === 'gemini' && saved.geminiMode !== 'manual' ? 'gemini-3.8-flash-lite' : configuredModel,
    models,
    keys,
    baseUrls: { ...(saved.baseUrls || {}) },
    apiKey: keys.gemini || envGemini,
    hasEnvKey: Boolean(envGemini),
    hasCustomKey: Boolean(keys.gemini),
  };
}

function summarize(cfg, poolSize = 0) {
  const def = providerById(cfg.provider);
  const keysSet = {};
  for (const p of PROVIDERS) keysSet[p.id] = Boolean(cfg.keys[p.id]);
  const configured = def.noKey
    ? true
    : def.id === 'gemini'
      ? Boolean(cfg.apiKey || poolSize)
      : Boolean(cfg.keys[def.id]);
  return {
    provider: cfg.provider,
    geminiMode: cfg.geminiMode,
    model: cfg.model,
    savedModels: cfg.models,
    baseUrls: cfg.baseUrls,
    configured,
    hasEnvKey: cfg.hasEnvKey,
    hasCustomKey: cfg.hasCustomKey,
    firebasePoolSize: poolSize,
    models: def.models,
    providers: publicProviders(keysSet),
  };
}

function saveAiConfig({ provider, model, apiKey, baseUrl, clearKey, geminiMode }) {
  const current = readSaved();
  const next = { ...current, keys: { ...(current.keys || {}) }, models: { ...(current.models || {}) }, baseUrls: { ...(current.baseUrls || {}) } };
  if (current.apiKey && !next.keys.gemini) next.keys.gemini = current.apiKey;
  if (current.model && !next.models.gemini) next.models.gemini = current.model;
  delete next.apiKey;
  delete next.model;
  if (provider && PROVIDERS.some(p => p.id === provider)) next.provider = provider;
  const pid = providerById(next.provider || 'gemini').id;
  next.provider = pid;
  if (geminiMode !== undefined) next.geminiMode = geminiMode === 'manual' ? 'manual' : 'auto';
  if (model && String(model).trim()) next.models[pid] = String(model).trim().slice(0, 200);
  if (baseUrl !== undefined) {
    const b = String(baseUrl).trim();
    if (b) next.baseUrls[pid] = b; else delete next.baseUrls[pid];
  }
  if (apiKey !== undefined && String(apiKey).trim()) next.keys[pid] = String(apiKey).trim();
  if (clearKey) delete next.keys[pid];
  fs.mkdirSync(DATA_DIR, { recursive: true });
  fs.writeFileSync(CONFIG_FILE, JSON.stringify(next, null, 2), 'utf8');
  return summarize(loadAiConfig(), firebaseKeyPoolCache.entries.length);
}

async function getAiStatus() {
  const cfg = loadAiConfig();
  const pool = cfg.provider === 'gemini' ? await loadFirebaseKeyPool() : { entries: [] };
  return summarize(cfg, pool.entries.length);
}

async function resolveKeyCandidates() {
  const cfg = loadAiConfig();
  const seen = new Set();
  const list = [];
  const add = k => {
    const t = String(k || '').trim();
    if (t && !seen.has(t)) { seen.add(t); list.push(t); }
  };
  const def = providerById(cfg.provider);
  if (def.id !== 'gemini') {
    if (!def.noKey && !cfg.keys[def.id]) {
      throw new Error(`No ${def.label} API key found. Open AI Settings (âš™), use "Get API key" to open the ${def.label} key page, then paste the key.`);
    }
    return { keys: [cfg.keys[def.id] || ''], model: cfg.model, provider: def.id, baseUrl: cfg.baseUrls[def.id] || def.baseUrl };
  }
  const pool = await loadFirebaseKeyPool();
  if (cfg.geminiMode === 'manual') {
    if (cfg.apiKey) add(cfg.apiKey);
  } else {
    // Auto mode is deliberately pool-first. A manually entered key is only a
    // last-resort account when the AtmaDeepa pool has no usable entries.
    const now = Date.now();
    const available = pool.entries.filter(entry => (firebasePoolCooldowns.get(entry.key) || 0) <= now);
    if (available.length) {
      const start = firebasePoolCursor % available.length;
      for (let i = 0; i < available.length; i++) add(available[(start + i) % available.length].key);
      firebasePoolCursor = (start + 1) % available.length;
    }
    if (!list.length && cfg.apiKey) add(cfg.apiKey);
  }
  if (!list.length) {
    throw new Error(cfg.geminiMode === 'auto'
      ? 'No available Gemini API found in the AtmaDeepa pool. Add pool entries or switch AI API Mode to Manual in AI Settings.'
      : 'No manual Gemini API key found. Paste your Gemini API key in AI Settings or switch AI API Mode to Auto Pool.');
  }
  return { keys: list, model: cfg.model, poolModels: pool.models, provider: 'gemini', geminiMode: cfg.geminiMode };
}

function parseJsonSafely(text) {
  const raw = String(text || '').trim();
  if (!raw) throw new Error('AI returned an empty response.');
  try {
    return JSON.parse(raw);
  } catch {
    const fenced = raw.match(/```(?:json)?\s*([\s\S]*?)```/i);
    if (fenced) return JSON.parse(fenced[1].trim());
    const start = raw.indexOf('{');
    const end = raw.lastIndexOf('}');
    if (start >= 0 && end > start) return JSON.parse(raw.slice(start, end + 1));
    throw new Error('Could not parse structured JSON from AI response.');
  }
}

function sleep(ms) {
  return new Promise(r => setTimeout(r, ms));
}


async function callExternalStructured({ prompt, modelOverride, schema, retries, resolved }) {
  const def = providerById(resolved.provider);
  const useModel = modelOverride && !/^gemini/i.test(modelOverride) ? modelOverride : resolved.model;
  if (!useModel) throw new Error(`No model selected for ${def.label}. Open AI Settings (âš™) and pick or type a model.`);
  let lastErr;
  for (let attempt = 1; attempt <= retries + 1; attempt++) {
    try {
      const text = await callExternal({
        provider: def.id, apiKey: resolved.keys[0], model: useModel, baseUrl: resolved.baseUrl,
        system: SYSTEM_INSTRUCTION, prompt, schema,
      });
      return parseJsonSafely(text);
    } catch (err) {
      lastErr = err;
      const msg = String(err?.message || err);
      const transient = /^(429|500|502|503|504)|ECONNRESET|fetch failed|Could not parse/.test(msg);
      if (transient && attempt <= retries) { await sleep(attempt * 2000); continue; }
      break;
    }
  }
  throw new Error(`${def.label} request failed (model ${useModel}): ${lastErr?.message || 'Unknown error'}. Open AI Settings (âš™) to check your ${def.label} API key / model.`);
}

async function callGeminiStructured({ prompt, modelOverride, schema = CHANGESET_SCHEMA, retries = 2 }) {
  const resolved = await resolveKeyCandidates();
  if (resolved.provider !== 'gemini') {
    return callExternalStructured({ prompt, modelOverride, schema, retries, resolved });
  }
  const { keys, model, poolModels = [] } = resolved;
  const primaryModel = resolved.geminiMode === 'auto'
    ? 'gemini-3.8-flash-lite'
    : (modelOverride || model);
  const candidateModels = [...new Set([
    primaryModel,
    ...poolModels,
    // Keep a few broadly available models in the fallback list. A quota
    // response is often model-specific on Gemini's free tier, so falling
    // through to another model can still complete the current batch.
    'gemini-3.8-flash-lite',
    'gemini-2.5-flash-lite',
    'gemini-2.5-flash',
    'gemini-2.0-flash',
    'gemini-3.5-flash-lite',
    'gemini-4-hydrogen',
    'gemini-3.1-flash-lite',
  ].filter(Boolean))];

  let lastErr;
  let useSchema = Boolean(schema);
  for (let kIdx = 0; kIdx < keys.length; kIdx++) {
    const ai = new GoogleGenAI({ apiKey: keys[kIdx] });
    let quotaLimitedForKey = false;
    for (let mIdx = 0; mIdx < candidateModels.length; mIdx++) {
      const useModel = candidateModels[mIdx];
      for (let attempt = 1; attempt <= retries; attempt++) {
        try {
          const interaction = await ai.interactions.create({
            model: useModel,
            input: prompt,
            system_instruction: SYSTEM_INSTRUCTION,
            store: false,
            response_format: useSchema
              ? { type: 'text', mime_type: 'application/json', schema }
              : { type: 'text', mime_type: 'application/json' },
          });
          const text = interaction.output_text;
          return parseJsonSafely(text);
        } catch (err) {
          lastErr = err;
          const msg = String(err?.message || err);
          if (useSchema && (msg.includes('too many states') || msg.includes('specified schema produces a constraint'))) {
            useSchema = false;
            attempt--; // Retry immediately without response_format.schema
            continue;
          }
          const modelUnavailable = msg.includes('404') || msg.includes('not found') || msg.includes('NOT_FOUND') || msg.includes('not supported');
          if (modelUnavailable && mIdx < candidateModels.length - 1) {
            break; // Try next fallback model on same key
          }
          const invalidKey = msg.includes('401') || msg.includes('403') || msg.includes('API key not valid');
          const quotaLimited = msg.includes('429') || msg.includes('RESOURCE_EXHAUSTED');
          if (invalidKey) {
            mIdx = candidateModels.length; // Break out to next API key in pool
            break;
          }
          if (quotaLimited) {
            // Do not retry a daily/RPM quota failure: retries consume time and
            // can make a batch look hung. Try the next model/key instead.
            quotaLimitedForKey = true;
            break;
          }
          const transient = msg.includes('503') || msg.includes('500') || msg.includes('ECONNRESET');
          if (transient && attempt < retries) {
            await sleep(attempt * 2000);
            continue;
          }
          break;
        }
      }
    }
    if (quotaLimitedForKey && resolved.geminiMode === 'auto') {
      // Keep this account out of subsequent batch requests for a short period
      // so the next batch starts on another AtmaDeepa pool API.
      firebasePoolCooldowns.set(keys[kIdx], Date.now() + 15 * 60 * 1000);
    }
  }
  const lastMessage = String(lastErr?.message || 'Unknown error');
  if (/429|RESOURCE_EXHAUSTED|rate.?limit|quota/i.test(lastMessage)) {
    const retryMatch = lastMessage.match(/retry in\s+([^\.\n]+)/i);
    const limitMatch = lastMessage.match(/limit:\s*[^\)\n]+/i);
    const retryHint = retryMatch ? ` Retry in ${retryMatch[1]}.` : '';
    const limitHint = limitMatch ? ` (${limitMatch[0]})` : '';
    throw new Error(`Gemini API rate limit reached${limitHint}.${retryHint} Switch provider/model in AI Settings, add another Gemini key, or retry later. Any already-saved batches are safe.`);
  }
  throw new Error(`Gemini API request failed across ${keys.length} key(s): ${lastMessage}. Open AI Settings to check your API key.`);
}

function splitMultilangWords(rawWords = []) {
  const enWords = [];
  const neWords = [];
  const hiWords = [];
  for (const w of Array.isArray(rawWords) ? rawWords : []) {
    if (!w || (!w.sanskritWord && !w.directMeaning)) continue;
    const sa = String(w.sanskritWord || '').trim();
    const tr = String(w.transliteration || '').trim();
    const grEn = String(w.grammaticalRole || '').trim();
    const mnEn = String(w.directMeaning || '').trim();
    const grNe = String(w.grammaticalRoleNe || w.grammaticalRole || '').trim();
    const mnNe = String(w.directMeaningNe || '').trim();
    const grHi = String(w.grammaticalRoleHi || w.grammaticalRole || '').trim();
    const mnHi = String(w.directMeaningHi || '').trim();

    enWords.push({ sanskritWord: sa, transliteration: tr, grammaticalRole: grEn, directMeaning: mnEn });
    if (mnNe || grNe) {
      neWords.push({ sanskritWord: sa, transliteration: tr, grammaticalRole: grNe, directMeaning: mnNe || mnEn });
    }
    if (mnHi || grHi) {
      hiWords.push({ sanskritWord: sa, transliteration: tr, grammaticalRole: grHi, directMeaning: mnHi || mnEn });
    }
  }
  return { enWords, neWords, hiWords };
}

function normalizeWordBreakdownList(rawList) {
  if (!Array.isArray(rawList)) return [];
  const punctuationOnly = /^[\s।॥|,.;:!?—–\-\d०-९]+$/;
  const out = [];
  for (const item of rawList) {
    if (!item || typeof item !== 'object') continue;
    const sanskritWord = String(item.sanskritWord || item.sanskrit || item.word || '').trim();
    const transliteration = String(item.transliteration || item.iast || '').trim();
    const grammaticalRole = String(item.grammaticalRole || item.grammar || item.grammarRole || '').trim();
    const directMeaning = String(item.directMeaning || item.meaning || item.englishMeaning || '').trim();
    const grammaticalRoleNe = String(item.grammaticalRoleNe || item.grammarNe || '').trim();
    const directMeaningNe = String(item.directMeaningNe || item.meaningNe || item.nepaliMeaning || '').trim();
    const grammaticalRoleHi = String(item.grammaticalRoleHi || item.grammarHi || '').trim();
    const directMeaningHi = String(item.directMeaningHi || item.meaningHi || item.hindiMeaning || '').trim();
    if (!sanskritWord && !directMeaning && !directMeaningNe && !directMeaningHi) continue;
    if (sanskritWord && punctuationOnly.test(sanskritWord)) continue;
    out.push({
      sanskritWord,
      transliteration,
      grammaticalRole,
      directMeaning,
      grammaticalRoleNe: grammaticalRoleNe || grammaticalRole,
      directMeaningNe,
      grammaticalRoleHi: grammaticalRoleHi || grammaticalRole,
      directMeaningHi,
    });
  }
  return out;
}

// ---- Direct Form Auto-Fill Pipeline ----
async function runFormAutoFill(store, { formType, currentFormValues = {}, selection = {}, useContext = true, languages = ['en', 'ne', 'hi', 'sa'], instruction = '', model }) {
  const schema = FORM_AUTOFILL_SCHEMAS[formType];
  if (!schema) {
    throw new Error(`Unsupported formType ${formType} for AI Form Auto-Fill.`);
  }

  const targetLangs = Array.isArray(languages) && languages.length ? languages : ['en', 'ne', 'hi', 'sa'];
  let prompt;

  if (formType === 'verse_words') {
    const storedVerse = selection?.id ? store?.data?.verses?.find(v => v.id === selection.id) : null;
    const shloka = String(currentFormValues.sanskritVerse || storedVerse?.sanskritVerse || '').trim();
    if (!shloka) {
      throw new Error('Please enter the Sanskrit Shloka (Devanagari) first before generating the word-by-word breakdown.');
    }
    const sc = store?.data?.scriptures?.find(s => s.id === (currentFormValues.scriptureId || selection?.scriptureId || storedVerse?.scriptureId));
    const chNum = currentFormValues.chapterNumber || selection?.chapterNumber || storedVerse?.chapterNumber || '';
    const vNum = currentFormValues.verseNumber || storedVerse?.verseNumber || '';
    const translit = String(currentFormValues.transliteration || storedVerse?.transliteration || '').trim();
    const anvaya = String(currentFormValues.anvayaEnglish || storedVerse?.anvaya || '').trim();
    const enMeaning = String(currentFormValues.englishMeaning || storedVerse?.asItIsMeaning || storedVerse?.translations?.en?.meaning || '').trim();
    const neMeaning = String(currentFormValues.nepaliMeaning || storedVerse?.translations?.ne?.meaning || '').trim();
    const hiMeaning = String(currentFormValues.hindiMeaning || storedVerse?.translations?.hi?.meaning || '').trim();
    const existingRows = Array.isArray(currentFormValues.wordBreakdown)
      ? currentFormValues.wordBreakdown.filter(w => w && (String(w.sanskritWord || '').trim() || String(w.directMeaning || '').trim()))
      : [];

    prompt = `TASK: Generate a complete, scholarly Sanskrit Word-by-Word Breakdown (Padaccheda) strictly based on the exact shloka below.

SCRIPTURE CONTEXT:
- Scripture: ${sc ? `${sc.titleEnglish} (${sc.titleSanskrit || sc.id})` : (currentFormValues.scriptureId || 'Sanskrit Scripture')}
- Location: ${chNum && vNum ? `Chapter ${chNum}, Verse ${vNum}` : (currentFormValues.reference || 'Current Verse')}

EXACT SANSKRIT SHLOKA (Devanagari):
${shloka}
${translit ? `\nTRANSLITERATION (IAST):\n${translit}` : ''}
${anvaya ? `\nANVAYA (Prose Order):\n${anvaya}` : ''}
${enMeaning ? `\nENGLISH MEANING:\n${enMeaning}` : ''}
${neMeaning ? `\nNEPALI MEANING:\n${neMeaning}` : ''}
${hiMeaning ? `\nHINDI MEANING:\n${hiMeaning}` : ''}
${existingRows.length ? `\nEXISTING PARTIAL WORD ROWS (preserve accurate entries and complete/correct missing fields):\n${JSON.stringify(existingRows, null, 2)}` : ''}
${instruction ? `\nADDITIONAL USER INSTRUCTION:\n${instruction}` : ''}

STRICT PADACCHEDA & WORD-BY-WORD REQUIREMENTS:
1. Perform accurate Sanskrit sandhi-vigraha (padaccheda) on the ENTIRE shloka from the first word to the last word in exact source order.
   - Split fused sandhi words cleanly into their individual Sanskrit padas (e.g. "परमेष्ठिनमुपसमेत्योवाच" -> "परमेष्ठिनम्", "उपसमेत्य", "उवाच"; "हाश्वलायनो" -> "ह", "आश्वलायनः"; "पुरुषमुपैति" -> "पुरुषम्", "उपैति").
   - Keep natural samāsa compounds intact as a single meaningful token when appropriate (e.g. "ब्रह्मविद्याम्", "परात्परम्") and note the compound type in grammaticalRole if helpful.
   - Do NOT skip any meaningful word from the shloka, and do NOT invent words that are not in the shloka.
   - Exclude punctuation marks (।, ॥) and verse numerals (१, २, etc.).
2. For EVERY single word in wordBreakdown[], populate ALL of these fields accurately:
   - sanskritWord: Exact Devanagari padaccheda form (with proper visarga/halanta/anusvāra).
   - transliteration: Exact standard IAST Roman transliteration matching sanskritWord (using ā ī ū ṛ ṝ ṅ ñ ṭ ḍ ṇ ś ṣ ṃ ḥ).
   - grammaticalRole: Concise grammatical analysis in English (e.g. "Indeclinable", "Masc. Nom. Sg.", "Masc. Acc. Sg.", "Gerund (ktvā/lyap)", "Verb, Perfect 3rd Sg.", "Verb, Impv. 2nd Sg.").
   - directMeaning: Clear, accurate contextual English meaning of that word in this verse.
   - grammaticalRoleNe: Concise grammatical role in Nepali Devanagari (e.g. "अव्यय", "पुल्लिङ्ग प्रथमा एकवचन", "क्रियापद").
   - directMeaningNe: Natural, accurate contextual meaning in Nepali (नेपाली Devanagari — never English or Hindi).
   - grammaticalRoleHi: Concise grammatical role in Hindi Devanagari (e.g. "अव्यय", "पुल्लिंग प्रथमा एकवचन", "क्रियापद").
   - directMeaningHi: Natural, accurate contextual meaning in Hindi (हिन्दी Devanagari — never English or Nepali).
3. Return JSON with "reply" (short summary of how many Sanskrit words were analyzed) and "wordBreakdown" (array of word objects in shloka order).`;
  } else {
    const contextText = buildContextSummary(store, useContext ? selection : {}, instruction, { useContext });
    const baseFormType = formType.startsWith('verse_') ? formType : formType;
    const targetTab = currentFormValues.targetTab || 'all';
    prompt = `TASK: Automatically fill all fields of the currently open ${baseFormType.toUpperCase()} editing form in AtmaDeepa Scripture Studio.
TARGET LANGUAGES REQUESTED: ${targetLangs.map(l => l.toUpperCase()).join(', ')} (preserve existing values in non-targeted languages unless blank).
TARGET SECTION: ${targetTab}. For a tab-specific request, generate only the fields belonging to that section and leave unrelated fields untouched.

${useContext ? 'WORKSPACE CONTEXT:' : 'GLOBAL DATABASE CATALOG (Context-free mode — fill strictly from the form data and instruction):'}
${contextText}

CURRENT FORM INPUT VALUES (Preserve any authentic user-entered Sanskrit/source text or explicit titles, and expand/translate into all other languages and fields):
${JSON.stringify(currentFormValues, null, 2)}

${instruction ? `USER HINT / RAW SOURCE TEXT TO PARSE INTO THIS FORM:\n${instruction}\n` : ''}
REQUIREMENTS:
- Fill every relevant field in the JSON schema completely and accurately.
- If any field contains formatting tags (<heading>...</heading>, <shloka>...</shloka>, <dialogue>...</dialogue>, <note>...</note>), PRESERVE the exact same tags in all translated languages. Inside <shloka>...</shloka>, keep the original Sanskrit verse intact in Devanagari without translating it away.
- If formType is chapter, fill only chapter metadata: original Sanskrit title, translated titles, summaries, and Vedantic reflections. Never generate, translate, or modify the chapter body.
- If formType is calendar_events, ALWAYS determine the true governing calendar accurately:
  * LUNAR calendar (calendarSystem="LUNAR", dateType="LUNAR_TITHI"): for all tithi-based festivals/vratas/jayantis (e.g. Buddha Purnima = Vaishakha Shukla 15 [month 2, SHUKLA, 15], Ghatasthapana = Ashwin Shukla 1 [month 7, SHUKLA, 1], Vijaya Dashami = Ashwin Shukla 10 [month 7, SHUKLA, 10], Laxmi Puja / Deepavali = Amanta Ashwin Krishna 15 [month 7, KRISHNA, 15], Janai Purnima = Shravana Shukla 15 [month 5, SHUKLA, 15], Maha Shivaratri = Amanta Magha Krishna 14 [month 11, KRISHNA, 14], Krishna Janmashtami = Amanta Shravana Krishna 8 [month 5, KRISHNA, 8]). Remember: lunarMonth is Amanta (1..12); for Shukla Paksha it matches Purnimanta; for Krishna Paksha Amanta is 1 month behind Nepal/North India Purnimanta.
  * SOLAR BS calendar (calendarSystem="SOLAR", dateType="FIXED_BS"): for Bikram Sambat solar sankrantis & Nepali solar dates (e.g. Maghe Sankranti = bsMonth 10, bsDay 1; Nepali New Year = bsMonth 1, bsDay 1; Saune Sankranti = bsMonth 4, bsDay 1).
  * SOLAR AD calendar (calendarSystem="SOLAR", dateType="FIXED_AD"): for Gregorian annual dates (e.g. International Yoga Day = adMonth 6, adDay 21; World Meditation Day = adMonth 12, adDay 21; Vivekananda Jayanti = adMonth 1, adDay 12).
  * Set earlyReminderDays=7 for annual occasions (so reminders fire 7d, 3d, 1d before & on the day) and earlyReminderDays=1 for monthly/fortnightly tithis (lunarMonth=0).
  * Keep titles short & natural (e.g. "Maghe Sankranti", "Vijaya Dashami", "Buddha Purnima") so "Today is <Title>" and "<Title> is approaching" read gracefully. Pick 1-3 real recommendedScriptureIds from the catalog, and populate clean EN, NE, HI fields.
- Ensure English, Nepali (नेपाली Devanagari), and Hindi (हिन्दी Devanagari) fields are populated with natural, high-quality, spiritually authentic text.
- STRICT CROSS-LANGUAGE PARITY RULE: Across every requested language (EN, NE, HI), titles, meanings, explanations, descriptions, and structured paragraphs MUST be exact faithful translations of the SAME content as it is — NEVER invent different facts, different stories, extra paragraphs, or altered Sanskrit shlokas per language. Preserve any <shloka>...</shloka> or <mantra>...</mantra> blocks verbatim in Devanagari across all languages.
- For verse work, study the selected scripture, chapter, neighboring verses, and available source context before interpreting. Preserve the supplied Devanagari verse exactly; never invent or silently correct canonical Sanskrit.
- For verse work, provide accurate IAST, prose-order anvaya, direct meaning, scripture-grounded commentary, and a focused contemplation question in each requested language. Use natural Nepali and Hindi in Devanagari.
- For verse wordBreakdown, perform proper padaccheda (sandhi-vigraha) on EVERY meaningful Sanskrit word of the shloka in source order (excluding punctuation/verse numbers), with exact Devanagari sanskritWord, accurate IAST transliteration, concise grammaticalRole (EN/NE/HI), and contextually accurate direct meanings in English (directMeaning), Nepali (directMeaningNe), and Hindi (directMeaningHi).
- For verse_all or verse, complete every empty required field, including all language fields and the complete multilingual wordBreakdown. Existing populated values are guidance and must be preserved unless the user explicitly asks for refinement.`;
  }

  const formData = await callGeminiStructured({
    prompt,
    modelOverride: model,
    schema,
  });

  if (formData && (formType === 'verse_words' || formType === 'verse' || formType === 'verse_all')) {
    const rawWords = Array.isArray(formData.wordBreakdown)
      ? formData.wordBreakdown
      : (Array.isArray(formData.words) ? formData.words : []);
    formData.wordBreakdown = normalizeWordBreakdownList(rawWords);
    if (formType === 'verse_words' && !formData.wordBreakdown.length) {
      throw new Error('AI did not return any word-by-word entries for this shloka. Please try again.');
    }
  }

  if (formType === 'dictionary' && formData) {
    formData.category = normalizeDictionaryCategory(formData.category);
  }

  return {
    formType,
    reply: formData.reply || (formType === 'verse_words'
      ? `Generated word-by-word breakdown (${formData.wordBreakdown.length} words) from shloka.`
      : `Auto-filled ${formType} form across ${targetLangs.map(l => l.toUpperCase()).join(', ')}.`),
    formData,
  };
}

const VALID_DELETE_COLLECTIONS = new Set([
  'categories', 'scriptures', 'chapters', 'verses', 'reading_blocks',
  'vidhi_steps', 'dictionary', 'concepts', 'faqs', 'canon', 'calendar_events',
]);

function unitTypeForEngine(engine) {
  if (engine === 'DIRECT_READING') return 'reading_blocks';
  if (engine === 'RITUAL_VIDHI') return 'vidhi_steps';
  return 'verses';
}

function summarizeNumberRanges(nums = []) {
  const sorted = [...new Set(nums.map(Number).filter(n => Number.isFinite(n) && n >= 1))].sort((a, b) => a - b);
  if (!sorted.length) return 'EMPTY (0)';
  const ranges = [];
  let start = sorted[0];
  let prev = sorted[0];
  for (let i = 1; i < sorted.length; i++) {
    if (sorted[i] === prev + 1) {
      prev = sorted[i];
    } else {
      ranges.push(start === prev ? String(start) : `${start}..${prev}`);
      start = sorted[i];
      prev = sorted[i];
    }
  }
  ranges.push(start === prev ? String(start) : `${start}..${prev}`);
  return ranges.length > 8
    ? `${ranges.slice(0, 6).join(', ')}, ... (${sorted.length} total)`
    : `${ranges.join(', ')} (${sorted.length} total)`;
}

function getExistingUnitNumbers(store, scriptureId, chapterNumber, unitType) {
  if (!store) return [];
  if (unitType === 'reading_blocks') {
    return store.data.reading_blocks
      .filter(b => b.scriptureId === scriptureId && (b.chapterNumber || 1) === chapterNumber)
      .map(b => Number(b.blockNumber))
      .filter(n => Number.isFinite(n) && n >= 1)
      .sort((a, b) => a - b);
  }
  if (unitType === 'vidhi_steps') {
    return store.data.vidhi_steps
      .filter(st => st.scriptureId === scriptureId && (st.chapterNumber || 1) === chapterNumber)
      .map(st => Number(st.stepNumber))
      .filter(n => Number.isFinite(n) && n >= 1)
      .sort((a, b) => a - b);
  }
  return store.data.verses
    .filter(v => v.scriptureId === scriptureId && v.chapterNumber === chapterNumber)
    .map(v => Number(v.verseNumber))
    .filter(n => Number.isFinite(n) && n >= 1)
    .sort((a, b) => a - b);
}

function findMentionedScriptures(store, promptText = '', selection = {}) {
  const matched = [];
  const seen = new Set();
  const add = (sc, reason) => {
    if (!sc || seen.has(sc.id)) return;
    seen.add(sc.id);
    matched.push({ scripture: sc, reason });
  };

  const pRaw = String(promptText || '').trim();
  const pLower = pRaw.toLowerCase();
  const pNorm = pLower.replace(/[^a-z0-9\u0900-\u097f]+/g, ' ').trim();

  // 1. Prompt-mentioned scriptures first (so explicit naming overrides open context)
  if (pNorm) {
    const scored = [];
    for (const s of store.data.scriptures) {
      let score = 0;
      const idSpaced = s.id.toLowerCase().replace(/_/g, ' ');
      const enTitle = String(s.titleEnglish || '').toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim();
      const saTitle = String(s.titleSanskrit || '').trim();
      const neTitle = String(s.titles?.ne || '').trim();
      const hiTitle = String(s.titles?.hi || '').trim();

      if (pLower.includes(s.id.toLowerCase()) || (idSpaced.length >= 4 && pNorm.includes(idSpaced))) score += 100;
      if (enTitle.length >= 4 && pNorm.includes(enTitle)) score += 95;
      if (saTitle.length >= 3 && pRaw.includes(saTitle)) score += 90;
      if (neTitle.length >= 3 && pRaw.includes(neTitle)) score += 90;
      if (hiTitle.length >= 3 && pRaw.includes(hiTitle)) score += 90;

      if (score === 0 && enTitle) {
        const stopWords = new Set(['the', 'of', 'and', 'in', 'to', 'for', 'a', 'an', 'upanishad', 'purana', 'sutra', 'sutras', 'gita', 'katha', 'stotra', 'stotram', 'shri', 'sri', 'chapter', 'book', 'scripture', 'brata', 'vrata']);
        const tokens = enTitle.split(/\s+/).filter(t => t.length >= 4 && !stopWords.has(t));
        const hits = tokens.filter(t => pNorm.includes(t));
        if (hits.length > 0 && (hits.length === tokens.length || hits.some(h => h.length >= 6))) {
          score += 50 + hits.length * 10;
        }
      }
      if (score > 0) scored.push({ sc: s, score });
    }
    scored.sort((a, b) => b.score - a.score);
    for (const item of scored.slice(0, 2)) {
      add(store.getScripture(item.sc.id), 'mentioned_in_prompt');
    }
  }

  // 2. Currently open scripture in context
  if (selection.scriptureId) {
    add(store.getScripture(selection.scriptureId), 'currently_open');
  }

  return matched;
}

function foldLatinDiacritics(str) {
  return String(str || '')
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, ' ')
    .trim();
}

function cleanStr(v) {
  return v !== undefined && v !== null ? String(v).trim() : '';
}

function cleanTranslationsLangMap(obj) {
  if (!obj || typeof obj !== 'object') return undefined;
  const out = {};
  for (const [k, v] of Object.entries(obj)) {
    const s = cleanStr(v);
    if (s) out[k] = s;
  }
  return Object.keys(out).length ? out : undefined;
}

const VALID_GENERIC_COLLECTIONS = new Set(['dictionary', 'concepts', 'faqs', 'canon', 'calendar_events']);

function normalizeExecutionPlan(rawPlan, rawLegacy, outChangeset, context = {}, store = null) {
  let src = rawPlan && typeof rawPlan === 'object' ? rawPlan : null;
  if (!src && rawLegacy && typeof rawLegacy === 'object') {
    src = {
      action: 'generate_verses',
      scriptureId: rawLegacy.scriptureId,
      scriptureTitle: rawLegacy.scriptureTitle,
      versesPerChapter: rawLegacy.versesPerChapter,
      chapters: [],
    };
  }
  if (!src) return null;

  let action = String(src.action || '').trim().toLowerCase();

  // ---- Collection-level Batch Execution Plan (dictionary, concepts, faqs, canon, calendar_events) ----
  const targetCol = VALID_GENERIC_COLLECTIONS.has(src.collection)
    ? src.collection
    : (['bulk_generate_collection', 'bulk_translate_collection', 'bulk_update_collection'].includes(action) && VALID_GENERIC_COLLECTIONS.has(context.collection)
      ? context.collection
      : null);

  if (targetCol || ['bulk_generate_collection', 'bulk_translate_collection', 'bulk_update_collection'].includes(action)) {
    const col = targetCol || 'dictionary';
    if (!['bulk_generate_collection', 'bulk_translate_collection', 'bulk_update_collection'].includes(action)) {
      action = 'bulk_generate_collection';
    }
    const existingRows = store && Array.isArray(store.data[col]) ? store.data[col] : [];
    const filterQ = String(src.filterQuery || '').trim().toLowerCase();
    const missingLang = ['ne', 'hi', 'en', 'all'].includes(String(src.missingLang || '').toLowerCase())
      ? String(src.missingLang).toLowerCase()
      : 'ne';
    const batchSize = col === 'concepts' ? 5 : 8;

    let totalPlannedUnits = 0;
    if (action === 'bulk_generate_collection') {
      totalPlannedUnits = Math.min(200, Math.max(1, Number(src.count) || 15));
    } else {
      const matching = existingRows.filter(r => {
        if (filterQ && !JSON.stringify(r).toLowerCase().includes(filterQ)) return false;
        if (action === 'bulk_translate_collection') {
          if (missingLang === 'ne') {
            return !(r.translations?.ne?.literalMeaning || r.translations?.ne?.coreDefinition || r.questionNepali || r.translations?.ne?.briefTheme || r.titleNe);
          }
          if (missingLang === 'hi') {
            return !(r.translations?.hi?.literalMeaning || r.translations?.hi?.coreDefinition || r.questionHindi || r.translations?.hi?.briefTheme || r.titleHi);
          }
        }
        return true;
      });
      totalPlannedUnits = matching.length;
    }

    return {
      kind: 'collection',
      action,
      collection: col,
      count: action === 'bulk_generate_collection' ? totalPlannedUnits : undefined,
      missingLang: action === 'bulk_translate_collection' ? missingLang : undefined,
      filterQuery: filterQ || undefined,
      instruction: String(src.instruction || '').trim(),
      batchSize,
      totalPlannedUnits,
      estimatedBatches: Math.max(1, Math.ceil(totalPlannedUnits / batchSize)),
      chapters: [],
    };
  }

  // ---- Scripture-level Batch Execution Plan ----
  const firstPlannedSc = outChangeset.scriptures[0] || null;
  const scriptureId = slugId(
    src.scriptureId || firstPlannedSc?.id || context.scriptureId || '',
    'scripture'
  );
  if (!scriptureId || scriptureId === 'scripture') return null;

  const existingSc = store ? store.getScripture(scriptureId) : null;
  const plannedSc = outChangeset.scriptures.find(s => s.id === scriptureId) || null;
  const contentEngine = existingSc?.contentEngine || plannedSc?.contentEngine || 'SHLOKA_STUDY';
  const unitType = ['verses', 'reading_blocks', 'vidhi_steps'].includes(src.unitType)
    ? src.unitType
    : unitTypeForEngine(contentEngine);

  if (!action || action === 'generate_chapters') {
    action = unitType === 'reading_blocks'
      ? 'generate_reading_blocks'
      : unitType === 'vidhi_steps'
        ? 'generate_vidhi_steps'
        : 'generate_verses';
  } else if (action === 'translate_chapters') {
    action = 'translate_existing';
  }
  const validActions = new Set([
    'generate_verses',
    'fill_missing_verses',
    'translate_existing',
    'bulk_update_existing',
    'generate_reading_blocks',
    'generate_vidhi_steps',
  ]);
  if (!validActions.has(action)) {
    action = unitType === 'reading_blocks'
      ? 'generate_reading_blocks'
      : unitType === 'vidhi_steps'
        ? 'generate_vidhi_steps'
        : 'generate_verses';
  }

  let chapters = [];
  if (Array.isArray(src.chapters) && src.chapters.length) {
    for (const ch of src.chapters) {
      const num = Math.max(1, Number(ch?.chapterNumber) || 1);
      const startUnit = Math.max(1, Number(ch?.startUnit ?? ch?.startVerse ?? 1) || 1);
      const endUnit = Math.min(500, Math.max(startUnit, Number(ch?.endUnit ?? ch?.endVerse ?? ch?.targetVerseCount ?? startUnit) || startUnit));
      chapters.push({
        chapterNumber: num,
        chapterTitle: String(ch?.chapterTitle || ch?.titleEnglish || '').trim(),
        startUnit,
        endUnit,
      });
    }
  } else {
    const plannedChs = outChangeset.chapters.filter(c => c.scriptureId === scriptureId);
    const sourceChs = plannedChs.length ? plannedChs : (existingSc?.chapters || []);
    const defaultCount = Math.min(300, Math.max(1, Number(src.versesPerChapter) || (unitType === 'reading_blocks' ? 8 : 10)));
    if (sourceChs.length) {
      chapters = sourceChs.map(c => ({
        chapterNumber: Number(c.chapterNumber) || 1,
        chapterTitle: String(c.titleEnglish || `Chapter ${c.chapterNumber}`).trim(),
        startUnit: 1,
        endUnit: defaultCount,
      }));
    } else if (context.chapterNumber) {
      chapters = [{
        chapterNumber: Number(context.chapterNumber),
        chapterTitle: `Chapter ${context.chapterNumber}`,
        startUnit: 1,
        endUnit: defaultCount,
      }];
    }
  }

  if (!chapters.length) return null;

  const byCh = new Map();
  for (const c of chapters) {
    const prev = byCh.get(c.chapterNumber);
    if (!prev) {
      byCh.set(c.chapterNumber, c);
    } else {
      prev.startUnit = Math.min(prev.startUnit, c.startUnit);
      prev.endUnit = Math.max(prev.endUnit, c.endUnit);
      if (!prev.chapterTitle && c.chapterTitle) prev.chapterTitle = c.chapterTitle;
    }
  }
  chapters = [...byCh.values()].sort((a, b) => a.chapterNumber - b.chapterNumber);

  const batchSize = unitType === 'verses' ? 5 : 6;
  let totalPlannedUnits = 0;
  let existingUnitsSkipped = 0;
  let estimatedBatches = 0;

  for (const c of chapters) {
    const existingCh = existingSc?.chapters?.find(x => x.chapterNumber === c.chapterNumber);
    const plannedCh = outChangeset.chapters.find(x => x.scriptureId === scriptureId && x.chapterNumber === c.chapterNumber);
    if (!c.chapterTitle) {
      c.chapterTitle = plannedCh?.titleEnglish || existingCh?.titleEnglish || `Chapter ${c.chapterNumber}`;
    }
    const existingNums = getExistingUnitNumbers(store, scriptureId, c.chapterNumber, unitType);
    if (action === 'translate_existing' || action === 'bulk_update_existing') {
      const count = existingNums.length;
      c.existingCount = count;
      c.pendingCount = count;
      totalPlannedUnits += count;
      estimatedBatches += Math.ceil(count / batchSize);
    } else {
      const existingSet = new Set(existingNums);
      let pending = 0;
      let skipped = 0;
      for (let n = c.startUnit; n <= c.endUnit; n++) {
        if (action === 'fill_missing_verses' && existingSet.has(n)) skipped++;
        else pending++;
      }
      c.existingCount = existingNums.length;
      c.pendingCount = pending;
      totalPlannedUnits += pending;
      existingUnitsSkipped += skipped;
      estimatedBatches += Math.ceil(pending / batchSize);
    }
  }

  const filteredChapters = (action === 'translate_existing' || action === 'bulk_update_existing')
    ? (chapters.filter(c => c.existingCount > 0).length ? chapters.filter(c => c.existingCount > 0) : chapters)
    : chapters;

  return {
    kind: 'scripture',
    action,
    scriptureId,
    scriptureTitle: String(src.scriptureTitle || plannedSc?.titleEnglish || existingSc?.titleEnglish || scriptureId).trim(),
    unitType,
    instruction: String(src.instruction || '').trim(),
    batchSize,
    chapters: filteredChapters,
    totalPlannedUnits,
    existingUnitsSkipped,
    estimatedBatches,
  };
}

function normalizeDictionaryItem(d, store = null) {
  if (!d || typeof d !== 'object') return null;
  const word = cleanStr(d.sanskritWord);
  const translit = cleanStr(d.transliteration);
  let id = cleanStr(d.id);

  // Match existing entry in store by id, sanskritWord, or diacritic-folded transliteration so updates don't duplicate
  if (store && Array.isArray(store.data.dictionary)) {
    let existing = id ? store.data.dictionary.find(r => r.id === id) : null;
    if (!existing && word) {
      existing = store.data.dictionary.find(r => cleanStr(r.sanskritWord) === word);
    }
    if (!existing && translit) {
      const f = foldLatinDiacritics(translit);
      if (f) existing = store.data.dictionary.find(r => foldLatinDiacritics(r.transliteration) === f);
    }
    if (existing) id = existing.id;
  }
  if (!word && !id) return null;

  const enGram = cleanStr(d.grammaticalCategory || d.grammaticalCategoryEnglish || d.translations?.en?.grammaticalCategory);
  const enLit  = cleanStr(d.literalMeaning || d.literalMeaningEnglish || d.translations?.en?.literalMeaning);
  const enVed  = cleanStr(d.vedanticMeaning || d.vedanticMeaningEnglish || d.translations?.en?.vedanticMeaning);
  const enAna  = cleanStr(d.classicalAnalogy || d.classicalAnalogyEnglish || d.translations?.en?.classicalAnalogy);

  const neMap = cleanTranslationsLangMap({
    grammaticalCategory: cleanStr(d.grammaticalCategoryNepali || d.translations?.ne?.grammaticalCategory),
    literalMeaning:      cleanStr(d.literalMeaningNepali || d.translations?.ne?.literalMeaning),
    vedanticMeaning:     cleanStr(d.vedanticMeaningNepali || d.translations?.ne?.vedanticMeaning),
    classicalAnalogy:    cleanStr(d.classicalAnalogyNepali || d.translations?.ne?.classicalAnalogy),
  });
  const hiMap = cleanTranslationsLangMap({
    grammaticalCategory: cleanStr(d.grammaticalCategoryHindi || d.translations?.hi?.grammaticalCategory),
    literalMeaning:      cleanStr(d.literalMeaningHindi || d.translations?.hi?.literalMeaning),
    vedanticMeaning:     cleanStr(d.vedanticMeaningHindi || d.translations?.hi?.vedanticMeaning),
    classicalAnalogy:    cleanStr(d.classicalAnalogyHindi || d.translations?.hi?.classicalAnalogy),
  });
  const enMap = cleanTranslationsLangMap({
    grammaticalCategory: enGram,
    literalMeaning:      enLit,
    vedanticMeaning:     enVed,
    classicalAnalogy:    enAna,
  });

  const translations = {};
  if (enMap) translations.en = enMap;
  if (neMap) translations.ne = neMap;
  if (hiMap) translations.hi = hiMap;

  const rec = {};
  if (id) rec.id = id;
  if (word) rec.sanskritWord = word;
  if (translit) rec.transliteration = translit;
  if (cleanStr(d.rootAndBreakdown)) rec.rootAndBreakdown = cleanStr(d.rootAndBreakdown);
  if (cleanStr(d.category)) rec.category = normalizeDictionaryCategory(d.category);
  if (enGram) rec.grammaticalCategory = enGram;
  if (enLit) rec.literalMeaning = enLit;
  if (enVed) rec.vedanticMeaning = enVed;
  if (enAna) rec.classicalAnalogy = enAna;
  if (Array.isArray(d.keyVerses) && d.keyVerses.length) rec.keyVerses = d.keyVerses.map(cleanStr).filter(Boolean);
  if (Object.keys(translations).length) rec.translations = translations;
  return rec;
}

function normalizeConceptItem(c, store = null) {
  if (!c || typeof c !== 'object') return null;
  const titleEn = cleanStr(c.titleEnglish || c.translations?.en?.title);
  const titleSa = cleanStr(c.titleSanskrit);
  let id = cleanStr(c.id);

  if (store && Array.isArray(store.data.concepts)) {
    let existing = id ? store.data.concepts.find(r => r.id === id) : null;
    if (!existing && titleEn) {
      const f = titleEn.toLowerCase();
      existing = store.data.concepts.find(r => cleanStr(r.titleEnglish).toLowerCase() === f);
    }
    if (!existing && titleSa) {
      existing = store.data.concepts.find(r => cleanStr(r.titleSanskrit) === titleSa);
    }
    if (existing) id = existing.id;
  }
  if (!titleEn && !id) return null;

  const enSub = cleanStr(c.subtitle || c.subtitleEnglish || c.translations?.en?.subtitle);
  const enDef = cleanStr(c.coreDefinition || c.coreDefinitionEnglish || c.translations?.en?.coreDefinition);
  const enAna = cleanStr(c.analogy || c.analogyEnglish || c.translations?.en?.analogy);
  const enDeep = cleanStr(c.deepExplanation || c.deepExplanationEnglish || c.translations?.en?.deepExplanation);
  const enPrac = cleanStr(c.practicalInsight || c.practicalInsightEnglish || c.translations?.en?.practicalInsight);

  const enMap = cleanTranslationsLangMap({ title: titleEn, subtitle: enSub, coreDefinition: enDef, analogy: enAna, deepExplanation: enDeep, practicalInsight: enPrac });
  const neMap = cleanTranslationsLangMap({
    title: cleanStr(c.titleNepali || c.translations?.ne?.title),
    subtitle: cleanStr(c.subtitleNepali || c.translations?.ne?.subtitle),
    coreDefinition: cleanStr(c.coreDefinitionNepali || c.translations?.ne?.coreDefinition),
    analogy: cleanStr(c.analogyNepali || c.translations?.ne?.analogy),
    deepExplanation: cleanStr(c.deepExplanationNepali || c.translations?.ne?.deepExplanation),
    practicalInsight: cleanStr(c.practicalInsightNepali || c.translations?.ne?.practicalInsight),
  });
  const hiMap = cleanTranslationsLangMap({
    title: cleanStr(c.titleHindi || c.translations?.hi?.title),
    subtitle: cleanStr(c.subtitleHindi || c.translations?.hi?.subtitle),
    coreDefinition: cleanStr(c.coreDefinitionHindi || c.translations?.hi?.coreDefinition),
    analogy: cleanStr(c.analogyHindi || c.translations?.hi?.analogy),
    deepExplanation: cleanStr(c.deepExplanationHindi || c.translations?.hi?.deepExplanation),
    practicalInsight: cleanStr(c.practicalInsightHindi || c.translations?.hi?.practicalInsight),
  });

  const translations = {};
  if (enMap) translations.en = enMap;
  if (neMap) translations.ne = neMap;
  if (hiMap) translations.hi = hiMap;

  const rec = {};
  if (id) rec.id = id;
  if (titleSa) rec.titleSanskrit = titleSa;
  if (titleEn) rec.titleEnglish = titleEn;
  if (enSub) rec.subtitle = enSub;
  if (enDef) rec.coreDefinition = enDef;
  if (enAna) rec.analogy = enAna;
  if (enDeep) rec.deepExplanation = enDeep;
  if (enPrac) rec.practicalInsight = enPrac;
  if (Array.isArray(c.relatedVerseIds) && c.relatedVerseIds.length) rec.relatedVerseIds = c.relatedVerseIds.map(cleanStr).filter(Boolean);
  if (Object.keys(translations).length) rec.translations = translations;
  return rec;
}

function normalizeFaqItem(f, store = null) {
  if (!f || typeof f !== 'object') return null;
  const qEn = cleanStr(f.questionEnglish || f.translations?.en?.question);
  let id = cleanStr(f.id);
  if (store && Array.isArray(store.data.faqs)) {
    let existing = id ? store.data.faqs.find(r => r.id === id) : null;
    if (!existing && qEn) {
      const low = qEn.toLowerCase();
      existing = store.data.faqs.find(r => cleanStr(r.questionEnglish).toLowerCase() === low);
    }
    if (existing) id = existing.id;
  }
  if (!qEn && !id) return null;

  const aEn = cleanStr(f.quickAnswerEnglish || f.translations?.en?.answer);
  const qNe = cleanStr(f.questionNepali || f.translations?.ne?.question);
  const aNe = cleanStr(f.quickAnswerNepali || f.translations?.ne?.answer);
  const qHi = cleanStr(f.questionHindi || f.translations?.hi?.question);
  const aHi = cleanStr(f.quickAnswerHindi || f.translations?.hi?.answer);

  const translations = {};
  const enMap = cleanTranslationsLangMap({ question: qEn, answer: aEn });
  const neMap = cleanTranslationsLangMap({ question: qNe, answer: aNe });
  const hiMap = cleanTranslationsLangMap({ question: qHi, answer: aHi });
  if (enMap) translations.en = enMap;
  if (neMap) translations.ne = neMap;
  if (hiMap) translations.hi = hiMap;

  const rec = {};
  if (id) rec.id = id;
  if (cleanStr(f.category)) rec.category = cleanStr(f.category);
  if (cleanStr(f.scriptureReference)) rec.scriptureReference = cleanStr(f.scriptureReference);
  if (cleanStr(f.primaryVerseId)) rec.primaryVerseId = cleanStr(f.primaryVerseId);
  if (Array.isArray(f.keyTags) && f.keyTags.length) rec.keyTags = f.keyTags.map(cleanStr).filter(Boolean);
  if (qEn) rec.questionEnglish = qEn;
  if (aEn) rec.quickAnswerEnglish = aEn;
  if (qNe) rec.questionNepali = qNe;
  if (aNe) rec.quickAnswerNepali = aNe;
  if (qHi) rec.questionHindi = qHi;
  if (aHi) rec.quickAnswerHindi = aHi;
  if (Object.keys(translations).length) rec.translations = translations;
  return rec;
}

function resolveDeleteId(store, col, d, context = {}, inferredScriptureId = null) {
  const id = cleanStr(d?.id);
  if (!id || !store || !Array.isArray(store.data[col])) return id;
  const rows = store.data[col];
  const direct = col === 'categories' ? rows.find(c => c.code === id) : rows.find(r => r.id === id);
  if (direct) return col === 'categories' ? direct.code : direct.id;

  const qLower = id.toLowerCase();
  const qFold = foldLatinDiacritics(id);

  if (col === 'categories') {
    const hit = rows.find(c => c.code.toLowerCase() === qLower || cleanStr(c.titleEnglish).toLowerCase() === qLower);
    return hit ? hit.code : null;
  }
  if (col === 'scriptures') {
    const scSlug = slugId(id, 'scripture');
    const hit = rows.find(s => s.id === scSlug || cleanStr(s.titleEnglish).toLowerCase().includes(qLower));
    return hit ? hit.id : null;
  }
  if (['verses', 'reading_blocks', 'vidhi_steps', 'chapters'].includes(col)) {
    const scId = d.scriptureId ? slugId(d.scriptureId, 'scripture') : inferredScriptureId;
    const chNum = Number(d.chapterNumber || context.chapterNumber) || null;
    let uNum = Number(d.unitNumber) || null;
    if (!uNum) {
      const m = `${id} ${d.reason || ''}`.match(/(?:verse|shloka|block|step|_v|_b|_s|#)\s*([0-9]+)/i);
      if (m) uNum = Number(m[1]);
    }
    if (col === 'verses' && scId && chNum && uNum) {
      return store.data.verses.find(v => v.scriptureId === scId && v.chapterNumber === chNum && v.verseNumber === uNum)?.id || null;
    }
    if (col === 'reading_blocks' && scId && chNum && uNum) {
      return store.data.reading_blocks.find(b => b.scriptureId === scId && (b.chapterNumber || 1) === chNum && b.blockNumber === uNum)?.id || null;
    }
    if (col === 'vidhi_steps' && scId && chNum && uNum) {
      return store.data.vidhi_steps.find(st => st.scriptureId === scId && (st.chapterNumber || 1) === chNum && st.stepNumber === uNum)?.id || null;
    }
    if (col === 'chapters' && scId && chNum) {
      return store.data.chapters.find(c => c.scriptureId === scId && c.chapterNumber === chNum)?.id || null;
    }
    return null;
  }
  if (col === 'dictionary') {
    const hit = rows.find(r =>
      cleanStr(r.sanskritWord) === id ||
      foldLatinDiacritics(r.transliteration) === qFold ||
      r.id.toLowerCase() === qLower
    );
    return hit ? hit.id : null;
  }
  if (col === 'concepts') {
    const hit = rows.find(r =>
      cleanStr(r.titleSanskrit) === id ||
      cleanStr(r.titleEnglish).toLowerCase() === qLower ||
      cleanStr(r.titleEnglish).toLowerCase().includes(qLower)
    );
    return hit ? hit.id : null;
  }
  if (col === 'faqs') {
    const hit = rows.find(r => cleanStr(r.questionEnglish).toLowerCase().includes(qLower));
    return hit ? hit.id : null;
  }
  if (col === 'canon') {
    const num = Number(id);
    const hit = rows.find(r => (Number.isFinite(num) && r.number === num) || cleanStr(r.nameEnglish).toLowerCase() === qLower);
    return hit ? hit.id : null;
  }
  if (col === 'calendar_events') {
    const hit = rows.find(r => cleanStr(r.titleEn).toLowerCase().includes(qLower));
    return hit ? hit.id : null;
  }
  return null;
}

function normalizeAiChangeset(raw, context = {}, store = null) {
  const out = {
    reply: String(raw.reply || 'Done! Review the proposed changes below and click Apply.'),
    queryAnswer: String(raw.queryAnswer || '').trim(),
    commandSummary: String(raw.commandSummary || '').trim(),
    accuracyNote: String(raw.accuracyNote || ''),
    executionPlan: null,
    suggestedMultiChapterJob: null,
    changeset: {
      categories: [],
      scriptures: [],
      chapters: [],
      verses: [],
      reading_blocks: [],
      vidhi_steps: [],
      dictionary: [],
      concepts: [],
      faqs: [],
      canon: [],
      calendar_events: [],
      deletions: [],
      bulkDeletes: [],
    },
  };

  if (Array.isArray(raw.categories)) {
    for (const c of raw.categories) {
      if (!c?.titleEnglish) continue;
      out.changeset.categories.push({
        code: categoryCode(c.code || c.titleEnglish),
        realm: c.realm || undefined,
        titleEnglish: String(c.titleEnglish).trim(),
        titleSanskrit: String(c.titleSanskrit || '').trim(),
        stream: String(c.stream || 'Scriptural Tradition').trim(),
        description: String(c.description || '').trim(),
      });
    }
  }

  let inferredScriptureId = context.scriptureId || null;
  if (Array.isArray(raw.scriptures)) {
    for (const s of raw.scriptures) {
      if (!s?.titleEnglish) continue;
      const id = slugId(s.id || s.titleEnglish, 'scripture');
      if (!inferredScriptureId) inferredScriptureId = id;
      const titles = {};
      if (s.titleNepali) titles.ne = String(s.titleNepali).trim();
      if (s.titleHindi) titles.hi = String(s.titleHindi).trim();
      const translations = {
        en: {
          title: String(s.titleEnglish).trim(),
          summary: String(s.summary || '').trim(),
          centralTheme: String(s.centralTheme || '').trim(),
          authorOrRishi: String(s.authorOrRishi || '').trim(),
          vedaOrigin: String(s.vedaOrigin || '').trim(),
        },
        ne: {
          ...(s.titleNepali ? { title: String(s.titleNepali).trim() } : {}),
          ...(s.summaryNepali ? { summary: String(s.summaryNepali).trim() } : {}),
          ...(s.centralThemeNepali ? { centralTheme: String(s.centralThemeNepali).trim() } : {}),
        },
        hi: {
          ...(s.titleHindi ? { title: String(s.titleHindi).trim() } : {}),
          ...(s.summaryHindi ? { summary: String(s.summaryHindi).trim() } : {}),
          ...(s.centralThemeHindi ? { centralTheme: String(s.centralThemeHindi).trim() } : {}),
        },
      };
      out.changeset.scriptures.push({
        id,
        titleEnglish: String(s.titleEnglish).trim(),
        titleSanskrit: String(s.titleSanskrit || s.titleEnglish).trim(),
        titles,
        translations,
        category: categoryCode(s.category || 'PRAKARANA_GRANTHAS'),
        vedaOrigin: String(s.vedaOrigin || '').trim(),
        authorOrRishi: String(s.authorOrRishi || '').trim(),
        centralTheme: String(s.centralTheme || '').trim(),
        summary: String(s.summary || '').trim(),
        badgeSymbol: String(s.badgeSymbol || 'ॐ').trim() || 'ॐ',
        realm: s.realm || undefined,
        contentEngine: s.contentEngine || undefined,
        authenticityTier: s.authenticityTier || undefined,
        hasSanskrit: s.hasSanskrit,
        hasShlokas: s.hasShlokas,
        hasChapters: s.hasChapters,
        isLocalized: s.isLocalized,
        regionOrigin: s.regionOrigin || undefined,
        primaryLanguage: s.primaryLanguage || undefined,
      });
    }
  }

  if (Array.isArray(raw.chapters)) {
    for (const ch of raw.chapters) {
      const scId = slugId(ch.scriptureId || inferredScriptureId, 'scripture');
      const isCh = ch.is_chapter !== undefined ? Boolean(ch.is_chapter) : (ch.isChapter !== undefined ? Boolean(ch.isChapter) : true);
      const titleNum = String(ch.titleEnglish || '').match(/^\s*chapter\s+(\d+)\b/i);
      const num = isCh && titleNum ? Number(titleNum[1]) : (Number(ch.chapterNumber) || 1);
      const titles = {};
      if (ch.titleNepali) titles.ne = String(ch.titleNepali).trim();
      if (ch.titleHindi) titles.hi = String(ch.titleHindi).trim();
      const summaries = {
        en: String(ch.summary || '').trim(),
        ...(ch.summaryNepali ? { ne: String(ch.summaryNepali).trim() } : {}),
        ...(ch.summaryHindi ? { hi: String(ch.summaryHindi).trim() } : {}),
      };
      out.changeset.chapters.push({
        id: ch.id ? slugId(ch.id, 'ch') : `${scId}_ch${num}`,
        scriptureId: scId,
        chapterNumber: num,
        is_chapter: isCh,
        ...(ch.sectionType ? { sectionType: String(ch.sectionType).trim().toUpperCase() } : {}),
        ...(ch.sortOrder !== undefined ? { sortOrder: Number(ch.sortOrder) } : {}),
        titleEnglish: String(ch.titleEnglish || `Chapter ${num}`).trim(),
        titleSanskrit: String(ch.titleSanskrit || ch.titleEnglish || `अध्यायः ${num}`).trim(),
        titles,
        summary: String(ch.summary || '').trim(),
        summaries,
        ...(ch.vedanticReflection ? { vedanticReflection: ch.vedanticReflection } : {}),
        ...(ch.chapterBody && typeof ch.chapterBody === 'object' ? { chapterBody: ch.chapterBody } : {}),
      });
    }
  }

  if (Array.isArray(raw.reading_blocks)) {
    for (const b of raw.reading_blocks) {
      if (!b?.primaryText && !b?.contentTranslations) continue;
      const scId = slugId(b.scriptureId || inferredScriptureId, 'scripture');
      const chNum = Number(b.chapterNumber || context.chapterNumber || 1);
      const bNum = Number(b.blockNumber) || 1;
      out.changeset.reading_blocks.push({
        id: b.id ? slugId(b.id, 'rb') : `${scId}_ch${chNum}_b${bNum}`,
        scriptureId: scId,
        chapterNumber: chNum,
        blockNumber: bNum,
        blockType: String(b.blockType || 'PROSE').toUpperCase(),
        primaryText: String(b.primaryText || '').trim(),
        sanskritText: String(b.sanskritText || '').trim(),
        transliteration: String(b.transliteration || '').trim(),
        contentTranslations: b.contentTranslations || {},
        vedanticExplanation: b.vedanticExplanation || {},
      });
    }
  }

  if (Array.isArray(raw.vidhi_steps)) {
    for (const st of raw.vidhi_steps) {
      const scId = slugId(st.scriptureId || inferredScriptureId, 'scripture');
      const chNum = Number(st.chapterNumber || context.chapterNumber || 1);
      const stNum = Number(st.stepNumber) || 1;
      out.changeset.vidhi_steps.push({
        id: st.id ? slugId(st.id, 'vs') : `${scId}_ch${chNum}_s${stNum}`,
        scriptureId: scId,
        chapterNumber: chNum,
        stepNumber: stNum,
        stepType: String(st.stepType || 'PUJA_STEP').toUpperCase(),
        mantraSanskrit: String(st.mantraSanskrit || '').trim(),
        mantraTransliteration: String(st.mantraTransliteration || '').trim(),
        titleTranslations: st.titleTranslations || {},
        instructionTranslations: st.instructionTranslations || {},
        vedanticSymbolism: st.vedanticSymbolism || {},
      });
    }
  }

  if (Array.isArray(raw.verses)) {
    for (const v of raw.verses) {
      if (!v?.sanskritVerse) continue;
      const scId = slugId(v.scriptureId || inferredScriptureId, 'scripture');
      const chNum = Number(v.chapterNumber || context.chapterNumber || 1);
      const vNum = Number(v.verseNumber) || 1;
      const { enWords, neWords, hiWords } = splitMultilangWords(v.wordBreakdown);

      const translations = {};
      for (const loc of ['en', 'ne', 'hi']) {
        const src = v.translations?.[loc];
        const locWords = loc === 'en' ? enWords : loc === 'ne' ? neWords : hiWords;
        if (src || locWords.length) {
          translations[loc] = {
            meaning: String(src?.meaning || '').trim(),
            commentary: String(src?.commentary || '').trim(),
            contemplation: String(src?.contemplation || '').trim(),
            anvaya: String(src?.anvaya || v.anvaya || '').trim(),
            ...(locWords.length ? { words: locWords } : {}),
            reviewStatus: 'draft',
            source: 'ai-scripture-studio',
          };
        }
      }
      if (!translations.en && (v.asItIsMeaning || v.vedanticExplanation)) {
        translations.en = {
          meaning: String(v.asItIsMeaning || '').trim(),
          commentary: String(v.vedanticExplanation || '').trim(),
          contemplation: String(v.contemplationQuestion || '').trim(),
          anvaya: String(v.anvaya || '').trim(),
          ...(enWords.length ? { words: enWords } : {}),
          reviewStatus: 'draft',
          source: 'ai-scripture-studio',
        };
      }
      out.changeset.verses.push({
        id: v.id ? slugId(v.id, 'v') : `${scId}_${chNum}_${vNum}`,
        scriptureId: scId,
        chapterNumber: chNum,
        verseNumber: vNum,
        reference: String(v.reference || `${chNum}.${vNum}`).trim(),
        sanskritVerse: String(v.sanskritVerse).trim(),
        transliteration: String(v.transliteration || '').trim(),
        anvaya: String(v.anvaya || '').trim(),
        wordBreakdown: enWords,
        asItIsMeaning: String(v.asItIsMeaning || translations.en?.meaning || '').trim(),
        vedanticExplanation: String(v.vedanticExplanation || translations.en?.commentary || '').trim(),
        contemplationQuestion: String(v.contemplationQuestion || translations.en?.contemplation || '').trim(),
        keyConcepts: Array.isArray(v.keyConcepts) ? v.keyConcepts : [],
        isMahavakya: Boolean(v.isMahavakya),
        mahavakyaText: String(v.mahavakyaText || '').trim(),
        translations,
      });
    }
  }

  if (Array.isArray(raw.dictionary)) {
    for (const d of raw.dictionary) {
      const rec = normalizeDictionaryItem(d, store);
      if (rec) out.changeset.dictionary.push(rec);
    }
  }
  if (Array.isArray(raw.concepts)) {
    for (const c of raw.concepts) {
      const rec = normalizeConceptItem(c, store);
      if (rec) out.changeset.concepts.push(rec);
    }
  }
  if (Array.isArray(raw.faqs)) {
    for (const f of raw.faqs) {
      const rec = normalizeFaqItem(f, store);
      if (rec) out.changeset.faqs.push(rec);
    }
  }

  if (Array.isArray(raw.canon)) {
    for (const c of raw.canon) {
      if (!c?.nameEnglish && !c?.id) continue;
      let id = cleanStr(c.id);
      if (!id && store && Array.isArray(store.data.canon)) {
        const num = Number(c.number);
        const existing = (Number.isFinite(num) && store.data.canon.find(r => r.number === num))
          || (c.nameEnglish && store.data.canon.find(r => cleanStr(r.nameEnglish).toLowerCase() === cleanStr(c.nameEnglish).toLowerCase()));
        if (existing) id = existing.id;
      }
      const tr = {};
      if (c.nameEnglish || c.briefTheme) tr.en = { name: cleanStr(c.nameEnglish), briefTheme: cleanStr(c.briefTheme) };
      if (c.nameNepali || c.briefThemeNepali) tr.ne = { name: cleanStr(c.nameNepali), briefTheme: cleanStr(c.briefThemeNepali) };
      if (c.nameHindi || c.briefThemeHindi) tr.hi = { name: cleanStr(c.nameHindi), briefTheme: cleanStr(c.briefThemeHindi) };
      out.changeset.canon.push({
        ...(id ? { id } : {}),
        ...(c.number !== undefined ? { number: Number(c.number) } : {}),
        nameEnglish: cleanStr(c.nameEnglish),
        nameSanskrit: cleanStr(c.nameSanskrit || c.nameEnglish),
        veda: cleanStr(c.veda),
        availableScriptureId: cleanStr(c.availableScriptureId),
        ...(c.isMajorOrAvailable !== undefined ? { isMajorOrAvailable: Boolean(c.isMajorOrAvailable) } : {}),
        briefTheme: cleanStr(c.briefTheme),
        ...(Object.keys(tr).length ? { translations: tr } : {}),
      });
    }
  }

  if (Array.isArray(raw.calendar_events)) {
    for (const ev of raw.calendar_events) {
      if (!ev?.titleEn && !ev?.id) continue;
      let id = ev.id ? slugId(ev.id, 'cal') : '';
      if (!id && store && Array.isArray(store.data.calendar_events) && ev.titleEn) {
        const hit = store.data.calendar_events.find(r => cleanStr(r.titleEn).toLowerCase() === cleanStr(ev.titleEn).toLowerCase());
        if (hit) id = hit.id;
      }
      const normDateType = String(ev.dateType || 'LUNAR_TITHI').trim().toUpperCase();
      const normCalSys = normDateType === 'LUNAR_TITHI' ? 'LUNAR' : 'SOLAR';
      const isMonthly = normDateType === 'LUNAR_TITHI' && (Number(ev.lunarMonth) === 0 || ev.lunarMonth === undefined);
      out.changeset.calendar_events.push({
        ...(id ? { id } : {}),
        category: String(ev.category || 'FESTIVAL').trim().toUpperCase(),
        region: String(ev.region || 'BOTH').trim().toUpperCase(),
        calendarSystem: normCalSys,
        dateType: normDateType,
        ...(ev.exactStartDate ? { exactStartDate: String(ev.exactStartDate).trim() } : {}),
        ...(ev.exactEndDate ? { exactEndDate: String(ev.exactEndDate).trim() } : {}),
        ...(ev.adMonth !== undefined && ev.adMonth !== null ? { adMonth: Number(ev.adMonth) } : {}),
        ...(ev.adDay !== undefined && ev.adDay !== null ? { adDay: Number(ev.adDay) } : {}),
        ...(ev.bsMonth !== undefined && ev.bsMonth !== null ? { bsMonth: Number(ev.bsMonth) } : {}),
        ...(ev.bsDay !== undefined && ev.bsDay !== null ? { bsDay: Number(ev.bsDay) } : {}),
        ...(ev.lunarMonth !== undefined && ev.lunarMonth !== null ? { lunarMonth: Number(ev.lunarMonth) } : {}),
        ...(ev.lunarPaksha ? { lunarPaksha: String(ev.lunarPaksha).trim().toUpperCase() } : {}),
        ...(ev.lunarTithi !== undefined && ev.lunarTithi !== null ? { lunarTithi: Number(ev.lunarTithi) } : {}),
        durationDays: Math.max(1, Number(ev.durationDays) || 1),
        earlyReminderDays: Math.max(0, Number(ev.earlyReminderDays ?? (isMonthly ? 1 : 7))),
        titleSanskrit: cleanStr(ev.titleSanskrit),
        titleEn: cleanStr(ev.titleEn),
        titleNe: cleanStr(ev.titleNe),
        titleHi: cleanStr(ev.titleHi),
        subtitleEn: cleanStr(ev.subtitleEn),
        subtitleNe: cleanStr(ev.subtitleNe),
        subtitleHi: cleanStr(ev.subtitleHi),
        homeHeadlineEn: cleanStr(ev.homeHeadlineEn),
        homeHeadlineNe: cleanStr(ev.homeHeadlineNe),
        homeHeadlineHi: cleanStr(ev.homeHeadlineHi),
        descriptionEn: cleanStr(ev.descriptionEn),
        descriptionNe: cleanStr(ev.descriptionNe),
        descriptionHi: cleanStr(ev.descriptionHi),
        earlyReminderEn: cleanStr(ev.earlyReminderEn),
        earlyReminderNe: cleanStr(ev.earlyReminderNe),
        earlyReminderHi: cleanStr(ev.earlyReminderHi),
        culturalNoteEn: cleanStr(ev.culturalNoteEn),
        culturalNoteNe: cleanStr(ev.culturalNoteNe),
        culturalNoteHi: cleanStr(ev.culturalNoteHi),
        recommendedScriptureIds: Array.isArray(ev.recommendedScriptureIds) ? ev.recommendedScriptureIds : [],
        isMajor: Boolean(ev.isMajor),
        isActive: ev.isActive !== false,
        showOnHome: ev.showOnHome !== false,
      });
    }
  }

  if (Array.isArray(raw.deletions)) {
    for (const d of raw.deletions) {
      const col = String(d?.collection || '').trim();
      if (!VALID_DELETE_COLLECTIONS.has(col)) continue;
      const resolvedId = resolveDeleteId(store, col, d, context, inferredScriptureId);
      if (!resolvedId) continue; // Skip ghost IDs that do not exist in DB!
      out.changeset.deletions.push({
        collection: col,
        id: resolvedId,
        reason: String(d?.reason || '').trim(),
      });
    }
  }

  // ---- bulkDeletes (scripture units OR knowledge/calendar collections) ----
  if (Array.isArray(raw.bulkDeletes)) {
    const VALID_BULK_COLS = new Set([
      'verses', 'reading_blocks', 'vidhi_steps', 'chapters', 'all',
      'dictionary', 'concepts', 'faqs', 'canon', 'calendar_events',
    ]);
    for (const bd of raw.bulkDeletes) {
      const col = VALID_BULK_COLS.has(bd?.collection) ? bd.collection : (bd?.scriptureId ? 'all' : null);
      if (!col) continue;

      if (bd?.scriptureId || ['verses', 'reading_blocks', 'vidhi_steps', 'chapters', 'all'].includes(col)) {
        const rawScId = cleanStr(bd?.scriptureId || inferredScriptureId);
        if (!rawScId) continue;
        let resolvedScId = slugId(rawScId, 'scripture');
        if (store && !store.data.scriptures.find(s => s.id === resolvedScId)) {
          const fuzzy = store.data.scriptures.find(s =>
            s.id.includes(rawScId.toLowerCase().replace(/\s+/g, '_')) ||
            (s.titleEnglish || '').toLowerCase().includes(rawScId.toLowerCase())
          );
          if (!fuzzy) continue;
          resolvedScId = fuzzy.id;
        }
        const chNum = bd.chapterNumber != null ? Number(bd.chapterNumber) : undefined;
        let estimatedCount = 0;
        if (store) {
          const chMatch = r => r.scriptureId === resolvedScId && (chNum === undefined || (r.chapterNumber || 1) === chNum);
          if (col === 'chapters') estimatedCount = store.data.chapters.filter(chMatch).length;
          else {
            if (col === 'all' || col === 'verses') estimatedCount += store.data.verses.filter(chMatch).length;
            if (col === 'all' || col === 'reading_blocks') estimatedCount += store.data.reading_blocks.filter(chMatch).length;
            if (col === 'all' || col === 'vidhi_steps') estimatedCount += store.data.vidhi_steps.filter(chMatch).length;
          }
        }
        out.changeset.bulkDeletes.push({
          collection: col,
          scriptureId: resolvedScId,
          ...(chNum !== undefined ? { chapterNumber: chNum } : {}),
          estimatedCount,
          reason: cleanStr(bd?.reason),
        });
      } else {
        const catQ = cleanStr(bd?.category).toLowerCase();
        const txtQ = cleanStr(bd?.filterQuery).toLowerCase();
        const delAll = Boolean(bd?.deleteAll);
        if (!catQ && !txtQ && !delAll) continue;
        let estimatedCount = 0;
        if (store && Array.isArray(store.data[col])) {
          estimatedCount = store.data[col].filter(r => {
            if (delAll && !catQ && !txtQ) return true;
            const mc = !catQ || String(r.category || r.veda || '').toLowerCase().includes(catQ);
            const mt = !txtQ || JSON.stringify(r).toLowerCase().includes(txtQ);
            return mc && mt;
          }).length;
        }
        out.changeset.bulkDeletes.push({
          collection: col,
          ...(catQ ? { category: cleanStr(bd?.category) } : {}),
          ...(txtQ ? { filterQuery: cleanStr(bd?.filterQuery) } : {}),
          ...(delAll ? { deleteAll: true } : {}),
          estimatedCount,
          reason: cleanStr(bd?.reason),
        });
      }
    }
  }

  out.executionPlan = normalizeExecutionPlan(raw.executionPlan, raw.suggestedMultiChapterJob, out.changeset, context, store);
  if (out.executionPlan && out.executionPlan.kind !== 'collection') {
    const epScId = out.executionPlan.scriptureId;
    const existingSc = store ? store.getScripture(epScId) : null;
    for (const c of out.executionPlan.chapters) {
      const existsInStore = existingSc?.chapters?.some(x => x.chapterNumber === c.chapterNumber);
      const existsInChangeset = out.changeset.chapters.some(x => x.scriptureId === epScId && x.chapterNumber === c.chapterNumber);
      if (!existsInStore && !existsInChangeset) {
        out.changeset.chapters.push({
          id: `${epScId}_ch${c.chapterNumber}`,
          scriptureId: epScId,
          chapterNumber: c.chapterNumber,
          titleEnglish: c.chapterTitle || `Chapter ${c.chapterNumber}`,
          titleSanskrit: `अध्यायः ${c.chapterNumber}`,
          titles: {},
          summary: '',
          summaries: {},
        });
      }
    }

    out.suggestedMultiChapterJob = {
      scriptureId: out.executionPlan.scriptureId,
      scriptureTitle: out.executionPlan.scriptureTitle,
      versesPerChapter: out.executionPlan.chapters[0]
        ? (out.executionPlan.chapters[0].endUnit - out.executionPlan.chapters[0].startUnit + 1)
        : 10,
      languages: ['en', 'ne', 'hi'],
    };
  }

  return out;
}

function buildContextSummary(store, selection = {}, promptText = '', { useContext = true } = {}) {
  const categories = store.data.categories.map(c => `${c.code} (${c.titleEnglish}, ${c.realm || 'CORE_VEDANTA'})`).join(', ');
  const chCountBySc = new Map();
  for (const c of store.data.chapters) {
    chCountBySc.set(c.scriptureId, (chCountBySc.get(c.scriptureId) || 0) + 1);
  }
  const unitCountBySc = new Map();
  for (const v of store.data.verses) unitCountBySc.set(v.scriptureId, (unitCountBySc.get(v.scriptureId) || 0) + 1);
  for (const b of store.data.reading_blocks) unitCountBySc.set(b.scriptureId, (unitCountBySc.get(b.scriptureId) || 0) + 1);
  for (const st of store.data.vidhi_steps) unitCountBySc.set(st.scriptureId, (unitCountBySc.get(st.scriptureId) || 0) + 1);

  const scriptures = store.data.scriptures
    .map(s => `${s.id} ("${s.titleEnglish}", ${s.category}, ${s.contentEngine}, ch:${chCountBySc.get(s.id) || 0}, units:${unitCountBySc.get(s.id) || 0})`)
    .join(', ');

  const lines = [
    `Database Tables Summary: categories=${store.data.categories.length}, scriptures=${store.data.scriptures.length}, chapters=${store.data.chapters.length}, verses=${store.data.verses.length}, reading_blocks=${store.data.reading_blocks.length}, vidhi_steps=${store.data.vidhi_steps.length}, dictionary=${store.data.dictionary.length}, concepts=${store.data.concepts.length}, faqs=${store.data.faqs.length}, canon=${store.data.canon.length}, calendar_events=${store.data.calendar_events.length}`,
    `Existing Categories: ${categories}`,
    `Existing Scriptures (${store.data.scriptures.length}): ${scriptures}`,
  ];

  const effectiveSelection = useContext ? (selection || {}) : {};
  if (!useContext) {
    lines.push('CONTEXT MODE: WITHOUT CONTEXT (Global standalone DB mode — do not assume any open item unless explicitly named in the prompt).');
  }

  // Detailed chapter & existing-unit inventory for prompt-mentioned & currently-open scriptures
  const focused = findMentionedScriptures(store, promptText, effectiveSelection);
  for (const { scripture: sc, reason } of focused) {
    const unitType = unitTypeForEngine(sc.contentEngine);
    const label = reason === 'mentioned_in_prompt' ? 'PROMPT-MENTIONED TARGET SCRIPTURE' : 'CURRENTLY OPEN SCRIPTURE';
    lines.push(`${label}: id="${sc.id}", title="${sc.titleEnglish}" (${sc.titleSanskrit}), realm=${sc.realm}, category=${sc.category}, engine=${sc.contentEngine}, unitType=${unitType}, tier=${sc.authenticityTier}, primaryLang=${sc.primaryLanguage}, chapters=${sc.chapters.length}, existingTotalUnits=${unitCountBySc.get(sc.id) || 0}`);
    if (sc.chapters.length) {
      lines.push(`Chapters & Existing ${unitType} in "${sc.id}":`);
      for (const ch of sc.chapters.slice(0, 40)) {
        const nums = getExistingUnitNumbers(store, sc.id, ch.chapterNumber, unitType);
        const tag = ch.is_chapter === false
          ? `[EXTRA ${ch.sectionType || 'PURVANGA'}, is_chapter=false, key=${ch.chapterNumber}]`
          : `Ch ${ch.chapterNumber}`;
        lines.push(`  - ${tag} (id="${ch.id}", title="${ch.titleEnglish}"): ${summarizeNumberRanges(nums)}`);
      }
      if (sc.chapters.length > 40) {
        lines.push(`  ... and ${sc.chapters.length - 40} more chapters (up to Ch ${sc.chapters[sc.chapters.length - 1].chapterNumber})`);
      }
    } else {
      lines.push(`  (No chapters created yet for "${sc.id}" — create chapter outlines in chapters[] first!)`);
    }
  }

  if (effectiveSelection.chapterId || (effectiveSelection.scriptureId && effectiveSelection.chapterNumber)) {
    const ch = effectiveSelection.chapterId
      ? store.getChapter(effectiveSelection.chapterId)
      : store.getChapter(store.data.chapters.find(c => c.scriptureId === effectiveSelection.scriptureId && c.chapterNumber === Number(effectiveSelection.chapterNumber))?.id);
    if (ch) {
      const parentSc = store.getScripture(ch.scriptureId);
      const unitType = unitTypeForEngine(parentSc?.contentEngine);
      const existingNums = getExistingUnitNumbers(store, ch.scriptureId, ch.chapterNumber, unitType);
      lines.push(`CURRENTLY OPEN CHAPTER: id="${ch.id}", scriptureId="${ch.scriptureId}", chapterNumber=${ch.chapterNumber}, title="${ch.titleEnglish}" (${ch.titleSanskrit}), existing ${unitType}=${summarizeNumberRanges(existingNums)}`);
      const unitItems = unitType === 'reading_blocks' ? (ch.readingBlocks || []) : unitType === 'vidhi_steps' ? (ch.vidhiSteps || []) : (ch.verses || []);
      if (unitItems.length) {
        const idMap = unitItems.slice(0, 60).map(u => `#${u.verseNumber || u.blockNumber || u.stepNumber}:"${u.id}"`).join(', ');
        lines.push(`  Exact existing ${unitType} IDs in Ch ${ch.chapterNumber}: ${idMap}${unitItems.length > 60 ? `, ... (+${unitItems.length - 60} more)` : ''}`);
      }
    }
  }

  if (effectiveSelection.type === 'verse' && effectiveSelection.id) {
    const v = store.getVerse(effectiveSelection.id);
    if (v) {
      lines.push(`CURRENTLY OPEN VERSE: ${JSON.stringify({
        id: v.id,
        scriptureId: v.scriptureId,
        chapterNumber: v.chapterNumber,
        verseNumber: v.verseNumber,
        sanskritVerse: v.sanskritVerse,
        asItIsMeaning: v.asItIsMeaning,
        vedanticExplanation: v.vedanticExplanation,
        translations: v.translations,
      })}`);
    }
  } else if (effectiveSelection.type === 'reading_block' && effectiveSelection.id) {
    const b = store.getReadingBlock(effectiveSelection.id);
    if (b) {
      lines.push(`CURRENTLY OPEN READING BLOCK: ${JSON.stringify(b)}`);
    }
  } else if (effectiveSelection.type === 'vidhi_step' && effectiveSelection.id) {
    const st = store.getVidhiStep(effectiveSelection.id);
    if (st) {
      lines.push(`CURRENTLY OPEN VIDHI STEP: ${JSON.stringify(st)}`);
    }
  } else if (effectiveSelection.type === 'generic' && effectiveSelection.collection) {
    const col = effectiveSelection.collection;
    const rows = store.data[col] || [];
    const item = effectiveSelection.id && effectiveSelection.id !== 'new'
      ? rows.find(x => x.id === effectiveSelection.id)
      : null;
    lines.push(`CURRENTLY OPEN COLLECTION PAGE: ${col} (${rows.length} total items)`);
    if (item) {
      lines.push(`CURRENTLY OPEN ${col.toUpperCase()} RECORD: ${JSON.stringify(item)}`);
    }
  } else if (effectiveSelection.type === 'calendar_table') {
    const evList = (store.data.calendar_events || []).map(e => `${e.id} ("${e.titleEn}", ${e.category}, ${e.region}, ${e.dateType})`).join(', ');
    lines.push(`CURRENTLY OPEN CALENDAR TABLE (${store.data.calendar_events.length} events): ${evList}`);
  } else if (effectiveSelection.type === 'database_table' && effectiveSelection.table) {
    const tbl = effectiveSelection.table;
    const rows = tbl === 'categories' ? store.data.categories : (store.data[tbl] || []);
    lines.push(`CURRENTLY OPEN DATABASE TABLE: "${tbl}" (${rows.length} rows)`);
  }

  // Always include compact Knowledge & Calendar index/stats when open OR mentioned in prompt
  const pLower = String(promptText || '').toLowerCase();
  const activeCol = effectiveSelection.collection || (effectiveSelection.type === 'calendar_table' ? 'calendar_events' : effectiveSelection.table);

  if (activeCol === 'dictionary' || /\b(dictionary|vocab\w*|words?|glossary|lexicon|sanskrit\s+word|shabd\w*|dict|meaning|audit|translate\s+all|missing)\b/i.test(pLower)) {
    const dict = store.data.dictionary || [];
    const missingNe = dict.filter(d => !(d.translations?.ne?.literalMeaning || d.translations?.ne?.vedanticMeaning)).length;
    const missingHi = dict.filter(d => !(d.translations?.hi?.literalMeaning || d.translations?.hi?.vedanticMeaning)).length;
    const cats = [...new Set(dict.map(d => d.category).filter(Boolean))];
    lines.push(`DICTIONARY (Sanskrit Vocabulary) SUMMARY: total=${dict.length}, missingNepali=${missingNe}, missingHindi=${missingHi}, categories=[${cats.join(', ')}]`);

    // Exact prompt matches from dictionary so updates/deletes use exact IDs
    const dictHits = dict.filter(d => {
      const f = foldLatinDiacritics(d.transliteration);
      return (d.sanskritWord && promptText.includes(d.sanskritWord)) ||
        (f.length >= 4 && pLower.includes(f)) ||
        (d.id && pLower.includes(d.id.toLowerCase()));
    }).slice(0, 15);
    if (dictHits.length) {
      lines.push(`PROMPT-MATCHED DICTIONARY RECORDS: ${JSON.stringify(dictHits.map(d => ({
        id: d.id,
        sanskritWord: d.sanskritWord,
        transliteration: d.transliteration,
        category: d.category,
        hasNe: Boolean(d.translations?.ne?.literalMeaning),
        hasHi: Boolean(d.translations?.hi?.literalMeaning),
      })))}`);
    }

    // Compact existing words index so AI never duplicates & can target existing entries
    const dictIndex = dict.slice(0, 220).map(d => `${d.id}:${d.sanskritWord}(${d.transliteration})`).join(', ');
    if (dictIndex) lines.push(`EXISTING DICTIONARY WORDS (${Math.min(dict.length, 220)}/${dict.length}): ${dictIndex}`);
  }

  if (activeCol === 'concepts' || /\b(concepts?|pratibimba|adhyasa|satchidananda|tattva\s+bodha|vedanta\s+concept|audit)\b/i.test(pLower)) {
    const concepts = store.data.concepts || [];
    const missingNe = concepts.filter(c => !(c.translations?.ne?.coreDefinition)).length;
    const missingHi = concepts.filter(c => !(c.translations?.hi?.coreDefinition)).length;
    lines.push(`CONCEPTS SUMMARY: total=${concepts.length}, missingNepali=${missingNe}, missingHindi=${missingHi} — items: ${concepts.map(c => `${c.id} ("${c.titleEnglish}", ${c.titleSanskrit || ''})`).join(', ')}`);
  }

  if (activeCol === 'faqs' || /\b(faqs?|questions?|acharya|seeker|audit)\b/i.test(pLower)) {
    const faqs = store.data.faqs || [];
    const missingNe = faqs.filter(f => !(f.questionNepali && f.quickAnswerNepali)).length;
    const missingHi = faqs.filter(f => !(f.questionHindi && f.quickAnswerHindi)).length;
    lines.push(`FAQS SUMMARY: total=${faqs.length}, missingNepali=${missingNe}, missingHindi=${missingHi} — items: ${faqs.map(f => `${f.id} ("${String(f.questionEnglish || '').slice(0, 55)}")`).join(', ')}`);
  }

  if (activeCol === 'canon' || /\b(canon|108|upanishad\s+list|muktika|veda)\b/i.test(pLower)) {
    const canon = store.data.canon || [];
    const missingNe = canon.filter(c => !(c.translations?.ne?.briefTheme)).length;
    lines.push(`108 CANON SUMMARY: total=${canon.length}, missingNepali=${missingNe} — linked count=${canon.filter(c => c.availableScriptureId).length}`);
  }

  if (activeCol === 'calendar_events' || /\b(calendar|events?|festival|ekadashi|purnima|jayanti|vrata|tithi|holiday|audit)\b/i.test(pLower)) {
    const cal = store.data.calendar_events || [];
    lines.push(`CALENDAR EVENTS (${cal.length}): ${cal.map(e => `${e.id} ("${e.titleEn}", ${e.category}, ${e.region})`).join(', ')}`);
  }

  return lines.join('\n');
}

function detectBulkGenerationIntent(prompt) {
  const p = String(prompt || '');
  return /\b(all\s+(the\s+)?(verses?|shlokas?|slokas?|mantras?|chapters?|blocks?|stories|story|steps?|missing|remaining|contents?)|complete\s+(the\s+)?(scripture|chapter|book|text|verses?)|full\s+(scripture|chapter|book|text|verses?)|fill\s+(all|the|missing|remaining)|every\s+(verse|shloka|mantra|chapter|block|step)|entire\s+(scripture|chapter|book)|remaining\s+(verses?|shlokas?|chapters?)|missing\s+(verses?|shlokas?|chapters?)|translate\s+all|verses?\s+\d+\s*(to|-|–|through)\s*\d+|generate\s+(\d{2,}|all))\b/i.test(p);
}

function detectBulkDeleteIntent(prompt) {
  const p = String(prompt || '');
  return /\b(delete|remove|clear|wipe|erase)\s+(all|every|the\s+all|entire)\b/i.test(p)
    || /\b(clear|empty|wipe)\s+(the\s+)?(verses?|shlokas?|blocks?|steps?|dictionary|concepts?|faqs?|canon|calendar|chapter)\b/i.test(p);
}

function hasExplicitDatabaseMutationIntent(prompt) {
  const positiveInstruction = String(prompt || '')
    .replace(/\b(?:do not|don't|without|never)\b[^.!?]*(?:[.!?]|$)/gi, ' ');
  return /\b(add|create|generate|fill|populate|update|translate|delete|remove|clear|insert|upsert|overwrite|regenerate|execute|apply|import|parse|build)\b/i.test(positiveInstruction);
}

function detectCollectionTargetFromPrompt(prompt, selection = {}) {
  const p = String(prompt || '').toLowerCase();
  if (/\b(dictionary|vocab\w*|sanskrit\s+words?|glossary|lexicon|words?\s+dictionary|shabd\w*)\b/i.test(p)) return 'dictionary';
  if (/\b(concepts?|vedanta\s+concepts?)\b/i.test(p)) return 'concepts';
  if (/\b(faqs?|seeker\s+questions?)\b/i.test(p)) return 'faqs';
  if (/\b(canon|108\s+upanishads?)\b/i.test(p)) return 'canon';
  if (/\b(calendar\s+events?|festivals?|ekadashi|vratas?)\b/i.test(p)) return 'calendar_events';
  if (selection?.collection && VALID_GENERIC_COLLECTIONS.has(selection.collection)) return selection.collection;
  if (selection?.type === 'calendar_table') return 'calendar_events';
  return null;
}

function parseExplicitScope(prompt, selection = {}) {
  const p = String(prompt || '');
  const rangeMatch = p.match(/(?:verses?|shlokas?|slokas?|mantras?|blocks?|steps?)\s+(\d+)\s*(?:to|-|–|through)\s*(\d+)/i);
  const explicitRange = rangeMatch
    ? { startUnit: Math.max(1, Number(rangeMatch[1])), endUnit: Math.max(Number(rangeMatch[1]), Number(rangeMatch[2])) }
    : null;

  const asksAllChapters = /\b(all\s+chapters|entire\s+scripture|full\s+scripture|whole\s+scripture|this\s+scripture|from\s+all\s+chapters)\b/i.test(p);
  let singleChapterNumber = null;
  if (!asksAllChapters) {
    const chNumMatch = p.match(/\b(?:chapter|ch\.?)\s*(\d+)\b/i);
    if (chNumMatch) singleChapterNumber = Number(chNumMatch[1]);
    else if (/\bthis\s+chapter\b/i.test(p) && selection.chapterNumber) singleChapterNumber = Number(selection.chapterNumber);
  }
  return { explicitRange, singleChapterNumber, asksAllChapters };
}

async function runNaturalLanguagePrompt(store, { prompt, selection = {}, useContext = true, model }) {
  const activeSel = useContext ? (selection || {}) : {};
  const contextText = buildContextSummary(store, activeSel, prompt, { useContext });
  const focused = findMentionedScriptures(store, prompt, activeSel);
  const primaryTarget = focused[0]?.scripture || null;
  const targetCollection = detectCollectionTargetFromPrompt(prompt, activeSel);
  const effectiveContext = {
    ...activeSel,
    ...(focused[0]?.reason === 'mentioned_in_prompt' ? { scriptureId: focused[0].scripture.id } : {}),
    ...(targetCollection ? { collection: targetCollection } : {}),
  };

  const isBulkDelete = detectBulkDeleteIntent(prompt);
  const isBulk = !isBulkDelete && detectBulkGenerationIntent(prompt);
  const { explicitRange, singleChapterNumber } = parseExplicitScope(prompt, activeSel);
  let extraDirectives = '';

  if (isBulkDelete) {
    if (primaryTarget && !targetCollection) {
      const unitCol = unitTypeForEngine(primaryTarget.contentEngine);
      extraDirectives += `\nBULK DELETE DIRECTIVE (CRITICAL):
- The owner wants to DELETE multiple content items from "${primaryTarget.id}".
- DO NOT enumerate individual IDs in "deletions[]" — populate "bulkDeletes[]" instead!
- Set bulkDeletes[0] = { collection: "${unitCol}", scriptureId: "${primaryTarget.id}"${singleChapterNumber !== null ? `, chapterNumber: ${singleChapterNumber}` : ''}, reason: "..." }${singleChapterNumber === null ? ' (omit chapterNumber so ALL chapters are cleared)' : ''}.
- Keep scriptures[] and chapters[] empty unless explicitly asked to delete the scripture/chapter records themselves.`;
    } else if (targetCollection) {
      extraDirectives += `\nBULK DELETE DIRECTIVE (COLLECTION):
- Populate "bulkDeletes[]" with { collection: "${targetCollection}", filterQuery/category (or deleteAll: true ONLY if removing everything), reason: "..." }.`;
    }
  } else if (targetCollection && !primaryTarget) {
    const countMatch = prompt.match(/\b(?:add|create|generate|make|build|insert)\s+(\d+)\b/i);
    const reqCount = countMatch ? Number(countMatch[1]) : 0;
    const isUpdateAllCol = /\b(all\s+(?:the\s+)?(?:missing|existing|remaining)?\s*(?:dictionary|words?|vocab\w*|concepts?|faqs?|canon|calendar|events?|entries|items)|translate\s+(?:all|missing)|update\s+all|enrich\s+all)\b/i.test(prompt);
    if (reqCount > 12 || isUpdateAllCol) {
      extraDirectives += `\nCOLLECTION BATCH DIRECTIVE (DETECTED TARGET: "${targetCollection}"):
- Because this requests ${reqCount > 12 ? `${reqCount} items (>12)` : 'bulk translate/update across existing records'}, populate "executionPlan":
  - action: "${isUpdateAllCol ? (/\btranslate\b/i.test(prompt) ? 'bulk_translate_collection' : 'bulk_update_collection') : 'bulk_generate_collection'}"
  - collection: "${targetCollection}"
  ${reqCount > 0 ? `- count: ${reqCount}` : ''}
  - instruction: clear concise summary of the topic/language/rules
- Do NOT put sample items in "${targetCollection}[]" and leave executionPlan empty!`;
    } else {
      extraDirectives += `\nCOLLECTION OPERATION DIRECTIVE (TARGET: "${targetCollection}"):
- Emit complete multilingual records (EN + Nepali Devanagari + Hindi Devanagari + Sanskrit where applicable) directly in "${targetCollection}[]" (omit executionPlan when <=12 items).
- For updates/refinements of existing items, include their exact "id" (and matching sanskritWord/title) so existing entries update cleanly in place.`;
    }
  } else if (isBulk) {
    const scopeLines = [];
    if (singleChapterNumber !== null) {
      scopeLines.push(`- STRICT SCOPE LOCK (SINGLE CHAPTER): The owner asked ONLY for Chapter ${singleChapterNumber}. Put ONLY chapterNumber=${singleChapterNumber} in executionPlan.chapters — do NOT add other chapters!`);
    }
    if (explicitRange) {
      scopeLines.push(`- STRICT RANGE LOCK: The owner asked specifically for units ${explicitRange.startUnit} to ${explicitRange.endUnit}. Set startUnit=${explicitRange.startUnit} and endUnit=${explicitRange.endUnit} — do NOT expand beyond ${explicitRange.endUnit}!`);
    }
    if (!singleChapterNumber && !explicitRange) {
      scopeLines.push(`- FULL SCRIPTURE SCOPE: Populate executionPlan.chapters with EVERY target chapter and its TRUE, COMPLETE startUnit..endUnit range (e.g. 1..18 for Isha Upanishad, 1..47 for Gita Ch 1, 1..68 for Atmabodha, or 8..15 units per chapter for narrative/Puranic texts — NEVER artificially cap at 5!).`);
    }
    extraDirectives += `\nEXECUTION DIRECTIVE (BULK / FULL-GENERATION DETECTED):
- You MUST populate "executionPlan" so the Studio chunked batch engine executes this cleanly in batches of 5.
${scopeLines.join('\n')}
- If the target scripture already has some units and the owner did not ask to overwrite them, use action="fill_missing_verses" so existing units are kept and ALL missing ones in the requested range are generated.
- If creating a new scripture or missing chapters, include the scripture in "scriptures[]" and chapter outlines in "chapters[]".
- Do NOT dump 2-5 sample verses into verses[] and leave executionPlan empty!${primaryTarget ? `\n- Primary resolved target scripture: id="${primaryTarget.id}" ("${primaryTarget.titleEnglish}", engine=${primaryTarget.contentEngine}, existing chapters=${primaryTarget.chapters.length}).` : ''}`;
  }

  const fullPrompt = `${useContext ? 'WORKSPACE CONTEXT:' : 'GLOBAL DATABASE CATALOG (Context-free mode):'}
${contextText}

OWNER INSTRUCTION:
${prompt}
${extraDirectives}

Compile either an informative read-only analysis in "queryAnswer" (if the owner is asking a question/audit without modifying data) OR the exact structured JSON database command (changeset + deletions + bulkDeletes + executionPlan if bulk) across English, Nepali, Hindi, and Sanskrit.`;

  const raw = await callGeminiStructured({ prompt: fullPrompt, modelOverride: model });
  const normalized = normalizeAiChangeset(raw, effectiveContext, store);
  const plan = normalized.executionPlan;
  if (plan && plan.kind !== 'collection' && (explicitRange || singleChapterNumber !== null)) {
    const plannedScripture = store.getScripture(plan.scriptureId || primaryTarget?.id);
    let chapters = Array.isArray(plan.chapters) ? plan.chapters : [];
    const targetChapter = singleChapterNumber !== null
      ? singleChapterNumber
      : (explicitRange && activeSel.chapterNumber ? Number(activeSel.chapterNumber) : null);

    if (targetChapter !== null) {
      chapters = chapters.filter(c => Number(c.chapterNumber) === targetChapter);
      if (!chapters.length) {
        const existingChapter = plannedScripture?.chapters?.find(c => Number(c.chapterNumber) === targetChapter);
        chapters = [{
          chapterNumber: targetChapter,
          chapterTitle: existingChapter?.titleEnglish || `Chapter ${targetChapter}`,
          startUnit: 1,
          endUnit: 1,
        }];
      }
    }
    if (explicitRange) {
      chapters = chapters.map(c => ({
        ...c,
        startUnit: explicitRange.startUnit,
        endUnit: explicitRange.endUnit,
      }));
    }

    const unitType = plan.unitType || unitTypeForEngine(plannedScripture?.contentEngine);
    let totalPlannedUnits = 0;
    let skippedUnits = 0;
    for (const chapter of chapters) {
      const existing = new Set(getExistingUnitNumbers(store, plan.scriptureId, chapter.chapterNumber, unitType));
      let pending = 0;
      for (let n = chapter.startUnit; n <= chapter.endUnit; n++) {
        if (plan.action === 'fill_missing_verses' && existing.has(n)) skippedUnits++;
        else pending++;
      }
      chapter.existingCount = existing.size;
      chapter.pendingCount = pending;
      totalPlannedUnits += plan.action === 'translate_existing' || plan.action === 'bulk_update_existing'
        ? existing.size
        : pending;
    }
    plan.chapters = chapters;
    plan.totalPlannedUnits = totalPlannedUnits;
    plan.existingUnitsSkipped = skippedUnits;
    plan.estimatedBatches = Math.max(1, Math.ceil(totalPlannedUnits / (plan.batchSize || 5)));
  }
  const mutationRequested = isBulk || isBulkDelete || hasExplicitDatabaseMutationIntent(prompt);
  if (!mutationRequested) {
    // Read-only answers must never surface a model-hallucinated plan or
    // changeset that could be mistaken for an executable DB command.
    normalized.executionPlan = null;
    normalized.suggestedMultiChapterJob = null;
    normalized.commandSummary = '';
    for (const key of Object.keys(normalized.changeset)) normalized.changeset[key] = [];
  }
  return normalized;
}

async function runSourceTextImport(store, {
  sourceText,
  instruction,
  scriptureId,
  chapterNumber,
  startVerseNumber = 1,
  targetType = 'auto',
  updateMode = 'preserve_upsert',
  languages = ['en', 'ne', 'hi', 'sa'],
  model,
}) {
  const text = String(sourceText || '').replace(/\r\n/g, '\n').trim();
  if (!text) throw new Error('Paste the authentic source text first.');

  const targetLangs = Array.isArray(languages) && languages.length ? languages : ['en', 'ne', 'hi', 'sa'];
  const langRule = `Target output languages: ${targetLangs.map(l => l.toUpperCase()).join(', ')}.`;

  // Flexible Knowledge / Calendar extraction from any source text (supports chunked bulk lists!)
  if (['dictionary', 'concepts', 'faqs', 'canon', 'calendar_events'].includes(targetType)) {
    const existingSamples = (store.data[targetType] || [])
      .slice(0, 60)
      .map(r => `${r.id}: ${r.sanskritWord || r.titleEnglish || r.titleEn || r.questionEnglish || r.nameEnglish || ''}`)
      .join(', ');
    const linesOrBlocks = text.split(/\n\s*\n+/).length > 1
      ? text.split(/\n\s*\n+/).map(s => s.trim()).filter(Boolean)
      : text.split('\n').map(s => s.trim()).filter(Boolean);
    const shouldChunk = linesOrBlocks.length > 12;
    const chunks = shouldChunk ? chunkArray(linesOrBlocks, 10) : [linesOrBlocks];

    const combined = {
      reply: '',
      queryAnswer: '',
      commandSummary: '',
      accuracyNote: 'Extracted cleanly from your source text across requested languages.',
      executionPlan: null,
      suggestedMultiChapterJob: null,
      changeset: { categories: [], scriptures: [], chapters: [], verses: [], reading_blocks: [], vidhi_steps: [], dictionary: [], concepts: [], faqs: [], canon: [], calendar_events: [], deletions: [], bulkDeletes: [] },
    };

    for (const slice of chunks) {
      const sliceText = slice.join('\n\n');
      const knowledgePrompt = `TASK: Parse / extract / update "${targetType}" records from the owner's pasted SOURCE TEXT.
MODE: ${updateMode === 'update_existing_only' ? 'Match & update existing records where possible' : 'Create or update matching records cleanly across ALL requested languages (EN, NE, HI, SA)'}.
${langRule}
EXISTING ${targetType.toUpperCase()} IDS (sample): ${existingSamples || '(none)'}
EXISTING SCRIPTURES: ${store.data.scriptures.map(s => `${s.id} ("${s.titleEnglish}")`).join(', ')}
${instruction ? `EXTRA INSTRUCTION: ${instruction}` : ''}

SOURCE TEXT TO PROCESS:
${sliceText}

Return structured records in the "${targetType}[]" array of the changeset (leave other mutation arrays empty).`;

      const raw = await callGeminiStructured({ prompt: knowledgePrompt, modelOverride: model });
      const norm = normalizeAiChangeset(raw, {}, store);
      combined.changeset[targetType].push(...(norm.changeset[targetType] || []));
    }

    const count = combined.changeset[targetType].length;
    combined.commandSummary = `SOURCE_IMPORT ${count} ${targetType} item(s)`;
    combined.reply = `Parsed ${count} ${targetType} record(s) from your source text. Review below and click Apply.`;
    return combined;
  }

  // Scripture-scoped source text import / update
  const sc = store.getScripture(scriptureId);
  if (!sc) throw new Error('Select a target scripture first.');
  const chNum = Number(chapterNumber) || 1;
  const effectiveTarget = targetType && targetType !== 'auto'
    ? targetType
    : (sc.contentEngine === 'DIRECT_READING'
      ? 'reading_blocks'
      : sc.contentEngine === 'RITUAL_VIDHI'
        ? 'vidhi_steps'
        : 'verses');

  // Direct full chapter body mode (for Katha / Direct Reading chapters)
  if (effectiveTarget === 'chapter_body') {
    const ch = store.data.chapters.find(c => c.scriptureId === sc.id && c.chapterNumber === chNum);
    const chPrompt = `TARGET CHAPTER FOR BOOK BODY UPDATE: scriptureId="${sc.id}" ("${sc.titleEnglish}"), chapterNumber=${chNum}, id="${ch?.id || `${sc.id}_ch${chNum}`}".
${ch ? `EXISTING CHAPTER SUMMARY/TITLES: title="${ch.titleEnglish}", titles=${JSON.stringify(ch.titles || {})}` : ''}
${langRule}
MODE: ${updateMode}.
STRICT CROSS-LANGUAGE & VERBATIM RULES:
1. Preserve the pasted source text faithfully in its native language tab, wrapped cleanly with <heading>, <shloka>, <mantra>, <dialogue>, <quote>, and <note> tags.
2. Keep every <shloka>...</shloka> and <mantra>...</mantra> verbatim in Devanagari across ALL requested language tabs — NEVER transliterate or alter any Sanskrit verse between languages.
3. For every other requested language in chapters[0].chapterBody, translate AS IT IS paragraph-for-paragraph and tag-for-tag (exact same paragraph count, heading order, dialogues, and reflections — NEVER invent different paragraphs or content per language).
${instruction ? `EXTRA INSTRUCTION: ${instruction}` : ''}

SOURCE TEXT:
${text}`;

    const raw = await callGeminiStructured({ prompt: chPrompt, modelOverride: model });
    const norm = normalizeAiChangeset(raw, { scriptureId: sc.id, chapterNumber: chNum }, store);
    if (norm.changeset.chapters.length) {
      norm.changeset.chapters[0].replaceChapterBody = false;
    }
    norm.commandSummary = norm.commandSummary || `SOURCE_UPDATE chapterBody ${sc.id} Ch ${chNum}`;
    norm.reply = norm.reply || `Prepared chapter body update for ${sc.titleEnglish} Chapter ${chNum}. Review and click Apply.`;
    return norm;
  }

  let blocks = text.split(/\n\s*\n+/).map(s => s.trim()).filter(Boolean);
  if (blocks.length === 1 && /॥[०-९0-9.\s]+॥/.test(blocks[0])) {
    blocks = blocks[0].split(/(?<=॥[०-९0-9.\s]+॥)\s*/).map(s => s.trim()).filter(Boolean);
  }

  const combined = {
    reply: '',
    queryAnswer: '',
    commandSummary: `SOURCE_${updateMode === 'update_existing_only' ? 'UPDATE' : 'IMPORT'} ${blocks.length} ${effectiveTarget} unit(s) into ${sc.id} Ch ${chNum}`,
    accuracyNote: 'All source text was preserved verbatim and updated/enriched across the selected languages.',
    executionPlan: null,
    suggestedMultiChapterJob: null,
    changeset: { categories: [], scriptures: [], chapters: [], verses: [], reading_blocks: [], vidhi_steps: [], dictionary: [], concepts: [], faqs: [], canon: [], calendar_events: [], deletions: [], bulkDeletes: [] },
  };

  // Look up existing units in this chapter so update_existing_only / preserve_upsert can match IDs cleanly
  const existingUnits = effectiveTarget === 'reading_blocks'
    ? store.data.reading_blocks.filter(b => b.scriptureId === sc.id && (b.chapterNumber || 1) === chNum)
    : effectiveTarget === 'vidhi_steps'
      ? store.data.vidhi_steps.filter(st => st.scriptureId === sc.id && (st.chapterNumber || 1) === chNum)
      : store.data.verses.filter(v => v.scriptureId === sc.id && v.chapterNumber === chNum);

  let nextUnit = Number(startVerseNumber) || 1;
  const chunkSize = 5;
  for (let i = 0; i < blocks.length; i += chunkSize) {
    const slice = blocks.slice(i, i + chunkSize);
    const matchingExisting = existingUnits
      .filter(u => {
        const n = u.verseNumber || u.blockNumber || u.stepNumber || 0;
        return n >= nextUnit && n < nextUnit + slice.length;
      })
      .map(u => ({
        id: u.id,
        num: u.verseNumber || u.blockNumber || u.stepNumber,
        preview: (u.sanskritVerse || u.primaryText || u.titleTranslations?.en || '').slice(0, 80),
      }));

    const existingHint = matchingExisting.length
      ? `\nEXISTING MATCHING RECORDS IN THIS RANGE (reuse exact 'id' when updating): ${JSON.stringify(matchingExisting)}`
      : '';
    const modeNote = updateMode === 'update_existing_only'
      ? 'UPDATE EXISTING ONLY: Match each source block to its existing slot/verse number and update its text & translations without inventing extra verses. Translate verbatim content identically across EN/NE/HI.'
      : updateMode === 'translate_or_clean'
        ? 'TRANSLATE & ENRICH: Preserve source text verbatim and fill ONLY faithful 1-to-1 translations across requested target languages without altering meaning.'
        : 'PRESERVE VERBATIM & UPSERT: Keep pasted source text verbatim and translate the EXACT SAME meaning and structure across every requested language (never diverge across EN/NE/HI).';

    let chunkPrompt = '';
    if (effectiveTarget === 'reading_blocks') {
      chunkPrompt = `TARGET DIRECT-READING SCRIPTURE: id="${sc.id}", title="${sc.titleEnglish}" (${sc.titleSanskrit}), Chapter ${chNum}.
Start numbering reading_blocks from blockNumber=${nextUnit}. ${modeNote} ${langRule}${existingHint}
EXTRA INSTRUCTION: ${instruction || 'Preserve pasted paragraphs verbatim in primaryText and populate contentTranslations & vedanticExplanation.'}

AUTHENTIC SOURCE PARAGRAPHS (${slice.length} block(s)):
${slice.map((b, idx) => `--- Block ${idx + 1} ---\n${b}`).join('\n\n')}`;
    } else if (effectiveTarget === 'vidhi_steps') {
      chunkPrompt = `TARGET RITUAL VIDHI GUIDE: id="${sc.id}", title="${sc.titleEnglish}" (${sc.titleSanskrit}), Chapter ${chNum}.
Start numbering vidhi_steps from stepNumber=${nextUnit}. ${modeNote} ${langRule}${existingHint}
EXTRA INSTRUCTION: ${instruction || 'Preserve pasted instructions/mantras verbatim and fill titleTranslations, instructionTranslations, mantraTransliteration, and vedanticSymbolism.'}

AUTHENTIC SOURCE STEPS (${slice.length} step(s)):
${slice.map((b, idx) => `--- Step ${idx + 1} ---\n${b}`).join('\n\n')}`;
    } else {
      chunkPrompt = `TARGET SCRIPTURE: id="${sc.id}", title="${sc.titleEnglish}" (${sc.titleSanskrit}), Chapter ${chNum}.
Start numbering verses from verseNumber=${nextUnit} (if source text explicitly includes verse numbers like "|| 5 ||", honor those verse numbers). ${modeNote} ${langRule}${existingHint}
EXTRA INSTRUCTION: ${instruction || 'Preserve every original Devanagari shloka verbatim. Generate IAST transliteration, anvaya, wordBreakdown, meaning, commentary, and contemplation across requested languages.'}

AUTHENTIC SOURCE TEXT (${slice.length} verse block(s)):
${slice.map((b, idx) => `--- Block ${idx + 1} ---\n${b}`).join('\n\n')}`;
    }

    const raw = await callGeminiStructured({ prompt: chunkPrompt, modelOverride: model });
    const norm = normalizeAiChangeset(raw, { scriptureId: sc.id, chapterNumber: chNum }, store);
    combined.changeset.verses.push(...norm.changeset.verses);
    combined.changeset.reading_blocks.push(...norm.changeset.reading_blocks);
    combined.changeset.vidhi_steps.push(...norm.changeset.vidhi_steps);
    nextUnit += Math.max(norm.changeset.verses.length || norm.changeset.reading_blocks.length || norm.changeset.vidhi_steps.length, slice.length);
  }

  const totalParsed = combined.changeset.verses.length + combined.changeset.reading_blocks.length + combined.changeset.vidhi_steps.length;
  combined.reply = `Processed ${totalParsed} authentic ${effectiveTarget} unit(s) for ${sc.titleEnglish} Chapter ${chNum} (${targetLangs.map(l => l.toUpperCase()).join(' · ')}). Review below and click Apply.`;
  return combined;
}

// ---- Chunked Autonomous Full-Scripture / Collection Batch Database Executor ----
const jobs = new Map();

function trimOldJobs() {
  if (jobs.size <= 30) return;
  const sorted = [...jobs.values()].sort((a, b) => (a.createdAt || 0) - (b.createdAt || 0));
  for (const j of sorted) {
    if (jobs.size <= 25) break;
    if (!['running', 'paused'].includes(j.status)) jobs.delete(j.id);
  }
}

function getJob(jobId) {
  return jobs.get(jobId) || null;
}

function listJobs() {
  return [...jobs.values()]
    .sort((a, b) => (b.createdAt || 0) - (a.createdAt || 0))
    .map(j => ({
      id: j.id,
      kind: j.kind || 'batch',
      pipelineType: j.pipelineType || j.type,
      type: j.type,
      unitType: j.unitType,
      collection: j.collection || null,
      scriptureId: j.scriptureId || null,
      scriptureTitle: j.scriptureTitle || 'AI Job',
      status: j.status,
      cancelled: Boolean(j.cancelled),
      paused: Boolean(j.paused),
      concurrency: j.concurrency || 1,
      totalSteps: j.totalSteps || 0,
      completedSteps: j.completedSteps || 0,
      failedSteps: j.failedSteps || 0,
      totalPlannedUnits: j.totalPlannedUnits || 0,
      versesGenerated: j.versesGenerated || 0,
      appliedCount: j.appliedCount || 0,
      currentLabel: j.currentLabel || '',
      activeWorkers: j.activeWorkers || [],
      stages: j.stages || [],
      batches: j.batches || [],
      logs: (j.logs || []).slice(-40),
      error: j.error || null,
      createdAt: j.createdAt || Date.now(),
      updatedAt: j.updatedAt || Date.now(),
      canRetry: Boolean(j.optionsSnapshot) && ['stopped', 'cancelled', 'failed', 'completed_with_errors'].includes(j.status),
    }));
}

function cancelJob(jobId) {
  const job = jobs.get(jobId);
  if (job && ['running', 'paused'].includes(job.status)) {
    job.cancelled = true;
    job.paused = false;
    job.status = 'stopped';
    job.currentLabel = 'Stopped by user';
    job.activeWorkers = [];
    job.updatedAt = Date.now();
    for (const b of job.batches || []) {
      if (b.status === 'queued' || b.status === 'running') b.status = 'stopped';
    }
    for (const st of job.stages || []) {
      if (st.status === 'running') st.status = 'stopped';
    }
    job.logs.push('⏹ Stopped by user. Already-saved batches remain safely stored.');
  }
  return job;
}

function pauseJob(jobId) {
  const job = jobs.get(jobId);
  if (job && job.status === 'running') {
    job.paused = true;
    job.status = 'paused';
    job.currentLabel = 'Paused by user';
    job.updatedAt = Date.now();
    job.logs.push('⏸ Paused by user (in-flight workers will finish their current batch).');
  }
  return job;
}

function resumeJob(jobId) {
  const job = jobs.get(jobId);
  if (job && job.status === 'paused' && !job.cancelled) {
    job.paused = false;
    job.status = 'running';
    job.currentLabel = 'Resuming batches...';
    job.updatedAt = Date.now();
    job.logs.push('▶ Resumed by user.');
  }
  return job;
}

function retryJob(store, jobId) {
  const prev = jobs.get(jobId);
  if (!prev) {
    const err = new Error('Job not found to retry.');
    err.status = 404;
    throw err;
  }
  if (!prev.optionsSnapshot) {
    throw new Error('This job does not support automatic retry.');
  }
  const snap = structuredClone(prev.optionsSnapshot);
  if (prev.kind === 'agent_pipeline') {
    if (snap.pipelineType === 'full_scripture' && prev.scriptureId && store.getScripture(prev.scriptureId)) {
      snap.pipelineType = 'scripture_complete';
      snap.scriptureId = prev.scriptureId;
      snap.stages = {
        metadata: false,
        outlines: (store.getScripture(prev.scriptureId)?.chapters || []).length === 0,
        content: true,
        wordBreakdown: Boolean(snap.stages?.wordBreakdown),
        translateMissing: Boolean(snap.stages?.translateMissing),
      };
      snap.contentMode = snap.contentMode === 'chapter_body' ? 'chapter_body' : 'fill_missing';
    } else if (snap.pipelineType === 'scripture_complete') {
      if (snap.contentMode === 'overwrite') snap.contentMode = 'fill_missing';
    }
    return startAgentPipelineJob(store, snap);
  }
  if (prev.kind === 'collection') {
    return startCollectionBatchJob(store, snap);
  }
  return startMultiChapterJob(store, {
    ...snap,
    action: snap.action === 'generate_verses' ? 'fill_missing_verses' : snap.action,
    skipExisting: snap.action === 'generate_verses' ? true : snap.skipExisting,
  });
}

async function waitWhilePaused(job) {
  while (job.paused && !job.cancelled) {
    await sleep(300);
  }
}

function isQuotaErrorMessage(msg) {
  return /429|RESOURCE_EXHAUSTED|rate.?limit|quota/i.test(String(msg || ''));
}

async function runParallelBatchQueue(job, items, concurrency, workerFn) {
  const workers = Math.max(1, Math.min(4, Number(concurrency) || 1));
  let cursor = 0;
  let hardAbortErr = null;

  const runWorker = async workerNum => {
    while (true) {
      await waitWhilePaused(job);
      if (job.cancelled || hardAbortErr) break;
      const idx = cursor++;
      if (idx >= items.length) break;
      const item = items[idx];
      const batchRec = item.batchRecord;
      const t0 = Date.now();
      if (batchRec) {
        batchRec.status = 'running';
        batchRec.worker = workerNum;
      }
      const wLabel = batchRec?.label || `Batch ${idx + 1}`;
      job.activeWorkers = [...new Set([...(job.activeWorkers || []), wLabel])];
      job.currentLabel = workers > 1
        ? `Running ${job.activeWorkers.length} parallel worker(s): ${wLabel}`
        : wLabel;
      job.updatedAt = Date.now();
      try {
        const count = await workerFn(item, idx, workerNum);
        if (batchRec) {
          batchRec.status = 'done';
          batchRec.count = Number(count) || 0;
          batchRec.durationMs = Date.now() - t0;
        }
        job.completedSteps++;
      } catch (err) {
        const msg = String(err?.message || err);
        if (batchRec) {
          batchRec.status = 'failed';
          batchRec.error = msg;
          batchRec.durationMs = Date.now() - t0;
        }
        job.failedSteps = (job.failedSteps || 0) + 1;
        job.logs.push(`✗ ${wLabel} failed: ${msg}`);
        if (isQuotaErrorMessage(msg)) {
          hardAbortErr = err;
        }
      } finally {
        job.activeWorkers = (job.activeWorkers || []).filter(x => x !== wLabel);
        job.updatedAt = Date.now();
      }
      if (!job.cancelled && !hardAbortErr && cursor < items.length) {
        await sleep(workers > 1 ? 250 : 400);
      }
    }
  };

  await Promise.all(Array.from({ length: Math.min(workers, Math.max(1, items.length)) }, (_, i) => runWorker(i + 1)));
  if (hardAbortErr) throw hardAbortErr;
}

function chunkArray(arr, size) {
  const chunks = [];
  const step = Math.max(1, Number(size) || 5);
  for (let i = 0; i < arr.length; i += step) {
    chunks.push(arr.slice(i, i + step));
  }
  return chunks;
}

function startCollectionBatchJob(store, options = {}) {
  const col = options.collection;
  const rawAction = String(options.action || options.type || 'bulk_generate_collection').toLowerCase();
  const isTranslate = rawAction === 'bulk_translate_collection';
  const isUpdate = rawAction === 'bulk_update_collection' || isTranslate;
  const batchSize = Math.min(10, Math.max(2, Number(options.batchSize) || (col === 'concepts' ? 5 : 8)));
  const filterQ = String(options.filterQuery || '').trim().toLowerCase();
  const missingLang = String(options.missingLang || 'ne').toLowerCase();
  const instruction = String(options.instruction || '').trim();
  const autoApplyPerBatch = options.autoApplyPerBatch !== false;
  const model = options.model;

  let tasks = [];
  let totalPlannedUnits = 0;

  if (isUpdate) {
    const existingRows = (store.data[col] || []).filter(r => {
      if (filterQ && !JSON.stringify(r).toLowerCase().includes(filterQ)) return false;
      if (isTranslate) {
        if (missingLang === 'ne') return !(r.translations?.ne?.literalMeaning || r.translations?.ne?.coreDefinition || r.questionNepali || r.translations?.ne?.briefTheme || r.titleNe);
        if (missingLang === 'hi') return !(r.translations?.hi?.literalMeaning || r.translations?.hi?.coreDefinition || r.questionHindi || r.translations?.hi?.briefTheme || r.titleHi);
      }
      return true;
    });
    if (!existingRows.length) {
      throw new Error(`No matching ${col} items need ${isTranslate ? 'translation' : 'updating'}!`);
    }
    const chunks = chunkArray(existingRows, batchSize);
    tasks = chunks.map((items, idx) => ({ mode: isTranslate ? 'translate' : 'update', items, batchNum: idx + 1 }));
    totalPlannedUnits = existingRows.length;
  } else {
    const count = Math.min(200, Math.max(1, Number(options.count) || 15));
    let remaining = count;
    let bIdx = 1;
    while (remaining > 0) {
      const n = Math.min(batchSize, remaining);
      tasks.push({ mode: 'generate', count: n, batchNum: bIdx++ });
      remaining -= n;
    }
    totalPlannedUnits = count;
  }

  const labelTitle = col.charAt(0).toUpperCase() + col.slice(1).replace(/_/g, ' ');
  const concurrency = Math.max(1, Math.min(4, Number(options.concurrency) || 1));
  const jobId = randomUUID();
  const batches = tasks.map((t, idx) => ({
    id: `b_${idx + 1}`,
    stage: 'collection',
    label: `${labelTitle} Batch ${idx + 1}/${tasks.length}`,
    status: 'queued',
    count: 0,
    error: null,
    durationMs: 0,
  }));
  const stages = [
    { id: 'collection', title: `${isTranslate ? 'Translate' : isUpdate ? 'Enrich' : 'Generate'} ${labelTitle}`, status: 'running', totalBatches: tasks.length, doneBatches: 0 },
  ];
  const job = {
    id: jobId,
    kind: 'collection',
    pipelineType: rawAction,
    collection: col,
    type: rawAction,
    unitType: col,
    scriptureId: null,
    scriptureTitle: labelTitle,
    status: 'running',
    cancelled: false,
    paused: false,
    concurrency,
    autoApplyPerBatch: Boolean(autoApplyPerBatch),
    totalSteps: tasks.length,
    completedSteps: 0,
    failedSteps: 0,
    totalPlannedUnits,
    skippedUnits: 0,
    versesGenerated: 0,
    appliedCount: 0,
    currentLabel: `Preparing ${labelTitle} batches...`,
    activeWorkers: [],
    stages,
    batches,
    createdAt: Date.now(),
    updatedAt: Date.now(),
    optionsSnapshot: { ...options, collection: col, action: rawAction, concurrency },
    logs: [`Started ${rawAction} on ${labelTitle}: ${totalPlannedUnits} item(s) across ${tasks.length} batch(es) (${concurrency}x worker${concurrency > 1 ? 's' : ''}).`],
    result: {
      reply: '',
      commandSummary: `EXECUTE_BATCH ${rawAction} ${col} (${totalPlannedUnits} items)`,
      accuracyNote: 'Processed in batches across English, Nepali, and Hindi. Undo backup created safely.',
      executionPlan: null,
      changeset: {
        categories: [], scriptures: [], chapters: [], verses: [],
        reading_blocks: [], vidhi_steps: [], dictionary: [], concepts: [], faqs: [], canon: [], calendar_events: [], deletions: [], bulkDeletes: [],
      },
    },
    error: null,
  };
  jobs.set(jobId, job);
  trimOldJobs();

  (async () => {
    let createdInitialBackup = false;
    const seenKeys = new Set(
      (store.data[col] || []).map(r => cleanStr(r.sanskritWord || r.titleEnglish || r.questionEnglish || r.nameEnglish || r.titleEn || r.id).toLowerCase())
    );

    try {
      const queueItems = tasks.map((task, idx) => ({ task, batchRecord: batches[idx] }));
      await runParallelBatchQueue(job, queueItems, concurrency, async ({ task }, tIdx) => {
        job.logs.push(`Batch ${tIdx + 1}/${tasks.length}...`);
        let prompt = '';
        if (task.mode === 'generate') {
          const excludeSample = [...seenKeys].slice(-120).join(', ');
          prompt = `TASK: Generate EXACTLY ${task.count} NEW authentic ${col} records across English, Nepali (Devanagari), Hindi (Devanagari), and Sanskrit.
Every record's English, Nepali, and Hindi fields MUST express the EXACT same meaning, title, and explanation translated faithfully as it is (never diverge across languages).
${instruction ? `TOPIC / OWNER INSTRUCTION: ${instruction}` : ''}
DO NOT DUPLICATE ANY EXISTING ENTRIES (already in DB): ${excludeSample || '(none)'}
Return EXACTLY ${task.count} distinct items inside "${col}[]" and leave executionPlan empty.`;
        } else {
          prompt = `TASK: ${task.mode === 'translate' ? 'Translate & fill missing Nepali (ne), Hindi (hi), and English (en) fields AS IT IS (exact same meaning across languages) for' : 'Update & enrich with strict EN/NE/HI equivalence for'} these EXACT existing ${col} records.
KEEP EVERY record's exact "id" (and primary sanskritWord/title) INTACT.
${instruction ? `OWNER INSTRUCTION: ${instruction}` : ''}
RECORDS TO PROCESS (${task.items.length}):
${JSON.stringify(task.items)}
Return the updated records inside "${col}[]" and leave executionPlan empty.`;
        }

        const raw = await callGeminiStructured({ prompt, modelOverride: model });
        const norm = normalizeAiChangeset(raw, {}, store);
        let items = norm.changeset[col] || [];
        if (task.mode === 'generate') {
          items = items.filter(it => {
            const k = cleanStr(it.sanskritWord || it.titleEnglish || it.questionEnglish || it.nameEnglish || it.titleEn).toLowerCase();
            if (!k || seenKeys.has(k)) return false;
            seenKeys.add(k);
            return true;
          });
        }

        if (items.length) {
          job.result.changeset[col].push(...items);
          job.versesGenerated += items.length;
          if (job.autoApplyPerBatch) {
            if (!createdInitialBackup) {
              store.createBackup(`ai_batch_${col}`);
              createdInitialBackup = true;
            }
            store.applyChangeset({ [col]: items }, `ai_batch_${col}`, { skipBackup: true });
            job.appliedCount += items.length;
          }
          job.logs.push(`✓ Batch ${tIdx + 1}: ${items.length} ${col} item(s) saved.`);
        } else {
          job.logs.push(`⚠ Batch ${tIdx + 1}: returned 0 new items.`);
        }
        stages[0].doneBatches++;
        return items.length;
      });

      if (!job.cancelled) {
        stages[0].status = job.failedSteps ? 'completed_with_errors' : 'done';
        job.status = job.failedSteps ? 'completed_with_errors' : 'completed';
        job.currentLabel = job.failedSteps ? `Done with ${job.failedSteps} failed batch(es)` : 'Completed!';
        job.result.reply = job.autoApplyPerBatch
          ? `Completed! Saved ${job.appliedCount} ${labelTitle} item(s) across ${job.completedSteps} batch(es).`
          : `Completed! Prepared ${job.versesGenerated} ${labelTitle} item(s). Click "Apply to Studio" to save.`;
      } else {
        stages[0].status = 'stopped';
        job.status = 'stopped';
        job.result.reply = `Stopped after ${job.completedSteps}/${job.totalSteps} batches (${job.appliedCount} saved).`;
      }
      job.updatedAt = Date.now();
    } catch (err) {
      stages[0].status = 'failed';
      job.status = 'failed';
      job.error = err.message;
      job.currentLabel = 'Failed';
      job.updatedAt = Date.now();
      job.logs.push(`Error: ${err.message}`);
    }
  })();

  return job;
}

function buildChapterSpecs(sc, options = {}) {
  if (Array.isArray(options.chapters) && options.chapters.length) {
    return options.chapters.map(c => ({
      chapterNumber: Math.max(1, Number(c.chapterNumber) || 1),
      chapterTitle: String(c.chapterTitle || c.titleEnglish || '').trim(),
      startUnit: Math.max(1, Number(c.startUnit ?? 1) || 1),
      endUnit: Math.min(500, Math.max(1, Number(c.endUnit ?? options.versesPerChapter ?? 10) || 10)),
    }));
  }
  const targetChapters = Array.isArray(options.chapterNumbers) && options.chapterNumbers.length
    ? sc.chapters.filter(c => options.chapterNumbers.includes(c.chapterNumber))
    : sc.chapters;
  const countsMap = options.unitCountsByChapter || {};
  const fallbackCount = Number(options.versesPerChapter) > 0
    ? Math.min(300, Number(options.versesPerChapter))
    : (options.unitType === 'reading_blocks' ? 8 : 10);
  return targetChapters.map(c => {
    const mapped = Number(countsMap[c.chapterNumber] ?? countsMap[String(c.chapterNumber)] ?? c.estimatedUnits);
    const endUnit = Number.isFinite(mapped) && mapped >= 1 ? Math.min(500, Math.round(mapped)) : fallbackCount;
    return {
      chapterNumber: c.chapterNumber,
      chapterTitle: c.titleEnglish,
      startUnit: 1,
      endUnit,
    };
  });
}

function buildBatchTasks(store, sc, options = {}) {
  const unitType = ['verses', 'reading_blocks', 'vidhi_steps'].includes(options.unitType)
    ? options.unitType
    : unitTypeForEngine(sc.contentEngine);
  const rawAction = String(options.action || options.type || 'generate_verses').trim().toLowerCase();
  const isExistingMode = ['translate_existing', 'translate_chapters', 'bulk_update_existing'].includes(rawAction);
  const skipExisting = rawAction === 'fill_missing_verses' || Boolean(options.skipExisting);
  const batchSize = Math.min(8, Math.max(1, Number(options.batchSize) || (unitType === 'verses' ? 5 : 6)));

  const chapterSpecs = buildChapterSpecs(sc, { ...options, unitType });

  const tasks = [];
  let totalPlannedUnits = 0;
  let skippedUnits = 0;

  for (const spec of chapterSpecs) {
    const chNum = spec.chapterNumber;
    let ch = sc.chapters.find(c => c.chapterNumber === chNum);
    if (!ch) {
      ch = store.upsertChapter({
        scriptureId: sc.id,
        chapterNumber: chNum,
        titleEnglish: spec.chapterTitle || `Chapter ${chNum}`,
      });
    }
    const fullCh = store.getChapter(ch.id);

    if (isExistingMode) {
      const existingItems = unitType === 'reading_blocks'
        ? (fullCh?.readingBlocks || [])
        : unitType === 'vidhi_steps'
          ? (fullCh?.vidhiSteps || [])
          : (fullCh?.verses || []);
      const chunks = chunkArray(existingItems, batchSize);
      for (const items of chunks) {
        const nums = items.map(it => it.verseNumber || it.blockNumber || it.stepNumber || 1);
        totalPlannedUnits += items.length;
        tasks.push({
          mode: rawAction === 'bulk_update_existing' ? 'bulk_update_existing' : 'translate_existing',
          unitType,
          chapter: fullCh,
          numbers: nums,
          existingItems: items,
          chapterRangeEnd: existingItems.length,
        });
      }
    } else {
      const existingNums = new Set(getExistingUnitNumbers(store, sc.id, chNum, unitType));
      const needed = [];
      for (let n = spec.startUnit; n <= spec.endUnit; n++) {
        if (skipExisting && existingNums.has(n)) {
          skippedUnits++;
        } else {
          needed.push(n);
        }
      }
      const chunks = chunkArray(needed, batchSize);
      for (const nums of chunks) {
        totalPlannedUnits += nums.length;
        tasks.push({
          mode: 'generate',
          unitType,
          chapter: fullCh,
          numbers: nums,
          chapterRangeEnd: spec.endUnit,
        });
      }
    }
  }

  return { tasks, totalPlannedUnits, skippedUnits, unitType, batchSize, isExistingMode, skipExisting };
}

function buildGenerationBatchPrompt(sc, task, instruction, prevContext) {
  const ch = task.chapter;
  const nums = task.numbers;
  const rangeStr = nums.length === 1 ? `#${nums[0]}` : `#${nums[0]} to #${nums[nums.length - 1]}`;
  const exactList = nums.join(', ');
  const totalInCh = task.chapterRangeEnd || nums[nums.length - 1];

  if (task.mode === 'translate_existing' || task.mode === 'bulk_update_existing') {
    const verb = task.mode === 'bulk_update_existing'
      ? `Apply this update instruction identically across languages to these existing ${task.unitType}`
      : `Translate these existing ${task.unitType} faithfully AS THEY ARE across English (en), Nepali (ne), and Hindi (hi) (exact same meaning, sentences, and sequence in every language — never diverge or invent extra text)`;
    if (task.unitType === 'reading_blocks') {
      return `${verb} of "${sc.titleEnglish}" Chapter ${ch.chapterNumber} ("${ch.titleEnglish}").
KEEP every 'id', 'scriptureId', 'chapterNumber', 'blockNumber', and 'primaryText' intact.
Populate contentTranslations (en, ne, hi) as exact 1-to-1 faithful translations of primaryText (and vedanticExplanation in en, ne, hi with identical meaning across all 3 languages).
${instruction ? `OWNER INSTRUCTION: ${instruction}` : ''}
BLOCKS:
${JSON.stringify(task.existingItems)}`;
    }
    if (task.unitType === 'vidhi_steps') {
      return `${verb} of "${sc.titleEnglish}" Chapter ${ch.chapterNumber} ("${ch.titleEnglish}").
KEEP every 'id', 'scriptureId', 'chapterNumber', 'stepNumber' intact.
Populate titleTranslations, instructionTranslations, and vedanticSymbolism in en, ne, hi as exact 1-to-1 equivalent translations across all 3 languages (keeping Devanagari mantras untouched).
${instruction ? `OWNER INSTRUCTION: ${instruction}` : ''}
STEPS:
${JSON.stringify(task.existingItems)}`;
    }
    return `${verb} of "${sc.titleEnglish}" Chapter ${ch.chapterNumber} ("${ch.titleEnglish}").
KEEP every 'id', 'scriptureId', 'chapterNumber', 'verseNumber', and 'sanskritVerse' EXACTLY UNCHANGED.
Fill exact faithful English (en), Nepali (ne), and Hindi (hi) meaning, commentary, contemplation (expressing the SAME meaning across EN, NE, and HI), anvaya, transliteration, and multilingual wordBreakdown (directMeaning, directMeaningNe, directMeaningHi matching each word cleanly).
${instruction ? `OWNER INSTRUCTION: ${instruction}` : ''}
VERSES:
${JSON.stringify(task.existingItems.map(v => ({
  id: v.id,
  scriptureId: v.scriptureId,
  chapterNumber: v.chapterNumber,
  verseNumber: v.verseNumber,
  sanskritVerse: v.sanskritVerse,
  asItIsMeaning: v.asItIsMeaning,
})))}`;
  }

  if (task.unitType === 'reading_blocks') {
    return `Generate EXACTLY ${nums.length} narrative reading_blocks (${rangeStr}, exact blockNumbers: [${exactList}] out of ${totalInCh} in this chapter) for:
Scripture: id="${sc.id}", "${sc.titleEnglish}" (${sc.titleSanskrit}), Category: ${sc.category}, Primary Language: ${sc.primaryLanguage}
Summary: ${sc.summary || ''}
Chapter ${ch.chapterNumber}: "${ch.titleEnglish}" (${ch.titleSanskrit})
Chapter Summary: ${ch.summary || ''}
${prevContext ? `CONTINUITY (Immediately preceding block): ${prevContext}` : ''}
${instruction ? `OWNER INSTRUCTION: ${instruction}` : ''}

STRICT REQUIREMENTS:
- Output EXACTLY ${nums.length} items in reading_blocks[] with blockNumber values [${exactList}] — do NOT skip any number and do NOT emit extra numbers.
- Use scriptureId="${sc.id}" and chapterNumber=${ch.chapterNumber}.
- For EVERY block include: blockType ('PROSE', 'DIALOGUE', 'EMBEDDED_SHLOKA', 'PHALASHRUTI', or 'MORAL'), primaryText, contentTranslations.ne (Nepali Devanagari), contentTranslations.hi (Hindi Devanagari), contentTranslations.en (English), and vedanticExplanation (en, ne, hi).
- CROSS-LANGUAGE PARITY RULE: contentTranslations.en, contentTranslations.ne, and contentTranslations.hi MUST be exact 1-to-1 faithful translations of primaryText (and vedanticExplanation.en/ne/hi MUST express the exact same explanation across all 3 languages). Keep embedded Sanskrit shlokas in Devanagari untouched across all languages. NEVER generate different stories/paragraphs per language.
- Leave executionPlan empty (this is already executing inside a batch).`;
  }

  if (task.unitType === 'vidhi_steps') {
    return `Generate EXACTLY ${nums.length} ritual vidhi_steps (${rangeStr}, exact stepNumbers: [${exactList}] out of ${totalInCh} in this chapter) for:
Scripture: id="${sc.id}", "${sc.titleEnglish}" (${sc.titleSanskrit}), Category: ${sc.category}
Summary: ${sc.summary || ''}
Chapter ${ch.chapterNumber}: "${ch.titleEnglish}" (${ch.titleSanskrit})
${prevContext ? `CONTINUITY (Immediately preceding step): ${prevContext}` : ''}
${instruction ? `OWNER INSTRUCTION: ${instruction}` : ''}

STRICT REQUIREMENTS:
- Output EXACTLY ${nums.length} items in vidhi_steps[] with stepNumber values [${exactList}].
- Use scriptureId="${sc.id}" and chapterNumber=${ch.chapterNumber}.
- For EVERY step include: stepType ('SAMAGRI', 'SANKALPA', 'PUJA_STEP', 'MANTRA', 'AARTI', or 'VISARJANA'), mantraSanskrit, mantraTransliteration, titleTranslations (en, ne, hi), instructionTranslations (en, ne, hi), and vedanticSymbolism (en, ne, hi).
- CROSS-LANGUAGE PARITY RULE: titleTranslations, instructionTranslations, and vedanticSymbolism in EN, NE, and HI MUST say the exact same step and instructions translated cleanly across languages without diverging.
- Leave executionPlan empty.`;
  }

  return `Generate EXACTLY ${nums.length} authentic shlokas/verses (${rangeStr}, exact verseNumbers: [${exactList}] out of ${totalInCh} in this chapter) for:
Scripture: id="${sc.id}", "${sc.titleEnglish}" (${sc.titleSanskrit}), Category: ${sc.category}
Summary: ${sc.summary || ''}
Chapter ${ch.chapterNumber}: "${ch.titleEnglish}" (${ch.titleSanskrit})
Chapter Summary: ${ch.summary || ''}
${prevContext ? `CONTINUITY (Immediately preceding verse): ${prevContext}` : ''}
${instruction ? `OWNER INSTRUCTION: ${instruction}` : ''}

STRICT REQUIREMENTS:
- Output EXACTLY ${nums.length} items in verses[] with verseNumber values [${exactList}] — do NOT skip any verse number and do NOT stop early!
- Use scriptureId="${sc.id}" and chapterNumber=${ch.chapterNumber}.
- For EVERY verse include:
  - sanskritVerse (authentic Devanagari shloka/mantra for that exact verse number)
  - transliteration (clean IAST)
  - anvaya
  - wordBreakdown (complete padaccheda word-by-word breakdown of EVERY meaningful Sanskrit word from that shloka in order, resolving sandhi cleanly, each with sanskritWord, IAST transliteration, grammaticalRole, directMeaning in English, directMeaningNe in Nepali Devanagari, and directMeaningHi in Hindi Devanagari)
  - asItIsMeaning, vedanticExplanation, contemplationQuestion (English)
  - translations.en, translations.ne (natural Nepali Devanagari — exact faithful translation matching asItIsMeaning & EN commentary/contemplation), translations.hi (natural Hindi Devanagari — exact faithful translation matching asItIsMeaning & EN commentary/contemplation)
- Leave executionPlan empty (this is already executing inside a batch).`;
}

async function executeScriptureBatchTask(store, sc, task, { job, instruction = '', model, prevContextByCh, ensureBackup }) {
  const ch = task.chapter;
  const firstN = task.numbers[0];
  const lastN = task.numbers[task.numbers.length - 1];
  const rangeLabel = firstN === lastN ? `#${firstN}` : `#${firstN}–${lastN}`;
  job.logs.push(`Running Ch ${ch.chapterNumber} ${rangeLabel} (${task.unitType})...`);

  const prevCtx = prevContextByCh.get(ch.chapterNumber) || '';
  const prompt = buildGenerationBatchPrompt(sc, task, instruction, prevCtx);
  const raw = await callGeminiStructured({ prompt, modelOverride: model });
  const norm = normalizeAiChangeset(raw, { scriptureId: sc.id, chapterNumber: ch.chapterNumber }, store);
  const requestedNumbers = new Set(task.numbers);
  let batchItems = (norm.changeset[task.unitType] || []).filter(it => {
    const n = Number(it.verseNumber || it.blockNumber || it.stepNumber);
    return requestedNumbers.has(n);
  });

  if (task.mode === 'generate' && !job.cancelled) {
    const gotNums = new Set(batchItems.map(it => Number(it.verseNumber || it.blockNumber || it.stepNumber)));
    const missingNums = task.numbers.filter(n => !gotNums.has(n));
    if (missingNums.length > 0) {
      job.logs.push(`  ↻ Retrying ${missingNums.length} omitted unit(s) in Ch ${ch.chapterNumber}: [${missingNums.join(', ')}]...`);
      const retryTask = { ...task, numbers: missingNums };
      const retryPrompt = buildGenerationBatchPrompt(sc, retryTask, instruction, prevCtx);
      try {
        const retryRaw = await callGeminiStructured({ prompt: retryPrompt, modelOverride: model });
        const retryNorm = normalizeAiChangeset(retryRaw, { scriptureId: sc.id, chapterNumber: ch.chapterNumber }, store);
        batchItems = [...batchItems, ...(retryNorm.changeset[task.unitType] || []).filter(it => {
          const n = Number(it.verseNumber || it.blockNumber || it.stepNumber);
          return requestedNumbers.has(n);
        })];
      } catch (retryErr) {
        job.logs.push(`  ⚠ Retry note: ${retryErr.message}`);
      }
    }
  }

  const deduped = [];
  const seenNums = new Set();
  for (const it of batchItems) {
    const n = Number(it.verseNumber || it.blockNumber || it.stepNumber);
    if (!requestedNumbers.has(n) || seenNums.has(n)) continue;
    seenNums.add(n);
    deduped.push(it);
  }

  if (deduped.length && deduped.length !== task.numbers.length) {
    throw new Error(`AI returned ${deduped.length}/${task.numbers.length} valid ${task.unitType} for Ch ${ch.chapterNumber} ${rangeLabel}; incomplete batch not saved.`);
  }
  if (!deduped.length) {
    throw new Error(`AI returned no valid ${task.unitType} for Ch ${ch.chapterNumber} ${rangeLabel}.`);
  }

  job.result.changeset[task.unitType].push(...deduped);
  job.versesGenerated += deduped.length;

  const lastItem = deduped[deduped.length - 1];
  const snippet = String(
    lastItem.asItIsMeaning || lastItem.primaryText || lastItem.titleTranslations?.en || lastItem.sanskritVerse || ''
  ).slice(0, 140);
  prevContextByCh.set(ch.chapterNumber, `#${lastItem.verseNumber || lastItem.blockNumber || lastItem.stepNumber}: ${snippet}`);

  if (job.autoApplyPerBatch) {
    ensureBackup();
    store.applyChangeset({ [task.unitType]: deduped }, 'ai_batch_step', { skipBackup: true });
    job.appliedCount += deduped.length;
  }
  job.logs.push(`✓ Ch ${ch.chapterNumber} ${rangeLabel}: ${deduped.length}/${task.numbers.length} saved${job.autoApplyPerBatch ? ' to Studio' : ' to preview'}.`);
  return deduped.length;
}

function startMultiChapterJob(store, options = {}) {
  const act = String(options.action || options.type || '').toLowerCase();
  if (
    VALID_GENERIC_COLLECTIONS.has(options.collection) ||
    ['bulk_generate_collection', 'bulk_translate_collection', 'bulk_update_collection'].includes(act)
  ) {
    return startCollectionBatchJob(store, options);
  }
  if (act === 'source_import') {
    return startSourceImportBatchJob(store, options);
  }
  const isExistingAct = ['translate_existing', 'translate_chapters', 'bulk_update_existing'].includes(act);
  if (!isExistingAct && (options.unitsMode === 'auto' || options.versesPerChapter === 'auto' || options.versesPerChapter === 0)) {
    return startAgentPipelineJob(store, {
      pipelineType: 'scripture_complete',
      scriptureId: options.scriptureId,
      chapterNumbers: options.chapterNumbers,
      contentMode: act === 'fill_missing_verses' || options.skipExisting ? 'fill_missing' : 'overwrite',
      unitsMode: 'auto',
      batchSize: options.batchSize || 5,
      concurrency: options.concurrency || 2,
      instruction: options.instruction || '',
      autoApplyPerBatch: options.autoApplyPerBatch !== false,
      model: options.model,
      stages: { metadata: false, outlines: false, content: true, wordBreakdown: false, translateMissing: false },
    });
  }

  const {
    type = 'generate_verses',
    action,
    scriptureId,
    chapterNumbers,
    chapters,
    versesPerChapter = 10,
    batchSize,
    skipExisting = false,
    autoApplyPerBatch = true,
    instruction = '',
    model,
    unitType: requestedUnitType,
  } = options;
  const concurrency = Math.max(1, Math.min(4, Number(options.concurrency) || 1));

  const sc = store.getScripture(scriptureId);
  if (!sc) throw new Error(`Scripture "${scriptureId}" not found. Apply the scripture outline first.`);

  const plan = buildBatchTasks(store, sc, {
    type,
    action: action || type,
    chapterNumbers,
    chapters,
    versesPerChapter,
    batchSize,
    skipExisting,
    unitType: requestedUnitType,
  });

  if (!plan.tasks.length) {
    if (plan.skippedUnits > 0) {
      throw new Error(`All ${plan.skippedUnits} unit(s) in the planned range already exist in "${sc.titleEnglish}"! Switch action to "Generate / Overwrite" or choose a higher range if you want to regenerate them.`);
    }
    throw new Error('No chapters or units found to process for this scripture.');
  }

  const jobId = randomUUID();
  const batches = plan.tasks.map((t, idx) => {
    const firstN = t.numbers[0], lastN = t.numbers[t.numbers.length - 1];
    const r = firstN === lastN ? `#${firstN}` : `#${firstN}–${lastN}`;
    return {
      id: `b_${idx + 1}`,
      stage: 'content',
      label: `Ch ${t.chapter.chapterNumber} · ${r}`,
      chapterNumber: t.chapter.chapterNumber,
      status: 'queued',
      count: 0,
      error: null,
      durationMs: 0,
    };
  });
  const stages = [
    { id: 'content', title: `${plan.isExistingMode ? 'Translate/Update' : 'Generate'} ${plan.unitType}`, status: 'running', totalBatches: plan.tasks.length, doneBatches: 0 },
  ];

  const job = {
    id: jobId,
    kind: 'scripture_batch',
    pipelineType: action || type,
    type: action || type,
    unitType: plan.unitType,
    scriptureId: sc.id,
    scriptureTitle: sc.titleEnglish,
    status: 'running',
    cancelled: false,
    paused: false,
    concurrency,
    autoApplyPerBatch: Boolean(autoApplyPerBatch),
    totalSteps: plan.tasks.length,
    completedSteps: 0,
    failedSteps: 0,
    totalPlannedUnits: plan.totalPlannedUnits,
    skippedUnits: plan.skippedUnits,
    versesGenerated: 0,
    appliedCount: 0,
    currentLabel: 'Preparing batches...',
    activeWorkers: [],
    stages,
    batches,
    createdAt: Date.now(),
    updatedAt: Date.now(),
    optionsSnapshot: { ...options, scriptureId: sc.id, action: action || type, concurrency },
    logs: [
      `Started ${plan.isExistingMode ? 'batch translation/update' : (plan.skipExisting ? 'fill-missing generation' : 'full generation')} for ${sc.titleEnglish}: ${plan.totalPlannedUnits} ${plan.unitType} across ${plan.tasks.length} batch(es) (${concurrency}x worker${concurrency > 1 ? 's' : ''}).${plan.skippedUnits ? ` (Skipping ${plan.skippedUnits} existing.)` : ''}`,
    ],
    result: {
      reply: '',
      commandSummary: `EXECUTE_BATCH ${action || type} ${sc.id} (${plan.totalPlannedUnits} ${plan.unitType})`,
      accuracyNote: plan.isExistingMode
        ? 'Existing items were enriched across English, Nepali, and Hindi in batches.'
        : 'Generated in chunked batches across English, Nepali, and Hindi. Review before publishing live.',
      executionPlan: null,
      changeset: {
        categories: [], scriptures: [], chapters: [], verses: [],
        reading_blocks: [], vidhi_steps: [], dictionary: [], concepts: [], faqs: [], canon: [], deletions: [],
      },
    },
    error: null,
  };
  jobs.set(jobId, job);
  trimOldJobs();

  (async () => {
    let createdInitialBackup = false;
    const unitCountsByChapter = { ...(options.unitCountsByChapter || {}) };
    const ensureBackup = () => {
      if (!createdInitialBackup) {
        store.createBackup(`ai_batch_${sc.id}`);
        createdInitialBackup = true;
      }
    };
    const prevContextByCh = new Map();

    try {
      const queueItems = plan.tasks.map((task, idx) => ({ task, batchRecord: batches[idx] }));
      await runParallelBatchQueue(job, queueItems, concurrency, async ({ task }) => {
        const count = await executeScriptureBatchTask(store, sc, task, { job, instruction, model, prevContextByCh, ensureBackup });
        stages[0].doneBatches++;
        return count;
      });

      if (!job.cancelled) {
        stages[0].status = job.failedSteps ? 'completed_with_errors' : 'done';
        job.status = job.failedSteps ? 'completed_with_errors' : 'completed';
        job.currentLabel = job.failedSteps ? `Done with ${job.failedSteps} failed batch(es)` : 'Completed!';
        job.result.reply = job.autoApplyPerBatch
          ? `Completed! Generated and auto-saved ${job.appliedCount} ${plan.unitType} for ${sc.titleEnglish} across ${job.completedSteps} batch(es).${job.failedSteps ? ` (${job.failedSteps} batch(es) failed — click Retry to finish them.)` : ' (Undo is available anytime.)'}`
          : `Completed! Generated ${job.versesGenerated} ${plan.unitType} for ${sc.titleEnglish} across ${job.completedSteps} batch(es). Click "Apply to Studio" to save.`;
        job.logs.push(`All done! ${job.versesGenerated} ${plan.unitType} processed.`);
      } else {
        stages[0].status = 'stopped';
        job.status = 'stopped';
        job.result.reply = job.autoApplyPerBatch
          ? `Stopped after ${job.completedSteps}/${job.totalSteps} batches. ${job.appliedCount} ${plan.unitType} were already safely saved to Studio (Undo available).`
          : `Stopped after ${job.completedSteps}/${job.totalSteps} batches. ${job.versesGenerated} ${plan.unitType} ready in preview.`;
      }
      job.updatedAt = Date.now();
    } catch (err) {
      stages[0].status = 'failed';
      job.status = 'failed';
      job.error = err.message;
      job.currentLabel = 'Failed';
      job.updatedAt = Date.now();
      job.logs.push(`Error: ${err.message}`);
      if (job.versesGenerated > 0) {
        job.result.reply = job.autoApplyPerBatch
          ? `Stopped early due to error (${err.message}), but ${job.appliedCount} ${plan.unitType} were already safely saved. Click Retry to continue from where it stopped.`
          : `Stopped early due to error (${err.message}), with ${job.versesGenerated} ${plan.unitType} ready to apply.`;
      }
    }
  })();

  return job;
}

const CHAPTER_OUTLINES_SCHEMA = {
  type: 'OBJECT',
  properties: {
    summary: { type: 'STRING' },
    chapters: {
      type: 'ARRAY',
      items: {
        type: 'OBJECT',
        properties: {
          chapterNumber: { type: 'INTEGER' },
          is_chapter: { type: 'BOOLEAN' },
          sectionType: { type: 'STRING', enum: ['CHAPTER', 'PURVANGA', 'MANGALACHARANAM', 'STUTI', 'DHYANA', 'UTTARANGA', 'PHALASHRUTI'] },
          estimatedUnits: { type: 'INTEGER' },
          titleSanskrit: { type: 'STRING' },
          titleEnglish: { type: 'STRING' },
          titleNepali: { type: 'STRING' },
          titleHindi: { type: 'STRING' },
          summaryEnglish: { type: 'STRING' },
          summaryNepali: { type: 'STRING' },
          summaryHindi: { type: 'STRING' },
        },
        required: ['chapterNumber', 'is_chapter', 'sectionType', 'estimatedUnits', 'titleSanskrit', 'titleEnglish', 'titleNepali', 'titleHindi', 'summaryEnglish', 'summaryNepali', 'summaryHindi'],
      },
    },
  },
  required: ['summary', 'chapters'],
};

const CHAPTER_COUNTS_SCHEMA = {
  type: 'OBJECT',
  properties: {
    chapters: {
      type: 'ARRAY',
      items: {
        type: 'OBJECT',
        properties: {
          chapterNumber: { type: 'INTEGER' },
          estimatedUnits: { type: 'INTEGER' },
        },
        required: ['chapterNumber', 'estimatedUnits'],
      },
    },
  },
  required: ['chapters'],
};

async function resolveAuthenticChapterCounts(store, sc, targetChapterNumbers, { model } = {}) {
  const chs = (sc.chapters || []).filter(c => {
    if (c.is_chapter === false) return false;
    if (!targetChapterNumbers?.length) return true;
    return targetChapterNumbers.includes(c.chapterNumber);
  });
  if (!chs.length) return {};

  const chDesc = chs.map(c =>
    `Ch ${c.chapterNumber}: "${c.titleEnglish}" (${c.titleSanskrit || ''}) — existing units: ${c.unitCount ?? c.verseCount ?? 0}`
  ).join('\n');
  const prompt = `TASK: Determine the authentic traditional count of ${sc.contentEngine === 'DIRECT_READING' ? 'narrative reading blocks (typically 6-14)' : sc.contentEngine === 'RITUAL_VIDHI' ? 'ritual vidhi steps (typically 6-14)' : 'shlokas/mantras/verses'} for EACH chapter of "${sc.titleEnglish}" (${sc.titleSanskrit || sc.id}).
- For canonical ancient scriptures (e.g. Bhagavad Gita Ch 1=47, Ch 2=72; Isha Upanishad=18; Mandukya=12; Atma Bodha=68 split evenly across chapters), return the exact authentic verse count per chapter.
- Never force the same count across chapters when the real scripture chapters differ in length!
CHAPTERS:
${chDesc}
Return JSON matching CHAPTER_COUNTS_SCHEMA.`;

  const raw = await callGeminiStructured({ prompt, modelOverride: model, schema: CHAPTER_COUNTS_SCHEMA });
  const map = {};
  for (const item of raw?.chapters || []) {
    const num = Number(item.chapterNumber);
    const est = Number(item.estimatedUnits);
    if (Number.isFinite(num) && Number.isFinite(est) && est >= 1) {
      map[num] = Math.min(300, Math.round(est));
    }
  }
  return map;
}

/**
 * Generates authentic chapter/section outlines for a scripture across SA, EN, NE, and HI.
 */
async function generateChapterOutlines(store, {
  scriptureId,
  targetChapters = 0,
  includePreliminary = false,
  includeConcluding = false,
  outlineMode = 'missing',
  instruction = '',
  model,
} = {}) {
  const sc = store.getScripture(scriptureId);
  if (!sc) {
    const err = new Error(`Scripture "${scriptureId}" not found.`);
    err.status = 404;
    throw err;
  }

  const existingSummary = (sc.chapters || []).map(c => {
    const label = c.is_chapter === false ? c.sectionType || 'EXTRA' : `Ch ${c.chapterNumber}`;
    const placeholderNote = isGenericChapterTitle(c)
      ? ' [GENERIC PLACEHOLDER — replace with authentic Chapter title & summary]'
      : '';
    return `${label}: ${c.titleEnglish || ''} (${c.titleSanskrit || ''})${placeholderNote}`;
  }).join('\n');

  const countDirective = Number(targetChapters) > 0
    ? `Generate ALL ${Number(targetChapters)} main chapters starting from Chapter 1 (is_chapter: true, sectionType: "CHAPTER", chapterNumber 1 to ${Number(targetChapters)}). Do NOT skip Chapter 1.`
    : 'Determine the authentic traditional chapter count of this scripture (or 8-12 well-structured chapters if it is a general/compiled text) and generate ALL main chapters sequentially starting from Chapter 1 (is_chapter: true, sectionType: "CHAPTER", chapterNumber: 1, 2, 3...). Do NOT skip Chapter 1.';

  const prelimDirective = includePreliminary
    ? 'Also include 1-2 appropriate preliminary opening sections before Chapter 1 (is_chapter: false, sectionType: "MANGALACHARANAM" or "PURVANGA", chapterNumber: 0).'
    : 'Do NOT include preliminary sections.';

  const conclDirective = includeConcluding
    ? 'Also include 1-2 appropriate concluding closing sections after the final chapter (is_chapter: false, sectionType: "PHALASHRUTI" or "UTTARANGA", chapterNumber: 0).'
    : 'Do NOT include concluding sections.';

  const existingPolicy = outlineMode === 'append'
    ? 'The user selected APPEND. Generate a complete proposed outline starting from Chapter 1 for preview; the Studio will append its chapters after the current final chapter without changing existing records.'
    : outlineMode === 'replace'
      ? 'The user selected REPLACE MATCHING. Generate the complete outline starting from Chapter 1 at authentic traditional chapter numbers; matching existing chapter metadata may be updated only after explicit apply.'
      : 'The user selected ADD MISSING ONLY. Keep existing named chapters intact, NEVER skip Chapter 1 in chapters[], and replace any [GENERIC PLACEHOLDER] chapter (such as bare "Chapter 1") with its authentic traditional title & summary.';

  const prompt = `TASK: Generate a complete, authentic chapter & section outline for the scripture "${sc.titleEnglish}" (${sc.titleSanskrit || sc.id}) in AtmaDeepa Scripture Studio.

SCRIPTURE CONTEXT:
- ID: ${sc.id}
- Category: ${sc.category}
- Book Format / Engine: ${sc.contentEngine}
- Origin / Veda: ${sc.vedaOrigin || 'Traditional'}
- Central Theme: ${sc.centralTheme || 'Advaita Vedanta / Sacred Heritage'}
- Summary: ${sc.summary || 'N/A'}
${existingSummary ? `- Existing Chapters Already in Studio:\n${existingSummary}\n(Always output EVERY main chapter starting cleanly from Chapter 1; if any existing chapter is marked [GENERIC PLACEHOLDER], generate its real descriptive title & summary.)` : '- Currently EMPTY (0 chapters — generate the complete outline starting cleanly from Chapter 1).'}
APPLY POLICY: ${existingPolicy}

REQUIREMENTS:
1. ${countDirective}
2. ${prelimDirective} (Place preliminary sections FIRST in chapters[], before Chapter 1.)
3. ${conclDirective} (Place concluding sections LAST in chapters[], after the final chapter.)
4. CRITICAL TITLE RULE: Every single chapter (especially Chapter 1!) MUST have a descriptive traditional chapter name (e.g. "Chapter 1: ..."), NEVER bare generic labels like "Chapter 1", "Adhyaya 1", or "प्रथमः अध्यायः" without the chapter's actual subject title! Include:
   - Authentic Sanskrit/Devanagari title (titleSanskrit)
   - Clear descriptive English title (titleEnglish)
   - Accurate Nepali Devanagari title (titleNepali)
   - Accurate Hindi Devanagari title (titleHindi)
   - Exact authentic number of shlokas/mantras/blocks in that chapter as estimatedUnits (e.g. Bhagavad Gita Ch 1=47, Ch 2=72; Isha=18; or 6-12 for prose/vidhi chapters)
   - Concise 1-2 sentence chapter summary in English, Nepali, and Hindi (summaryEnglish, summaryNepali, summaryHindi).
${instruction ? `5. Owner's Extra Instruction: ${instruction}` : ''}

Return ONLY valid JSON matching the schema.`;

  const raw = await callGeminiStructured({
    prompt,
    modelOverride: model,
    schema: CHAPTER_OUTLINES_SCHEMA,
  });

  const existingByNum = new Map((sc.chapters || []).filter(c => c.is_chapter !== false).map(c => [c.chapterNumber, c]));
  const existingByTitleNum = new Map((sc.chapters || []).filter(c => c.is_chapter !== false).map(c => {
    const match = String(c.titleEnglish || c.titles?.en || '').match(/^(?:chapter|adhyaya)\s*\.?\s*(\d+)\b/i);
    return match ? [Number(match[1]), c] : null;
  }).filter(Boolean));
  const existingExtrasByType = new Map((sc.chapters || []).filter(c => c.is_chapter === false).map(c => [String(c.sectionType || '').toUpperCase(), c]));
  let extraIdx = 1;
  const normalized = (Array.isArray(raw.chapters) ? raw.chapters : []).map((ch, idx) => {
    const isMain = ch.is_chapter !== false && (!ch.sectionType || ch.sectionType === 'CHAPTER');
    const secType = isMain ? 'CHAPTER' : String(ch.sectionType || 'PURVANGA').toUpperCase();
    const chNum = isMain ? Math.max(1, Number(ch.chapterNumber) || (idx + 1)) : 0;
    const existing = isMain ? (existingByNum.get(chNum) || existingByTitleNum.get(chNum)) : null;
    const isPlaceholder = Boolean(existing && isGenericChapterTitle(existing));
    const existingExtra = isMain ? null : existingExtrasByType.get(secType);
    const id = existing?.id || (isMain
      ? `${sc.id}_ch_${chNum}`
      : (existingExtra?.id || `${sc.id}_sec_${secType.toLowerCase()}_${extraIdx++}`));
    return {
      id,
      scriptureId: sc.id,
      chapterNumber: chNum,
      is_chapter: isMain,
      sectionType: secType,
      estimatedUnits: Math.max(1, Math.min(300, Number(ch.estimatedUnits) || (sc.contentEngine === 'DIRECT_READING' ? 8 : 10))),
      sortOrder: idx + 1,
      titleEnglish: String(ch.titleEnglish || (isMain ? `Chapter ${chNum}` : secType)).trim(),
      titleSanskrit: String(ch.titleSanskrit || '').trim(),
      titles: {
        en: String(ch.titleEnglish || '').trim(),
        sa: String(ch.titleSanskrit || '').trim(),
        ne: String(ch.titleNepali || '').trim(),
        hi: String(ch.titleHindi || '').trim(),
      },
      summary: String(ch.summaryEnglish || '').trim(),
      summaries: {
        en: String(ch.summaryEnglish || '').trim(),
        ne: String(ch.summaryNepali || '').trim(),
        hi: String(ch.summaryHindi || '').trim(),
      },
      existsAlready: Boolean((existing && !isPlaceholder) || existingExtra),
      isGenericPlaceholder: isPlaceholder,
    };
  });

  return {
    success: true,
    scriptureId: sc.id,
    summary: String(raw.summary || `Generated ${normalized.length} chapter outline(s) for ${sc.titleEnglish}.`),
    chapters: normalized,
  };
}

/**
 * Dedicated Book Reading Chapter Body AI:
 * - mode: 'generate'  -> generates formatted chapterBody for ONE specific targetLang ('ne' | 'hi' | 'en')
 * - mode: 'translate' -> translates filled sourceLang chapterBody into all targetLangs ('ne', 'hi', 'en') preserving exact markup tags & paragraph breaks
 */
function stripDisallowedHtmlParagraphTags(text) {
  return String(text || '')
    .replace(/<\/?p\b[^>]*>/gi, '')
    .replace(/<br\s*\/?>/gi, '\n')
    .replace(/\n{3,}/g, '\n\n')
    .trim();
}

async function runChapterBodyAi(store, {
  scriptureId,
  chapterId,
  mode = 'generate',
  targetLang = 'ne',
  sourceLang = '',
  sourceText = '',
  targetLangs = [],
  instruction = '',
  model,
} = {}) {
  const ch = chapterId ? store.getChapter(chapterId) : null;
  const sc = store.getScripture(scriptureId || ch?.scriptureId);
  if (!sc || !ch) {
    const err = new Error('Open a valid scripture chapter first.');
    err.status = 404;
    throw err;
  }

  const LANG_LABELS = {
    ne: 'Nepali (नेपाली Devanagari script, warm & reverent classical/literary Nepali)',
    hi: 'Hindi (हिन्दी Devanagari script, warm & reverent literary Hindi)',
    en: 'English (clear, spiritually resonant, readable English)',
  };

  if (mode === 'translate') {
    const sourceBody = String(sourceText || '').trim();
    // Keep canonical Sanskrit verse/mantra markup out of the model's translation
    // pass, then restore the original blocks verbatim in every target language.
    const sacredBlocks = [];
    const srcText = sourceBody.replace(/<(shloka|mantra)\b[^>]*>[\s\S]*?<\/\1\s*>/gi, block => {
      const token = `ATMADEEPA_SACRED_BLOCK_${sacredBlocks.length}_PRESERVE`;
      sacredBlocks.push({ token, block });
      return token;
    });
    const restoreSacredBlocks = translated => sacredBlocks.reduce(
      (body, item) => body.split(item.token).join(item.block),
      translated,
    );
    if (!sourceBody) {
      const err = new Error('Write or generate Chapter Body in one language tab first.');
      err.status = 400;
      throw err;
    }
    const srcCode = ['ne', 'hi', 'en'].includes(sourceLang) ? sourceLang : 'ne';
    const targets = (Array.isArray(targetLangs) && targetLangs.length
      ? targetLangs
      : ['ne', 'hi', 'en'].filter(l => l !== srcCode)
    ).filter(l => ['ne', 'hi', 'en'].includes(l) && l !== srcCode);

    if (!targets.length) {
      return { ok: true, mode: 'translate', sourceLang: srcCode, translations: {}, reply: 'All language tabs already have content.' };
    }

    const props = { reply: { type: 'STRING' } };
    const reqFields = ['reply'];
    for (const loc of targets) {
      props[loc] = {
        type: 'STRING',
        description: `Complete translated chapter body in ${LANG_LABELS[loc]}, preserving ALL markup tags and paragraph breaks exactly.`,
      };
      reqFields.push(loc);
    }

    const schema = {
      type: 'OBJECT',
      properties: props,
      required: reqFields,
    };

    const prompt = `TASK: Translate the complete Chapter Body of "${sc.titleEnglish}" (${sc.titleSanskrit || sc.id}) — ${ch.is_chapter === false ? (ch.sectionType || 'Section') : `Chapter ${ch.chapterNumber}`}: "${ch.titleEnglish}" (${ch.titleSanskrit || ''}) from ${srcCode.toUpperCase()} into: ${targets.map(t => `${t.toUpperCase()} (${LANG_LABELS[t]})`).join(' AND ')}.

STRICT FORMATTING & CONTENT RULES:
1. Preserve EVERY paragraph break (double newline \\n\\n) and EVERY Studio markup tag EXACTLY as in the source. Keep every ATMADEEPA_SACRED_BLOCK token exactly as written; do not translate, transliterate, alter, remove, or duplicate it. Each token stands for an original Sanskrit shloka/mantra that must remain exactly as provided in Devanagari script. Translate only the surrounding prose:
   - <heading>...</heading> (translate the heading text)
   - <dialogue>...</dialogue> (translate the dialogue cleanly)
   - <quote>...</quote> (translate the quote cleanly)
   - <note>...</note> (translate the reflection/note cleanly)
   - Sanskrit shloka/mantra blocks are represented by preservation tokens in the source. Leave those tokens untouched; they will be restored as the exact original markup and Sanskrit text in Devanagari. Never translate them or write them in Roman/IAST transliteration.
2. Translate AS IT IS sentence-for-sentence and paragraph-for-paragraph — do NOT summarize, do NOT omit any paragraphs, do NOT add new sections/headings/verses, and keep the EXACT same paragraph count and sequence across EVERY target language.
3. NEVER wrap normal paragraphs in <p>...</p>, <div>, <br>, or HTML tags — write plain prose paragraphs separated by blank lines (\\n\\n).
${instruction ? `4. Extra Instruction: ${instruction}\n` : ''}
SOURCE CHAPTER BODY (${srcCode.toUpperCase()}):
${srcText}`;

    const raw = await callGeminiStructured({ prompt, modelOverride: model, schema });
    const translations = {};
    for (const loc of targets) {
      const val = String(raw[loc] || '').trim();
      if (val) {
        const missingOrChangedBlock = sacredBlocks.find(({ token }) => val.split(token).length !== 2);
        if (missingOrChangedBlock) {
          throw new Error('AI translation did not preserve every Sanskrit shloka/mantra marker. No translated body was applied; please retry.');
        }
        translations[loc] = stripDisallowedHtmlParagraphTags(restoreSacredBlocks(val));
      }
    }
    return {
      ok: true,
      mode: 'translate',
      sourceLang: srcCode,
      translations,
      reply: raw.reply || `Translated Chapter Body from ${srcCode.toUpperCase()} to ${Object.keys(translations).map(l => l.toUpperCase()).join(' & ')}.`,
    };
  }

  // mode === 'generate'
  const tLang = ['ne', 'hi', 'en'].includes(targetLang) ? targetLang : 'ne';
  const genSchema = {
    type: 'OBJECT',
    properties: {
      reply: { type: 'STRING' },
      body: {
        type: 'STRING',
        description: `Complete formatted chapter body in ${LANG_LABELS[tLang]}.`,
      },
    },
    required: ['reply', 'body'],
  };

  const sectionKind = ch.is_chapter === false
    ? `Preliminary/Concluding Section (${ch.sectionType || 'SECTION'})`
    : `Chapter ${ch.chapterNumber}`;

  const refChapter = (store?.data?.chapters || [])
    .filter(c => c.scriptureId === sc.id && c.id !== ch.id)
    .sort((a, b) => (a.sortOrder ?? a.chapterNumber ?? 0) - (b.sortOrder ?? b.chapterNumber ?? 0))
    .find(c => Boolean(String(c.chapterBody?.[tLang] || c.chapterBody?.ne || c.chapterBody?.hi || c.chapterBody?.en || '').trim()));
  const refBodyText = refChapter
    ? String(refChapter.chapterBody?.[tLang] || refChapter.chapterBody?.ne || refChapter.chapterBody?.hi || refChapter.chapterBody?.en || '').trim().slice(0, 1800)
    : '';
  const refBlock = refBodyText
    ? `\nREFERENCE CHAPTER FORMATTING & STYLE (from ${refChapter.is_chapter === false ? (refChapter.sectionType || 'Section') : `Chapter ${refChapter.chapterNumber}`}: "${refChapter.titleEnglish || ''}"):\nMatch the exact formatting style, Studio tag usage, tone, and structural rhythm of this existing chapter while writing authentic content for ${sectionKind}:\n---\n${refBodyText}\n---\n`
    : '';

  const prompt = `TASK: Write the complete, authentic Chapter Body ONLY in ${LANG_LABELS[tLang]} for:
- Scripture: "${sc.titleEnglish}" (${sc.titleSanskrit || sc.id})
- Category: ${sc.category} | Realm: ${sc.realm} | Engine: ${sc.contentEngine}
- Origin / Author: ${sc.authorOrRishi || sc.vedaOrigin || 'Traditional'}
- Scripture Summary: ${sc.summary || 'N/A'}
- Target Section: ${sectionKind} — "${ch.titleEnglish}" (${ch.titleSanskrit || ''})
- Section Titles: ${JSON.stringify(ch.titles || {})}
- Section Summary: ${ch.summary || ch.summaries?.[tLang] || 'N/A'}
${refBlock}
FORMATTING REQUIREMENTS (AtmaDeepa Book Reading Markup):
- Write plain prose paragraphs separated by blank lines (\\n\\n). Do NOT use HTML tags (<p>, </p>, <div>, <span>, <br>, <b>, <h1>, <ul>, <li>) and do NOT use Markdown (**bold**, # headings, * bullets).
- Use ONLY Studio tags when appropriate:
  - <heading>Section Heading</heading>
  - <shloka>मूल संस्कृत श्लोक (in Devanagari)</shloka> (if invocations, stutis, or embedded verses belong here)
  - <mantra>मन्त्र पाठ</mantra> (if a ritual/prayer mantra belongs here)
  - <dialogue>Speaker: ...</dialogue> (for narrative/Puranic dialogues)
  - <note>Short spiritual reflection or moral</note>
- Write ALL prose, headings, dialogues, and explanations strictly in ${LANG_LABELS[tLang]}. Keep any <shloka>/<mantra> in authentic Sanskrit Devanagari.
${instruction ? `- Owner Instruction: ${instruction}\n` : ''}`;

  const raw = await callGeminiStructured({ prompt, modelOverride: model, schema: genSchema });
  return {
    ok: true,
    mode: 'generate',
    targetLang: tLang,
    body: stripDisallowedHtmlParagraphTags(raw.body),
    reply: raw.reply || `Generated ${tLang.toUpperCase()} Chapter Body for ${ch.titleEnglish}.`,
  };
}

/**
 * Generates or aligns a chapter's multilingual chapterBody (ne/hi/en) from ONE
 * canonical master body, then translates that exact master body 1-to-1 into every
 * remaining target language so headings, paragraphs, and Sanskrit shlokas match.
 */
async function populateChapterBodyWithParity(store, sc, ch, {
  bodyLangs = ['en', 'ne', 'hi'],
  skipExistingBody = false,
  overwriteMaster = false,
  translateExistingOnly = false,
  instruction = '',
  model,
  ensureBackup,
} = {}) {
  const validLangs = bodyLangs.filter(l => ['en', 'ne', 'hi'].includes(l));
  const targetPool = validLangs.length ? validLangs : ['en', 'ne', 'hi'];
  const preferredMaster = ['ne', 'hi', 'en'].includes(sc.primaryLanguage)
    ? sc.primaryLanguage
    : (targetPool.includes('ne') ? 'ne' : targetPool[0]);

  const latestCh = store.data.chapters.find(c => c.id === ch.id) || ch;
  const curBody = { ...(latestCh.chapterBody || {}) };
  const existingMasterLang = [preferredMaster, 'ne', 'hi', 'en']
    .filter((v, idx, arr) => arr.indexOf(v) === idx)
    .find(l => Boolean(String(curBody[l] || '').trim()));

  if (translateExistingOnly && !existingMasterLang) {
    return { masterLang: null, savedCount: 0, skipped: true };
  }

  let masterLang = (!overwriteMaster && existingMasterLang) ? existingMasterLang : preferredMaster;
  let masterBody = (!overwriteMaster && existingMasterLang) ? String(curBody[existingMasterLang] || '').trim() : '';
  let savedCount = 0;

  if (!masterBody) {
    const genRes = await runChapterBodyAi(store, {
      chapterId: latestCh.id,
      mode: 'generate',
      targetLang: masterLang,
      instruction,
      model,
    });
    masterBody = String(genRes?.body || '').trim();
    if (!masterBody) throw new Error(`Empty ${masterLang.toUpperCase()} body for Ch ${ch.chapterNumber}`);
    curBody[masterLang] = masterBody;
    ensureBackup?.();
    const freshAfterGen = store.data.chapters.find(c => c.id === ch.id) || latestCh;
    store.upsertChapter({
      ...freshAfterGen,
      chapterBody: { ...(freshAfterGen.chapterBody || {}), [masterLang]: masterBody },
    });
    savedCount++;
  }

  const translateTargets = targetPool.filter(l => {
    if (l === masterLang) return false;
    if (skipExistingBody && String(curBody[l] || '').trim()) return false;
    return true;
  });

  if (translateTargets.length) {
    const trRes = await runChapterBodyAi(store, {
      chapterId: latestCh.id,
      mode: 'translate',
      sourceLang: masterLang,
      sourceText: masterBody,
      targetLangs: translateTargets,
      instruction,
      model,
    });
    const tr = trRes?.translations || {};
    const patch = {};
    for (const loc of translateTargets) {
      if (String(tr[loc] || '').trim()) {
        patch[loc] = String(tr[loc]).trim();
        savedCount++;
      }
    }
    if (Object.keys(patch).length) {
      ensureBackup?.();
      const freshAfterTr = store.data.chapters.find(c => c.id === ch.id) || latestCh;
      store.upsertChapter({
        ...freshAfterTr,
        chapterBody: { ...(freshAfterTr.chapterBody || {}), [masterLang]: masterBody, ...patch },
      });
    }
  }

  return { masterLang, savedCount, skipped: false };
}

const AGENT_MISSION_PLAN_SCHEMA = {
  type: 'OBJECT',
  properties: {
    missionType: { type: 'STRING', enum: ['full_scripture', 'scripture_complete', 'collection_batch', 'direct_prompt'] },
    title: { type: 'STRING' },
    summary: { type: 'STRING' },
    scriptureName: { type: 'STRING' },
    scriptureId: { type: 'STRING' },
    category: { type: 'STRING' },
    realm: { type: 'STRING', enum: ['CORE_VEDANTA', 'SACRED_HERITAGE'] },
    contentEngine: { type: 'STRING', enum: ['SHLOKA_STUDY', 'DIRECT_READING', 'RITUAL_VIDHI'] },
    targetChapters: { type: 'INTEGER' },
    unitsPerChapter: { type: 'INTEGER' },
    includePreliminary: { type: 'BOOLEAN' },
    includeConcluding: { type: 'BOOLEAN' },
    contentMode: { type: 'STRING', enum: ['fill_missing', 'overwrite', 'chapter_body'] },
    chapterNumbers: { type: 'ARRAY', items: { type: 'INTEGER' } },
    stageMetadata: { type: 'BOOLEAN' },
    stageOutlines: { type: 'BOOLEAN' },
    stageContent: { type: 'BOOLEAN' },
    stageWordBreakdown: { type: 'BOOLEAN' },
    stageTranslateMissing: { type: 'BOOLEAN' },
    collection: { type: 'STRING' },
    collectionAction: { type: 'STRING', enum: ['bulk_generate_collection', 'bulk_translate_collection', 'bulk_update_collection'] },
    collectionCount: { type: 'INTEGER' },
    recommendedConcurrency: { type: 'INTEGER' },
    instruction: { type: 'STRING' },
  },
  required: ['missionType', 'title', 'summary', 'instruction'],
};

async function planAgentMission(store, { prompt = '', selection = {}, model } = {}) {
  const userPrompt = String(prompt || '').trim();
  if (!userPrompt) throw new Error('Please enter a mission prompt for the AI Agent.');

  const catList = (store.data.categories || []).map(c => `${c.code} (${c.titleEnglish}, ${c.realm || 'SACRED_HERITAGE'})`).join('; ');
  const scList = (store.data.scriptures || []).map(s => `${s.id}="${s.titleEnglish}" [${s.contentEngine || 'SHLOKA_STUDY'}, ${s.totalChapters || 0}ch, ${s.totalUnits ?? s.totalVerses ?? 0}u]`).join('; ');

  const plannerPrompt = `TASK: You are the AtmaDeepa Studio AI Agent Mission Planner.
Analyze the user's request and decompose it into a concrete, structured, staged batch pipeline.

EXISTING CATEGORIES:
${catList}

EXISTING SCRIPTURES:
${scList}

CURRENT SELECTION: ${JSON.stringify(selection || {})}

USER REQUEST:
${userPrompt}

RULES:
- If the user wants to create a WHOLE NEW scripture (not in EXISTING SCRIPTURES), choose missionType="full_scripture", set scriptureName, slug scriptureId, pick the best matching existing category code, realm (CORE_VEDANTA for Upanishads/Gita/Brahma Sutras/Prakarana; SACRED_HERITAGE for VEDAS, ITIHASA, PURANAS [Purāṇas & Māhātmyas incl. Devī Māhātmya/Durgā Saptaśatī], KATHA [Vrata & Kathā], DARSHANA_YOGA, NITI_DHARMA [Dharma & Nīti Śāstras], AGAMA_PUJA [Āgama, Tantra & Pūjā], STOTRAS [Stotras, Mantras & Bhakti]), contentEngine (SHLOKA_STUDY for verse scriptures, DIRECT_READING for prose books/kathas/puranas, RITUAL_VIDHI for puja/vidhi guides), targetChapters (authentic chapter count, or 0 for AI to decide), unitsPerChapter (e.g. 10-20 for shlokas, 5-8 for blocks/steps), contentMode ("chapter_body" if prose book chapters requested, else "fill_missing"), stageMetadata=true, stageOutlines=true, stageContent=true.
- If the user wants to generate chapters, verses, reading blocks, chapter prose, word-by-word padaccheda, metadata, or translations for an EXISTING scripture (matching EXISTING SCRIPTURES), choose missionType="scripture_complete", set exact existing scriptureId, and toggle only the needed stages (stageMetadata, stageOutlines, stageContent, stageWordBreakdown, stageTranslateMissing) and chapterNumbers ([] means all chapters).
- If the user wants bulk work on dictionary, concepts, faqs, canon, or calendar_events, choose missionType="collection_batch", set collection, collectionAction, and collectionCount.
- Only choose missionType="direct_prompt" for read-only database questions, audits, or tiny single-item edits.
- Set recommendedConcurrency to 2 for standard batch work (or 3 for large multi-chapter books, 1 for tiny tasks).`;

  const raw = await callGeminiStructured({ prompt: plannerPrompt, modelOverride: model, schema: AGENT_MISSION_PLAN_SCHEMA });
  const matchedSc = raw.scriptureId ? store.getScripture(raw.scriptureId) : null;
  const missionType = raw.missionType === 'full_scripture' && matchedSc ? 'scripture_complete' : (raw.missionType || 'direct_prompt');

  return {
    missionType,
    title: String(raw.title || 'AI Agent Mission').trim(),
    summary: String(raw.summary || '').trim(),
    scriptureName: String(raw.scriptureName || matchedSc?.titleEnglish || '').trim(),
    scriptureId: matchedSc ? matchedSc.id : slugId(raw.scriptureId || raw.scriptureName || '', 'scripture'),
    category: String(raw.category || matchedSc?.category || 'PRAKARANA_GRANTHAS').trim(),
    realm: raw.realm === 'CORE_VEDANTA' ? 'CORE_VEDANTA' : (matchedSc?.realm || 'SACRED_HERITAGE'),
    contentEngine: ['SHLOKA_STUDY', 'DIRECT_READING', 'RITUAL_VIDHI'].includes(raw.contentEngine)
      ? raw.contentEngine
      : (matchedSc?.contentEngine || 'SHLOKA_STUDY'),
    targetChapters: Math.max(0, Math.min(120, Number(raw.targetChapters) || 0)),
    unitsPerChapter: Math.max(1, Math.min(100, Number(raw.unitsPerChapter) || 10)),
    includePreliminary: Boolean(raw.includePreliminary),
    includeConcluding: Boolean(raw.includeConcluding),
    contentMode: ['fill_missing', 'overwrite', 'chapter_body'].includes(raw.contentMode) ? raw.contentMode : 'fill_missing',
    chapterNumbers: Array.isArray(raw.chapterNumbers) ? raw.chapterNumbers.map(Number).filter(n => Number.isFinite(n) && n >= 1) : [],
    stages: {
      metadata: missionType === 'full_scripture' ? true : Boolean(raw.stageMetadata),
      outlines: missionType === 'full_scripture' ? true : Boolean(raw.stageOutlines),
      content: missionType === 'full_scripture' ? true : Boolean(raw.stageContent),
      wordBreakdown: Boolean(raw.stageWordBreakdown),
      translateMissing: Boolean(raw.stageTranslateMissing),
    },
    collection: VALID_GENERIC_COLLECTIONS.has(raw.collection) ? raw.collection : 'dictionary',
    collectionAction: ['bulk_generate_collection', 'bulk_translate_collection', 'bulk_update_collection'].includes(raw.collectionAction)
      ? raw.collectionAction
      : 'bulk_generate_collection',
    collectionCount: Math.max(1, Math.min(150, Number(raw.collectionCount) || 15)),
    recommendedConcurrency: Math.max(1, Math.min(4, Number(raw.recommendedConcurrency) || 2)),
    instruction: String(raw.instruction || userPrompt).trim(),
  };
}

function startAgentPipelineJob(store, options = {}) {
  const pipelineType = String(options.pipelineType || options.missionType || 'scripture_complete').trim().toLowerCase();
  if (pipelineType === 'source_import') {
    return startSourceImportBatchJob(store, options);
  }
  if (pipelineType === 'collection_batch') {
    return startCollectionBatchJob(store, {
      collection: options.collection || 'dictionary',
      action: options.collectionAction || options.action || 'bulk_generate_collection',
      count: options.collectionCount || options.count || 15,
      missingLang: options.missingLang || 'ne',
      batchSize: options.batchSize || 8,
      concurrency: options.concurrency || 2,
      instruction: options.instruction || '',
      autoApplyPerBatch: options.autoApplyPerBatch !== false,
      model: options.model,
    });
  }

  const isFullNew = pipelineType === 'full_scripture';
  const scriptureName = String(options.scriptureName || '').trim();
  let scId = String(options.scriptureId || '').trim();
  if (isFullNew && !scriptureName) {
    throw new Error('Please enter a scripture name to build.');
  }
  if (!isFullNew) {
    const existing = store.getScripture(scId);
    if (!existing) throw new Error(`Scripture "${scId}" not found.`);
  } else {
    scId = slugId(scId || scriptureName, 'scripture');
  }

  const stagesReq = {
    metadata: isFullNew ? true : Boolean(options.stages?.metadata),
    outlines: isFullNew ? true : Boolean(options.stages?.outlines),
    content: isFullNew ? (options.stages?.content !== false) : Boolean(options.stages?.content),
    wordBreakdown: Boolean(options.stages?.wordBreakdown),
    translateMissing: Boolean(options.stages?.translateMissing),
  };
  if (!stagesReq.metadata && !stagesReq.outlines && !stagesReq.content && !stagesReq.wordBreakdown && !stagesReq.translateMissing) {
    throw new Error('Select at least one pipeline stage to run.');
  }

  const concurrency = Math.max(1, Math.min(4, Number(options.concurrency) || 2));
  const batchSize = Math.max(1, Math.min(10, Number(options.batchSize) || 5));
  const unitsMode = options.unitsMode === 'fixed' && Number(options.unitsPerChapter || options.versesPerChapter) > 0 ? 'fixed' : 'auto';
  const unitsPerChapter = unitsMode === 'fixed'
    ? Math.max(1, Math.min(300, Number(options.unitsPerChapter || options.versesPerChapter)))
    : 0;
  const targetChapters = Math.max(0, Math.min(120, Number(options.targetChapters) || 0));
  const allowedContentModes = ['fill_missing', 'overwrite', 'chapter_body', 'overwrite_chapter_body', 'translate_chapter_body'];
  const contentMode = allowedContentModes.includes(options.contentMode) ? options.contentMode : 'fill_missing';
  const isChapterBodyMode = ['chapter_body', 'overwrite_chapter_body', 'translate_chapter_body'].includes(contentMode);
  const contentEngine = ['SHLOKA_STUDY', 'DIRECT_READING', 'RITUAL_VIDHI'].includes(options.contentEngine)
    ? options.contentEngine
    : (store.getScripture(scId)?.contentEngine || 'SHLOKA_STUDY');
  const languages = Array.isArray(options.languages) && options.languages.length ? options.languages : ['en', 'ne', 'hi'];
  const instruction = String(options.instruction || '').trim();
  const autoApplyPerBatch = options.autoApplyPerBatch !== false;
  const model = options.model;

  const stages = [];
  if (stagesReq.metadata) stages.push({ id: 'metadata', title: isFullNew ? 'Create Scripture Metadata' : 'Enrich Scripture Metadata', status: 'pending', totalBatches: 1, doneBatches: 0 });
  if (stagesReq.outlines) stages.push({ id: 'outlines', title: 'Generate Chapter Outlines', status: 'pending', totalBatches: 1, doneBatches: 0 });
  if (stagesReq.content) {
    const contentTitle = contentEngine === 'DIRECT_READING' && isChapterBodyMode
      ? (contentMode === 'translate_chapter_body' ? 'Align & Translate Book Chapter Bodies' : 'Generate & Translate Book Chapter Bodies')
      : `Generate ${unitTypeForEngine(contentEngine).replace('_', ' ')}`;
    stages.push({ id: 'content', title: contentTitle, status: 'pending', totalBatches: 0, doneBatches: 0 });
  }
  if (stagesReq.wordBreakdown) stages.push({ id: 'word_breakdown', title: 'Padaccheda Word-by-Word', status: 'pending', totalBatches: 0, doneBatches: 0 });
  if (stagesReq.translateMissing) stages.push({ id: 'translate', title: 'Translate Missing EN/NE/HI', status: 'pending', totalBatches: 0, doneBatches: 0 });

  const jobId = randomUUID();
  const existingSc = store.getScripture(scId);
  const job = {
    id: jobId,
    kind: 'agent_pipeline',
    pipelineType,
    type: `agent_${pipelineType}`,
    unitType: unitTypeForEngine(contentEngine),
    scriptureId: scId,
    scriptureTitle: existingSc?.titleEnglish || scriptureName || scId,
    status: 'running',
    cancelled: false,
    paused: false,
    concurrency,
    autoApplyPerBatch,
    totalSteps: stages.length,
    completedSteps: 0,
    failedSteps: 0,
    totalPlannedUnits: 0,
    skippedUnits: 0,
    versesGenerated: 0,
    appliedCount: 0,
    currentLabel: 'Initializing AI Agent pipeline...',
    activeWorkers: [],
    stages,
    batches: [],
    createdAt: Date.now(),
    updatedAt: Date.now(),
    optionsSnapshot: {
      ...options,
      pipelineType,
      scriptureId: scId,
      scriptureName,
      contentEngine,
      contentMode,
      unitsPerChapter,
      targetChapters,
      batchSize,
      concurrency,
      languages,
      stages: stagesReq,
    },
    logs: [
      `🤖 AI Agent Pipeline started (${isFullNew ? 'Full New Scripture' : 'Existing Scripture'}): ${existingSc?.titleEnglish || scriptureName} · ${stages.map(s => s.title).join(' → ')} (${concurrency}x parallel).`,
    ],
    result: {
      reply: '',
      commandSummary: `AGENT_PIPELINE ${pipelineType} ${scId}`,
      accuracyNote: 'Executed in staged batches with automatic local backup (Undo available anytime).',
      executionPlan: null,
      changeset: {
        categories: [], scriptures: [], chapters: [], verses: [],
        reading_blocks: [], vidhi_steps: [], dictionary: [], concepts: [], faqs: [], canon: [], deletions: [],
      },
    },
    error: null,
  };
  jobs.set(jobId, job);
  trimOldJobs();

  const findStage = id => stages.find(s => s.id === id);

  (async () => {
    let createdInitialBackup = false;
    const unitCountsByChapter = { ...(options.unitCountsByChapter || {}) };
    const ensureBackup = () => {
      if (!createdInitialBackup) {
        store.createBackup(`ai_agent_${scId}`);
        createdInitialBackup = true;
      }
    };

    try {
      // ---- STAGE 1: SCRIPTURE METADATA ----
      if (stagesReq.metadata && !job.cancelled) {
        await waitWhilePaused(job);
        const st = findStage('metadata');
        st.status = 'running';
        const bRec = { id: 'meta_1', stage: 'metadata', label: `Scripture Metadata (${job.scriptureTitle})`, status: 'running', count: 0, error: null, durationMs: 0 };
        job.batches.push(bRec);
        job.currentLabel = bRec.label;
        job.logs.push(`Stage 1: ${bRec.label}...`);
        const t0 = Date.now();

        const cur = store.getScripture(scId);
        const res = await runFormAutoFill(store, {
          formType: 'scripture',
          currentFormValues: {
            id: scId,
            titleEnglish: cur?.titleEnglish || scriptureName,
            titleSanskrit: cur?.titleSanskrit || '',
            realm: options.realm || cur?.realm || 'SACRED_HERITAGE',
            category: options.category || cur?.category || 'PRAKARANA_GRANTHAS',
            contentEngine,
            authenticityTier: options.authenticityTier || cur?.authenticityTier || 'CANONICAL_SHASTRIC',
            regionOrigin: options.regionOrigin || cur?.regionOrigin || 'UNIVERSAL',
            primaryLanguage: options.primaryLanguage || cur?.primaryLanguage || (contentEngine === 'DIRECT_READING' ? 'ne' : 'sa'),
          },
          useContext: false,
          languages: ['en', 'ne', 'hi', 'sa'],
          instruction: `${isFullNew ? `Create complete authentic scripture metadata for "${scriptureName}".` : `Enrich missing multilingual metadata for "${cur?.titleEnglish || scId}".`} ${instruction}`.trim(),
          model,
        });
        const fd = res.formData || {};
        ensureBackup();
        const savedSc = store.upsertScripture({
          ...(cur || {}),
          id: scId,
          createFirstChapter: false,
          titleEnglish: cur?.titleEnglish || fd.titleEnglish || scriptureName || scId,
          titleSanskrit: cur?.titleSanskrit || fd.titleSanskrit || '',
          realm: cur?.realm || options.realm || fd.realm || 'SACRED_HERITAGE',
          category: cur?.category || options.category || fd.category || 'PRAKARANA_GRANTHAS',
          contentEngine: cur?.contentEngine || contentEngine,
          authenticityTier: cur?.authenticityTier || options.authenticityTier || fd.authenticityTier || 'CANONICAL_SHASTRIC',
          regionOrigin: cur?.regionOrigin || options.regionOrigin || fd.regionOrigin || 'UNIVERSAL',
          primaryLanguage: cur?.primaryLanguage || options.primaryLanguage || fd.primaryLanguage || (contentEngine === 'DIRECT_READING' ? 'ne' : 'sa'),
          badgeSymbol: cur?.badgeSymbol || fd.badgeSymbol || 'ॐ',
          author: cur?.author || fd.authorEnglish || '',
          originPeriod: cur?.originPeriod || fd.originEnglish || '',
          centralTheme: cur?.centralTheme || fd.centralThemeEnglish || '',
          summary: cur?.summary || fd.summaryEnglish || '',
          titles: {
            en: cur?.titles?.en || fd.titleEnglish || scriptureName || scId,
            sa: cur?.titles?.sa || fd.titleSanskrit || '',
            ne: cur?.titles?.ne || fd.titleNepali || '',
            hi: cur?.titles?.hi || fd.titleHindi || '',
          },
          translations: {
            en: { ...(cur?.translations?.en || {}), title: cur?.translations?.en?.title || fd.titleEnglish || scriptureName, author: cur?.translations?.en?.author || fd.authorEnglish || '', origin: cur?.translations?.en?.origin || fd.originEnglish || '', centralTheme: cur?.translations?.en?.centralTheme || fd.centralThemeEnglish || '', summary: cur?.translations?.en?.summary || fd.summaryEnglish || '' },
            ne: { ...(cur?.translations?.ne || {}), title: cur?.translations?.ne?.title || fd.titleNepali || '', author: cur?.translations?.ne?.author || fd.authorNepali || '', origin: cur?.translations?.ne?.origin || fd.originNepali || '', centralTheme: cur?.translations?.ne?.centralTheme || fd.centralThemeNepali || '', summary: cur?.translations?.ne?.summary || fd.summaryNepali || '' },
            hi: { ...(cur?.translations?.hi || {}), title: cur?.translations?.hi?.title || fd.titleHindi || '', author: cur?.translations?.hi?.author || fd.authorHindi || '', origin: cur?.translations?.hi?.origin || fd.originHindi || '', centralTheme: cur?.translations?.hi?.centralTheme || fd.centralThemeHindi || '', summary: cur?.translations?.hi?.summary || fd.summaryHindi || '' },
          },
        });
        job.scriptureId = savedSc.id;
        scId = savedSc.id;
        job.scriptureTitle = savedSc.titleEnglish;
        bRec.status = 'done';
        bRec.count = 1;
        bRec.durationMs = Date.now() - t0;
        st.doneBatches = 1;
        st.status = 'done';
        job.completedSteps++;
        job.appliedCount++;
        job.logs.push(`✓ Metadata saved for "${savedSc.titleEnglish}" (${savedSc.id}, ${savedSc.contentEngine}).`);
        job.updatedAt = Date.now();
      }

      // ---- STAGE 2: CHAPTER OUTLINES ----
      if (stagesReq.outlines && !job.cancelled) {
        await waitWhilePaused(job);
        const st = findStage('outlines');
        st.status = 'running';
        const bRec = { id: 'outlines_1', stage: 'outlines', label: `Chapter Outlines (${job.scriptureTitle})`, status: 'running', count: 0, error: null, durationMs: 0 };
        job.batches.push(bRec);
        job.currentLabel = bRec.label;
        job.logs.push(`Stage 2: Generating chapter outlines for ${job.scriptureTitle}...`);
        const t0 = Date.now();

        const outRes = await generateChapterOutlines(store, {
          scriptureId: scId,
          targetChapters,
          includePreliminary: Boolean(options.includePreliminary),
          includeConcluding: Boolean(options.includeConcluding),
          outlineMode: options.outlineMode || 'missing',
          instruction,
          model,
        });
        ensureBackup();
        const applied = store.addGeneratedChapters(scId, outRes.chapters || []);
        for (const outCh of outRes.chapters || []) {
          if (outCh.is_chapter !== false && Number(outCh.estimatedUnits) >= 1) {
            unitCountsByChapter[outCh.chapterNumber] = Number(outCh.estimatedUnits);
          }
        }
        const addedCount = applied?.addedCount ?? (outRes.chapters || []).length;
        bRec.status = 'done';
        bRec.count = addedCount;
        bRec.durationMs = Date.now() - t0;
        st.doneBatches = 1;
        st.status = 'done';
        job.completedSteps++;
        job.appliedCount += addedCount;
        const estSummary = Object.entries(unitCountsByChapter).slice(0, 6).map(([c, u]) => `Ch${c}:${u}`).join(', ');
        job.logs.push(`✓ Added ${addedCount} chapter/section outline(s) to ${job.scriptureTitle}.${estSummary ? ` (${estSummary}${Object.keys(unitCountsByChapter).length > 6 ? '...' : ''})` : ''}`);
        job.updatedAt = Date.now();
      }

      const liveSc = store.getScripture(scId);
      if (!liveSc) throw new Error(`Scripture "${scId}" not found after outline stage.`);
      const selectedChapterNums = Array.isArray(options.chapterNumbers) && options.chapterNumbers.length
        ? options.chapterNumbers.map(Number).filter(n => Number.isFinite(n) && n >= 1)
        : (options.chapterScope === 'empty'
            ? (liveSc.chapters || []).filter(c => c.is_chapter !== false && (c.unitCount ?? c.verseCount ?? 0) === 0).map(c => c.chapterNumber)
            : undefined);

      // ---- STAGE 3: CONTENT BATCHES (SHLOKA / READING BLOCKS / CHAPTER BODY / VIDHI) ----
      if (stagesReq.content && !job.cancelled) {
        await waitWhilePaused(job);
        const st = findStage('content');
        st.status = 'running';
        const scEngine = liveSc.contentEngine || contentEngine;

        if (scEngine === 'DIRECT_READING' && isChapterBodyMode) {
          const targetChs = (liveSc.chapters || []).filter(c => {
            if (selectedChapterNums?.length && !selectedChapterNums.includes(c.chapterNumber)) return false;
            return true;
          });
          const bodyLangs = languages.filter(l => ['en', 'ne', 'hi'].includes(l));
          const langsList = bodyLangs.length ? bodyLangs : ['en', 'ne', 'hi'];
          const overwriteMaster = contentMode === 'overwrite_chapter_body';
          const translateExistingOnly = contentMode === 'translate_chapter_body';
          const chTasks = [];
          for (const ch of targetChs) {
            const curBody = ch.chapterBody || {};
            const hasAllLangs = langsList.every(l => Boolean(String(curBody[l] || '').trim()));
            const hasAnyMaster = ['ne', 'hi', 'en'].some(l => Boolean(String(curBody[l] || '').trim()));
            if (translateExistingOnly && !hasAnyMaster) continue;
            if (options.skipExistingBody && hasAllLangs) continue;
            const bRec = {
              id: `body_ch${ch.chapterNumber}`,
              stage: 'content',
              label: `Ch ${ch.chapterNumber} Body (${langsList.map(l => l.toUpperCase()).join('/')})`,
              status: 'queued',
              count: 0,
              error: null,
              durationMs: 0,
            };
            job.batches.push(bRec);
            chTasks.push({ ch, batchRecord: bRec });
          }
          st.totalBatches = chTasks.length;
          job.totalSteps += Math.max(0, chTasks.length - 1);
          job.totalPlannedUnits += chTasks.length * langsList.length;

          if (chTasks.length) {
            job.logs.push(`Stage 3: ${translateExistingOnly ? 'Aligning' : 'Generating canonical'} chapter body + 1-to-1 translations across ${langsList.map(l => l.toUpperCase()).join('/')} for ${chTasks.length} chapter(s) (${concurrency}x parallel)...`);
            await runParallelBatchQueue(job, chTasks, concurrency, async ({ ch }) => {
              const latestCh = store.data.chapters.find(c => c.id === ch.id) || ch;
              const outcome = await populateChapterBodyWithParity(store, liveSc, latestCh, {
                bodyLangs: langsList,
                skipExistingBody: Boolean(options.skipExistingBody),
                overwriteMaster,
                translateExistingOnly,
                instruction,
                model,
                ensureBackup,
              });
              job.versesGenerated += outcome.savedCount;
              job.appliedCount += outcome.savedCount;
              st.doneBatches++;
              if (!outcome.skipped) {
                job.logs.push(`✓ Ch ${ch.chapterNumber} (${outcome.masterLang?.toUpperCase()} master → ${langsList.map(l => l.toUpperCase()).join('/')} synced): ${outcome.savedCount} language tab(s) saved.`);
              }
              return outcome.savedCount;
            });
          } else {
            job.logs.push('Stage 3: No chapter bodies needed processing.');
            job.completedSteps++;
          }
          st.status = job.cancelled ? 'stopped' : 'done';
        } else {
          if (unitsMode === 'auto') {
            const targetChsForCounts = (liveSc.chapters || []).filter(c => c.is_chapter !== false && (!selectedChapterNums?.length || selectedChapterNums.includes(c.chapterNumber)));
            const missingCounts = targetChsForCounts.filter(c => !unitCountsByChapter[c.chapterNumber] && !c.estimatedUnits);
            if (missingCounts.length) {
              job.currentLabel = `Analyzing authentic verse/unit count for ${missingCounts.length} chapter(s)...`;
              job.logs.push(`Analyzing authentic per-chapter structure for "${liveSc.titleEnglish}"...`);
              try {
                const resolvedCounts = await resolveAuthenticChapterCounts(store, liveSc, missingCounts.map(c => c.chapterNumber), { model });
                Object.assign(unitCountsByChapter, resolvedCounts);
                const summaryStr = Object.entries(resolvedCounts).slice(0, 8).map(([c, n]) => `Ch${c}=${n}`).join(', ');
                if (summaryStr) job.logs.push(`✓ Authentic per-chapter structure: ${summaryStr}${Object.keys(resolvedCounts).length > 8 ? '...' : ''}`);
              } catch (cntErr) {
                job.logs.push(`⚠ Could not auto-detect chapter counts (${cntErr.message}); using existing defaults.`);
              }
            }
          }
          const act = contentMode === 'overwrite' ? 'generate_verses' : 'fill_missing_verses';
          const plan = buildBatchTasks(store, liveSc, {
            action: act,
            chapterNumbers: selectedChapterNums,
            unitCountsByChapter: unitsMode === 'auto' ? unitCountsByChapter : {},
            versesPerChapter: unitsMode === 'fixed' ? unitsPerChapter : 0,
            batchSize,
            skipExisting: contentMode !== 'overwrite',
            unitType: unitTypeForEngine(scEngine),
          });
          st.totalBatches = plan.tasks.length;
          job.totalSteps += Math.max(0, plan.tasks.length - 1);
          job.totalPlannedUnits += plan.totalPlannedUnits;

          if (plan.tasks.length) {
            const queueItems = plan.tasks.map((task, idx) => {
              const firstN = task.numbers[0], lastN = task.numbers[task.numbers.length - 1];
              const r = firstN === lastN ? `#${firstN}` : `#${firstN}–${lastN}`;
              const bRec = {
                id: `content_${idx + 1}`,
                stage: 'content',
                label: `Ch ${task.chapter.chapterNumber} · ${r}`,
                status: 'queued',
                count: 0,
                error: null,
                durationMs: 0,
              };
              job.batches.push(bRec);
              return { task, batchRecord: bRec };
            });
            const prevContextByCh = new Map();
            job.logs.push(`Stage 3: Running ${plan.tasks.length} ${plan.unitType} batch(es) (${plan.totalPlannedUnits} units, ${concurrency}x parallel)...`);
            await runParallelBatchQueue(job, queueItems, concurrency, async ({ task }) => {
              const count = await executeScriptureBatchTask(store, liveSc, task, { job, instruction, model, prevContextByCh, ensureBackup });
              st.doneBatches++;
              return count;
            });
          } else {
            job.logs.push(`Stage 3: All planned ${plan.unitType} already exist (skipped ${plan.skippedUnits}).`);
            job.completedSteps++;
          }
          st.status = job.cancelled ? 'stopped' : 'done';
        }
        job.updatedAt = Date.now();
      }

      // ---- STAGE 4: PADACCHEDA WORD-BY-WORD BREAKDOWN ----
      if (stagesReq.wordBreakdown && !job.cancelled) {
        await waitWhilePaused(job);
        const st = findStage('word_breakdown');
        st.status = 'running';
        const overwriteWords = Boolean(options.overwriteWords);
        const targetVerses = store.data.verses
          .filter(v => v.scriptureId === scId)
          .filter(v => !selectedChapterNums?.length || selectedChapterNums.includes(v.chapterNumber))
          .filter(v => String(v.sanskritVerse || '').trim().length > 0)
          .filter(v => overwriteWords || !(Array.isArray(v.wordBreakdown) && v.wordBreakdown.length > 0))
          .sort((a, b) => (a.chapterNumber - b.chapterNumber) || (a.verseNumber - b.verseNumber));

        st.totalBatches = targetVerses.length;
        job.totalSteps += Math.max(0, targetVerses.length - 1);
        job.totalPlannedUnits += targetVerses.length;

        if (targetVerses.length) {
          const queueItems = targetVerses.map(v => {
            const bRec = {
              id: `words_${v.id}`,
              stage: 'word_breakdown',
              label: `Padaccheda ${v.chapterNumber}.${v.verseNumber}`,
              status: 'queued',
              count: 0,
              error: null,
              durationMs: 0,
            };
            job.batches.push(bRec);
            return { verse: v, batchRecord: bRec };
          });
          job.logs.push(`Stage 4: Generating Sanskrit Padaccheda word-by-word for ${targetVerses.length} verse(s) (${concurrency}x parallel)...`);
          await runParallelBatchQueue(job, queueItems, concurrency, async ({ verse }) => {
            const res = await runFormAutoFill(store, {
              formType: 'verse_words',
              currentFormValues: {
                scriptureId: verse.scriptureId,
                chapterNumber: verse.chapterNumber,
                verseNumber: verse.verseNumber,
                reference: verse.reference,
                sanskritVerse: verse.sanskritVerse,
                transliteration: verse.transliteration,
                anvayaEnglish: verse.anvaya,
                englishMeaning: verse.asItIsMeaning || verse.translations?.en?.meaning || '',
                nepaliMeaning: verse.translations?.ne?.meaning || '',
                hindiMeaning: verse.translations?.hi?.meaning || '',
              },
              selection: { type: 'verse', id: verse.id, scriptureId: verse.scriptureId, chapterNumber: verse.chapterNumber },
              instruction,
              model,
            });
            const words = res.formData?.wordBreakdown || [];
            if (!words.length) throw new Error(`No words returned for ${verse.chapterNumber}.${verse.verseNumber}`);
            const { enWords, neWords, hiWords } = splitMultilangWords(words);
            ensureBackup();
            const fresh = store.getVerse(verse.id) || verse;
            store.upsertVerse({
              ...fresh,
              wordBreakdown: enWords,
              translations: {
                ...(fresh.translations || {}),
                en: { ...(fresh.translations?.en || {}), words: enWords },
                ne: { ...(fresh.translations?.ne || {}), words: neWords },
                hi: { ...(fresh.translations?.hi || {}), words: hiWords },
              },
            });
            job.versesGenerated++;
            job.appliedCount++;
            st.doneBatches++;
            job.logs.push(`✓ Padaccheda ${verse.chapterNumber}.${verse.verseNumber}: ${enWords.length} words saved.`);
            return enWords.length;
          });
        } else {
          job.logs.push('Stage 4: All matching verses already have Padaccheda word-by-word breakdowns.');
          job.completedSteps++;
        }
        st.status = job.cancelled ? 'stopped' : 'done';
        job.updatedAt = Date.now();
      }

      // ---- STAGE 5: TRANSLATE MISSING EN/NE/HI ----
      if (stagesReq.translateMissing && !job.cancelled) {
        await waitWhilePaused(job);
        const st = findStage('translate');
        st.status = 'running';
        const refreshedSc = store.getScripture(scId) || liveSc;
        const bodyLangs = languages.filter(l => ['en', 'ne', 'hi'].includes(l));
        const bodyLangList = bodyLangs.length ? bodyLangs : ['en', 'ne', 'hi'];
        const chBodyTasks = refreshedSc.contentEngine === 'DIRECT_READING'
          ? (refreshedSc.chapters || [])
            .filter(c => !selectedChapterNums?.length || selectedChapterNums.includes(c.chapterNumber))
            .filter(c => {
              const b = c.chapterBody || {};
              const hasAny = ['ne', 'hi', 'en'].some(l => Boolean(String(b[l] || '').trim()));
              const missingAny = bodyLangList.some(l => !String(b[l] || '').trim());
              return hasAny && missingAny;
            })
            .map(ch => {
              const bRec = {
                id: `tr_body_${ch.chapterNumber}`,
                stage: 'translate',
                label: `Translate Ch ${ch.chapterNumber} Body`,
                status: 'queued',
                count: 0,
                error: null,
                durationMs: 0,
              };
              job.batches.push(bRec);
              return { ch, batchRecord: bRec };
            })
          : [];

        const plan = buildBatchTasks(store, refreshedSc, {
          action: 'translate_existing',
          chapterNumbers: selectedChapterNums,
          batchSize,
          unitType: unitTypeForEngine(refreshedSc.contentEngine),
        });
        const totalTrBatches = chBodyTasks.length + plan.tasks.length;
        st.totalBatches = totalTrBatches;
        job.totalSteps += Math.max(0, totalTrBatches - 1);
        job.totalPlannedUnits += chBodyTasks.length + plan.totalPlannedUnits;

        if (chBodyTasks.length) {
          job.logs.push(`Stage 5: Translating missing EN/NE/HI Chapter Body languages for ${chBodyTasks.length} chapter(s) (${concurrency}x parallel)...`);
          await runParallelBatchQueue(job, chBodyTasks, concurrency, async ({ ch }) => {
            const latestCh = store.data.chapters.find(c => c.id === ch.id) || ch;
            const outcome = await populateChapterBodyWithParity(store, refreshedSc, latestCh, {
              bodyLangs: bodyLangList,
              skipExistingBody: true,
              translateExistingOnly: true,
              instruction,
              model,
              ensureBackup,
            });
            job.versesGenerated += outcome.savedCount;
            job.appliedCount += outcome.savedCount;
            st.doneBatches++;
            return outcome.savedCount;
          });
        }

        if (plan.tasks.length && !job.cancelled) {
          const queueItems = plan.tasks.map((task, idx) => {
            const firstN = task.numbers[0], lastN = task.numbers[task.numbers.length - 1];
            const r = firstN === lastN ? `#${firstN}` : `#${firstN}–${lastN}`;
            const bRec = {
              id: `tr_${idx + 1}`,
              stage: 'translate',
              label: `Translate Ch ${task.chapter.chapterNumber} · ${r}`,
              status: 'queued',
              count: 0,
              error: null,
              durationMs: 0,
            };
            job.batches.push(bRec);
            return { task, batchRecord: bRec };
          });
          const prevContextByCh = new Map();
          job.logs.push(`Stage 5: Translating ${plan.totalPlannedUnits} existing unit(s) across ${plan.tasks.length} batch(es) (${concurrency}x parallel)...`);
          await runParallelBatchQueue(job, queueItems, concurrency, async ({ task }) => {
            const count = await executeScriptureBatchTask(store, refreshedSc, task, { job, instruction, model, prevContextByCh, ensureBackup });
            st.doneBatches++;
            return count;
          });
        }
        if (!chBodyTasks.length && !plan.tasks.length) {
          job.logs.push('Stage 5: No existing units or chapter bodies missing translations.');
          job.completedSteps++;
        }
        st.status = job.cancelled ? 'stopped' : 'done';
        job.updatedAt = Date.now();
      }

      if (!job.cancelled) {
        job.status = job.failedSteps ? 'completed_with_errors' : 'completed';
        job.currentLabel = job.failedSteps ? `Completed with ${job.failedSteps} failed batch(es)` : 'Pipeline Completed!';
        job.result.reply = `AI Agent finished "${job.scriptureTitle}": ${job.appliedCount} item(s) saved across ${job.completedSteps} step(s).${job.failedSteps ? ` ${job.failedSteps} batch(es) failed — click Retry to complete them.` : ''}`;
        job.logs.push(`🎉 Pipeline finished for "${job.scriptureTitle}".`);
      } else {
        job.status = 'stopped';
        job.currentLabel = 'Stopped by user';
        job.result.reply = `Stopped after ${job.completedSteps}/${job.totalSteps} step(s). ${job.appliedCount} item(s) were safely saved (Undo available). Click Retry to resume.`;
      }
      job.updatedAt = Date.now();
    } catch (err) {
      job.status = 'failed';
      job.error = err.message;
      job.currentLabel = 'Failed';
      for (const st of stages) if (st.status === 'running') st.status = 'failed';
      job.updatedAt = Date.now();
      job.logs.push(`Error: ${err.message}`);
      job.result.reply = `Pipeline stopped due to error (${err.message}). ${job.appliedCount} earlier item(s) were safely saved — click Retry to continue.`;
    }
  })();

  return job;
}

function devanagariDigitsToInt(str) {
  const map = { '०': '0', '१': '1', '२': '2', '३': '3', '४': '4', '५': '5', '६': '6', '७': '7', '८': '8', '९': '9' };
  const ascii = String(str || '').replace(/[०-९]/g, d => map[d] ?? d);
  const n = Number(ascii);
  return Number.isFinite(n) && n >= 1 ? n : null;
}

function splitSourceUnitsFromBlock(text, effectiveTarget) {
  let blocks = String(text || '').split(/\n\s*\n+/).map(s => s.trim()).filter(Boolean);
  if (blocks.length === 1 && effectiveTarget !== 'chapter_body' && /॥\s*[०-९0-9.\s]+॥/.test(blocks[0])) {
    blocks = blocks[0].split(/(?<=॥\s*[०-९0-9.\s]+॥)\s*/).map(s => s.trim()).filter(Boolean);
  }
  return blocks;
}

function splitSourceTextIntoChapters(rawText, defaultChapterNumber = 1) {
  const lines = String(rawText || '').replace(/\r\n/g, '\n').split('\n');
  const chHeadingRe = /^(?:#{1,3}\s*)?(?:chapter|adhyaya|sarga|kanda|parichheda|अध्यायः?|अध्याय|प्रथम|द्वितीय|तृतीय)\s*([0-9०-९]+)?(?:\s*[:.\-–—]\s*(.*))?$/i;
  const sections = [];
  let cur = null;
  let autoCh = 1;

  for (const line of lines) {
    const trimmed = line.trim();
    const m = trimmed.match(chHeadingRe);
    const hasExplicitNum = m && (m[1] || /^(?:#{1,3}\s*)?(?:chapter|adhyaya|अध्याय)/i.test(trimmed));
    if (m && (m[1] || trimmed.length < 70) && hasExplicitNum) {
      if (cur && cur.bodyLines.join('\n').trim()) sections.push(cur);
      const parsedNum = m[1] ? devanagariDigitsToInt(m[1]) : null;
      const chNum = parsedNum || autoCh++;
      if (parsedNum && parsedNum >= autoCh) autoCh = parsedNum + 1;
      cur = {
        chapterNumber: chNum,
        title: (m[2] || trimmed.replace(/^#+\s*/, '')).trim() || `Chapter ${chNum}`,
        bodyLines: [],
      };
    } else {
      if (!cur) cur = { chapterNumber: Number(defaultChapterNumber) || 1, title: `Chapter ${Number(defaultChapterNumber) || 1}`, bodyLines: [] };
      cur.bodyLines.push(line);
    }
  }
  if (cur && cur.bodyLines.join('\n').trim()) sections.push(cur);
  if (!sections.length && String(rawText || '').trim()) {
    return [{ chapterNumber: Number(defaultChapterNumber) || 1, title: `Chapter ${Number(defaultChapterNumber) || 1}`, text: String(rawText).trim() }];
  }
  return sections.map(s => ({
    chapterNumber: s.chapterNumber,
    title: s.title,
    text: s.bodyLines.join('\n').trim(),
  }));
}

function startSourceImportBatchJob(store, options = {}) {
  const sourceText = String(options.sourceText || '').trim();
  if (!sourceText) throw new Error('Paste source text or upload a .txt / .md file first.');

  const targetType = String(options.targetType || 'auto').trim();
  const updateMode = String(options.updateMode || 'preserve_upsert').trim();
  const chapterMode = String(options.chapterMode || 'single').trim(); // single | auto_split
  const chapterNumber = Math.max(1, Number(options.chapterNumber) || 1);
  const startVerseNumber = Math.max(1, Number(options.startVerseNumber) || 1);
  const languages = Array.isArray(options.languages) && options.languages.length ? options.languages : ['en', 'ne', 'hi', 'sa'];
  const instruction = String(options.instruction || '').trim();
  const concurrency = Math.max(1, Math.min(4, Number(options.concurrency) || 2));
  const batchSize = Math.max(1, Math.min(10, Number(options.batchSize) || 5));
  const autoApplyPerBatch = options.autoApplyPerBatch !== false;
  const model = options.model;
  const isKnowledge = ['dictionary', 'concepts', 'faqs', 'canon', 'calendar_events'].includes(targetType);

  let scId = String(options.scriptureId || '').trim();
  const isNewScripture = !isKnowledge && scId === '__new__';
  const newScriptureName = String(options.scriptureName || '').trim();
  if (isNewScripture && !newScriptureName) {
    throw new Error('Enter a name for the new scripture when creating from source text.');
  }
  if (!isKnowledge && !isNewScripture && !store.getScripture(scId)) {
    throw new Error('Select a valid target scripture (or choose "+ Create New Scripture from Source").');
  }
  if (isNewScripture) scId = slugId(options.newScriptureId || newScriptureName, 'scripture');

  const existingSc = !isKnowledge && !isNewScripture ? store.getScripture(scId) : null;
  const contentEngine = ['SHLOKA_STUDY', 'DIRECT_READING', 'RITUAL_VIDHI'].includes(options.contentEngine)
    ? options.contentEngine
    : (existingSc?.contentEngine || (targetType === 'chapter_body' || targetType === 'reading_blocks' ? 'DIRECT_READING' : targetType === 'vidhi_steps' ? 'RITUAL_VIDHI' : 'SHLOKA_STUDY'));

  const jobId = randomUUID();
  const stages = [];
  if (isNewScripture) stages.push({ id: 'metadata', title: 'Create Scripture Metadata', status: 'pending', totalBatches: 1, doneBatches: 0 });
  stages.push({ id: 'source_batches', title: `Import & Translate (${targetType})`, status: 'pending', totalBatches: 0, doneBatches: 0 });

  const titleDisplay = isKnowledge
    ? `${targetType} Source Import`
    : (existingSc?.titleEnglish || newScriptureName || scId);

  const job = {
    id: jobId,
    kind: 'source_import',
    pipelineType: 'source_import',
    type: 'source_import',
    unitType: targetType,
    collection: isKnowledge ? targetType : null,
    scriptureId: isKnowledge ? null : scId,
    scriptureTitle: titleDisplay,
    status: 'running',
    cancelled: false,
    paused: false,
    concurrency,
    autoApplyPerBatch,
    totalSteps: stages.length,
    completedSteps: 0,
    failedSteps: 0,
    totalPlannedUnits: 0,
    skippedUnits: 0,
    versesGenerated: 0,
    appliedCount: 0,
    currentLabel: 'Analyzing source file & preparing parallel batches...',
    activeWorkers: [],
    stages,
    batches: [],
    createdAt: Date.now(),
    updatedAt: Date.now(),
    optionsSnapshot: { ...options, scriptureId: isKnowledge ? null : scId },
    logs: [`📄 Source / .txt Import started for "${titleDisplay}" (${concurrency}x parallel)...`],
    result: {
      reply: '',
      commandSummary: `SOURCE_IMPORT_BATCH ${targetType} ${scId || ''}`.trim(),
      accuracyNote: 'All source shlokas/prose are preserved verbatim while generating multilingual breakdowns in parallel batches.',
      executionPlan: null,
      changeset: {
        categories: [], scriptures: [], chapters: [], verses: [],
        reading_blocks: [], vidhi_steps: [], dictionary: [], concepts: [], faqs: [], canon: [], calendar_events: [], deletions: [],
      },
    },
    error: null,
  };
  jobs.set(jobId, job);
  trimOldJobs();

  (async () => {
    let createdInitialBackup = false;
    const ensureBackup = () => {
      if (!createdInitialBackup) {
        store.createBackup(`ai_source_${scId || targetType}`);
        createdInitialBackup = true;
      }
    };

    try {
      if (isNewScripture && !job.cancelled) {
        await waitWhilePaused(job);
        const stMeta = stages.find(s => s.id === 'metadata');
        stMeta.status = 'running';
        const bRec = { id: 'src_meta', stage: 'metadata', label: `Create Scripture (${newScriptureName})`, status: 'running', count: 0, error: null, durationMs: 0 };
        job.batches.push(bRec);
        job.currentLabel = bRec.label;
        const t0 = Date.now();
        const res = await runFormAutoFill(store, {
          formType: 'scripture',
          currentFormValues: {
            id: scId,
            titleEnglish: newScriptureName,
            category: options.category || 'PRAKARANA_GRANTHAS',
            realm: options.realm || 'SACRED_HERITAGE',
            contentEngine,
          },
          useContext: false,
          languages: ['en', 'ne', 'hi', 'sa'],
          instruction: `Create complete authentic scripture metadata for "${newScriptureName}" based on this source excerpt:\n${sourceText.slice(0, 600)}`,
          model,
        });
        const fd = res.formData || {};
        ensureBackup();
        const savedSc = store.upsertScripture({
          id: scId,
          titleEnglish: fd.titleEnglish || newScriptureName,
          titleSanskrit: fd.titleSanskrit || '',
          category: options.category || fd.category || 'PRAKARANA_GRANTHAS',
          realm: options.realm || fd.realm || 'SACRED_HERITAGE',
          contentEngine,
          authenticityTier: fd.authenticityTier || 'CANONICAL_SHASTRIC',
          primaryLanguage: contentEngine === 'DIRECT_READING' ? 'ne' : 'sa',
          author: fd.authorEnglish || '',
          centralTheme: fd.centralThemeEnglish || '',
          summary: fd.summaryEnglish || '',
          titles: { en: fd.titleEnglish || newScriptureName, sa: fd.titleSanskrit || '', ne: fd.titleNepali || '', hi: fd.titleHindi || '' },
          translations: {
            en: { title: fd.titleEnglish || newScriptureName, author: fd.authorEnglish || '', centralTheme: fd.centralThemeEnglish || '', summary: fd.summaryEnglish || '' },
            ne: { title: fd.titleNepali || '', author: fd.authorNepali || '', centralTheme: fd.centralThemeNepali || '', summary: fd.summaryNepali || '' },
            hi: { title: fd.titleHindi || '', author: fd.authorHindi || '', centralTheme: fd.centralThemeHindi || '', summary: fd.summaryHindi || '' },
          },
        });
        scId = savedSc.id;
        job.scriptureId = scId;
        job.scriptureTitle = savedSc.titleEnglish;
        bRec.status = 'done';
        bRec.count = 1;
        bRec.durationMs = Date.now() - t0;
        stMeta.doneBatches = 1;
        stMeta.status = 'done';
        job.completedSteps++;
        job.appliedCount++;
        job.logs.push(`✓ Created scripture "${savedSc.titleEnglish}" (${scId}).`);
      }

      const stMain = stages.find(s => s.id === 'source_batches');
      stMain.status = 'running';

      if (isKnowledge) {
        const linesOrBlocks = sourceText.split(/\n\s*\n+/).length > 1
          ? sourceText.split(/\n\s*\n+/).map(s => s.trim()).filter(Boolean)
          : sourceText.split('\n').map(s => s.trim()).filter(Boolean);
        const chunks = chunkArray(linesOrBlocks, Math.max(3, batchSize));
        stMain.totalBatches = chunks.length;
        job.totalSteps += Math.max(0, chunks.length - 1);
        job.totalPlannedUnits = linesOrBlocks.length;

        const queueItems = chunks.map((slice, idx) => {
          const bRec = { id: `src_kn_${idx + 1}`, stage: 'source_batches', label: `${targetType} Chunk ${idx + 1}/${chunks.length}`, status: 'queued', count: 0, error: null, durationMs: 0 };
          job.batches.push(bRec);
          return { sliceText: slice.join('\n\n'), batchRecord: bRec };
        });

        await runParallelBatchQueue(job, queueItems, concurrency, async ({ sliceText }, idx) => {
          const res = await runSourceTextImport(store, {
            targetType,
            updateMode,
            sourceText: sliceText,
            instruction,
            languages,
            model,
          });
          const items = res.changeset?.[targetType] || [];
          if (items.length) {
            job.result.changeset[targetType].push(...items);
            job.versesGenerated += items.length;
            if (autoApplyPerBatch) {
              ensureBackup();
              store.applyChangeset({ [targetType]: items }, `ai_source_${targetType}`, { skipBackup: true });
              job.appliedCount += items.length;
            }
          }
          stMain.doneBatches++;
          job.logs.push(`✓ Chunk ${idx + 1}/${chunks.length}: ${items.length} ${targetType} record(s) processed.`);
          return items.length;
        });
      } else {
        const sc = store.getScripture(scId);
        if (!sc) throw new Error(`Scripture "${scId}" not found.`);
        const effectiveTarget = targetType && targetType !== 'auto'
          ? targetType
          : (sc.contentEngine === 'DIRECT_READING'
            ? 'reading_blocks'
            : sc.contentEngine === 'RITUAL_VIDHI'
              ? 'vidhi_steps'
              : 'verses');

        const chSections = chapterMode === 'auto_split'
          ? splitSourceTextIntoChapters(sourceText, chapterNumber)
          : [{ chapterNumber, title: `Chapter ${chapterNumber}`, text: sourceText }];

        // Ensure every chapter exists in store before batching
        for (const sec of chSections) {
          const existsCh = store.data.chapters.find(c => c.scriptureId === scId && c.chapterNumber === sec.chapterNumber);
          if (!existsCh) {
            ensureBackup();
            store.upsertChapter({
              scriptureId: scId,
              chapterNumber: sec.chapterNumber,
              titleEnglish: sec.title || `Chapter ${sec.chapterNumber}`,
            });
          }
        }

        const tasks = [];
        for (const sec of chSections) {
          if (effectiveTarget === 'chapter_body') {
            const bRec = {
              id: `src_body_${sec.chapterNumber}`,
              stage: 'source_batches',
              label: `Ch ${sec.chapterNumber} Body`,
              status: 'queued',
              count: 0,
              error: null,
              durationMs: 0,
            };
            job.batches.push(bRec);
            tasks.push({ chNum: sec.chapterNumber, sliceText: sec.text, startUnit: 1, mode: 'chapter_body', batchRecord: bRec });
          } else {
            const units = splitSourceUnitsFromBlock(sec.text, effectiveTarget);
            let cursor = sec.chapterNumber === chapterNumber ? startVerseNumber : 1;
            for (const slice of chunkArray(units, batchSize)) {
              const first = cursor, last = cursor + slice.length - 1;
              const bRec = {
                id: `src_ch${sec.chapterNumber}_${first}`,
                stage: 'source_batches',
                label: `Ch ${sec.chapterNumber} · #${first}${last > first ? `–${last}` : ''}`,
                status: 'queued',
                count: 0,
                error: null,
                durationMs: 0,
              };
              job.batches.push(bRec);
              tasks.push({ chNum: sec.chapterNumber, sliceText: slice.join('\n\n'), startUnit: cursor, mode: effectiveTarget, batchRecord: bRec });
              cursor += slice.length;
            }
          }
        }

        stMain.totalBatches = tasks.length;
        job.totalSteps += Math.max(0, tasks.length - 1);
        job.totalPlannedUnits += tasks.length;
        job.logs.push(`Split source into ${chSections.length} chapter(s) and ${tasks.length} batch(es) (${concurrency}x parallel)...`);

        await runParallelBatchQueue(job, tasks, concurrency, async task => {
          const res = await runSourceTextImport(store, {
            scriptureId: scId,
            chapterNumber: task.chNum,
            startVerseNumber: task.startUnit,
            sourceText: task.sliceText,
            instruction,
            targetType: task.mode,
            updateMode,
            languages,
            model,
          });
          const key = task.mode === 'chapter_body' ? 'chapters' : task.mode;
          const items = res.changeset?.[key] || [];
          if (items.length) {
            job.result.changeset[key].push(...items);
            job.versesGenerated += items.length;
            if (autoApplyPerBatch) {
              ensureBackup();
              store.applyChangeset({ [key]: items }, `ai_source_${scId}`, { skipBackup: true });
              job.appliedCount += items.length;
            }
          }
          stMain.doneBatches++;
          job.logs.push(`✓ Ch ${task.chNum} (${task.batchRecord.label}): ${items.length} unit(s) saved.`);
          return items.length;
        });
      }

      if (!job.cancelled) {
        stMain.status = job.failedSteps ? 'completed_with_errors' : 'done';
        job.status = job.failedSteps ? 'completed_with_errors' : 'completed';
        job.currentLabel = job.failedSteps ? `Completed with ${job.failedSteps} failed batch(es)` : 'Source Import Completed!';
        job.result.reply = `Imported & translated ${job.appliedCount || job.versesGenerated} item(s) from source text across ${job.completedSteps} batch(es).`;
      } else {
        stMain.status = 'stopped';
        job.status = 'stopped';
        job.result.reply = `Stopped after ${job.completedSteps}/${job.totalSteps} batches (${job.appliedCount} saved).`;
      }
      job.updatedAt = Date.now();
    } catch (err) {
      for (const s of stages) if (s.status === 'running') s.status = 'failed';
      job.status = 'failed';
      job.error = err.message;
      job.currentLabel = 'Failed';
      job.updatedAt = Date.now();
      job.logs.push(`Error: ${err.message}`);
    }
  })();

  return job;
}

module.exports = {
  PROVIDERS,
  FORM_AUTOFILL_SCHEMAS,
  getAiStatus,
  saveAiConfig,
  runFormAutoFill,
  runChapterBodyAi,
  populateChapterBodyWithParity,
  runNaturalLanguagePrompt,
  runSourceTextImport,
  generateChapterOutlines,
  resolveAuthenticChapterCounts,
  planAgentMission,
  startAgentPipelineJob,
  startSourceImportBatchJob,
  splitSourceTextIntoChapters,
  startMultiChapterJob,
  listJobs,
  getJob,
  cancelJob,
  pauseJob,
  resumeJob,
  retryJob,
  findMentionedScriptures,
  buildContextSummary,
  normalizeAiChangeset,
  buildBatchTasks,
  detectBulkGenerationIntent,
};
