'use strict';

/*
 * Generates readable Nepali editorial drafts for the live Brahma Sutra corpus.
 * Grounding: stored Sanskrit, English direct meaning, and English Advaita notes.
 * Every generated record is marked draft and attributed as AI-assisted. This
 * script cannot publish a content release.
 *
 * Preview three records (no writes):
 *   node scripts/generate_brahma_sutra_nepali_drafts.js --preview 3
 * Apply/resume the whole live corpus:
 *   node scripts/generate_brahma_sutra_nepali_drafts.js --apply
 */

const fs = require('node:fs');
const path = require('node:path');
const { GoogleGenAI } = require('../../backend/functions/node_modules/@google/genai');
const { FieldValue } = require('firebase-admin/firestore');
const { initializeFirebase } = require('../lib/firebase');
const { validateRecord } = require('../../backend/content_schema');

const MODEL = 'gemini-3.1-flash-lite';
const IS_GITA = process.argv.includes('--gita');
const IS_QUALITY_REPAIR = process.argv.includes('--repair-quality');
const QUALITY_REPAIR_IDS = new Set(['ashtavakra_1_3', 'ashtavakra_1_4', 'ashtavakra_1_5', 'drik_drishya_2_14', 'kapil_1_1']);
const CONFIG = IS_QUALITY_REPAIR ? {
  scriptureId: null,
  label: 'flagged scripture',
  version: 'ne-quality-repair-v1',
  actor: 'nepali-quality-repair-generator',
} : IS_GITA ? {
  scriptureId: 'gita',
  label: 'Bhagavad Gita',
  version: 'gita-ne-v1',
  actor: 'gita-nepali-draft-generator',
} : {
  scriptureId: 'brahma_sutras',
  label: 'Brahma Sutra',
  version: 'brahma-sutra-ne-v1',
  actor: 'brahma-sutra-nepali-draft-generator',
};
const GENERATION_VERSION = CONFIG.version;
const SOURCE = `AtmaDeepa AI-assisted Nepali editorial draft (${GENERATION_VERSION}) grounded in the stored Sanskrit and English Advaita editorial notes; generated 2026-11-17. Requires qualified human review before publication.`;
const ACTOR = CONFIG.actor;
const RECORDS_PER_REQUEST = 5;
const CONCURRENCY = 4;

