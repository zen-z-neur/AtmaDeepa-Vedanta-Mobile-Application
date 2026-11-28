'use strict';

const fs = require('node:fs');
const path = require('node:path');
const { randomUUID } = require('node:crypto');
const { GoogleGenAI } = require('@google/genai');
const { initializeApp, getApps, applicationDefault } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { DATA_DIR, slugId, categoryCode } = require('./store');

let firebaseKeyPoolCache = { keys: [], loadedAt: 0 };

async function loadFirebaseKeyPool() {
  if (Date.now() - firebaseKeyPoolCache.loadedAt < 5 * 60 * 1000 && firebaseKeyPoolCache.keys.length) {
    return firebaseKeyPoolCache.keys;
  }
  try {
    if (!getApps().length) {
      initializeApp({
        credential: applicationDefault(),
        projectId: process.env.GCLOUD_PROJECT || 'atmadipa-1b2a1',
      });
    }
    const snap = await getFirestore().doc('system_config/ai_keys').get();
    const keys = Array.isArray(snap.data()?.keys)
      ? snap.data().keys.map(k => String(k || '').trim()).filter(Boolean)
      : [];
    firebaseKeyPoolCache = { keys, loadedAt: Date.now() };
    return keys;
  } catch {
    return [];
  }
}

const CONFIG_FILE = path.join(DATA_DIR, 'ai_settings.json');
const { PROVIDERS, providerById, publicProviders, callExternal } = require('./ai_providers');

const MULTILANG_WORD_ITEM_SCHEMA = {
  type: 'object',
  properties: {
    sanskritWord: { type: 'string', description: 'Original Sanskrit word or compound in Devanagari.' },
    transliteration: { type: 'string', description: 'IAST Roman transliteration.' },
    grammaticalRole: { type: 'string', description: 'Grammatical role in English (e.g. Noun, Instrumental).' },
    directMeaning: { type: 'string', description: 'Direct word meaning in English.' },
    grammaticalRoleNe: { type: 'string', description: 'Grammatical role in Nepali (Devanagari).' },
    directMeaningNe: { type: 'string', description: 'Direct word meaning in natural Nepali (Devanagari).' },
    grammaticalRoleHi: { type: 'string', description: 'Grammatical role in Hindi (Devanagari).' },
    directMeaningHi: { type: 'string', description: 'Direct word meaning in natural Hindi (Devanagari).' },
  },
  required: ['sanskritWord', 'directMeaning'],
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
      category: { type: 'string', description: 'One of UPANISHADS, BHAGAVAD_GITA, BRAHMA_SUTRAS, PRAKARANA_GRANTHAS, VEDAS, ITIHASA, PURANAS, KATHA, STOTRAS, DARSHANA_YOGA, AGAMA_PUJA, NITI_DHARMA' },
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
      category: { type: 'string' },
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
};

