'use strict';

const fs = require('node:fs');
const path = require('node:path');
const zlib = require('node:zlib');
const { createHash } = require('node:crypto');
const { DEFAULT_CALENDAR_EVENTS } = require('./default_calendar_events');

const ASHTAVAKRA_GITA_ID = 'ashtavakra_gita';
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
  'calendar_events',
];

const DICTIONARY_CATEGORIES = [
  'Tattva (Ontology)',
  'Pramana (Epistemology)',
  'Sadhana (Practice)',
  'Consciousness (चेतना)',
  'Moksha (Liberation)',
  'Cosmology (सृष्टि)',
];

function normalizeDictionaryCategory(raw) {
  const s = String(raw || '').trim();
  if (!s) return DICTIONARY_CATEGORIES[0];
  const lower = s.toLowerCase();
  const exact = DICTIONARY_CATEGORIES.find(c => c.toLowerCase() === lower);
  if (exact) return exact;
  if (/pramana|epistem|jnana|knowledge|logic|adhyasa|perception|inference/.test(lower)) {
    return 'Pramana (Epistemology)';
  }
  if (/sadhana|practice|karmakanda|karma-kanda|agama|tantra|puja|pūjā|ritual|vidhi|yoga|dharma|bhakti|ethics/.test(lower)) {
    return 'Sadhana (Practice)';
  }
  if (/consciousness|चेतना|चैतन्य|chaitanya|cit|sakshi|turiya|antahkarana|avastha|awareness/.test(lower)) {
    return 'Consciousness (चेतना)';
  }
  if (/moksha|liberation|mukti|kaivalya|nirvana|freedom/.test(lower)) {
    return 'Moksha (Liberation)';
  }
  if (/cosmology|सृष्टि|cosmos|samsara|karma|punarjanma|creation|universe|jagat|loka/.test(lower)) {
    return 'Cosmology (सृष्टि)';
  }
  return 'Tattva (Ontology)';
}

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
    titleSanskrit: 'वेदाः सूक्तानि च',
    stream: 'Śruti Saṃhitā',
    description: 'Ṛgveda, Yajurveda, Sāmaveda, Atharvaveda, Brāhmaṇas, Āraṇyakas, Puruṣa Sūkta, Śrī Sūkta, and Śatarudrīya.',
    titles: {
      en: 'Vedas & Sūktas',
      sa: 'वेदाः सूक्तानि च',
      ne: 'वेद र सूक्तहरू',
      hi: 'वेद और सूक्त',
    },
    streams: {
      en: 'Śruti Saṃhitā',
      ne: 'श्रुति संहिता',
      hi: 'श्रुति संहिता',
    },
    descriptions: {
      en: 'Ṛgveda, Yajurveda, Sāmaveda, Atharvaveda, Brāhmaṇas, Āraṇyakas, Puruṣa Sūkta, Śrī Sūkta, and Śatarudrīya.',
      ne: 'ऋग्वेद, यजुर्वेद, सामवेद, अथर्ववेद, ब्राह्मण, आरण्यक, पुरुष सूक्त, श्री सूक्त र शतरुद्रीय।',
      hi: 'ऋग्वेद, यजुर्वेद, सामवेद, अथर्ववेद, ब्राह्मण, आरण्यक, पुरुष सूक्त, श्री सूक्त और शतरुद्रीय।',
    },
    sortOrder: 5,
  },
  {
    code: 'ITIHASA',
    realm: 'SACRED_HERITAGE',
    titleEnglish: 'Itihāsa (Epics)',
    titleSanskrit: 'इतिहासः',
    stream: 'Epic Heritage',
    description: 'Vālmīki Rāmāyaṇa, Mahābhārata, Harivaṃśa, and Yoga Vāsiṣṭha.',
    titles: {
      en: 'Itihāsa (Epics)',
      sa: 'इतिहासः',
      ne: 'इतिहास (महाकाव्य)',
      hi: 'इतिहास (महाकाव्य)',
    },
    streams: {
      en: 'Epic Heritage',
      ne: 'इतिहास र महाकाव्य',
      hi: 'इतिहास और महाकाव्य',
    },
    descriptions: {
      en: 'Vālmīki Rāmāyaṇa, Mahābhārata, Harivaṃśa, and Yoga Vāsiṣṭha.',
      ne: 'वाल्मीकि रामायण, महाभारत, हरिवंश र योगवासिष्ठ।',
      hi: 'वाल्मीकि रामायण, महाभारत, हरिवंश और योगवासिष्ठ।',
    },
    sortOrder: 6,
  },
  {
    code: 'PURANAS',
    realm: 'SACRED_HERITAGE',
    titleEnglish: 'Purāṇas & Māhātmyas',
    titleSanskrit: 'पुराणानि माहात्म्यानि च',
    stream: 'Paurāṇika Tradition',
    description: 'Śrīmad Bhāgavata Purāṇa, Śiva Purāṇa, Viṣṇu Purāṇa, Garuḍa Purāṇa, Devī Bhāgavata, and Devī Māhātmya (Durgā Saptaśatī).',
    titles: {
      en: 'Purāṇas & Māhātmyas',
      sa: 'पुराणानि माहात्म्यानि च',
      ne: 'पुराण र माहात्म्यहरू',
      hi: 'पुराण और माहात्म्य',
    },
    streams: {
      en: 'Paurāṇika Tradition',
      ne: 'पौराणिक परम्परा',
      hi: 'पौराणिक परम्परा',
    },
    descriptions: {
      en: 'Śrīmad Bhāgavata Purāṇa, Śiva Purāṇa, Viṣṇu Purāṇa, Garuḍa Purāṇa, Devī Bhāgavata, and Devī Māhātmya (Durgā Saptaśatī).',
      ne: 'श्रीमद्भागवत महापुराण, शिव पुराण, विष्णु पुराण, गरुड पुराण, देवी भागवत र देवी माहात्म्य (दुर्गा सप्तशती)।',
      hi: 'श्रीमद्भागवत महापुराण, शिव पुराण, विष्णु पुराण, गरुड़ पुराण, देवी भागवत और देवी माहात्म्य (दुर्गा सप्तशती)।',
    },
    sortOrder: 7,
  },
  {
    code: 'KATHA',
    realm: 'SACRED_HERITAGE',
    titleEnglish: 'Vrata & Kathā',
    titleSanskrit: 'व्रत-कथाः',
    stream: 'Vrata & Moral Storytelling',
    description: 'Satyanārāyaṇa Vrata Kathā, Shree Swasthani, Karvā Cauth / Teej / Ekādaśī Vrata Kathās, Pañcatantra, and Hitopadeśa.',
    titles: {
      en: 'Vrata & Kathā',
      sa: 'व्रत-कथाः',
      ne: 'व्रत र कथा',
      hi: 'व्रत और कथा',
    },
    streams: {
      en: 'Vrata & Moral Storytelling',
      ne: 'व्रत र नीति कथा',
      hi: 'व्रत और नीति कथा',
    },
    descriptions: {
      en: 'Satyanārāyaṇa Vrata Kathā, Shree Swasthani, Karvā Cauth / Teej / Ekādaśī Vrata Kathās, Pañcatantra, and Hitopadeśa.',
      ne: 'सत्यनारायण व्रत कथा, श्री स्वस्थानी, तीज / एकादशी व्रत कथा, पञ्चतन्त्र र हितोपदेश।',
      hi: 'सत्यनारायण व्रत कथा, श्री स्वस्थानी, करवा चौथ / तीज / एकादशी व्रत कथा, पंचतंत्र और हितोपदेश।',
    },
    sortOrder: 8,
  },
  {
    code: 'DARSHANA_YOGA',
    realm: 'SACRED_HERITAGE',
    titleEnglish: 'Darśana & Yoga',
    titleSanskrit: 'दर्शनं योगश्च',
    stream: 'Classical Philosophy & Yoga',
    description: 'Patañjali Yoga Sūtras, Sāṅkhya Kārikā, Nyāya Sūtras, Vaiśeṣika Sūtras, Pūrva Mīmāṁsā, and Haṭha Yoga Pradīpikā.',
    titles: {
      en: 'Darśana & Yoga',
      sa: 'दर्शनं योगश्च',
      ne: 'दर्शन र योग',
      hi: 'दर्शन और योग',
    },
    streams: {
      en: 'Classical Philosophy & Yoga',
      ne: 'षड्दर्शन र योग',
      hi: 'षड्दर्शन और योग',
    },
    descriptions: {
      en: 'Patañjali Yoga Sūtras, Sāṅkhya Kārikā, Nyāya Sūtras, Vaiśeṣika Sūtras, Pūrva Mīmāṁsā, and Haṭha Yoga Pradīpikā.',
      ne: 'पतञ्जलि योगसूत्र, सांख्य कारिका, न्याय सूत्र, वैशेषिक सूत्र, पूर्व मीमांसा र हठयोग प्रदीपिका।',
      hi: 'पतंजलि योगसूत्र, सांख्य कारिका, न्याय सूत्र, वैशेषिक सूत्र, पूर्व मीमांसा और हठयोग प्रदीपिका।',
    },
    sortOrder: 9,
  },
  {
    code: 'NITI_DHARMA',
    realm: 'SACRED_HERITAGE',
    titleEnglish: 'Dharma & Nīti Śāstras',
    titleSanskrit: 'धर्म-नीति-शास्त्राणि',
    stream: 'Dharma, Ethics & Polity',
    description: 'Manusmṛti, Yājñavalkya Smṛti, Vidura Nīti, Cāṇakya Nīti, and Kauṭilya Arthaśāstra.',
    titles: {
      en: 'Dharma & Nīti Śāstras',
      sa: 'धर्म-नीति-शास्त्राणि',
      ne: 'धर्म र नीतिशास्त्र',
      hi: 'धर्म और नीतिशास्त्र',
    },
    streams: {
      en: 'Dharma, Ethics & Polity',
      ne: 'धर्म, नीति र अर्थशास्त्र',
      hi: 'धर्म, नीति और अर्थशास्त्र',
    },
    descriptions: {
      en: 'Manusmṛti, Yājñavalkya Smṛti, Vidura Nīti, Cāṇakya Nīti, and Kauṭilya Arthaśāstra.',
      ne: 'मनुस्मृति, याज्ञवल्क्य स्मृति, विदुर नीति, चाणक्य नीति र कौटिल्य अर्थशास्त्र।',
      hi: 'मनुस्मृति, याज्ञवल्क्य स्मृति, विदुर नीति, चाणक्य नीति और कौटिल्य अर्थशास्त्र।',
    },
    sortOrder: 10,
  },
  {
    code: 'AGAMA_PUJA',
    realm: 'SACRED_HERITAGE',
    titleEnglish: 'Āgama, Tantra & Pūjā',
    titleSanskrit: 'आगम-तन्त्र-पूजाः',
    stream: 'Sacred Ritual & Sādhanā',
    description: 'Kāmikāgama, Pāñcarātra Saṃhitās, Mahānirvāṇa Tantra, Kulārṇava Tantra, Nitya Pūjā Vidhi, and Sandhyāvandana.',
    titles: {
      en: 'Āgama, Tantra & Pūjā',
      sa: 'आगम-तन्त्र-पूजाः',
      ne: 'आगम, तन्त्र र पूजा',
      hi: 'आगम, तन्त्र और पूजा',
    },
    streams: {
      en: 'Sacred Ritual & Sādhanā',
      ne: 'आगम, तन्त्र र नित्य पूजा विधि',
      hi: 'आगम, तन्त्र और नित्य पूजा विधि',
    },
    descriptions: {
      en: 'Kāmikāgama, Pāñcarātra Saṃhitās, Mahānirvāṇa Tantra, Kulārṇava Tantra, Nitya Pūjā Vidhi, and Sandhyāvandana.',
      ne: 'कामिकागम, पाञ्चरात्र संहिता, महानिर्वाण तन्त्र, कुलार्णव तन्त्र, नित्य पूजा विधि र सन्ध्यावन्दन।',
      hi: 'कामिकागम, पाञ्चरात्र संहिता, महानिर्वाण तन्त्र, कुलार्णव तन्त्र, नित्य पूजा विधि और सन्ध्यावन्दन।',
    },
    sortOrder: 11,
  },
  {
    code: 'STOTRAS',
    realm: 'SACRED_HERITAGE',
    titleEnglish: 'Stotras, Mantras & Bhakti',
    titleSanskrit: 'स्तोत्र-मन्त्र-भक्तिः',
    stream: 'Devotional Chants & Bhakti',
    description: 'Viṣṇu Sahasranāma, Lalitā Sahasranāma, Śiva Tāṇḍava Stotram, Hanumān Cālīsā, Rāmacaritamānasa, and Nārada Bhakti Sūtra.',
    titles: {
      en: 'Stotras, Mantras & Bhakti',
      sa: 'स्तोत्र-मन्त्र-भक्तिः',
      ne: 'स्तोत्र, मन्त्र र भक्ति',
      hi: 'स्तोत्र, मन्त्र और भक्ति',
    },
    streams: {
      en: 'Devotional Chants & Bhakti',
      ne: 'स्तोत्र, मन्त्र र भक्ति साहित्य',
      hi: 'स्तोत्र, मन्त्र और भक्ति साहित्य',
    },
    descriptions: {
      en: 'Viṣṇu Sahasranāma, Lalitā Sahasranāma, Śiva Tāṇḍava Stotram, Hanumān Cālīsā, Rāmacaritamānasa, and Nārada Bhakti Sūtra.',
      ne: 'विष्णु सहस्रनाम, ललिता सहस्रनाम, शिव ताण्डव स्तोत्रम्, हनुमान चालिसा, रामचरितमानस र नारद भक्ति सूत्र।',
      hi: 'विष्णु सहस्रनाम, ललिता सहस्रनाम, शिव ताण्डव स्तोत्रम्, हनुमान चालीसा, रामचरितमानस और नारद भक्ति सूत्र।',
    },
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

function cleanStringMap(obj) {
  const out = {};
  if (!obj || typeof obj !== 'object') return out;
  for (const [k, v] of Object.entries(obj)) {
    if (v === undefined || v === null) continue;
    const str = String(v).trim();
    if (str) out[k] = str;
  }
  return out;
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
  if (c === 'VEDA' || c === 'SAMHITA' || c === 'SUKTA' || c === 'SUKTAS' || c === 'BRAHMANA' || c === 'ARANYAKA') return 'VEDAS';
  if (c === 'EPICS' || c === 'RAMAYANA' || c === 'MAHABHARATA' || c === 'HARIVAMSA' || c === 'YOGA_VASISHTHA') return 'ITIHASA';
  if (c === 'PURANA' || c === 'MAHATMYA' || c === 'CHANDI' || c === 'SAPTASHATI' || c === 'DEVI_BHAGAVATA') return 'PURANAS';
  if (c === 'KATHAS' || c === 'VRATA' || c === 'VRATA_KATHA' || c === 'PURANAS_VRATA' || c === 'PURANA_VRATA' || c === 'LOK_KATHA' || c === 'PANCHATANTRA' || c === 'HITOPADESHA' || c === 'STORY' || c === 'STORIES') return 'KATHA';
  if (c === 'YOGA' || c === 'DARSHANA' || c === 'SANKHYA' || c === 'VAISHESHIKA' || c === 'MIMAMSA' || c === 'NYAYA_SUTRA') return 'DARSHANA_YOGA';
  if (c === 'NITI' || c === 'DHARMA' || c === 'SHASTRA' || c === 'SHASTRA_VIDYA' || c === 'SMRITI' || c === 'MANUSMRITI' || c === 'ARTHASHASTRA') return 'NITI_DHARMA';
  if (c === 'AGAMA' || c === 'TANTRA' || c === 'PUJA' || c === 'VIDHI' || c === 'SANDHYAVANDANA') return 'AGAMA_PUJA';
  if (c === 'STOTRA' || c === 'CHALISA' || c === 'MANTRA' || c === 'MANTRAS' || c === 'BHAKTI' || c === 'SAHASRANAMA' || c === 'RAMACHARITAMANASA') return 'STOTRAS';
  return c || 'PRAKARANA_GRANTHAS';
}

function defaultRealmForCategory(catCode) {
  return CORE_VEDANTA_CODES.has(catCode) ? 'CORE_VEDANTA' : 'SACRED_HERITAGE';
}

function normalizeScriptureMetadata(s) {
  if (s.id === 'durga_saptashati_chandi_path' && s.category === 'STOTRAS') {
    s.category = 'PURANAS';
  }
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
  s.titles = cleanStringMap(s.titles);
  s.translations = s.translations && typeof s.translations === 'object' ? s.translations : {};
  for (const loc of ['en', 'ne', 'hi']) {
    if (!s.translations[loc] || typeof s.translations[loc] !== 'object') {
      s.translations[loc] = {};
    } else {
      s.translations[loc] = cleanStringMap(s.translations[loc]);
    }
  }
  if (s.titles.ne && !s.translations.ne.title) s.translations.ne.title = s.titles.ne;
  if (s.titles.hi && !s.translations.hi.title) s.translations.hi.title = s.titles.hi;
  if (s.translations.ne.title && !s.titles.ne) s.titles.ne = s.translations.ne.title;
  if (s.translations.hi.title && !s.titles.hi) s.titles.hi = s.translations.hi.title;
  return s;
}

const SECTION_TYPES = {
  CHAPTER: { code: 'CHAPTER', is_chapter: true, sanskrit: 'अध्यायः', english: 'Main Chapter' },
  PURVANGA: { code: 'PURVANGA', is_chapter: false, sanskrit: 'पूर्वाङ्गम्', english: 'Preliminary (Pūrvāṅga)' },
  MANGALACHARANA: { code: 'MANGALACHARANA', is_chapter: false, sanskrit: 'मङ्गलाचरणम्', english: 'Invocation (Maṅgalācaraṇa)' },
  STUTI: { code: 'STUTI', is_chapter: false, sanskrit: 'स्तुतिः', english: 'Stuti (Hymn of Praise)' },
  DHYANA: { code: 'DHYANA', is_chapter: false, sanskrit: 'ध्यानम्', english: 'Dhyāna (Meditation / Nyāsa)' },
  UTTARANGA: { code: 'UTTARANGA', is_chapter: false, sanskrit: 'उत्तराङ्गम्', english: 'Concluding (Uttarāṅga)' },
  PHALASHRUTI: { code: 'PHALASHRUTI', is_chapter: false, sanskrit: 'फलश्रुतिः', english: 'Phalaśruti (Closing Fruit)' },
};

function isMainChapter(ch) {
  if (!ch) return true;
  if (ch.is_chapter !== undefined) return Boolean(ch.is_chapter);
  if (ch.isChapter !== undefined) return Boolean(ch.isChapter);
  return true;
}

function isGenericChapterTitle(ch) {
  if (!ch || ch.is_chapter === false) return false;
  const en = String(ch.titleEnglish || ch.titles?.en || '').trim();
  return !en || /^(?:chapter|adhyaya|adhyay|sarga|skandha|section)\s*\.?\s*\d*$/i.test(en);
}

const VALID_CONTENT_ENGINES = new Set(['SHLOKA_STUDY', 'DIRECT_READING', 'RITUAL_VIDHI']);

function normalizeEngineOrNull(val) {
  if (val == null || val === '' || String(val).trim().toUpperCase() === 'INHERIT') return null;
  const up = String(val).trim().toUpperCase();
  return VALID_CONTENT_ENGINES.has(up) ? up : null;
}

function resolveChapterEngine(ch, scripture = null) {
  if (scripture) {
    return normalizeEngineOrNull(scripture.contentEngine) || 'SHLOKA_STUDY';
  }
  const explicit = normalizeEngineOrNull(ch?.readingFormat ?? ch?.reading_format);
  if (explicit) return explicit;
  return 'SHLOKA_STUDY';
}

function countBodyParagraphs(chapterBody) {
  if (!chapterBody || typeof chapterBody !== 'object') return 0;
  let maxP = 0;
  for (const val of Object.values(chapterBody)) {
    const txt = String(val || '').trim();
    if (!txt) continue;
    const parts = txt.split(/\n\s*\n/).map(p => p.trim()).filter(Boolean);
    if (parts.length > maxP) maxP = parts.length;
  }
  return maxP;
}

function normalizeChapterMetadata(ch, scripture = null) {
  const isCh = isMainChapter(ch);
  ch.is_chapter = isCh;
  delete ch.isChapter;
  let secType = String(ch.sectionType || (isCh ? 'CHAPTER' : 'PURVANGA')).trim().toUpperCase();
  if (!SECTION_TYPES[secType]) {
    secType = isCh ? 'CHAPTER' : 'PURVANGA';
  }
  if (!isCh && secType === 'CHAPTER') secType = 'PURVANGA';
  if (isCh) secType = 'CHAPTER';
  ch.sectionType = secType;
  ch.sortOrder = Number.isFinite(Number(ch.sortOrder))
    ? Number(ch.sortOrder)
    : ((Number(ch.chapterNumber) || 1) * 100);
  ch.titles = ch.titles && typeof ch.titles === 'object' ? ch.titles : {};
  ch.summaries = ch.summaries && typeof ch.summaries === 'object' ? ch.summaries : {};
  if (ch.summary && !ch.summaries.en) ch.summaries.en = ch.summary;
  ch.vedanticReflection = ch.vedanticReflection && typeof ch.vedanticReflection === 'object' ? ch.vedanticReflection : {};

  // Chapters always follow the parent scripture's reading engine
  ch.readingFormat = null;
  delete ch.reading_format;

  const rawBody = ch.chapterBody !== undefined ? ch.chapterBody : ch.chapter_body;
  const cleanBody = {};
  if (rawBody && typeof rawBody === 'object') {
    for (const [k, v] of Object.entries(rawBody)) {
      const str = String(v || '').trim();
      if (str) cleanBody[k] = str;
    }
  }
  ch.chapterBody = cleanBody;
  delete ch.chapter_body;

  const effective = resolveChapterEngine(ch, scripture);
  ch.effectiveEngine = effective;
  if (ch.hasVerses === undefined && ch.has_verses !== undefined) {
    ch.hasVerses = Boolean(ch.has_verses);
  }
  delete ch.has_verses;
  ch.hasVerses = effective === 'SHLOKA_STUDY';
  return ch;
}

function compareChaptersOrder(a, b) {
  const sa = Number.isFinite(Number(a.sortOrder)) ? Number(a.sortOrder) : ((Number(a.chapterNumber) || 0) * 100);
  const sb = Number.isFinite(Number(b.sortOrder)) ? Number(b.sortOrder) : ((Number(b.chapterNumber) || 0) * 100);
  if (sa !== sb) return sa - sb;
  return (Number(a.chapterNumber) || 0) - (Number(b.chapterNumber) || 0);
}

function compareVersesOrder(a, b) {
  const sa = Number.isFinite(Number(a.sortOrder)) ? Number(a.sortOrder) : ((Number(a.verseNumber) || 0) * 100);
  const sb = Number.isFinite(Number(b.sortOrder)) ? Number(b.sortOrder) : ((Number(b.verseNumber) || 0) * 100);
  if (sa !== sb) return sa - sb;
  return (Number(a.verseNumber) || 0) - (Number(b.verseNumber) || 0);
}

function compareVersesForScripture(scriptureId, a, b) {
  if (scriptureId === ASHTAVAKRA_GITA_ID) {
    return (Number(a.verseNumber) || 0) - (Number(b.verseNumber) || 0);
  }
  return compareVersesOrder(a, b);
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
    }
    delete t.wordBreakdown;
    for (const field of ['meaning', 'commentary', 'contemplation', 'anvaya', 'source']) {
      if (t[field] !== undefined) {
        const trimmed = String(t[field] || '').trim();
        if (trimmed) t[field] = trimmed;
        else delete t[field];
      }
    }
    if (Array.isArray(t.words)) {
      t.words = t.words
        .filter(w => w && (String(w.sanskritWord || '').trim() || String(w.directMeaning || w.meaning || '').trim()))
        .map(w => ({
          sanskritWord: String(w.sanskritWord || '').trim(),
          transliteration: String(w.transliteration || '').trim(),
          grammaticalRole: String(w.grammaticalRole || '').trim(),
          directMeaning: String(w.directMeaning || w.meaning || '').trim(),
        }));
      if (!t.words.length) delete t.words;
    }
    const hasContent = Boolean(
      t.meaning || t.commentary || t.contemplation || t.anvaya || (Array.isArray(t.words) && t.words.length)
    );
    if (!hasContent) {
      delete translations[loc];
      continue;
    }
    if (!t.reviewStatus || !String(t.reviewStatus).trim()) t.reviewStatus = 'reviewed';
  }
  return translations;
}