function loadApiKeys() {
  if (process.env.GEMINI_API_KEYS?.trim()) return process.env.GEMINI_API_KEYS.split(',').map(value => value.trim()).filter(Boolean);
  const envPath = path.join(__dirname, '../../backend/functions/.env');
  if (fs.existsSync(envPath)) {
    const value = fs.readFileSync(envPath, 'utf8').match(/^GEMINI_API_KEYS\s*=\s*["']?([^"'\r\n]+)/m)?.[1];
    if (value) return value.split(',').map(item => item.trim()).filter(Boolean);
  }
  if (process.env.GEMINI_API_KEY?.trim()) return [process.env.GEMINI_API_KEY.trim()];
  throw new Error('No Gemini API key is configured.');
}

function cleanJson(text) {
  return JSON.parse(text.trim().replace(/^```(?:json)?\s*/i, '').replace(/\s*```$/, ''));
}

function nepaliText(value, field, id) {
  if (typeof value !== 'string') throw new Error(`${id}.${field} is not text.`);
  const text = value.normalize('NFC').replace(/\s+/g, ' ').trim();
  if (text.length < (field === 'commentary' ? 90 : 25)) throw new Error(`${id}.${field} is too short.`);
  if (!/[\u0900-\u097f]/u.test(text)) throw new Error(`${id}.${field} has no Devanagari text.`);
  if (/[A-Za-z]{3,}/u.test(text)) throw new Error(`${id}.${field} contains untranslated Latin text.`);
  return text;
}

function validateOutput(output, inputs) {
  if (!Array.isArray(output) || output.length !== inputs.length) throw new Error('AI output count does not match input count.');
  const expected = new Set(inputs.map(item => item.id));
  const rows = output.map(item => {
    if (!item || !expected.delete(item.id)) throw new Error(`Unexpected or duplicate AI output ID: ${item?.id}`);
    return {
      id: item.id,
      meaning: nepaliText(item.meaning, 'meaning', item.id),
      commentary: nepaliText(item.commentary, 'commentary', item.id),
      contemplation: nepaliText(item.contemplation, 'contemplation', item.id),
    };
  });
  if (expected.size) throw new Error(`Missing AI output IDs: ${[...expected].join(', ')}`);
  return rows;
}

function promptFor(inputs) {
  const workRules = IS_QUALITY_REPAIR ? `
- Treat each item according to its scriptureId and preserve the precise teaching of its Sanskrit.
- meaning: a faithful, concise translation informed by the supplied English meaning.
- commentary: 2–4 distinct, verse-specific Nepali sentences explaining the supplied Advaita context. Never reuse a generic template between records.
- Correct awkward Nepali, duplicated wording, and literal translation artifacts without adding unsupported claims.` : IS_GITA ? `
- Treat each item as a Bhagavad Gita shloka. Preserve the speaker, action, negation, and philosophical distinctions of the Sanskrit.
- meaning: a faithful, concise shloka translation informed by the supplied English meaning.
- commentary: 2–4 clear Nepali sentences explaining the supplied Advaita context without turning the verse into generic self-help.
- Use “श्रीभगवान्”, “अर्जुन”, “आत्मा”, “ब्रह्म”, “कर्म”, “भक्ति” and “ज्ञान” accurately where the source requires them.` : `
- Treat each item as a Brahma Sutra.
- Translate Brahman as “ब्रह्म”, never “ब्राह्मण”. Translate Atman as “आत्मा”.
- meaning: faithful, concise direct meaning of the Sanskrit sutra, informed by the supplied English meaning.
- commentary: 2–4 clear Nepali sentences explaining the supplied Advaita/Shankara context.
- If the English explanation contains a long Sanskrit excerpt, explain its stated point in Nepali; do not copy the whole excerpt.`;
  return `You are editing original Nepali study text for an Advaita Vedanta application.

For every supplied ${CONFIG.label} record, return one JSON object with exactly these keys:
{"id":"...","meaning":"...","commentary":"...","contemplation":"..."}

Rules:
- Write natural, grammatically correct, contemporary Nepali in Devanagari.
${workRules}
- Remove broken repetitions and untranslated English. Do not invent quotations, sources, technical claims, or sectarian comparisons absent from the input.
- contemplation: one specific, readable Nepali reflection question connected to this sutra; avoid generic chapter/verse templates.
- Preserve necessary Sanskrit philosophical terms in Devanagari and explain them naturally.
- Do not use Latin-script words. Do not use Markdown. Return only a valid JSON array, in input order.

INPUT:
${JSON.stringify(inputs)}`;
}

async function generate(aiClients, inputs, attempt = 1) {
  try {
    const ai = aiClients[(attempt - 1) % aiClients.length];
    const response = await ai.models.generateContent({
      model: MODEL,
      contents: promptFor(inputs),
      config: {
        maxOutputTokens: 6000,
        temperature: 0.2,
        responseMimeType: 'application/json',
        thinkingConfig: { thinkingLevel: 'low' },
      },
    });
    return validateOutput(cleanJson(response.text || ''), inputs);
  } catch (error) {
    if (attempt >= Math.max(3, aiClients.length * 2)) throw error;
    await new Promise(resolve => setTimeout(resolve, attempt * 1500));
    return generate(aiClients, inputs, attempt + 1);
  }
}

async function saveRows(db, rows, snapshots) {
  const batch = db.batch();
  for (const row of rows) {
    const doc = snapshots.get(row.id);
    const before = doc.data();
    const revision = (before.revision || 0) + 1;
    const ne = {
      ...before.translations?.ne,
      meaning: row.meaning,
      commentary: row.commentary,
      contemplation: row.contemplation,
      source: SOURCE,
      reviewStatus: 'draft',
    };
    validateRecord('verses', { id: row.id, translations: { ne } }, { partial: true });
    batch.update(doc.ref, {
      'translations.ne': ne,
      revision,
      updatedAt: FieldValue.serverTimestamp(),
      updatedBy: ACTOR,
    });
    const audit = db.collection('audit_logs').doc();
    const after = { ...before, translations: { ...before.translations, ne }, revision };
    batch.create(audit, { action: 'save', collection: 'verses', recordId: row.id, actor: ACTOR, revision, at: FieldValue.serverTimestamp(), generationVersion: GENERATION_VERSION });
    batch.create(audit.collection('versions').doc('before'), before);
    batch.create(audit.collection('versions').doc('after'), after);
  }
  batch.set(db.doc('_system/content'), { revision: FieldValue.increment(rows.length) }, { merge: true });
  await batch.commit();
}

async function main() {
  const apply = process.argv.includes('--apply');
  const previewAt = process.argv.indexOf('--preview');
  const preview = previewAt >= 0 ? Number(process.argv[previewAt + 1] || 3) : 0;
  if (!apply && !preview) throw new Error('Use --preview N or --apply.');

  const aiClients = process.argv.includes('--api-key')
    ? loadApiKeys().map(apiKey => new GoogleGenAI({ apiKey }))
    : [new GoogleGenAI({
        vertexai: true,
        project: process.env.GCLOUD_PROJECT || 'atmadipa-1b2a1',
        location: 'global',
      })];
  const { db, admin } = initializeFirebase();
  try {
    const [meta, query] = await Promise.all([
      db.doc('_system/content').get(),
      CONFIG.scriptureId
        ? db.collection('verses').where('scriptureId', '==', CONFIG.scriptureId).get()
        : db.collection('verses').get(),
    ]);
    if (meta.data()?.lockUntil?.toMillis() > Date.now()) throw new Error('A release is currently being built.');
    const allDocs = query.docs.sort((a, b) => {
      const x = a.data(), y = b.data();
      return x.chapterNumber - y.chapterNumber || x.verseNumber - y.verseNumber || a.id.localeCompare(b.id);
    });
    const snapshots = new Map(allDocs.map(doc => [doc.id, doc]));
    let eligible = allDocs;
    let excludedIds = [];
    if (IS_QUALITY_REPAIR) {
      eligible = allDocs.filter(doc => QUALITY_REPAIR_IDS.has(doc.id));
      excludedIds = [];
    } else if (IS_GITA) {
      const fixture = JSON.parse(fs.readFileSync(path.join(__dirname, '../../atmadeepa/assets/content/ui_fixture.json'), 'utf8'));
      const canonicalIds = new Set(fixture.verses.filter(verse => verse.scriptureId === 'gita').map(verse => verse.id));
      const curated = JSON.parse(fs.readFileSync(path.join(__dirname, '../../backend/curation/gita.json'), 'utf8'));
      const curatedIds = new Set(Object.keys(curated.verses || {}));
      eligible = allDocs.filter(doc => canonicalIds.has(doc.id) && !curatedIds.has(doc.id));
      excludedIds = allDocs.filter(doc => !canonicalIds.has(doc.id) || curatedIds.has(doc.id)).map(doc => doc.id);
    }
    const pending = eligible.filter(doc => !(doc.data().translations?.ne?.source || '').includes(GENERATION_VERSION)).map(doc => {
      const verse = doc.data();
      return {
        id: doc.id,
        scriptureId: verse.scriptureId,
        reference: verse.reference,
        sanskrit: verse.sanskritVerse,
        englishMeaning: verse.asItIsMeaning || verse.translations?.en?.meaning || '',
        englishExplanation: verse.vedanticExplanation || verse.translations?.en?.commentary || '',
      };
    });
    console.log(JSON.stringify({ scripture: CONFIG.label, total: allDocs.length, eligible: eligible.length, pending: pending.length, completed: eligible.length - pending.length, excludedIds, mode: apply ? 'apply' : 'preview' }));
    if (!pending.length) return;

    if (preview) {
      const rows = await generate(aiClients, pending.slice(0, preview));
      console.log(JSON.stringify(rows, null, 2));
      return;
    }

    const groups = [];
    for (let i = 0; i < pending.length; i += RECORDS_PER_REQUEST) groups.push(pending.slice(i, i + RECORDS_PER_REQUEST));
    let next = 0, completed = 0;
    async function worker() {
      while (true) {
        const index = next++;
        if (index >= groups.length) return;
        const rows = await generate(aiClients, groups[index]);
        await saveRows(db, rows, snapshots);
        completed += rows.length;
        console.log(`Completed ${completed}/${pending.length} drafts.`);
      }
    }
    await Promise.all(Array.from({ length: Math.min(CONCURRENCY, groups.length) }, () => worker()));
    console.log(`Generated ${pending.length} ${CONFIG.label} Nepali drafts. No release was published.`);
  } finally {
    await db.terminate();
    await admin.deleteApp(admin.getApp());
  }
}

main().catch(error => {
  console.error(error.stack || error.message);
  process.exitCode = 1;
});
