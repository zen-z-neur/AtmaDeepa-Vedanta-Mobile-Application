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
const AVAILABLE_MODELS = [
  { id: 'gemini-3.5-flash-lite', label: 'Gemini 3.5 Flash-Lite (Recommended — Ultra Fast)' },
  { id: 'gemini-4-hydrogen', label: 'Gemini 4 Hydrogen (Balanced Reasoning)' },
  { id: 'gemini-4-neon', label: 'Gemini 4 Neon (Deepest Vedanta & Sanskrit Quality)' },
];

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
          category: { type: 'string' },
          vedaOrigin: { type: 'string' },
          authorOrRishi: { type: 'string' },
          centralTheme: { type: 'string' },
          summary: { type: 'string' },
          badgeSymbol: { type: 'string' },
        },
        required: ['titleEnglish', 'titleSanskrit', 'category'],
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
          summary: { type: 'string' },
        },
        required: ['scriptureId', 'chapterNumber', 'titleEnglish', 'titleSanskrit'],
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
            items: {
              type: 'object',
              properties: {
                sanskritWord: { type: 'string' },
                transliteration: { type: 'string' },
                grammaticalRole: { type: 'string' },
                directMeaning: { type: 'string' },
              },
              required: ['sanskritWord', 'directMeaning'],
            },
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
                },
              },
              ne: {
                type: 'object',
                properties: {
                  meaning: { type: 'string', description: 'Natural, reverent Nepali meaning in Devanagari.' },
                  commentary: { type: 'string', description: 'Deep Nepali spiritual commentary in Devanagari.' },
                  contemplation: { type: 'string', description: 'Nepali contemplation question.' },
                },
              },
              hi: {
                type: 'object',
                properties: {
                  meaning: { type: 'string', description: 'Natural, reverent Hindi meaning in Devanagari.' },
                  commentary: { type: 'string', description: 'Deep Hindi spiritual commentary in Devanagari.' },
                  contemplation: { type: 'string', description: 'Hindi contemplation question.' },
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
      description: 'Set ONLY if the user asked to generate a full multi-chapter scripture with all its verses. This lets the app generate each chapter cleanly one-by-one without truncating.',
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

const SYSTEM_INSTRUCTION = `You are the AtmaDeepa Scripture Studio AI Assistant — a meticulous Sanskrit, Advaita Vedanta, Nepali, and Hindi scholar + structured database engineer.

CRITICAL RULES:
1. Always return valid JSON matching the exact schema provided.
2. Every verse MUST contain authentic Devanagari Sanskrit (or Nepali/Sanskrit devotional text if a Nepali text like Swasthani Brata Katha is requested) in 'sanskritVerse'.
3. Always provide clean IAST transliteration, clear English meaning ('asItIsMeaning'), insightful spiritual commentary ('vedanticExplanation'), contemplation question ('contemplationQuestion'), wordBreakdown array, AND 'translations' for 'en', 'ne' (natural Nepali Devanagari), and 'hi' (natural Hindi Devanagari).
4. Never invent fake IDs when updating existing records — use the exact IDs given in the context. For new scriptures, use clean lowercase snake_case IDs like 'swasthani_brata_katha'.
5. If the user asks to create an ENTIRE multi-chapter scripture with ALL its shlokas/contents (for example: "create Swasthani Brata Katha and add all shlokas"), DO NOT try to cram 100+ verses into one response! Instead:
   - Create the category (if needed), the scripture record, and the FULL chapter outline (all chapter titles & summaries), plus 3 sample verses of Chapter 1 so the user can inspect quality immediately.
   - Set 'suggestedMultiChapterJob' with { scriptureId, scriptureTitle, versesPerChapter: 5, languages: ["en", "ne", "hi"] } so the user can click 1 button to auto-generate every chapter cleanly one-by-one.
6. Honesty rule: In 'accuracyNote', clearly tell the owner if verses were generated from AI memory (advising review or pasting authentic source text for 100% verbatim accuracy).
7. When SOURCE TEXT is provided by the user, NEVER alter or fabricate shlokas — preserve the exact provided Devanagari text verbatim and only add structure, transliteration, wordBreakdown, translations, and commentary.`;

function loadAiConfig() {
  let saved = {};
  if (fs.existsSync(CONFIG_FILE)) {
    try { saved = JSON.parse(fs.readFileSync(CONFIG_FILE, 'utf8')); } catch {}
  }
  return {
    model: saved.model || 'gemini-3.5-flash-lite',
    apiKey: saved.apiKey || process.env.GEMINI_API_KEY || process.env.GOOGLE_API_KEY || '',
    hasEnvKey: Boolean(process.env.GEMINI_API_KEY || process.env.GOOGLE_API_KEY),
    hasCustomKey: Boolean(saved.apiKey),
  };
}

function saveAiConfig({ model, apiKey }) {
  const current = fs.existsSync(CONFIG_FILE) ? JSON.parse(fs.readFileSync(CONFIG_FILE, 'utf8')) : {};
  const next = { ...current };
  if (model && AVAILABLE_MODELS.some(m => m.id === model)) next.model = model;
  if (apiKey !== undefined) {
    const trimmed = String(apiKey).trim();
    if (trimmed) next.apiKey = trimmed;
    else delete next.apiKey;
  }
  fs.mkdirSync(DATA_DIR, { recursive: true });
  fs.writeFileSync(CONFIG_FILE, JSON.stringify(next, null, 2), 'utf8');
  const resolved = loadAiConfig();
  return {
    model: resolved.model,
    configured: Boolean(resolved.apiKey),
    hasEnvKey: resolved.hasEnvKey,
    hasCustomKey: resolved.hasCustomKey,
    models: AVAILABLE_MODELS,
  };
}

async function getAiStatus() {
  const cfg = loadAiConfig();
  const pool = await loadFirebaseKeyPool();
  return {
    model: cfg.model,
    configured: Boolean(cfg.apiKey || pool.length),
    hasEnvKey: cfg.hasEnvKey,
    hasCustomKey: cfg.hasCustomKey,
    firebasePoolSize: pool.length,
    models: AVAILABLE_MODELS,
  };
}

async function resolveKeyCandidates() {
  const cfg = loadAiConfig();
  const seen = new Set();
  const list = [];
  const add = k => {
    const t = String(k || '').trim();
    if (t && !seen.has(t)) { seen.add(t); list.push(t); }
  };
  if (cfg.hasCustomKey) add(cfg.apiKey);
  const pool = await loadFirebaseKeyPool();
  for (const k of pool) add(k);
  if (!cfg.hasCustomKey && cfg.apiKey) add(cfg.apiKey);
  if (!list.length) {
    throw new Error('No Gemini API key found. Open AI Settings (⚙) and paste your Gemini API key.');
  }
  return { keys: list, model: cfg.model };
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

async function callGeminiStructured({ prompt, modelOverride, schema = CHANGESET_SCHEMA, retries = 2 }) {
  const { keys, model } = await resolveKeyCandidates();
  const useModel = modelOverride || model;

  let lastErr;
  for (let kIdx = 0; kIdx < keys.length; kIdx++) {
    const ai = new GoogleGenAI({ apiKey: keys[kIdx] });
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
        const badKeyOrQuota = msg.includes('401') || msg.includes('403') || msg.includes('429') || msg.includes('RESOURCE_EXHAUSTED') || msg.includes('API key not valid');
        if (badKeyOrQuota && kIdx < keys.length - 1) {
          break; // Immediately try next key in pool!
        }
        const transient = msg.includes('503') || msg.includes('500') || msg.includes('ECONNRESET');
        if (transient && attempt < retries) {
          await sleep(attempt * 2500);
          continue;
        }
        if (!badKeyOrQuota) throw err;
      }
    }
  }
  throw new Error(`Gemini API request failed across ${keys.length} key(s): ${lastErr?.message || 'Unknown error'}. Open AI Settings (⚙) to paste a fresh Gemini API key.`);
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
      out.changeset.scriptures.push({
        id,
        titleEnglish: String(s.titleEnglish).trim(),
        titleSanskrit: String(s.titleSanskrit || s.titleEnglish).trim(),
        category: categoryCode(s.category || 'PRAKARANA_GRANTHAS'),
        vedaOrigin: String(s.vedaOrigin || '').trim(),
        authorOrRishi: String(s.authorOrRishi || '').trim(),
        centralTheme: String(s.centralTheme || '').trim(),
        summary: String(s.summary || '').trim(),
        badgeSymbol: String(s.badgeSymbol || 'ॐ').trim() || 'ॐ',
      });
    }
  }

  if (Array.isArray(raw.chapters)) {
    for (const ch of raw.chapters) {
      const scId = slugId(ch.scriptureId || inferredScriptureId, 'scripture');
      const num = Number(ch.chapterNumber) || 1;
      out.changeset.chapters.push({
        id: ch.id ? slugId(ch.id, 'ch') : `${scId}_ch${num}`,
        scriptureId: scId,
        chapterNumber: num,
        titleEnglish: String(ch.titleEnglish || `Chapter ${num}`).trim(),
        titleSanskrit: String(ch.titleSanskrit || `अध्यायः ${num}`).trim(),
        summary: String(ch.summary || '').trim(),
      });
    }
  }

  if (Array.isArray(raw.verses)) {
    for (const v of raw.verses) {
      if (!v?.sanskritVerse) continue;
      const scId = slugId(v.scriptureId || inferredScriptureId, 'scripture');
      const chNum = Number(v.chapterNumber || context.chapterNumber || 1);
      const vNum = Number(v.verseNumber) || 1;
      const translations = {};
      for (const loc of ['en', 'ne', 'hi']) {
        const src = v.translations?.[loc];
        if (src && (src.meaning || src.commentary || src.contemplation)) {
          translations[loc] = {
            meaning: String(src.meaning || '').trim(),
            commentary: String(src.commentary || '').trim(),
            contemplation: String(src.contemplation || '').trim(),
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
        wordBreakdown: Array.isArray(v.wordBreakdown) ? v.wordBreakdown : [],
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
  const categories = store.data.categories.map(c => `${c.code} (${c.titleEnglish})`).join(', ');
  const scriptures = store.data.scriptures.map(s => `${s.id} ("${s.titleEnglish}", ${s.category})`).join(', ');
  const lines = [
    `Existing Categories: ${categories}`,
    `Existing Scriptures (${store.data.scriptures.length}): ${scriptures}`,
  ];
  if (selection.scriptureId) {
    const sc = store.getScripture(selection.scriptureId);
    if (sc) {
      lines.push(`Currently Open Scripture: id="${sc.id}", title="${sc.titleEnglish}" (${sc.titleSanskrit}), chapters=${sc.chapters.length}`);
    }
  }
  if (selection.chapterId) {
    const ch = store.getChapter(selection.chapterId);
    if (ch) {
      lines.push(`Currently Open Chapter: id="${ch.id}", chapterNumber=${ch.chapterNumber}, title="${ch.titleEnglish}" (${ch.titleSanskrit}), existingVerses=${ch.verses.length}`);
    }
  }
  if (selection.verseId) {
    const v = store.getVerse(selection.verseId);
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
  }
  return lines.join('\n');
}

async function runNaturalLanguagePrompt(store, { prompt, selection = {}, model }) {
  const contextText = buildContextSummary(store, selection);
  const fullPrompt = `WORKSPACE CONTEXT:\n${contextText}\n\nOWNER INSTRUCTION:\n${prompt}\n\nGenerate the exact structured JSON changeset to fulfill this request.`;
  const raw = await callGeminiStructured({ prompt: fullPrompt, modelOverride: model });
  return normalizeAiChangeset(raw, selection);
}

async function runSourceTextImport(store, { sourceText, instruction, scriptureId, chapterNumber, startVerseNumber = 1, model }) {
  const sc = store.getScripture(scriptureId);
  if (!sc) throw new Error('Select a target scripture first.');
  const chNum = Number(chapterNumber) || 1;
  const text = String(sourceText || '').replace(/\r\n/g, '\n').trim();
  if (!text) throw new Error('Paste the authentic source text first.');

  // Split large pasted source text into manageable blocks (~6 verses per call) so output never truncates
  let blocks = text.split(/\n\s*\n+/).map(s => s.trim()).filter(Boolean);
  if (blocks.length === 1 && /॥[०-९0-9.\s]+॥/.test(blocks[0])) {
    blocks = blocks[0].split(/(?<=॥[०-९0-9.\s]+॥)\s*/).map(s => s.trim()).filter(Boolean);
  }

  const combined = {
    reply: '',
    accuracyNote: 'All Devanagari shlokas were preserved verbatim from your pasted authentic source text.',
    suggestedMultiChapterJob: null,
    changeset: { categories: [], scriptures: [], chapters: [], verses: [], dictionary: [], concepts: [], faqs: [], canon: [] },
  };

  let nextVerse = Number(startVerseNumber) || 1;
  const chunkSize = 5;
  for (let i = 0; i < blocks.length; i += chunkSize) {
    const slice = blocks.slice(i, i + chunkSize);
    const chunkPrompt = `TARGET SCRIPTURE: id="${sc.id}", title="${sc.titleEnglish}" (${sc.titleSanskrit}), Chapter ${chNum}.
Start numbering verses from verseNumber=${nextVerse}.
EXTRA INSTRUCTION: ${instruction || 'Preserve every original Devanagari shloka verbatim. Generate IAST transliteration, anvaya, wordBreakdown, English meaning/commentary/contemplation, Nepali (ne) translation, and Hindi (hi) translation.'}

AUTHENTIC SOURCE TEXT (${slice.length} verse block(s)):
${slice.map((b, idx) => `--- Block ${idx + 1} ---\n${b}`).join('\n\n')}`;

    const raw = await callGeminiStructured({ prompt: chunkPrompt, modelOverride: model });
    const norm = normalizeAiChangeset(raw, { scriptureId: sc.id, chapterNumber: chNum });
    combined.changeset.verses.push(...norm.changeset.verses);
    nextVerse += Math.max(norm.changeset.verses.length, slice.length);
  }

  combined.reply = `Parsed ${combined.changeset.verses.length} authentic verse(s) for ${sc.titleEnglish} Chapter ${chNum} with transliteration, word breakdowns, and EN/NE/HI translations. Review below and click Apply.`;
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
    logs: [`Started ${type === 'translate_chapters' ? 'translation' : 'generation'} for ${sc.titleEnglish} (${targetChapters.length} chapter(s)).`],
    result: {
      reply: '',
      accuracyNote: type === 'translate_chapters'
        ? 'Translations generated from your existing authentic Sanskrit verses.'
        : 'Verses were generated chapter-by-chapter by AI as Drafts. Review or replace with authentic source text before publishing.',
      changeset: { categories: [], scriptures: [], chapters: [], verses: [], dictionary: [], concepts: [], faqs: [], canon: [] },
    },
    error: null,
  };
  jobs.set(jobId, job);

  // Run asynchronously in background
  (async () => {
    try {
      for (const ch of targetChapters) {
        if (job.cancelled) break;
        job.currentLabel = `Chapter ${ch.chapterNumber}: ${ch.titleEnglish}`;
        job.logs.push(`Processing Chapter ${ch.chapterNumber} (${ch.titleEnglish})...`);

        if (type === 'translate_chapters') {
          const existing = store.getChapter(ch.id)?.verses || [];
          const batchSize = 5;
          for (let i = 0; i < existing.length; i += batchSize) {
            if (job.cancelled) break;
            const slice = existing.slice(i, i + batchSize);
            const prompt = `Translate and enrich these existing verses of ${sc.titleEnglish} Chapter ${ch.chapterNumber} (${ch.titleEnglish}).
KEEP every 'id', 'scriptureId', 'chapterNumber', 'verseNumber', and 'sanskritVerse' EXACTLY UNCHANGED.
Fill high-quality English (en), Nepali (ne), and Hindi (hi) meaning, commentary, contemplation, transliteration, anvaya, and wordBreakdown.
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
            await sleep(800);
          }
        } else {
          const count = Math.min(Math.max(Number(versesPerChapter) || 5, 1), 15);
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
- wordBreakdown (key Sanskrit words)
- asItIsMeaning, vedanticExplanation, contemplationQuestion (English)
- translations.en, translations.ne (natural Nepali Devanagari), translations.hi (natural Hindi Devanagari)
Use scriptureId="${sc.id}" and chapterNumber=${ch.chapterNumber}.`;

          const raw = await callGeminiStructured({ prompt, modelOverride: model });
          const norm = normalizeAiChangeset(raw, { scriptureId: sc.id, chapterNumber: ch.chapterNumber });
          job.result.changeset.verses.push(...norm.changeset.verses);
          job.versesGenerated += norm.changeset.verses.length;
          job.logs.push(`✓ Chapter ${ch.chapterNumber}: ${norm.changeset.verses.length} verses ready.`);
          await sleep(1000);
        }

        job.completedSteps++;
      }

      if (!job.cancelled) {
        job.status = 'completed';
        job.currentLabel = 'Completed!';
        job.result.reply = `Finished ${job.completedSteps} chapter(s) of ${sc.titleEnglish}: ${job.versesGenerated} verses ready to apply!`;
        job.logs.push(`All done! Click "Apply to Studio" to save all ${job.versesGenerated} verses.`);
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
  AVAILABLE_MODELS,
  getAiStatus,
  saveAiConfig,
  runNaturalLanguagePrompt,
  runSourceTextImport,
  startMultiChapterJob,
  getJob,
  cancelJob,
};