const ACTIVE_STORES = new Set();
let exitHookRegistered = false;
function registerStoreExitHook(store) {
  ACTIVE_STORES.add(store);
  if (exitHookRegistered) return;
  exitHookRegistered = true;
  process.on('exit', () => {
    for (const st of ACTIVE_STORES) {
      if (st._pendingDiskWrite) {
        try {
          st._writeDisk(st._pendingDiskData || st.data, { sync: true });
        } catch {}
      }
    }
  });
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
    this._tmpSeq = 0;
    this._diskWriteVersion = 0;
    this._lastFlushedVersion = 0;
    this._pendingDiskWrite = false;
    this._undoStack = [];
    this._redoStack = [];
    this._suppressHistory = 0;
    this._maxHistory = 40;
    registerStoreExitHook(this);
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
    // Remove retired legacy PURANAS_VRATA group after migrating its scriptures to KATHA
    out.categories = out.categories.filter(c => c && c.code !== 'PURANAS_VRATA' && c.code !== 'PURANA_VRATA');
    // Sync canonical default categories (titles, order, streams, descriptions) while preserving any extra user-created categories
    const existingCatCodes = new Set(out.categories.map(c => c.code));
    for (const def of DEFAULT_CATEGORIES) {
      if (!existingCatCodes.has(def.code)) {
        out.categories.push(structuredClone(def));
        existingCatCodes.add(def.code);
      } else {
        const match = out.categories.find(c => c.code === def.code);
        if (match) {
          match.realm = def.realm;
          if (def.realm === 'SACRED_HERITAGE') {
            match.titleEnglish = def.titleEnglish;
            match.titleSanskrit = def.titleSanskrit;
            match.stream = def.stream;
            match.description = def.description;
            match.sortOrder = def.sortOrder;
            if (def.titles) match.titles = structuredClone(def.titles);
            if (def.streams) match.streams = structuredClone(def.streams);
            if (def.descriptions) match.descriptions = structuredClone(def.descriptions);
          }
        }
      }
    }
    out.categories.sort((a, b) => (a.sortOrder ?? 999) - (b.sortOrder ?? 999));
    for (const cat of out.categories) {
      if (!cat.realm) {
        cat.realm = defaultRealmForCategory(categoryCode(cat.code));
      }
    }
    for (const col of COLLECTIONS) {
      out[col] = Array.isArray(input?.[col]) ? input[col].filter(r => r && r.isDeleted !== true) : [];
    }
    if (!out.calendar_events.length) {
      out.calendar_events = structuredClone(DEFAULT_CALENDAR_EVENTS);
    } else {
      for (const ev of out.calendar_events) {
        if (!ev.calendarSystem) {
          ev.calendarSystem = String(ev.dateType || 'LUNAR_TITHI').toUpperCase() === 'LUNAR_TITHI' ? 'LUNAR' : 'SOLAR';
        }
      }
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
      normalizeChapterMetadata(ch);
    }
    for (const d of out.dictionary) {
      d.category = normalizeDictionaryCategory(d.category);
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
      if (v.scriptureId === ASHTAVAKRA_GITA_ID) {
        v.sortOrder = (Number(v.chapterNumber) || 1) * 1000 + (Number(v.verseNumber) || 0);
      }
    }
    return out;
  }

  _recomputeDerived() {
    const scriptureById = new Map(this.data.scriptures.map(s => [s.id, s]));
    const chaptersByKey = new Map();
    const chaptersByScripture = new Map();
    const verseCountByChapter = new Map();
    const blockCountByChapter = new Map();
    const stepCountByChapter = new Map();

    for (const ch of this.data.chapters) {
      const sc = scriptureById.get(ch.scriptureId) || null;
      normalizeChapterMetadata(ch, sc);
      const key = `${ch.scriptureId}:${ch.chapterNumber}`;
      if (isMainChapter(ch) || !chaptersByKey.has(key)) chaptersByKey.set(key, ch);
      if (!chaptersByScripture.has(ch.scriptureId)) chaptersByScripture.set(ch.scriptureId, []);
      chaptersByScripture.get(ch.scriptureId).push(ch);
    }
    for (const arr of chaptersByScripture.values()) {
      arr.sort(compareChaptersOrder);
      let mainIdx = 0;
      for (const ch of arr) {
        ch.displayChapterNumber = isMainChapter(ch) ? (++mainIdx) : null;
      }
    }

    for (const v of this.data.verses) {
      const key = `${v.scriptureId}:${v.chapterNumber}`;
      verseCountByChapter.set(key, (verseCountByChapter.get(key) || 0) + 1);
      const sc = scriptureById.get(v.scriptureId);
      const ch = chaptersByKey.get(key);
      if (sc && !v.scriptureTitle) v.scriptureTitle = sc.titleSanskrit || sc.titleEnglish;
      if (ch && !v.chapterTitle) v.chapterTitle = ch.titleSanskrit || ch.titleEnglish;
      if (!v.reference) v.reference = `${v.chapterNumber}.${v.verseNumber}`;
    }
    for (const b of this.data.reading_blocks) {
      const key = `${b.scriptureId}:${b.chapterNumber || 1}`;
      blockCountByChapter.set(key, (blockCountByChapter.get(key) || 0) + 1);
    }
    for (const st of this.data.vidhi_steps) {
      const key = `${st.scriptureId}:${st.chapterNumber || 1}`;
      stepCountByChapter.set(key, (stepCountByChapter.get(key) || 0) + 1);
    }
    for (const ch of this.data.chapters) {
      const key = `${ch.scriptureId}:${ch.chapterNumber}`;
      ch.verseCount = verseCountByChapter.get(key) || 0;
      ch.blockCount = blockCountByChapter.get(key) || 0;
      ch.stepCount = stepCountByChapter.get(key) || 0;
      ch.paragraphCount = countBodyParagraphs(ch.chapterBody);
      ch.hasBodyText = ch.paragraphCount > 0;
      if (ch.effectiveEngine === 'DIRECT_READING') {
        ch.unitCount = ch.blockCount || ch.paragraphCount || ch.verseCount || 0;
      } else if (ch.effectiveEngine === 'RITUAL_VIDHI') {
        ch.unitCount = ch.stepCount || ch.blockCount || ch.paragraphCount || 0;
      } else {
        ch.unitCount = ch.verseCount || ch.blockCount || ch.paragraphCount || ch.stepCount || 0;
      }
    }

    for (const s of this.data.scriptures) {
      const scChs = chaptersByScripture.get(s.id) || [];
      let mainChCount = 0;
      let extraChCount = 0;
      let vCount = 0, bCount = 0, stCount = 0, extraUnits = 0;
      for (const ch of scChs) {
        if (isMainChapter(ch)) {
          mainChCount++;
          vCount += ch.verseCount || 0;
          bCount += ch.blockCount || 0;
          stCount += ch.stepCount || 0;
        } else {
          extraChCount++;
          extraUnits += ch.unitCount || 0;
        }
      }
      if (scChs.length > 0) s.totalChapters = mainChCount;
      s.totalVerses = vCount;
      s.totalBlocks = bCount;
      s.totalSteps = stCount;
      s.totalUnits = vCount || bCount || stCount || 0;
      s.extraSectionsCount = extraChCount;
      s.extraUnitsCount = extraUnits;
    }
  }

  _renameWithRetrySync(tmp, dest) {
    let lastErr;
    for (let attempt = 0; attempt < 3; attempt++) {
      try {
        fs.renameSync(tmp, dest);
        return;
      } catch (err) {
        lastErr = err;
        if (err.code !== 'EPERM' && err.code !== 'EBUSY') throw err;
      }
    }
    throw lastErr;
  }

  async _renameWithRetryAsync(tmp, dest) {
    let lastErr;
    for (let attempt = 0; attempt < 3; attempt++) {
      try {
        await fs.promises.rename(tmp, dest);
        return;
      } catch (err) {
        lastErr = err;
        if (err.code !== 'EPERM' && err.code !== 'EBUSY') throw err;
        await new Promise(r => setTimeout(r, 15));
      }
    }
    throw lastErr;
  }

  _writeDisk(data = this.data, { sync = false } = {}) {
    data.meta.updatedAt = new Date().toISOString();
    const version = ++this._diskWriteVersion;
    if (sync) {
      if (this._diskWriteTimer) {
        clearTimeout(this._diskWriteTimer);
        this._diskWriteTimer = null;
      }
      fs.mkdirSync(path.dirname(this.workspaceFile), { recursive: true });
      const tmp = `${this.workspaceFile}.${process.pid}.${++this._tmpSeq}.tmp`;
      fs.writeFileSync(tmp, JSON.stringify(data), 'utf8');
      this._renameWithRetrySync(tmp, this.workspaceFile);
      this._lastFlushedVersion = Math.max(this._lastFlushedVersion || 0, version);
      this._pendingDiskWrite = false;
      return;
    }
    this._pendingDiskData = data;
    this._pendingDiskWrite = true;
    if (this._diskWriteTimer) clearTimeout(this._diskWriteTimer);
    this._diskWriteTimer = setTimeout(() => {
      this._diskWriteTimer = null;
      this._enqueueAsyncWrite(version);
    }, 150);
  }

  _enqueueAsyncWrite(targetVersion = this._diskWriteVersion) {
    const targetData = this._pendingDiskData || this.data;
    this._diskWriteChain = (this._diskWriteChain || Promise.resolve()).then(async () => {
      if ((this._lastFlushedVersion || 0) >= targetVersion) return;
      const dir = path.dirname(this.workspaceFile);
      if (!fs.existsSync(dir)) return;
      const tmp = `${this.workspaceFile}.${process.pid}.${++this._tmpSeq}.tmp`;
      try {
        await fs.promises.writeFile(tmp, JSON.stringify(targetData), 'utf8');
        await this._renameWithRetryAsync(tmp, this.workspaceFile);
        this._lastFlushedVersion = Math.max(this._lastFlushedVersion || 0, targetVersion);
        if (this._lastFlushedVersion >= this._diskWriteVersion) {
          this._pendingDiskWrite = false;
        }
      } catch (err) {
        try { fs.unlinkSync(tmp); } catch {}
        throw err;
      }
    }).catch(err => {
      if (err && err.code === 'ENOENT' && !fs.existsSync(path.dirname(this.workspaceFile))) return;
      console.error('Background workspace save error:', err);
    });
    return this._diskWriteChain;
  }

  async flush() {
    if (this._diskWriteTimer) {
      clearTimeout(this._diskWriteTimer);
      this._diskWriteTimer = null;
      await this._enqueueAsyncWrite(this._diskWriteVersion);
    } else if (this._diskWriteChain) {
      await this._diskWriteChain;
    }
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

  getHistoryState() {
    const uTop = this._undoStack[this._undoStack.length - 1];
    const rTop = this._redoStack[this._redoStack.length - 1];
    return {
      canUndo: this._undoStack.length > 0,
      canRedo: this._redoStack.length > 0,
      undoCount: this._undoStack.length,
      redoCount: this._redoStack.length,
      undoLabel: uTop?.label || null,
      redoLabel: rTop?.label || null,
    };
  }

  _withHistory(label, fn) {
    if (this._suppressHistory > 0) return fn();
    const before = {};
    for (const col of COLLECTIONS) before[col] = [...this.data[col]];
    this._suppressHistory++;
    let result;
    try {
      result = fn();
    } finally {
      this._suppressHistory--;
    }
    const patches = [];
    for (const col of COLLECTIONS) {
      const a = before[col];
      const b = this.data[col];
      let changed = a.length !== b.length;
      if (!changed) {
        for (let i = 0; i < a.length; i++) {
          if (a[i] !== b[i]) { changed = true; break; }
        }
      }
      if (changed) patches.push({ col, before: a, after: [...b] });
    }
    if (patches.length > 0) {
      this._redoStack = [];
      this._undoStack.push({ label: String(label || 'Edit').trim(), timestamp: Date.now(), patches });
      if (this._undoStack.length > this._maxHistory) this._undoStack.shift();
    }
    return result;
  }

  undo() {
    if (!this._undoStack.length) {
      const e = new Error('Nothing to undo.');
      e.status = 400;
      throw e;
    }
    const entry = this._undoStack.pop();
    this._redoStack.push(entry);
    for (const p of entry.patches) {
      this.data[p.col] = [...p.before];
    }
    this._recomputeDerived();
    this._writeDisk(this.data, { sync: true });
    return {
      ok: true,
      action: 'undo',
      label: entry.label,
      affectedCollections: entry.patches.map(p => p.col),
      history: this.getHistoryState(),
      summary: this.getSummary(),
    };
  }

  redo() {
    if (!this._redoStack.length) {
      const e = new Error('Nothing to redo.');
      e.status = 400;
      throw e;
    }
    const entry = this._redoStack.pop();
    this._undoStack.push(entry);
    for (const p of entry.patches) {
      this.data[p.col] = [...p.after];
    }
    this._recomputeDerived();
    this._writeDisk(this.data, { sync: true });
    return {
      ok: true,
      action: 'redo',
      label: entry.label,
      affectedCollections: entry.patches.map(p => p.col),
      history: this.getHistoryState(),
      summary: this.getSummary(),
    };
  }

  restoreBackup(name) {
    return this._withHistory(`Restore backup ${name || 'latest'}`, () => {
      const backups = this.listBackups();
      const targetName = name || backups[0]?.name;
      if (!targetName) throw new Error('No backup available to undo/restore.');
      const safe = path.basename(targetName);
      const full = path.join(this.backupDir, safe);
      if (!fs.existsSync(full)) throw new Error('Backup not found.');
      const restored = JSON.parse(zlib.gunzipSync(fs.readFileSync(full)).toString('utf8'));
      this.data = this._ensureShape(restored);
      this._recomputeDerived();
      this._writeDisk(this.data, { sync: true });
      return { restoredFrom: safe, summary: this.getSummary(), history: this.getHistoryState() };
    });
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
      history: this.getHistoryState(),
    };
  }

  getDashboardStats() {
    const totalVerses = this.data.verses.length;
    let enVerses = 0, neVerses = 0, hiVerses = 0, wordsVerses = 0;
    const verseStatsBySc = new Map();
    for (const v of this.data.verses) {
      const hasEn = Boolean((v.asItIsMeaning || v.translations?.en?.meaning || '').trim());
      const hasNe = Boolean((v.translations?.ne?.meaning || '').trim());
      const hasHi = Boolean((v.translations?.hi?.meaning || '').trim());
      const hasWords = Array.isArray(v.wordBreakdown) && v.wordBreakdown.length > 0
        || (Array.isArray(v.translations?.en?.words) && v.translations.en.words.length > 0);
      if (hasEn) enVerses++;
      if (hasNe) neVerses++;
      if (hasHi) hiVerses++;
      if (hasWords) wordsVerses++;

      let st = verseStatsBySc.get(v.scriptureId);
      if (!st) { st = { total: 0, en: 0, ne: 0, hi: 0, words: 0 }; verseStatsBySc.set(v.scriptureId, st); }
      st.total++;
      if (hasEn) st.en++;
      if (hasNe) st.ne++;
      if (hasHi) st.hi++;
      if (hasWords) st.words++;
    }

    const blockStatsBySc = new Map();
    for (const b of this.data.reading_blocks) {
      let st = blockStatsBySc.get(b.scriptureId);
      if (!st) { st = { total: 0, en: 0, ne: 0, hi: 0 }; blockStatsBySc.set(b.scriptureId, st); }
      st.total++;
      if ((b.contentTranslations?.en || b.primaryText || '').trim()) st.en++;
      if ((b.contentTranslations?.ne || '').trim()) st.ne++;
      if ((b.contentTranslations?.hi || '').trim()) st.hi++;
    }

    const stepStatsBySc = new Map();
    for (const sItem of this.data.vidhi_steps) {
      let st = stepStatsBySc.get(sItem.scriptureId);
      if (!st) { st = { total: 0, en: 0, ne: 0, hi: 0 }; stepStatsBySc.set(sItem.scriptureId, st); }
      st.total++;
      if ((sItem.titleTranslations?.en || sItem.instructionTranslations?.en || '').trim()) st.en++;
      if ((sItem.titleTranslations?.ne || sItem.instructionTranslations?.ne || '').trim()) st.ne++;
      if ((sItem.titleTranslations?.hi || sItem.instructionTranslations?.hi || '').trim()) st.hi++;
    }

    const pct = (n, d) => (d > 0 ? Math.round((n / d) * 100) : 0);

    const coverFiles = new Set(fs.existsSync(CLOUD_COVERS_DIR) ? fs.readdirSync(CLOUD_COVERS_DIR) : []);
    const scriptureArtDir = path.join(REPO_ROOT, 'cloud_data', 'Scriptures');
    const scriptureArtFiles = new Set(fs.existsSync(scriptureArtDir) ? fs.readdirSync(scriptureArtDir) : []);
    const findLocalCover = id => {
      for (const f of coverFiles) {
        if (f.startsWith(`${id}.`)) return `/cloud_data/covers/${f}`;
      }
      for (const f of scriptureArtFiles) {
        if (f.startsWith(`${id}.`)) return `/cloud_data/Scriptures/${f}`;
      }
      return null;
    };
    const hasLocalBanner = id => {
      for (const f of coverFiles) {
        if (f.startsWith(`${id}_banner.`)) return true;
      }
      return false;
    };

    const catByCode = new Map();
    for (const cat of this.data.categories) catByCode.set(cat.code, cat);

    const missingMetadata = [];
    const emptyScriptures = [];
    const incompleteUnitsScriptures = [];
    const catStats = new Map();

    const bookshelf = [...this.data.scriptures]
      .sort((a, b) => (a.sortOrder ?? 999) - (b.sortOrder ?? 999))
      .map(s => {
        const catCode = normalizeCategory(s.category);
        const catObj = catByCode.get(catCode);
        const realm = s.realm || catObj?.realm || defaultRealmForCategory(catCode);
        const engine = s.contentEngine || 'SHLOKA_STUDY';
        const titles = s.titles || {};
        const trNe = s.translations?.ne || {};
        const trHi = s.translations?.hi || {};
        const hasNeMeta = Boolean((titles.ne || trNe.title || '').trim() && (trNe.summary || '').trim());
        const hasHiMeta = Boolean((titles.hi || trHi.title || '').trim() && (trHi.summary || '').trim());
        if (!hasNeMeta || !hasHiMeta) {
          missingMetadata.push({ id: s.id, titleEnglish: s.titleEnglish, hasNeMeta, hasHiMeta });
        }

        const unitStats = engine === 'DIRECT_READING'
          ? (blockStatsBySc.get(s.id) || { total: 0, en: 0, ne: 0, hi: 0 })
          : engine === 'RITUAL_VIDHI'
            ? (stepStatsBySc.get(s.id) || { total: 0, en: 0, ne: 0, hi: 0 })
            : (verseStatsBySc.get(s.id) || { total: 0, en: 0, ne: 0, hi: 0, words: 0 });
        const enPct = pct(unitStats.en, unitStats.total);
        const nePct = pct(unitStats.ne, unitStats.total);
        const hiPct = pct(unitStats.hi, unitStats.total);
        const avgPct = unitStats.total > 0 ? Math.round((enPct + nePct + hiPct) / 3) : 0;
        const wordsPct = engine === 'SHLOKA_STUDY' ? pct(unitStats.words || 0, unitStats.total) : null;

        const totalChapters = s.totalChapters || 0;
        const totalUnits = s.totalUnits ?? s.totalVerses ?? unitStats.total ?? 0;
        const coverUrl = findLocalCover(s.id);
        const hasBanner = Boolean(hasLocalBanner(s.id) || (s.bannerImageUrl || '').trim());

        if (totalChapters === 0 || totalUnits === 0) {
          emptyScriptures.push({ id: s.id, titleEnglish: s.titleEnglish, totalChapters, totalUnits, contentEngine: engine });
        } else if (avgPct < 100) {
          incompleteUnitsScriptures.push({ id: s.id, titleEnglish: s.titleEnglish, totalUnits, enPct, nePct, hiPct, avgPct });
        }

        const cs = catStats.get(catCode) || { count: 0, units: 0 };
        cs.count++;
        cs.units += totalUnits;
        catStats.set(catCode, cs);

        return {
          id: s.id,
          titleEnglish: s.titleEnglish,
          titleSanskrit: s.titleSanskrit,
          titles: s.titles || {},
          category: catCode,
          categoryTitle: catObj?.titleEnglish || catCode,
          categoryTitles: catObj?.titles || {},
          categorySortOrder: catObj?.sortOrder ?? 999,
          realm,
          contentEngine: engine,
          authenticityTier: s.authenticityTier || 'CANONICAL_SHASTRIC',
          regionOrigin: s.regionOrigin || 'UNIVERSAL',
          sortOrder: s.sortOrder ?? 999,
          totalChapters,
          totalUnits,
          badgeSymbol: s.badgeSymbol || 'ॐ',
          coverUrl,
          hasBanner,
          hasNeMeta,
          hasHiMeta,
          langCoverage: { total: unitStats.total, enPct, nePct, hiPct, avgPct, wordsPct },
        };
      });

    const categories = [...this.data.categories]
      .sort((a, b) => (a.sortOrder ?? 999) - (b.sortOrder ?? 999))
      .map(cat => ({
        code: cat.code,
        realm: cat.realm || defaultRealmForCategory(cat.code),
        titleEnglish: cat.titleEnglish,
        titleSanskrit: cat.titleSanskrit || '',
        titles: cat.titles || {},
        sortOrder: cat.sortOrder ?? 999,
        scriptureCount: catStats.get(cat.code)?.count || 0,
        unitCount: catStats.get(cat.code)?.units || 0,
      }));

    const calendarHighlight = [...(this.data.calendar_events || [])]
      .sort((a, b) => (a.sortOrder ?? 999) - (b.sortOrder ?? 999))
      .slice(0, 4)
      .map(ev => ({
        id: ev.id,
        title: ev.titleTranslations?.en || ev.titleEnglish || ev.id,
        subtitle: ev.subtitleTranslations?.en || '',
        category: ev.category || '',
        dateType: ev.dateType || '',
        dateAd: ev.dateAd || ev.gregorianDate || '',
      }));

    return {
      summary: this.getSummary(),
      coverage: {
        totalVerses,
        en: { count: enVerses, pct: pct(enVerses, totalVerses) },
        ne: { count: neVerses, pct: pct(neVerses, totalVerses) },
        hi: { count: hiVerses, pct: pct(hiVerses, totalVerses) },
        words: { count: wordsVerses, pct: pct(wordsVerses, totalVerses) },
      },
      categories,
      missingMetadataCount: missingMetadata.length,
      missingMetadata: missingMetadata.slice(0, 10),
      emptyScriptures: emptyScriptures.slice(0, 8),
      emptyScripturesCount: emptyScriptures.length,
      incompleteUnitsCount: incompleteUnitsScriptures.length,
      calendarHighlight,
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
      arr.sort(compareChaptersOrder);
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
        sortOrder: v.sortOrder ?? ((Number(v.verseNumber) || 0) * 100),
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
      arr.sort((a, b) => compareVersesForScripture(a.scriptureId, a, b));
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
        const mainCh = isMainChapter(ch);
        return {
          id: ch.id,
          scriptureId: ch.scriptureId,
          chapterNumber: ch.chapterNumber,
          displayChapterNumber: ch.displayChapterNumber ?? (mainCh ? ch.chapterNumber : null),
          is_chapter: mainCh,
          sectionType: ch.sectionType || (mainCh ? 'CHAPTER' : 'PURVANGA'),
          sortOrder: ch.sortOrder ?? (ch.chapterNumber * 100),
          readingFormat: ch.readingFormat || null,
          effectiveEngine: ch.effectiveEngine || resolveChapterEngine(ch, s),
          hasVerses: ch.hasVerses !== undefined ? Boolean(ch.hasVerses) : (resolveChapterEngine(ch, s) === 'SHLOKA_STUDY'),
          hasBodyText: Boolean(ch.hasBodyText),
          paragraphCount: ch.paragraphCount || 0,
          titleEnglish: ch.titleEnglish,
          titleSanskrit: ch.titleSanskrit,
          titles: ch.titles || {},
          summaries: ch.summaries || {},
          verseCount: chVerses.length,
          blockCount: chBlocks.length,
          stepCount: chSteps.length,
          unitCount: ch.unitCount ?? (chVerses.length || chBlocks.length || chSteps.length || ch.paragraphCount || 0),
          verses: chVerses,
          readingBlocks: chBlocks,
          vidhiSteps: chSteps,
        };
      });
      const mainChs = chs.filter(c => c.is_chapter !== false);
      const extraChs = chs.filter(c => c.is_chapter === false);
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
        totalChapters: mainChs.length,
        totalVerses: mainChs.reduce((sum, c) => sum + c.verseCount, 0),
        totalBlocks: mainChs.reduce((sum, c) => sum + c.blockCount, 0),
        totalSteps: mainChs.reduce((sum, c) => sum + c.stepCount, 0),
        totalUnits: mainChs.reduce((sum, c) => sum + c.unitCount, 0),
        extraSections: extraChs.length,
        extraUnits: extraChs.reduce((sum, c) => sum + c.unitCount, 0),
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
    return this._withHistory(`Save category ${input.code || input.titleEnglish || ''}`, () => {
      const code = categoryCode(input.code || input.titleEnglish);
      const idx = this.data.categories.findIndex(c => c.code === code);
      const existing = idx >= 0 ? this.data.categories[idx] : null;
      const titles = cleanStringMap({
        ...(existing?.titles || {}),
        ...(input.titles && typeof input.titles === 'object' ? input.titles : {}),
      });
      const streams = cleanStringMap({
        ...(existing?.streams || {}),
        ...(input.streams && typeof input.streams === 'object' ? input.streams : {}),
      });
      const descriptions = cleanStringMap({
        ...(existing?.descriptions || {}),
        ...(input.descriptions && typeof input.descriptions === 'object' ? input.descriptions : {}),
      });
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
    });
  }

  deleteCategory(code) {
    return this._withHistory(`Delete category ${code}`, () => {
      const used = this.data.scriptures.some(s => s.category === code);
      if (used) throw new Error('Move or delete scriptures inside this category first.');
      this.data.categories = this.data.categories.filter(c => c.code !== code);
      this.save();
      return { deleted: code };
    });
  }

  // ---- Scriptures ----
  getScripture(id) {
    const sc = this.data.scriptures.find(s => s.id === id);
    if (!sc) return null;
    const chapters = this.data.chapters
      .filter(c => c.scriptureId === id)
      .sort(compareChaptersOrder);
    return { ...sc, chapters };
  }

  upsertScripture(input) {
    return this._withHistory(`Save scripture ${input.titleEnglish || input.id || ''}`, () => this._upsertScriptureImpl(input));
  }

  _upsertScriptureImpl(input) {
    const isNew = !input.id || !this.data.scriptures.some(s => s.id === input.id);
    const id = input.id ? slugId(input.id, 'scripture') : this._uniqueId('scriptures', slugId(input.titleEnglish || input.titleSanskrit, 'scripture'));
    const category = normalizeCategory(input.category);
    if (!this.data.categories.some(c => c.code === category)) {
      this.upsertCategory({ code: category, titleEnglish: category.replace(/_/g, ' ') });
    }
    const idx = this.data.scriptures.findIndex(s => s.id === id);
    const existing = idx >= 0 ? this.data.scriptures[idx] : {};
    const mergedTitles = cleanStringMap({
      ...(existing.titles || {}),
      ...(input.titles && typeof input.titles === 'object' ? input.titles : {}),
    });
    const mergedTranslations = {
      en: cleanStringMap({ ...(existing.translations?.en || {}), ...(input.translations?.en || {}) }),
      ne: cleanStringMap({ ...(existing.translations?.ne || {}), ...(input.translations?.ne || {}) }),
      hi: cleanStringMap({ ...(existing.translations?.hi || {}), ...(input.translations?.hi || {}) }),
    };
    // Respect explicit empty string clears on titles or translations.*.title
    for (const loc of ['ne', 'hi']) {
      const hasInputTitle = input.titles && Object.prototype.hasOwnProperty.call(input.titles, loc);
      const hasInputTrTitle = input.translations?.[loc] && Object.prototype.hasOwnProperty.call(input.translations[loc], 'title');
      if (hasInputTitle && !mergedTitles[loc] && !(hasInputTrTitle && mergedTranslations[loc].title)) {
        delete mergedTranslations[loc].title;
      } else if (hasInputTrTitle && !mergedTranslations[loc].title && !(hasInputTitle && mergedTitles[loc])) {
        delete mergedTitles[loc];
      } else if (mergedTitles[loc] && !mergedTranslations[loc].title) {
        mergedTranslations[loc].title = mergedTitles[loc];
      } else if (mergedTranslations[loc].title && !mergedTitles[loc]) {
        mergedTitles[loc] = mergedTranslations[loc].title;
      }
    }

    const record = normalizeScriptureMetadata({
      ...existing,
      id,
      titleEnglish: String(input.titleEnglish ?? mergedTranslations.en?.title ?? existing.titleEnglish ?? '').trim(),
      titleSanskrit: String(input.titleSanskrit ?? existing.titleSanskrit ?? input.titleEnglish ?? '').trim(),
      category,
      realm: input.realm ?? existing.realm ?? defaultRealmForCategory(category),
      // Structural engine & chapter-mode flags are locked after creation
      contentEngine: isNew
        ? (input.contentEngine ?? 'SHLOKA_STUDY')
        : (existing.contentEngine ?? 'SHLOKA_STUDY'),
      authenticityTier: input.authenticityTier ?? existing.authenticityTier ?? 'CANONICAL_SHASTRIC',
      hasSanskrit: input.hasSanskrit !== undefined ? Boolean(input.hasSanskrit) : existing.hasSanskrit,
      hasShlokas: input.hasShlokas !== undefined ? Boolean(input.hasShlokas) : existing.hasShlokas,
      hasChapters: isNew
        ? (input.hasChapters !== undefined ? Boolean(input.hasChapters) : true)
        : (existing.hasChapters !== undefined ? Boolean(existing.hasChapters) : true),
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

    // Leave chapters empty by default when creating a scripture; only seed Chapter 1 if explicitly requested.
    if (isNew && input.createFirstChapter === true && !this.data.chapters.some(c => c.scriptureId === id)) {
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
    return this._withHistory(`Delete scripture ${id}`, () => {
      this.createBackup(`del_${id}`);
      this.data.verses = this.data.verses.filter(v => v.scriptureId !== id);
      this.data.reading_blocks = this.data.reading_blocks.filter(b => b.scriptureId !== id);
      this.data.vidhi_steps = this.data.vidhi_steps.filter(st => st.scriptureId !== id);
      this.data.chapters = this.data.chapters.filter(c => c.scriptureId !== id);
      this.data.scriptures = this.data.scriptures.filter(s => s.id !== id);
      this.save();
      return { deleted: id };
    });
  }

  // ---- Chapters ----
  getChapter(id) {
    const ch = this.data.chapters.find(c => c.id === id);
    if (!ch) return null;
    const sc = this.data.scriptures.find(s => s.id === ch.scriptureId);
    const verses = this.data.verses
      .filter(v => v.scriptureId === ch.scriptureId && v.chapterNumber === ch.chapterNumber)
      .sort((a, b) => compareVersesForScripture(ch.scriptureId, a, b));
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
    return this._withHistory(`Save chapter ${input.scriptureId || ''} ${input.chapterNumber || ''}`, () => this._upsertChapterImpl(input));
  }

  // Add AI generated outlines without passing through the chapter upsert path.
  // Upsert deliberately matches by chapter number and can therefore replace a
  // different record (including a preliminary section) when generated numbers
  // collide with existing records. This method only ever inserts new records.
  addGeneratedChapters(scriptureId, chapters = []) {
    return this._withHistory(`Add generated chapter outlines ${scriptureId}`, () => {
      const scripture = this.data.scriptures.find(s => s.id === scriptureId);
      if (!scripture) throw new Error(`Scripture "${scriptureId}" not found.`);
      if (!Array.isArray(chapters)) throw new Error('Generated chapters must be a list.');
      this.createBackup(`ai_add_chapter_outlines_${scriptureId}`);

      const inserted = [];
      const updated = [];
      let maxNum = this.data.chapters
        .filter(c => c.scriptureId === scriptureId && c.is_chapter !== false)
        .reduce((m, c) => Math.max(m, Number(c.chapterNumber) || 0), 0);
      const occupiedNumbers = new Set(this.data.chapters
        .filter(c => c.scriptureId === scriptureId && c.is_chapter !== false)
        .map(c => Number(c.chapterNumber)));
      // Unit rows can outlive a damaged/missing chapter metadata row. Keep
      // their numbers reserved too, or adding an outline could relabel their
      // existing content as a newly generated chapter.
      for (const rows of [this.data.verses, this.data.reading_blocks, this.data.vidhi_steps]) {
        for (const row of rows) {
          if (row.scriptureId === scriptureId) occupiedNumbers.add(Number(row.chapterNumber) || 1);
        }
      }
      maxNum = Math.max(maxNum, ...occupiedNumbers);
      const existingMainByNum = new Map();
      const existingMainNumbers = new Set();
      const existingMainTitleNumbers = new Set();
      for (const ch of this.data.chapters) {
        if (ch.scriptureId !== scriptureId || ch.is_chapter === false) continue;
        const n = Number(ch.chapterNumber);
        existingMainNumbers.add(n);
        if (!existingMainByNum.has(n)) existingMainByNum.set(n, ch);
        const match = String(ch.titleEnglish || ch.titles?.en || '').match(/^(?:chapter|adhyaya)\s*\.?\s*(\d+)\b/i);
        if (match) {
          const tn = Number(match[1]);
          existingMainTitleNumbers.add(tn);
          if (!existingMainByNum.has(tn)) existingMainByNum.set(tn, ch);
        }
      }
      const seenMainNumbers = new Set();
      const prelimTypes = new Set(['MANGALACHARANAM', 'PURVANGA', 'INTRODUCTION', 'PRELIMINARY', 'DHYANA', 'NYASA', 'KAVACHA']);
      const conclTypes = new Set(['PHALASHRUTI', 'UTTARANGA', 'CONCLUDING', 'AARTI', 'KSAMAPRARTHANA']);
      const existingForSc = this.data.chapters.filter(c => c.scriptureId === scriptureId);
      let prelimSortOrder = existingForSc
        .filter(c => c.is_chapter === false && !conclTypes.has(String(c.sectionType || '').toUpperCase()))
        .reduce((max, c) => Math.max(max, Number(c.sortOrder) || 0), 0);
      let appendSortOrder = Math.max(
        100,
        existingForSc.reduce((max, c) => Math.max(max, Number(c.sortOrder) || 0), 0),
      );
      for (const input of chapters) {
        if (!input || input.scriptureId !== scriptureId) throw new Error('Every generated chapter must belong to the selected scripture.');
        const isMain = input.is_chapter !== false;
        let chapterNumber = 0;
        if (isMain) {
          const titleMatch = String(input.titleEnglish || input.titles?.en || '').match(/^\s*chapter\s+(\d+)\b/i);
          const wanted = Math.max(1, (titleMatch ? Number(titleMatch[1]) : Number(input.chapterNumber)) || maxNum + 1);
          const titleNumber = titleMatch ? Number(titleMatch[1]) : 0;
          const existingTarget = existingMainByNum.get(wanted) || (titleNumber ? existingMainByNum.get(titleNumber) : null);
          // If the matching chapter is only a generic placeholder ("Chapter 1")
          // and the incoming outline has a real descriptive name, fill its
          // titles & summaries in place while keeping its ID, order, and units.
          if (existingTarget && isGenericChapterTitle(existingTarget) && !isGenericChapterTitle(input) && !seenMainNumbers.has(wanted)) {
            const idx = this.data.chapters.indexOf(existingTarget);
            if (idx >= 0) {
              const patched = normalizeChapterMetadata({
                ...existingTarget,
                titleEnglish: String(input.titleEnglish || existingTarget.titleEnglish || '').trim(),
                titleSanskrit: String(input.titleSanskrit || existingTarget.titleSanskrit || '').trim(),
                titles: {
                  ...(existingTarget.titles || {}),
                  ...(input.titles && typeof input.titles === 'object' ? input.titles : {}),
                },
                summary: String(input.summary || existingTarget.summary || '').trim(),
                summaries: {
                  ...(existingTarget.summaries || {}),
                  ...(input.summaries && typeof input.summaries === 'object' ? input.summaries : {}),
                },
              }, scripture);
              this.data.chapters[idx] = patched;
              updated.push(patched);
              seenMainNumbers.add(wanted);
            }
            continue;
          }
          // A named main chapter is already present. Never alter it.
          if (existingMainNumbers.has(wanted) || existingMainTitleNumbers.has(wanted) || (titleNumber && existingMainNumbers.has(titleNumber)) || seenMainNumbers.has(wanted)) continue;
          // Chapter numbers are also used by verses and sections in this store;
          // choose a free slot if another record occupies the requested number.
          chapterNumber = wanted;
          if (occupiedNumbers.has(chapterNumber)) {
            chapterNumber = maxNum + 1;
            while (occupiedNumbers.has(chapterNumber)) chapterNumber++;
          }
          maxNum = Math.max(maxNum, chapterNumber);
          occupiedNumbers.add(chapterNumber);
          seenMainNumbers.add(wanted);
        }
        const sectionType = isMain ? 'CHAPTER' : String(input.sectionType || 'PURVANGA').toUpperCase();
        const isPrelim = !isMain && (prelimTypes.has(sectionType) || !conclTypes.has(sectionType));
        let nextSortOrder;
        if (isPrelim) {
          prelimSortOrder += 10;
          nextSortOrder = prelimSortOrder;
        } else {
          appendSortOrder += 100;
          nextSortOrder = appendSortOrder;
        }
        const idBase = isMain ? `${scriptureId}_ch${chapterNumber}` : `${scriptureId}_${sectionType.toLowerCase()}`;
        const id = this._uniqueId('chapters', idBase);
        const record = normalizeChapterMetadata({
          ...input,
          id,
          scriptureId,
          chapterNumber,
          is_chapter: isMain,
          sectionType,
          // New outlines are appended after the existing display order so
          // their insertion cannot renumber the existing chapters in the tree.
          sortOrder: nextSortOrder,
          chapterBody: {},
          verseCount: 0,
        }, scripture);
        this.data.chapters.push(record);
        inserted.push(record);
      }
      if (inserted.length || updated.length) this.save();
      return {
        inserted: inserted.length,
        updated: updated.length,
        addedCount: inserted.length + updated.length,
        chapters: [...updated, ...inserted].map(ch => this.getChapter(ch.id)),
      };
    });
  }

  _upsertChapterImpl(input) {
    const scriptureId = input.scriptureId;
    const scripture = this.data.scriptures.find(s => s.id === scriptureId);
    if (!scripture) throw new Error(`Scripture "${scriptureId}" not found.`);
    const existingById = input.id ? this.data.chapters.find(c => c.id === input.id) : null;
    const requestedNumber = Number(input.chapterNumber);
    if (existingById && Number.isSafeInteger(requestedNumber) && requestedNumber >= 1 && requestedNumber !== Number(existingById.chapterNumber)) {
      throw new Error(`Chapter ID "${existingById.id}" already belongs to chapter ${existingById.chapterNumber}; refusing to move it to chapter ${requestedNumber}. Use the explicit chapter reorder action.`);
    }
    const maxNum = this.data.chapters
      .filter(c => c.scriptureId === scriptureId)
      .reduce((m, c) => Math.max(m, c.chapterNumber || 0), 0);
    const incomingIsMain = input.is_chapter !== undefined
      ? Boolean(input.is_chapter)
      : (input.isChapter !== undefined ? Boolean(input.isChapter) : (existingById ? isMainChapter(existingById) : true));
    const chapterNumber = Number.isSafeInteger(Number(input.chapterNumber)) && Number(input.chapterNumber) >= 1
      ? Number(input.chapterNumber)
      : (existingById?.chapterNumber ?? maxNum + 1);
    const existingByNum = this.data.chapters.find(c => c.scriptureId === scriptureId && c.chapterNumber === chapterNumber && (incomingIsMain ? c.is_chapter !== false : c.is_chapter === false));
    if (existingByNum && existingByNum.id !== existingById?.id) {
      throw new Error(`Chapter number ${chapterNumber} is already occupied by "${existingByNum.titleEnglish || existingByNum.id}". Refusing to overwrite it; use a free chapter number or the explicit edit action.`);
    }
    const target = existingById || existingByNum;
    const isCh = input.is_chapter !== undefined
      ? Boolean(input.is_chapter)
      : (input.isChapter !== undefined ? Boolean(input.isChapter) : (target ? isMainChapter(target) : true));
    let sectionType = String(input.sectionType ?? target?.sectionType ?? (isCh ? 'CHAPTER' : 'PURVANGA')).trim().toUpperCase();
    if (!SECTION_TYPES[sectionType]) sectionType = isCh ? 'CHAPTER' : 'PURVANGA';
    if (!isCh && sectionType === 'CHAPTER') sectionType = 'PURVANGA';
    if (isCh) sectionType = 'CHAPTER';
    const metaDef = SECTION_TYPES[sectionType] || SECTION_TYPES.CHAPTER;
    const id = target?.id || (input.id ? slugId(input.id, 'ch') : this._uniqueId('chapters', isCh ? `${scriptureId}_ch${chapterNumber}` : `${scriptureId}_${sectionType.toLowerCase()}`));
    const mergedSummaries = cleanStringMap(
      input.summaries && typeof input.summaries === 'object'
        ? { ...(target?.summaries || {}), ...input.summaries }
        : (target?.summaries || {})
    );
    const summaryEn = input.summary !== undefined
      ? String(input.summary || '').trim()
      : (input.summaries && Object.prototype.hasOwnProperty.call(input.summaries, 'en')
        ? (mergedSummaries.en || '')
        : String(mergedSummaries.en ?? target?.summary ?? '').trim());
    if (summaryEn) mergedSummaries.en = summaryEn;
    else delete mergedSummaries.en;
    const defaultEnTitle = isCh ? `Chapter ${chapterNumber}` : metaDef.english;
    const defaultSaTitle = isCh ? `अध्यायः ${chapterNumber}` : metaDef.sanskrit;
    const sortOrder = Number.isFinite(Number(input.sortOrder))
      ? Number(input.sortOrder)
      : (Number.isFinite(Number(target?.sortOrder)) ? Number(target.sortOrder) : (chapterNumber * 100));

    // Chapter reading engine always follows the parent scripture
    const incomingReadingFormat = null;
    const incomingHasVerses = scripture.contentEngine === 'SHLOKA_STUDY';
    const hasIncomingBody = input.chapterBody !== undefined || input.chapter_body !== undefined;
    const incomingBody = input.chapterBody !== undefined
      ? input.chapterBody
      : (input.chapter_body !== undefined ? input.chapter_body : (target?.chapterBody || {}));
    const mergedBody = hasIncomingBody && incomingBody && typeof incomingBody === 'object'
      ? (input.replaceChapterBody === true ? incomingBody : { ...(target?.chapterBody || {}), ...incomingBody })
      : (target?.chapterBody || {});

    const record = normalizeChapterMetadata({
      ...(target || {}),
      id,
      scriptureId,
      chapterNumber,
      is_chapter: isCh,
      sectionType,
      sortOrder,
      readingFormat: incomingReadingFormat,
      ...(incomingHasVerses !== undefined ? { hasVerses: incomingHasVerses } : {}),
      chapterBody: mergedBody,
      titleEnglish: String(input.titleEnglish ?? target?.titleEnglish ?? defaultEnTitle).trim() || defaultEnTitle,
      titleSanskrit: String(input.titleSanskrit ?? target?.titleSanskrit ?? defaultSaTitle).trim() || defaultSaTitle,
      titles: cleanStringMap(
        input.titles && typeof input.titles === 'object'
          ? { ...(target?.titles || {}), ...input.titles }
          : (target?.titles || {})
      ),
      summary: summaryEn,
      summaries: mergedSummaries,
      vedanticReflection: cleanStringMap(
        input.vedanticReflection && typeof input.vedanticReflection === 'object'
          ? { ...(target?.vedanticReflection || {}), ...input.vedanticReflection }
          : (target?.vedanticReflection || {})
      ),
      audioAssetUrl: String(input.audioAssetUrl ?? target?.audioAssetUrl ?? '').trim(),
      verseCount: target?.verseCount || 0,
    }, scripture);
    const idx = this.data.chapters.findIndex(c => c.id === id);
    if (idx >= 0) this.data.chapters[idx] = record;
    else this.data.chapters.push(record);
    this.save();
    return this.getChapter(id);
  }

  _reassignChapterNumber(scriptureId, oldNum, newNum) {
    if (oldNum === newNum) return;
    for (let i = 0; i < this.data.verses.length; i++) {
      const v = this.data.verses[i];
      if (v.scriptureId === scriptureId && v.chapterNumber === oldNum) {
        const ref = (!v.reference || v.reference === `${oldNum}.${v.verseNumber}`)
          ? `${newNum}.${v.verseNumber}`
          : v.reference;
        this.data.verses[i] = { ...v, chapterNumber: newNum, reference: ref, sortOrder: newNum * 1000 + (v.verseNumber || 0) };
      }
    }
    for (let i = 0; i < this.data.reading_blocks.length; i++) {
      const b = this.data.reading_blocks[i];
      if (b.scriptureId === scriptureId && (b.chapterNumber || 1) === oldNum) {
        this.data.reading_blocks[i] = { ...b, chapterNumber: newNum };
      }
    }
    for (let i = 0; i < this.data.vidhi_steps.length; i++) {
      const st = this.data.vidhi_steps[i];
      if (st.scriptureId === scriptureId && (st.chapterNumber || 1) === oldNum) {
        this.data.vidhi_steps[i] = { ...st, chapterNumber: newNum };
      }
    }
  }

  _resequenceScriptureSections(scriptureId, { insertedId = null, insertIndex = null, position = 'end', anchorChapterId = null } = {}) {
    const records = this.data.chapters.filter(c => c.scriptureId === scriptureId);
    const main = records.filter(isMainChapter).sort((a, b) =>
      (Number(a.chapterNumber) || 0) - (Number(b.chapterNumber) || 0) || compareChaptersOrder(a, b),
    );
    const extras = records.filter(c => !isMainChapter(c)).sort(compareChaptersOrder);
    const inserted = insertedId ? main.find(c => c.id === insertedId) : null;
    if (inserted) {
      main.splice(main.indexOf(inserted), 1);
      let index = insertIndex == null ? (position === 'start' ? 0 : main.length) : insertIndex;
      if (insertIndex == null && anchorChapterId) {
        const anchor = main.findIndex(c => c.id === anchorChapterId);
        if (anchor >= 0) index = position === 'before' ? anchor : anchor + 1;
      }
      main.splice(index, 0, inserted);
    }

    // Move every section's associated units to temporary, unique chapter keys
    // before assigning final numbers, avoiding collisions during the reindex.
    let temp = records.reduce((max, c) => Math.max(max, Number(c.chapterNumber) || 0), 0) + 10000;
    for (const record of records) {
      const oldNum = Number(record.chapterNumber) || 1;
      this._reassignChapterNumber(scriptureId, oldNum, temp);
      record.chapterNumber = temp++;
    }

    main.forEach((record, index) => {
      const next = index + 1;
      this._reassignChapterNumber(scriptureId, record.chapterNumber, next);
      record.chapterNumber = next;
      record.sortOrder = next * 100;
      record.is_chapter = true;
      record.sectionType = 'CHAPTER';
      if (record.id === insertedId && !record.titleEnglish) record.titleEnglish = `Chapter ${next}`;
    });
    extras.forEach((record, index) => {
      const next = main.length + index + 1;
      this._reassignChapterNumber(scriptureId, record.chapterNumber, next);
      record.chapterNumber = next;
      const type = String(record.sectionType || '').toUpperCase();
      record.sortOrder = /PHALA|UTTARA|CONCLUD/.test(type)
        ? (main.length + index + 1) * 100 + 50
        : (index + 1) * 100 - 50;
      record.is_chapter = false;
    });
  }

  insertSection(input = {}) {
    return this._withHistory(`Insert section ${input.scriptureId || ''}`, () => this._insertSectionImpl(input));
  }

  _insertSectionImpl(input = {}) {
    const scriptureId = input.scriptureId;
    const scripture = this.data.scriptures.find(s => s.id === scriptureId);
    if (!scripture) throw new Error(`Scripture "${scriptureId}" not found.`);
    this.createBackup(`ins_${scriptureId}`);
    // Clone parent scripture's chapters so prior undo references remain untouched
    this.data.chapters = this.data.chapters.map(c => (c.scriptureId === scriptureId ? { ...c } : c));

    const isCh = input.is_chapter !== undefined
      ? Boolean(input.is_chapter)
      : (input.isChapter !== undefined ? Boolean(input.isChapter) : true);
    let sectionType = String(input.sectionType || (isCh ? 'CHAPTER' : 'PURVANGA')).trim().toUpperCase();
    if (!SECTION_TYPES[sectionType]) sectionType = isCh ? 'CHAPTER' : 'PURVANGA';
    if (!isCh && sectionType === 'CHAPTER') sectionType = 'PURVANGA';
    if (isCh) sectionType = 'CHAPTER';
    const metaDef = SECTION_TYPES[sectionType] || SECTION_TYPES.CHAPTER;

    const ordered = this.data.chapters
      .filter(c => c.scriptureId === scriptureId)
      .sort(compareChaptersOrder);

    const pos = String(input.position || 'end').toLowerCase();
    let insertIdx = ordered.length;
    if (pos === 'start') {
      insertIdx = 0;
    } else if (pos === 'end') {
      insertIdx = ordered.length;
    } else if (input.anchorChapterId) {
      const aIdx = ordered.findIndex(c => c.id === input.anchorChapterId);
      if (aIdx >= 0) {
        insertIdx = pos === 'before' ? aIdx : aIdx + 1;
      }
    }

    const maxNum = ordered.filter(isMainChapter).reduce((m, c) => Math.max(m, Number(c.chapterNumber) || 0), 0);
    const tempKey = maxNum + 10000;
    const newId = input.id
      ? slugId(input.id, 'ch')
      : this._uniqueId('chapters', isCh ? `${scriptureId}_ch` : `${scriptureId}_${sectionType.toLowerCase()}`);

    const mergedSummaries = input.summaries && typeof input.summaries === 'object' ? { ...input.summaries } : {};
    const summaryEn = String(input.summary ?? mergedSummaries.en ?? '').trim();
    if (summaryEn) mergedSummaries.en = summaryEn;

    const newRec = normalizeChapterMetadata({
      id: newId,
      scriptureId,
      chapterNumber: tempKey,
      is_chapter: isCh,
      sectionType,
      sortOrder: 0,
      readingFormat: null,
      hasVerses: scripture.contentEngine === 'SHLOKA_STUDY',
      chapterBody: input.chapterBody && typeof input.chapterBody === 'object' ? { ...input.chapterBody } : {},
      titleEnglish: String(input.titleEnglish || (isCh ? 'New Chapter' : metaDef.english)).trim(),
      titleSanskrit: String(input.titleSanskrit || (isCh ? 'अध्यायः' : metaDef.sanskrit)).trim(),
      titles: input.titles && typeof input.titles === 'object' ? { ...input.titles } : {},
      summary: summaryEn,
      summaries: mergedSummaries,
      vedanticReflection: {},
      audioAssetUrl: '',
      verseCount: 0,
    }, scripture);

    if (isCh) {
      const mains = ordered.filter(isMainChapter);
      let index = pos === 'start' ? 0 : mains.length;
      if (input.anchorChapterId) {
        const anchor = mains.findIndex(c => c.id === input.anchorChapterId);
        if (anchor >= 0) index = pos === 'before' ? anchor : anchor + 1;
      }
      const provisionalNum = Math.max(0, ...mains.map(c => Number(c.chapterNumber) || 0)) + 1;
      newRec.chapterNumber = provisionalNum;
      this.data.chapters.push(newRec);
      this._resequenceScriptureSections(scriptureId, {
        insertedId: newId,
        insertIndex: index,
      });
      if (input.titleEnglish === undefined) {
        const inserted = this.data.chapters.find(c => c.id === newId);
        inserted.titleEnglish = `Chapter ${inserted.chapterNumber}`;
        inserted.titleSanskrit = `अध्यायः ${inserted.chapterNumber}`;
      }
    } else {
      // Extra sections retain their semantic identity and never shift main chapter numbers.
      newRec.chapterNumber = Math.max(0, ...ordered.map(c => Number(c.chapterNumber) || 0)) + 1;
      const isConcluding = /PHALA|UTTARA|CONCLUD/.test(sectionType);
      newRec.sortOrder = isConcluding ? (maxNum + 1) * 100 + 50 : 50;
      this.data.chapters.push(newRec);
    }
    this.save();
    return this.getChapter(newId);
  }

  moveChapter(id, direction) {
    return this._withHistory(`Move chapter ${id} ${direction < 0 ? 'up' : 'down'}`, () => {
      const chapter = this.data.chapters.find(c => c.id === id);
      if (!chapter) throw new Error('Chapter not found.');
      const step = Number(direction);
      if (![ -1, 1 ].includes(step)) throw new Error('Chapter move direction must be -1 or 1.');

      const siblings = this.data.chapters
        .filter(c => c.scriptureId === chapter.scriptureId)
        .sort(compareChaptersOrder);
      const index = siblings.findIndex(c => c.id === id);
      const target = siblings[index + step];
      if (!target) return { moved: false, chapter: this.getChapter(id) };

      const chapterOrder = Number.isFinite(Number(chapter.sortOrder))
        ? Number(chapter.sortOrder)
        : (index + 1) * 100;
      const targetOrder = Number.isFinite(Number(target.sortOrder))
        ? Number(target.sortOrder)
        : (index + step + 1) * 100;
      const sameOrder = chapterOrder === targetOrder;
      const movedChapterOrder = sameOrder ? chapterOrder + (step < 0 ? -0.5 : 0.5) : targetOrder;
      const movedTargetOrder = sameOrder ? targetOrder + (step < 0 ? 0.5 : -0.5) : chapterOrder;

      this.createBackup(`move_${id}`);
      this.data.chapters = this.data.chapters.map(record => {
        if (record.id === id) return { ...record, sortOrder: movedChapterOrder };
        if (record.id === target.id) return { ...record, sortOrder: movedTargetOrder };
        return record;
      });
      this.save();
      return { moved: true, direction: step, chapter: this.getChapter(id), swappedWith: target.id };
    });
  }

  deleteChapter(id) {
    return this._withHistory(`Delete chapter ${id}`, () => {
      const ch = this.data.chapters.find(c => c.id === id);
      if (!ch) throw new Error('Chapter not found.');
      this.createBackup(`del_${id}`);
      this.data.verses = this.data.verses.filter(v => !(v.scriptureId === ch.scriptureId && v.chapterNumber === ch.chapterNumber));
      this.data.reading_blocks = this.data.reading_blocks.filter(b => !(b.scriptureId === ch.scriptureId && (b.chapterNumber || 1) === ch.chapterNumber));
      this.data.vidhi_steps = this.data.vidhi_steps.filter(st => !(st.scriptureId === ch.scriptureId && (st.chapterNumber || 1) === ch.chapterNumber));
      this.data.chapters = this.data.chapters.filter(c => c.id !== id);
      if (isMainChapter(ch)) this._resequenceScriptureSections(ch.scriptureId);
      this.save();
      return { deleted: id };
    });
  }

  // ---- Verses ----
  getVerse(id) {
    return this.data.verses.find(v => v.id === id) || null;
  }

  upsertVerse(input) {
    return this._withHistory(`Save verse ${input.scriptureId || ''} ${input.chapterNumber || ''}.${input.verseNumber || ''}`, () => this._upsertVerseImpl(input));
  }

  _upsertVerseImpl(input) {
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
    // Keep English top-level fields and translations.en gently in sync (respecting explicit clears)
    const hasEnTrInput = Boolean(input.translations && Object.prototype.hasOwnProperty.call(input.translations, 'en'));
    const asItIsMeaning = String(
      input.asItIsMeaning !== undefined ? input.asItIsMeaning : (hasEnTrInput ? (translations.en?.meaning ?? '') : (translations.en?.meaning ?? target?.asItIsMeaning ?? ''))
    ).trim();
    const vedanticExplanation = String(
      input.vedanticExplanation !== undefined ? input.vedanticExplanation : (hasEnTrInput ? (translations.en?.commentary ?? '') : (translations.en?.commentary ?? target?.vedanticExplanation ?? ''))
    ).trim();
    const contemplationQuestion = String(
      input.contemplationQuestion !== undefined ? input.contemplationQuestion : (hasEnTrInput ? (translations.en?.contemplation ?? '') : (translations.en?.contemplation ?? target?.contemplationQuestion ?? ''))
    ).trim();
    const anvaya = String(
      input.anvaya !== undefined ? input.anvaya : (hasEnTrInput ? (translations.en?.anvaya ?? '') : (translations.en?.anvaya ?? target?.anvaya ?? ''))
    ).trim();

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
      sortOrder: scriptureId === ASHTAVAKRA_GITA_ID
        ? chapterNumber * 1000 + verseNumber
        : Number.isSafeInteger(Number(input.sortOrder)) ? Number(input.sortOrder) : (target?.sortOrder ?? (chapterNumber * 1000 + verseNumber)),
      translations,
    };

    const idx = this.data.verses.findIndex(v => v.id === id);
    if (idx >= 0) this.data.verses[idx] = record;
    else this.data.verses.push(record);
    this.save();
    return record;
  }

  deleteVerse(id) {
    return this._withHistory(`Delete verse ${id}`, () => {
      this.data.verses = this.data.verses.filter(v => v.id !== id);
      this.save();
      return { deleted: id };
    });
  }

  moveVerse(id, direction) {
    return this._withHistory(`Move verse ${id} ${direction < 0 ? 'up' : 'down'}`, () => {
      const verse = this.data.verses.find(v => v.id === id);
      if (!verse) throw new Error('Verse not found.');
      if (verse.scriptureId === ASHTAVAKRA_GITA_ID) {
        throw new Error('Ashtavakra Gita verses must remain in canonical numeric order.');
      }
      const step = Number(direction);
      if (![ -1, 1 ].includes(step)) throw new Error('Verse move direction must be -1 or 1.');

      const siblings = this.data.verses
        .filter(v => v.scriptureId === verse.scriptureId && v.chapterNumber === verse.chapterNumber)
        .sort((a, b) => compareVersesForScripture(verse.scriptureId, a, b));
      const index = siblings.findIndex(v => v.id === id);
      const target = siblings[index + step];
      if (!target) return { moved: false, verse: this.getVerse(id) };

      const verseOrder = Number.isFinite(Number(verse.sortOrder))
        ? Number(verse.sortOrder)
        : (index + 1) * 100;
      const targetOrder = Number.isFinite(Number(target.sortOrder))
        ? Number(target.sortOrder)
        : (index + step + 1) * 100;
      const sameOrder = verseOrder === targetOrder;
      const movedVerseOrder = sameOrder ? verseOrder + (step < 0 ? -0.5 : 0.5) : targetOrder;
      const movedTargetOrder = sameOrder ? targetOrder + (step < 0 ? 0.5 : -0.5) : verseOrder;

      this.createBackup(`move_${id}`);
      this.data.verses = this.data.verses.map(record => {
        if (record.id === id) return { ...record, sortOrder: movedVerseOrder };
        if (record.id === target.id) return { ...record, sortOrder: movedTargetOrder };
        return record;
      });
      this.save();
      return { moved: true, direction: step, verse: this.getVerse(id), swappedWith: target.id };
    });
  }

  /**
   * Bulk delete content units (verses / reading_blocks / vidhi_steps) for
   * an entire scripture or a single chapter. Never removes the scripture or
   * chapter records themselves — only the content rows.
   *
   * @param {object} opts
   * @param {string}  opts.scriptureId   - required
   * @param {number}  [opts.chapterNumber] - when present, scope to that chapter only
   * @param {string}  [opts.collection]  - 'verses' | 'reading_blocks' | 'vidhi_steps' | 'all'
   *                                       defaults to 'all'
   * @returns {{ deleted: number, collection: string, scriptureId: string }}
   */
  bulkDeleteContent(opts = {}) {
    return this._withHistory(`Bulk delete ${opts.collection || 'content'} (${opts.scriptureId || ''})`, () => this._bulkDeleteContentImpl(opts));
  }

  _bulkDeleteContentImpl({ scriptureId, chapterNumber, collection = 'all', ids, skipBackup = false }) {
    if (!scriptureId) throw new Error('scriptureId is required.');
    const sc = this.data.scriptures.find(s => s.id === scriptureId);
    if (!sc) throw new Error(`Scripture "${scriptureId}" not found.`);

    if (!skipBackup) {
      this.createBackup(`bulk_del_${scriptureId}${chapterNumber ? `_ch${chapterNumber}` : ''}`);
    }

    const chNum = chapterNumber != null ? Number(chapterNumber) : null;
    const idSet = Array.isArray(ids) && ids.length ? new Set(ids.map(String)) : null;
    const matchVerse = v => v.scriptureId === scriptureId && (chNum === null || v.chapterNumber === chNum);
    const matchBlock = b => b.scriptureId === scriptureId && (chNum === null || (b.chapterNumber || 1) === chNum);
    const matchStep  = s => s.scriptureId === scriptureId && (chNum === null || (s.chapterNumber || 1) === chNum);

    let deleted = 0;
    if (collection === 'all' || collection === 'verses') {
      const before = this.data.verses.length;
      this.data.verses = this.data.verses.filter(v => !(idSet ? matchVerse(v) && idSet.has(String(v.id)) : matchVerse(v)));
      deleted += before - this.data.verses.length;
    }
    if (collection === 'all' || collection === 'reading_blocks') {
      const before = this.data.reading_blocks.length;
      this.data.reading_blocks = this.data.reading_blocks.filter(b => !(idSet ? matchBlock(b) && idSet.has(String(b.id)) : matchBlock(b)));
      deleted += before - this.data.reading_blocks.length;
    }
    if (collection === 'all' || collection === 'vidhi_steps') {
      const before = this.data.vidhi_steps.length;
      this.data.vidhi_steps = this.data.vidhi_steps.filter(st => !(idSet ? matchStep(st) && idSet.has(String(st.id)) : matchStep(st)));
      deleted += before - this.data.vidhi_steps.length;
    }

    if (deleted > 0) this.save();
    return { deleted, collection, scriptureId, chapterNumber: chNum };
  }

  /**
   * Flexible bulk delete across scripture content units OR knowledge/calendar collections.
   */
  bulkDeleteRecords(opts = {}) {
    return this._withHistory(`Bulk delete ${opts.collection || 'records'}`, () => this._bulkDeleteRecordsImpl(opts));
  }

  _bulkDeleteRecordsImpl({
    collection = 'all',
    scriptureId,
    chapterNumber,
    category,
    filterQuery,
    ids,
    deleteAll = false,
    skipBackup = false,
  } = {}) {
    const col = String(collection || 'all').trim();
    if (scriptureId && ['all', 'verses', 'reading_blocks', 'vidhi_steps'].includes(col)) {
      return this.bulkDeleteContent({ scriptureId, chapterNumber, collection: col, ids, skipBackup });
    }
    if (col === 'chapters' && scriptureId) {
      if (!skipBackup) this.createBackup(`bulk_del_ch_${scriptureId}`);
      const chNum = chapterNumber != null ? Number(chapterNumber) : null;
      const idSet = Array.isArray(ids) && ids.length ? new Set(ids.map(String)) : null;
      const targetChapters = this.data.chapters.filter(c => c.scriptureId === scriptureId && (idSet ? idSet.has(String(c.id)) : chNum === null || c.chapterNumber === chNum));
      let deleted = 0;
      for (const ch of targetChapters) {
        this.data.verses = this.data.verses.filter(v => !(v.scriptureId === ch.scriptureId && v.chapterNumber === ch.chapterNumber));
        this.data.reading_blocks = this.data.reading_blocks.filter(b => !(b.scriptureId === ch.scriptureId && (b.chapterNumber || 1) === ch.chapterNumber));
        this.data.vidhi_steps = this.data.vidhi_steps.filter(st => !(st.scriptureId === ch.scriptureId && (st.chapterNumber || 1) === ch.chapterNumber));
        deleted++;
      }
      if (deleted > 0) {
        const rmIds = new Set(targetChapters.map(c => c.id));
        this.data.chapters = this.data.chapters.filter(c => !rmIds.has(c.id));
        if (targetChapters.some(isMainChapter)) this._resequenceScriptureSections(scriptureId);
        this.save();
      }
      return { deleted, collection: col, scriptureId };
    }

    if (!['dictionary', 'concepts', 'faqs', 'canon', 'calendar_events'].includes(col)) {
      throw new Error(`Unsupported bulk delete target "${col}".`);
    }

    const idSet = Array.isArray(ids) && ids.length ? new Set(ids.map(String)) : null;
    const catQ = String(category || '').trim().toLowerCase();
    const txtQ = String(filterQuery || '').trim().toLowerCase();
    if (!idSet && !catQ && !txtQ && !deleteAll) {
      throw new Error('Specify ids, category, filterQuery, or deleteAll:true for collection bulk delete.');
    }

    if (!skipBackup) this.createBackup(`bulk_del_${col}`);
    const before = this.data[col].length;
    this.data[col] = this.data[col].filter(r => {
      if (idSet) return !idSet.has(r.id);
      if (deleteAll && !catQ && !txtQ) return false;
      const matchesCat = !catQ || String(r.category || r.veda || '').toLowerCase().includes(catQ);
      const matchesTxt = !txtQ || JSON.stringify(r).toLowerCase().includes(txtQ);
      return !(matchesCat && matchesTxt);
    });
    const deleted = before - this.data[col].length;
    if (deleted > 0) this.save();
    return { deleted, collection: col };
  }

  // ---- Direct Reading Blocks (DIRECT_READING Engine) ----
  getReadingBlock(id) {
    return this.data.reading_blocks.find(b => b.id === id) || null;
  }

  upsertReadingBlock(input) {
    return this._withHistory(`Save block ${input.scriptureId || ''}`, () => this._upsertReadingBlockImpl(input));
  }

  _upsertReadingBlockImpl(input) {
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
    const contentTranslations = cleanStringMap({
      ...(target?.contentTranslations || {}),
      ...(input.contentTranslations && typeof input.contentTranslations === 'object' ? input.contentTranslations : {}),
    });
    const vedanticExplanation = cleanStringMap({
      ...(target?.vedanticExplanation || {}),
      ...(input.vedanticExplanation && typeof input.vedanticExplanation === 'object' ? input.vedanticExplanation : {}),
    });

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
    return this._withHistory(`Delete block ${id}`, () => {
      this.data.reading_blocks = this.data.reading_blocks.filter(b => b.id !== id);
      this.save();
      return { deleted: id };
    });
  }

  bulkPasteReadingBlocks(opts = {}) {
    return this._withHistory(`Bulk paste blocks (${opts.scriptureId || ''})`, () => this._bulkPasteReadingBlocksImpl(opts));
  }

  _bulkPasteReadingBlocksImpl({ scriptureId, chapterNumber, language = 'ne', rawText, blockType = 'PROSE', startBlockNumber }) {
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
    return this._withHistory(`Save vidhi step ${input.scriptureId || ''}`, () => this._upsertVidhiStepImpl(input));
  }

  _upsertVidhiStepImpl(input) {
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
      titleTranslations: cleanStringMap({
        ...(target?.titleTranslations || {}),
        ...(input.titleTranslations && typeof input.titleTranslations === 'object' ? input.titleTranslations : {}),
      }),
      instructionTranslations: cleanStringMap({
        ...(target?.instructionTranslations || {}),
        ...(input.instructionTranslations && typeof input.instructionTranslations === 'object' ? input.instructionTranslations : {}),
      }),
      mantraSanskrit: String(input.mantraSanskrit ?? target?.mantraSanskrit ?? '').trim(),
      mantraTransliteration: String(input.mantraTransliteration ?? target?.mantraTransliteration ?? '').trim(),
      mantraMeaningTranslations: cleanStringMap({
        ...(target?.mantraMeaningTranslations || {}),
        ...(input.mantraMeaningTranslations && typeof input.mantraMeaningTranslations === 'object' ? input.mantraMeaningTranslations : {}),
      }),
      vedanticSymbolism: cleanStringMap({
        ...(target?.vedanticSymbolism || {}),
        ...(input.vedanticSymbolism && typeof input.vedanticSymbolism === 'object' ? input.vedanticSymbolism : {}),
      }),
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
    return this._withHistory(`Delete vidhi step ${id}`, () => {
      this.data.vidhi_steps = this.data.vidhi_steps.filter(st => st.id !== id);
      this.save();
      return { deleted: id };
    });
  }

  // ---- Bulk Paste Shlokas ----
  bulkPasteVerses(opts = {}) {
    return this._withHistory(`Bulk paste verses (${opts.scriptureId || ''})`, () => this._bulkPasteVersesImpl(opts));
  }

  _bulkPasteVersesImpl({ scriptureId, chapterNumber, rawText, startVerseNumber }) {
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
    return this._withHistory(`Save ${collection}`, () => this._upsertGenericImpl(collection, input));
  }

  _upsertGenericImpl(collection, input) {
    if (!['dictionary', 'concepts', 'faqs', 'canon', 'calendar_events'].includes(collection)) {
      throw new Error('Use dedicated endpoints for scriptures/chapters/verses.');
    }
    const cleanInput = {};
    for (const [k, v] of Object.entries(input || {})) {
      if (v !== undefined) cleanInput[k] = v;
    }
    let id = cleanInput.id;
    if (collection === 'canon' && !id && cleanInput.number != null) id = String(cleanInput.number);
    if (!id) {
      const seed = cleanInput.sanskritWord || cleanInput.titleEn || cleanInput.titleEnglish || cleanInput.questionEnglish || cleanInput.nameEnglish || collection;
      id = this._uniqueId(collection, slugId(seed, collection));
    }
    const idx = this.data[collection].findIndex(r => r.id === id);
    const existing = idx >= 0 ? this.data[collection][idx] : {};

    // Deep-merge multilingual translations maps when present so partial AI updates preserve other languages
    let mergedTranslations = existing.translations ? { ...existing.translations } : undefined;
    if (cleanInput.translations && typeof cleanInput.translations === 'object') {
      mergedTranslations = mergedTranslations || {};
      for (const lang of Object.keys(cleanInput.translations)) {
        const incomingLang = cleanInput.translations[lang];
        if (!incomingLang || typeof incomingLang !== 'object') continue;
        const cleanedLang = {};
        for (const [fk, fv] of Object.entries(incomingLang)) {
          if (fv !== undefined && String(fv).trim() !== '') cleanedLang[fk] = fv;
        }
        if (Object.keys(cleanedLang).length) {
          mergedTranslations[lang] = { ...(mergedTranslations[lang] || {}), ...cleanedLang };
        }
      }
    }

    const record = { ...existing, ...cleanInput, id };
    if (mergedTranslations && Object.keys(mergedTranslations).length) {
      record.translations = mergedTranslations;
    }
    if (collection === 'dictionary') {
      record.category = normalizeDictionaryCategory(record.category);
    }
    if (collection === 'canon') {
      record.number = Number(record.number) || (this.data.canon.length + 1);
      record.isMajorOrAvailable = Boolean(record.isMajorOrAvailable);
    }
    if (collection === 'calendar_events') {
      const toOptInt = v => (v === '' || v === null || v === undefined || Number.isNaN(Number(v)) ? null : Number(v));
      record.category = String(record.category || 'FESTIVAL').trim().toUpperCase();
      record.region = String(record.region || 'BOTH').trim().toUpperCase();
      const rawDateType = String(record.dateType || '').trim().toUpperCase();
      const rawCalSys = String(record.calendarSystem || '').trim().toUpperCase();
      if (['LUNAR_TITHI', 'FIXED_BS', 'FIXED_AD', 'EXACT_AD'].includes(rawDateType)) {
        record.dateType = rawDateType;
      } else if (rawCalSys === 'SOLAR') {
        record.dateType = record.bsMonth ? 'FIXED_BS' : record.adMonth ? 'FIXED_AD' : 'EXACT_AD';
      } else {
        record.dateType = 'LUNAR_TITHI';
      }
      record.calendarSystem = record.dateType === 'LUNAR_TITHI' ? 'LUNAR' : 'SOLAR';
      record.adMonth = toOptInt(record.adMonth);
      record.adDay = toOptInt(record.adDay);
      record.bsMonth = toOptInt(record.bsMonth);
      record.bsDay = toOptInt(record.bsDay);
      record.lunarMonth = toOptInt(record.lunarMonth);
      record.lunarTithi = toOptInt(record.lunarTithi);
      record.lunarPaksha = record.lunarPaksha ? String(record.lunarPaksha).trim().toUpperCase() : null;
      record.exactStartDate = record.exactStartDate ? String(record.exactStartDate).trim() : null;
      record.exactEndDate = record.exactEndDate ? String(record.exactEndDate).trim() : null;
      // Keep date fields strictly aligned with the governing calendar system
      if (record.dateType === 'LUNAR_TITHI') {
        record.adMonth = null;
        record.adDay = null;
        record.bsMonth = null;
        record.bsDay = null;
        record.exactStartDate = null;
        record.exactEndDate = null;
        record.lunarMonth = record.lunarMonth ?? 0;
        record.lunarPaksha = record.lunarPaksha || 'SHUKLA';
        record.lunarTithi = Math.min(15, Math.max(1, record.lunarTithi || 15));
      } else if (record.dateType === 'FIXED_BS') {
        record.adMonth = null;
        record.adDay = null;
        record.exactStartDate = null;
        record.exactEndDate = null;
        record.lunarMonth = null;
        record.lunarPaksha = null;
        record.lunarTithi = null;
        record.bsMonth = Math.min(12, Math.max(1, record.bsMonth || 1));
        record.bsDay = Math.min(32, Math.max(1, record.bsDay || 1));
      } else if (record.dateType === 'FIXED_AD') {
        record.bsMonth = null;
        record.bsDay = null;
        record.exactStartDate = null;
        record.exactEndDate = null;
        record.lunarMonth = null;
        record.lunarPaksha = null;
        record.lunarTithi = null;
        record.adMonth = Math.min(12, Math.max(1, record.adMonth || 1));
        record.adDay = Math.min(31, Math.max(1, record.adDay || 1));
      } else if (record.dateType === 'EXACT_AD') {
        record.lunarMonth = null;
        record.lunarPaksha = null;
        record.lunarTithi = null;
      }
      record.durationDays = Math.max(1, Number(record.durationDays) || 1);
      const isMonthlyTithi = record.dateType === 'LUNAR_TITHI' && (record.lunarMonth === 0 || record.lunarMonth === null);
      const defaultEarly = isMonthlyTithi ? 1 : 7;
      record.earlyReminderDays = Math.max(0, Number(record.earlyReminderDays ?? defaultEarly));
      record.sortOrder = Number(record.sortOrder) || (this.data.calendar_events.length + 1);
      record.isMajor = Boolean(record.isMajor);
      record.isActive = record.isActive !== false;
      record.showOnHome = record.showOnHome !== false;
      record.notifyPhone = record.notifyPhone !== false;
      record.notifyInApp = record.notifyInApp !== false;
      record.recommendedScriptureIds = Array.isArray(record.recommendedScriptureIds)
        ? record.recommendedScriptureIds.map(s => String(s).trim()).filter(Boolean)
        : String(record.recommendedScriptureIds || '').split(',').map(s => s.trim()).filter(Boolean);
    }
    if (idx >= 0) this.data[collection][idx] = record;
    else this.data[collection].push(record);
    this.save();
    return record;
  }

  deleteGeneric(collection, id) {
    return this._withHistory(`Delete ${collection} ${id}`, () => {
      if (!['dictionary', 'concepts', 'faqs', 'canon', 'calendar_events'].includes(collection)) {
        throw new Error('Unknown collection.');
      }
      this.data[collection] = this.data[collection].filter(r => r.id !== id);
      this.save();
      return { deleted: id };
    });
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

  importVersesCsv(opts = {}) {
    return this._withHistory(`Import CSV (${opts.scriptureId || ''})`, () => this._importVersesCsvImpl(opts));
  }

  _importVersesCsvImpl({ scriptureId, csvText }) {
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
  applyChangeset(changeset, label = 'ai_apply', options = {}) {
    return this._withHistory(label === 'ai_assistant' ? 'AI Studio Apply' : label, () => this._applyChangesetImpl(changeset, label, options));
  }

  _applyChangesetImpl(changeset, label = 'ai_apply', options = {}) {
    if (!options.skipBackup) {
      this.createBackup(label);
    }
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
      calendar_events: 0,
      deleted: 0,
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
    for (const col of ['dictionary', 'concepts', 'faqs', 'canon', 'calendar_events']) {
      if (Array.isArray(changeset[col])) {
        for (const item of changeset[col]) {
          this.upsertGeneric(col, item);
          applied[col] = (applied[col] || 0) + 1;
        }
      }
    }

    if (Array.isArray(changeset.deletions) && changeset.deletions.length) {
      let didDelete = false;
      for (const del of changeset.deletions) {
        const col = String(del?.collection || '').trim();
        const id = String(del?.id || '').trim();
        if (!col || !id) continue;
        if (col === 'categories') {
          const used = this.data.scriptures.some(s => s.category === id);
          if (!used) {
            const before = this.data.categories.length;
            this.data.categories = this.data.categories.filter(c => c.code !== id);
            if (this.data.categories.length < before) { applied.deleted++; didDelete = true; }
          }
        } else if (col === 'scriptures') {
          const before = this.data.scriptures.length;
          this.data.verses = this.data.verses.filter(v => v.scriptureId !== id);
          this.data.reading_blocks = this.data.reading_blocks.filter(b => b.scriptureId !== id);
          this.data.vidhi_steps = this.data.vidhi_steps.filter(st => st.scriptureId !== id);
          this.data.chapters = this.data.chapters.filter(c => c.scriptureId !== id);
          this.data.scriptures = this.data.scriptures.filter(s => s.id !== id);
          if (this.data.scriptures.length < before) { applied.deleted++; didDelete = true; }
        } else if (col === 'chapters') {
          const ch = this.data.chapters.find(c => c.id === id);
          if (ch) {
            this.data.verses = this.data.verses.filter(v => !(v.scriptureId === ch.scriptureId && v.chapterNumber === ch.chapterNumber));
            this.data.reading_blocks = this.data.reading_blocks.filter(b => !(b.scriptureId === ch.scriptureId && (b.chapterNumber || 1) === ch.chapterNumber));
            this.data.vidhi_steps = this.data.vidhi_steps.filter(st => !(st.scriptureId === ch.scriptureId && (st.chapterNumber || 1) === ch.chapterNumber));
            this.data.chapters = this.data.chapters.filter(c => c.id !== id);
            applied.deleted++;
            didDelete = true;
          }
        } else if (Array.isArray(this.data[col])) {
          const before = this.data[col].length;
          this.data[col] = this.data[col].filter(r => r.id !== id);
          if (this.data[col].length < before) { applied.deleted++; didDelete = true; }
        }
      }
      if (didDelete) this.save();
    }

    // bulk-scope deletions across scripture content OR knowledge/calendar collections
    if (Array.isArray(changeset.bulkDeletes) && changeset.bulkDeletes.length) {
      for (const bd of changeset.bulkDeletes) {
        try {
          const r = this.bulkDeleteRecords({ ...bd, skipBackup: true });
          applied.deleted += r.deleted;
        } catch { /* skip invalid entries */ }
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
    const chapterNumberSlots = new Set();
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
      // Main chapters and preliminary/concluding sections may share a numeric
      // chapterNumber. Only flag duplicates within the same record class.
      const slot = isMainChapter(ch)
        ? `${k}:main`
        : `${k}:section:${ch.sectionType || ch.id}`;
      if (chapterNumberSlots.has(slot)) errors.push({ type: 'chapter', id: ch.id, message: `Duplicate ${isMainChapter(ch) ? 'chapter' : 'section'} ${k}` });
      chapterNumberSlots.add(slot);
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
    return this._withHistory(`Update cover (${scriptureId})`, () => {
      const idx = this.data.scriptures.findIndex(s => s.id === scriptureId);
      const sc = idx >= 0 ? this.data.scriptures[idx] : null;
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
      for (const existingFile of fs.readdirSync(CLOUD_COVERS_DIR)) {
        if (existingFile.startsWith(`${scriptureId}.`) && existingFile !== `${scriptureId}.${ext}`) {
          try { fs.unlinkSync(path.join(CLOUD_COVERS_DIR, existingFile)); } catch {}
        }
      }
      const filename = `${scriptureId}.${ext}`;
      fs.writeFileSync(path.join(CLOUD_COVERS_DIR, filename), buf);
      const shortHash = createHash('sha256').update(buf).digest('hex').slice(0, 8);
      const url = `${GITHUB_RAW_BASE}/covers/${filename}?v=${shortHash}`;
      const updated = { ...sc, coverAssetPath: url, thumbnailUrl: url, imageUrl: url };
      this.data.scriptures[idx] = updated;
      this.save();
      return { filename, url, sizeBytes: buf.length, scripture: updated };
    });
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
  DICTIONARY_CATEGORIES,
  normalizeDictionaryCategory,
  DEFAULT_CATEGORIES,
  SECTION_TYPES,
  isMainChapter,
  isGenericChapterTitle,
  compareChaptersOrder,
  REPO_ROOT,
  DATA_DIR,
  CLOUD_FIXTURE_GZ,
  CLOUD_COVERS_DIR,
  canonicalJson,
  hashRecord,
  slugId,
  categoryCode,
};