const CHANGESET_SCHEMA = {
  type: 'object',
  properties: {
    reply: { type: 'string', description: 'Short plain-English summary of what was generated or updated.' },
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
          titleNepali: { type: 'string' },
          titleHindi: { type: 'string' },
          category: { type: 'string' },
          vedaOrigin: { type: 'string' },
          authorOrRishi: { type: 'string' },
          centralTheme: { type: 'string' },
          summary: { type: 'string' },
          summaryNepali: { type: 'string' },
          summaryHindi: { type: 'string' },
          centralThemeNepali: { type: 'string' },
          centralThemeHindi: { type: 'string' },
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
      items: {
        type: 'object',
        properties: {
          sanskritWord: { type: 'string' },
          transliteration: { type: 'string' },
          grammaticalCategory: { type: 'string' },
          rootAndBreakdown: { type: 'string' },
          literalMeaning: { type: 'string' },
          vedanticMeaning: { type: 'string' },
          classicalAnalogy: { type: 'string' },
          category: { type: 'string' },
        },
        required: ['sanskritWord', 'transliteration'],
      },
    },
    concepts: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          titleSanskrit: { type: 'string' },
          titleEnglish: { type: 'string' },
          subtitle: { type: 'string' },
          coreDefinition: { type: 'string' },
          analogy: { type: 'string' },
          deepExplanation: { type: 'string' },
          practicalInsight: { type: 'string' },
        },
        required: ['titleEnglish', 'coreDefinition'],
      },
    },
    faqs: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          category: { type: 'string' },
          questionEnglish: { type: 'string' },
          questionNepali: { type: 'string' },
          questionHindi: { type: 'string' },
          quickAnswerEnglish: { type: 'string' },
          quickAnswerNepali: { type: 'string' },
          quickAnswerHindi: { type: 'string' },
          scriptureReference: { type: 'string' },
        },
        required: ['questionEnglish', 'quickAnswerEnglish'],
      },
    },
    suggestedMultiChapterJob: {
      type: 'object',
      description: 'Set ONLY if the user asked to generate a full multi-chapter scripture with all its verses/blocks.',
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

const SYSTEM_INSTRUCTION = `You are the AtmaDeepa Scripture Studio AI Assistant â€” a meticulous Sanskrit, Advaita Vedanta, Nepali, and Hindi scholar + structured database engineer.

CRITICAL RULES:
1. Always return valid JSON matching the exact schema provided.
2. ALWAYS populate ALL available languages: English (en), Nepali (ne â€” natural, reverent Nepali in Devanagari script), and Hindi (hi â€” natural, reverent Hindi in Devanagari script), plus Sanskrit (sa) where applicable.
3. For every verse / shloka, provide clean IAST transliteration, anvaya in EN/NE/HI, clear English/Nepali/Hindi meaning, insightful spiritual/Vedantic commentary in EN/NE/HI, contemplation question in EN/NE/HI, AND wordBreakdown with English (directMeaning, grammaticalRole), Nepali (directMeaningNe, grammaticalRoleNe), and Hindi (directMeaningHi, grammaticalRoleHi) meanings for each word.
4. For Direct Reading KathÄs / Folk Stories (DIRECT_READING), provide rich, engaging storytelling in Nepali (ne), Hindi (hi), and English (en), plus an optional collapsed-by-default Vedantic reflection (vedanticExplanation) in all 3 languages.
5. For Ritual / PÅ«jÄ Vidhi steps (RITUAL_VIDHI), provide clear step titles, instructions, mantra meanings, and Vedantic symbolism in all 3 languages (en, ne, hi).
6. Never invent fake IDs when updating existing records â€” use the exact IDs given in the context. For new scriptures, use clean lowercase snake_case IDs like 'swasthani_brata_katha'.
7. When SOURCE TEXT is provided by the user, NEVER alter or fabricate shlokas or user-authored source text â€” preserve it verbatim and fill all other fields and languages accurately.`;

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
  return {
    provider,
    model: models[provider] || (def.models[0] && def.models[0].id) || '',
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

function saveAiConfig({ provider, model, apiKey, baseUrl, clearKey }) {
  const current = readSaved();
  const next = { ...current, keys: { ...(current.keys || {}) }, models: { ...(current.models || {}) }, baseUrls: { ...(current.baseUrls || {}) } };
  if (current.apiKey && !next.keys.gemini) next.keys.gemini = current.apiKey;
  if (current.model && !next.models.gemini) next.models.gemini = current.model;
  delete next.apiKey;
  delete next.model;
  if (provider && PROVIDERS.some(p => p.id === provider)) next.provider = provider;
  const pid = providerById(next.provider || 'gemini').id;
  next.provider = pid;
  if (model && String(model).trim()) next.models[pid] = String(model).trim().slice(0, 200);
  if (baseUrl !== undefined) {
    const b = String(baseUrl).trim();
    if (b) next.baseUrls[pid] = b; else delete next.baseUrls[pid];
  }
  if (apiKey !== undefined && String(apiKey).trim()) next.keys[pid] = String(apiKey).trim();
  if (clearKey) delete next.keys[pid];
  fs.mkdirSync(DATA_DIR, { recursive: true });
  fs.writeFileSync(CONFIG_FILE, JSON.stringify(next, null, 2), 'utf8');
  return summarize(loadAiConfig(), firebaseKeyPoolCache.keys ? firebaseKeyPoolCache.keys.length : 0);
}

async function getAiStatus() {
  const cfg = loadAiConfig();
  const pool = cfg.provider === 'gemini' ? await loadFirebaseKeyPool() : [];
  return summarize(cfg, pool.length);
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
  if (cfg.hasCustomKey) add(cfg.apiKey);
  const pool = await loadFirebaseKeyPool();
  for (const k of pool) add(k);
  if (!cfg.hasCustomKey && cfg.apiKey) add(cfg.apiKey);
  if (!list.length) {
    throw new Error('No Gemini API key found. Open AI Settings (âš™) and paste your Gemini API key.');
  }
  return { keys: list, model: cfg.model, provider: 'gemini' };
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
  const { keys, model } = resolved;
  const primaryModel = modelOverride || model;
  const candidateModels = [...new Set([
    primaryModel,
    'gemini-3.5-flash-lite',
    'gemini-4-hydrogen',
    'gemini-3.1-flash-lite',
  ].filter(Boolean))];

  let lastErr;
  for (let kIdx = 0; kIdx < keys.length; kIdx++) {
    const ai = new GoogleGenAI({ apiKey: keys[kIdx] });
    for (let mIdx = 0; mIdx < candidateModels.length; mIdx++) {
      const useModel = candidateModels[mIdx];
      for (let attempt = 1; attempt <= retries; attempt++) {
        try {
          const interaction = await ai.interactions.create({
            model: useModel,
            input: prompt,
            system_instruction: SYSTEM_INSTRUCTION,
            store: false,
            response_format: {
              type: 'text',
              mime_type: 'application/json',
              schema,
            },
          });
          const text = interaction.output_text;
          return parseJsonSafely(text);
        } catch (err) {
          lastErr = err;
          const msg = String(err?.message || err);
          const modelUnavailable = msg.includes('404') || msg.includes('not found') || msg.includes('NOT_FOUND') || msg.includes('not supported');
          if (modelUnavailable && mIdx < candidateModels.length - 1) {
            break; // Try next fallback model on same key
          }
          const badKeyOrQuota = msg.includes('401') || msg.includes('403') || msg.includes('429') || msg.includes('RESOURCE_EXHAUSTED') || msg.includes('API key not valid');
          if (badKeyOrQuota) {
            mIdx = candidateModels.length; // Break out to next API key in pool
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
  }
  throw new Error(`Gemini API request failed across ${keys.length} key(s): ${lastErr?.message || 'Unknown error'}. Open AI Settings (âš™) to check your Gemini API key.`);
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

// ---- Direct Form Auto-Fill Pipeline ----
async function runFormAutoFill(store, { formType, currentFormValues = {}, selection = {}, instruction = '', model }) {
  const schema = FORM_AUTOFILL_SCHEMAS[formType];
  if (!schema) {
    throw new Error(`Unsupported formType "${formType}" for AI Form Auto-Fill.`);
  }

  const contextText = buildContextSummary(store, selection);
  const prompt = `TASK: Automatically fill all fields of the currently open "${formType.toUpperCase()}" editing form in AtmaDeepa Scripture Studio across ALL available languages (English, Nepali in Devanagari, Hindi in Devanagari, and Sanskrit where applicable).

WORKSPACE CONTEXT:
${contextText}

CURRENT FORM INPUT VALUES (Preserve any authentic user-entered Sanskrit/source text or explicit titles, and expand/translate into all other languages and fields):
${JSON.stringify(currentFormValues, null, 2)}

${instruction ? `USER HINT / RAW SOURCE TEXT TO PARSE INTO THIS FORM:\n${instruction}\n` : ''}
REQUIREMENTS:
- Fill every field in the JSON schema completely and accurately.
- Ensure English, Nepali (à¤¨à¥‡à¤ªà¤¾à¤²à¥€ Devanagari), and Hindi (à¤¹à¤¿à¤¨à¥à¤¦à¥€ Devanagari) fields are all populated with natural, high-quality, spiritually authentic text.
- If formType is "verse", populate wordBreakdown with English (directMeaning, grammaticalRole), Nepali (directMeaningNe, grammaticalRoleNe), and Hindi (directMeaningHi, grammaticalRoleHi) for every Sanskrit word.`;

  const formData = await callGeminiStructured({
    prompt,
    modelOverride: model,
    schema,
  });

  return {
    formType,
    reply: formData.reply || `Auto-filled ${formType} form in English, Nepali, and Hindi.`,
    formData,
  };
}

function normalizeAiChangeset(raw, context = {}) {
  const out = {
    reply: String(raw.reply || 'Done! Review the proposed changes below and click Apply.'),
    accuracyNote: String(raw.accuracyNote || ''),
    suggestedMultiChapterJob: raw.suggestedMultiChapterJob || null,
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
        badgeSymbol: String(s.badgeSymbol || 'à¥').trim() || 'à¥',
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
      const num = Number(ch.chapterNumber) || 1;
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
        titleEnglish: String(ch.titleEnglish || `Chapter ${num}`).trim(),
        titleSanskrit: String(ch.titleSanskrit || ch.titleEnglish || `à¤…à¤§à¥à¤¯à¤¾à¤¯à¤ƒ ${num}`).trim(),
        titles,
        summary: String(ch.summary || '').trim(),
        summaries,
        ...(ch.vedanticReflection ? { vedanticReflection: ch.vedanticReflection } : {}),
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

  for (const col of ['dictionary', 'concepts', 'faqs']) {
    if (Array.isArray(raw[col])) {
      out.changeset[col] = raw[col].filter(Boolean);
    }
  }

  return out;
}

function buildContextSummary(store, selection = {}) {
  const categories = store.data.categories.map(c => `${c.code} (${c.titleEnglish}, ${c.realm || 'CORE_VEDANTA'})`).join(', ');
  const scriptures = store.data.scriptures.map(s => `${s.id} ("${s.titleEnglish}", ${s.category}, ${s.contentEngine})`).join(', ');
  const lines = [
    `Existing Categories: ${categories}`,
    `Existing Scriptures (${store.data.scriptures.length}): ${scriptures}`,
  ];
  if (selection.scriptureId) {
    const sc = store.getScripture(selection.scriptureId);
    if (sc) {
      lines.push(`Currently Open Scripture: id="${sc.id}", title="${sc.titleEnglish}" (${sc.titleSanskrit}), realm=${sc.realm}, category=${sc.category}, engine=${sc.contentEngine}, tier=${sc.authenticityTier}, primaryLang=${sc.primaryLanguage}, chapters=${sc.chapters.length}`);
    }
  }
  if (selection.chapterId || (selection.scriptureId && selection.chapterNumber)) {
    const ch = selection.chapterId
      ? store.getChapter(selection.chapterId)
      : store.data.chapters.find(c => c.scriptureId === selection.scriptureId && c.chapterNumber === Number(selection.chapterNumber));
    if (ch) {
      lines.push(`Currently Open Chapter: id="${ch.id}", chapterNumber=${ch.chapterNumber}, title="${ch.titleEnglish}" (${ch.titleSanskrit})`);
    }
  }
  if (selection.type === 'verse' && selection.id) {
    const v = store.getVerse(selection.id);
    if (v) {
      lines.push(`Currently Open Verse: ${JSON.stringify({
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
  } else if (selection.type === 'reading_block' && selection.id) {
    const b = store.getReadingBlock(selection.id);
    if (b) {
      lines.push(`Currently Open Reading Block: ${JSON.stringify(b)}`);
    }
  } else if (selection.type === 'vidhi_step' && selection.id) {
    const st = store.getVidhiStep(selection.id);
    if (st) {
      lines.push(`Currently Open Vidhi Step: ${JSON.stringify(st)}`);
    }
  }
  return lines.join('\n');
}

async function runNaturalLanguagePrompt(store, { prompt, selection = {}, model }) {
  const contextText = buildContextSummary(store, selection);
  const fullPrompt = `WORKSPACE CONTEXT:\n${contextText}\n\nOWNER INSTRUCTION:\n${prompt}\n\nGenerate the exact structured JSON changeset to fulfill this request across all available languages (English, Nepali, Hindi, Sanskrit).`;
  const raw = await callGeminiStructured({ prompt: fullPrompt, modelOverride: model });
  return normalizeAiChangeset(raw, selection);
}

async function runSourceTextImport(store, { sourceText, instruction, scriptureId, chapterNumber, startVerseNumber = 1, model }) {
  const sc = store.getScripture(scriptureId);
  if (!sc) throw new Error('Select a target scripture first.');
  const chNum = Number(chapterNumber) || 1;
  const text = String(sourceText || '').replace(/\r\n/g, '\n').trim();
  if (!text) throw new Error('Paste the authentic source text first.');

  let blocks = text.split(/\n\s*\n+/).map(s => s.trim()).filter(Boolean);
  if (blocks.length === 1 && /à¥¥[à¥¦-à¥¯0-9.\s]+à¥¥/.test(blocks[0])) {
    blocks = blocks[0].split(/(?<=à¥¥[à¥¦-à¥¯0-9.\s]+à¥¥)\s*/).map(s => s.trim()).filter(Boolean);
  }

  const isDirect = sc.contentEngine === 'DIRECT_READING';
  const combined = {
    reply: '',
    accuracyNote: 'All source text was preserved verbatim and enriched in English, Nepali, and Hindi.',
    suggestedMultiChapterJob: null,
    changeset: { categories: [], scriptures: [], chapters: [], verses: [], reading_blocks: [], vidhi_steps: [], dictionary: [], concepts: [], faqs: [], canon: [] },
  };

  let nextUnit = Number(startVerseNumber) || 1;
  const chunkSize = 5;
  for (let i = 0; i < blocks.length; i += chunkSize) {
    const slice = blocks.slice(i, i + chunkSize);
    const chunkPrompt = isDirect
      ? `TARGET DIRECT-READING KATHA / SCRIPTURE: id="${sc.id}", title="${sc.titleEnglish}" (${sc.titleSanskrit}), Chapter ${chNum}.
Start numbering reading_blocks from blockNumber=${nextUnit}.
EXTRA INSTRUCTION: ${instruction || 'Preserve the pasted story paragraphs verbatim in primaryText and translate each block into natural Nepali (ne), Hindi (hi), and English (en) inside contentTranslations, plus optional vedanticExplanation in en/ne/hi.'}

AUTHENTIC SOURCE PARAGRAPHS (${slice.length} block(s)):
${slice.map((b, idx) => `--- Block ${idx + 1} ---\n${b}`).join('\n\n')}`
      : `TARGET SCRIPTURE: id="${sc.id}", title="${sc.titleEnglish}" (${sc.titleSanskrit}), Chapter ${chNum}.
Start numbering verses from verseNumber=${nextUnit}.
EXTRA INSTRUCTION: ${instruction || 'Preserve every original Devanagari shloka verbatim. Generate IAST transliteration, anvaya (EN/NE/HI), wordBreakdown (with EN, NE, and HI word meanings), English meaning/commentary/contemplation, Nepali (ne) translation, and Hindi (hi) translation.'}

AUTHENTIC SOURCE TEXT (${slice.length} verse block(s)):
${slice.map((b, idx) => `--- Block ${idx + 1} ---\n${b}`).join('\n\n')}`;

    const raw = await callGeminiStructured({ prompt: chunkPrompt, modelOverride: model });
    const norm = normalizeAiChangeset(raw, { scriptureId: sc.id, chapterNumber: chNum });
    combined.changeset.verses.push(...norm.changeset.verses);
    combined.changeset.reading_blocks.push(...norm.changeset.reading_blocks);
    nextUnit += Math.max(norm.changeset.verses.length || norm.changeset.reading_blocks.length, slice.length);
  }

  const totalParsed = combined.changeset.verses.length + combined.changeset.reading_blocks.length;
  combined.reply = `Parsed ${totalParsed} authentic unit(s) for ${sc.titleEnglish} Chapter ${chNum} with full EN / NE / HI translations. Review below and click Apply.`;
  return combined;
}

// ---- Autonomous Multi-Chapter / Chapter-Translate Background Job Runner ----
const jobs = new Map();

function getJob(jobId) {
  return jobs.get(jobId) || null;
}

function cancelJob(jobId) {
  const job = jobs.get(jobId);
  if (job && job.status === 'running') {
    job.cancelled = true;
    job.status = 'cancelled';
    job.logs.push('Cancelled by user.');
  }
  return job;
}

function startMultiChapterJob(store, { type = 'generate_chapters', scriptureId, chapterNumbers, versesPerChapter = 5, instruction = '', model }) {
  const sc = store.getScripture(scriptureId);
  if (!sc) throw new Error(`Scripture "${scriptureId}" not found. Apply the scripture outline first.`);

  const targetChapters = Array.isArray(chapterNumbers) && chapterNumbers.length
    ? sc.chapters.filter(c => chapterNumbers.includes(c.chapterNumber))
    : sc.chapters;

  if (!targetChapters.length) throw new Error('No chapters found in this scripture to process.');

  const jobId = randomUUID();
  const job = {
    id: jobId,
    type,
    scriptureId: sc.id,
    scriptureTitle: sc.titleEnglish,
    status: 'running',
    cancelled: false,
    totalSteps: targetChapters.length,
    completedSteps: 0,
    currentLabel: 'Starting...',
    versesGenerated: 0,
    logs: [`Started ${type === 'translate_chapters' ? 'multilingual translation' : 'generation'} for ${sc.titleEnglish} (${targetChapters.length} chapter(s)).`],
    result: {
      reply: '',
      accuracyNote: type === 'translate_chapters'
        ? 'Translations generated across English, Nepali, and Hindi from your existing content.'
        : 'Content generated chapter-by-chapter by AI across English, Nepali, and Hindi. Review before publishing.',
      changeset: { categories: [], scriptures: [], chapters: [], verses: [], reading_blocks: [], vidhi_steps: [], dictionary: [], concepts: [], faqs: [], canon: [] },
    },
    error: null,
  };
  jobs.set(jobId, job);

  (async () => {
    try {
      for (const ch of targetChapters) {
        if (job.cancelled) break;
        job.currentLabel = `Chapter ${ch.chapterNumber}: ${ch.titleEnglish}`;
        job.logs.push(`Processing Chapter ${ch.chapterNumber} (${ch.titleEnglish})...`);

        if (type === 'translate_chapters') {
          const fullCh = store.getChapter(ch.id);
          if (sc.contentEngine === 'DIRECT_READING') {
            const existingBlocks = fullCh?.readingBlocks || [];
            const batchSize = 5;
            for (let i = 0; i < existingBlocks.length; i += batchSize) {
              if (job.cancelled) break;
              const slice = existingBlocks.slice(i, i + batchSize);
              const prompt = `Translate and enrich these existing reading_blocks of ${sc.titleEnglish} Chapter ${ch.chapterNumber} (${ch.titleEnglish}) into ALL 3 languages: English (en), Nepali (ne), and Hindi (hi), plus optional vedanticExplanation (en, ne, hi).
KEEP every 'id', 'scriptureId', 'chapterNumber', 'blockNumber', and 'primaryText' intact.
${instruction ? `EXTRA INSTRUCTION: ${instruction}` : ''}
BLOCKS:
${JSON.stringify(slice)}`;
              const raw = await callGeminiStructured({ prompt, modelOverride: model });
              const norm = normalizeAiChangeset(raw, { scriptureId: sc.id, chapterNumber: ch.chapterNumber });
              job.result.changeset.reading_blocks.push(...norm.changeset.reading_blocks);
              job.versesGenerated += norm.changeset.reading_blocks.length;
              await sleep(600);
            }
          } else {
            const existing = fullCh?.verses || [];
            const batchSize = 5;
            for (let i = 0; i < existing.length; i += batchSize) {
              if (job.cancelled) break;
              const slice = existing.slice(i, i + batchSize);
              const prompt = `Translate and enrich these existing verses of ${sc.titleEnglish} Chapter ${ch.chapterNumber} (${ch.titleEnglish}).
KEEP every 'id', 'scriptureId', 'chapterNumber', 'verseNumber', and 'sanskritVerse' EXACTLY UNCHANGED.
Fill high-quality English (en), Nepali (ne), and Hindi (hi) meaning, commentary, contemplation, anvaya, transliteration, and multilingual wordBreakdown (with directMeaning, directMeaningNe, directMeaningHi).
${instruction ? `EXTRA INSTRUCTION: ${instruction}` : ''}
VERSES:
${JSON.stringify(slice.map(v => ({
  id: v.id,
  scriptureId: v.scriptureId,
  chapterNumber: v.chapterNumber,
  verseNumber: v.verseNumber,
  sanskritVerse: v.sanskritVerse,
  asItIsMeaning: v.asItIsMeaning,
})))}`;
              const raw = await callGeminiStructured({ prompt, modelOverride: model });
              const norm = normalizeAiChangeset(raw, { scriptureId: sc.id, chapterNumber: ch.chapterNumber });
              job.result.changeset.verses.push(...norm.changeset.verses);
              job.versesGenerated += norm.changeset.verses.length;
              await sleep(600);
            }
          }
        } else {
          const count = Math.min(Math.max(Number(versesPerChapter) || 5, 1), 15);
          if (sc.contentEngine === 'DIRECT_READING') {
            const prompt = `Generate ${count} rich narrative reading_blocks (blockNumber 1 to ${count}) for:
Scripture: id="${sc.id}", "${sc.titleEnglish}" (${sc.titleSanskrit}), Category: ${sc.category}, Primary Language: ${sc.primaryLanguage}
Summary: ${sc.summary || ''}
Chapter ${ch.chapterNumber}: "${ch.titleEnglish}" (${ch.titleSanskrit})
Chapter Summary: ${ch.summary || ''}
${instruction ? `EXTRA INSTRUCTION: ${instruction}` : ''}

For EVERY reading_block include:
- blockNumber (1 to ${count}), blockType ('PROSE', 'DIALOGUE', 'EMBEDDED_SHLOKA', or 'MORAL')
- primaryText
- contentTranslations.ne (Nepali Devanagari), contentTranslations.hi (Hindi Devanagari), contentTranslations.en (English)
- vedanticExplanation.en, vedanticExplanation.ne, vedanticExplanation.hi
Use scriptureId="${sc.id}" and chapterNumber=${ch.chapterNumber}.`;
            const raw = await callGeminiStructured({ prompt, modelOverride: model });
            const norm = normalizeAiChangeset(raw, { scriptureId: sc.id, chapterNumber: ch.chapterNumber });
            job.result.changeset.reading_blocks.push(...norm.changeset.reading_blocks);
            job.versesGenerated += norm.changeset.reading_blocks.length;
            job.logs.push(`âœ“ Chapter ${ch.chapterNumber}: ${norm.changeset.reading_blocks.length} story blocks ready.`);
          } else {
            const prompt = `Generate ${count} foundational shlokas/verses (verseNumber 1 to ${count}) for:
Scripture: id="${sc.id}", "${sc.titleEnglish}" (${sc.titleSanskrit}), Category: ${sc.category}
Summary: ${sc.summary || ''}
Chapter ${ch.chapterNumber}: "${ch.titleEnglish}" (${ch.titleSanskrit})
Chapter Summary: ${ch.summary || ''}
${instruction ? `EXTRA INSTRUCTION: ${instruction}` : ''}

For EVERY verse include:
- sanskritVerse (authentic Devanagari)
- transliteration (IAST)
- anvaya
- wordBreakdown (key Sanskrit words with English directMeaning, Nepali directMeaningNe, and Hindi directMeaningHi)
- asItIsMeaning, vedanticExplanation, contemplationQuestion (English)
- translations.en, translations.ne (natural Nepali Devanagari), translations.hi (natural Hindi Devanagari)
Use scriptureId="${sc.id}" and chapterNumber=${ch.chapterNumber}.`;

            const raw = await callGeminiStructured({ prompt, modelOverride: model });
            const norm = normalizeAiChangeset(raw, { scriptureId: sc.id, chapterNumber: ch.chapterNumber });
            job.result.changeset.verses.push(...norm.changeset.verses);
            job.versesGenerated += norm.changeset.verses.length;
            job.logs.push(`âœ“ Chapter ${ch.chapterNumber}: ${norm.changeset.verses.length} verses ready.`);
          }
          await sleep(800);
        }

        job.completedSteps++;
      }

      if (!job.cancelled) {
        job.status = 'completed';
        job.currentLabel = 'Completed!';
        job.result.reply = `Finished ${job.completedSteps} chapter(s) of ${sc.titleEnglish}: ${job.versesGenerated} unit(s) ready to apply!`;
        job.logs.push(`All done! Click "Apply to Studio" to save all ${job.versesGenerated} unit(s).`);
      }
    } catch (err) {
      job.status = 'failed';
      job.error = err.message;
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
  runNaturalLanguagePrompt,
  runSourceTextImport,
  startMultiChapterJob,
  getJob,
  cancelJob,
};
