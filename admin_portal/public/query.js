'use strict';

// Database Query & Mutation Console, Visual Builder & AI Assistant Controller
// Allows admins to query, preview, build, and execute operations on Firestore via UI, script, or AI generation.
const QueryConsole = (() => {
  let lastResult = null;
  let viewMode = 'json'; // 'json' or 'table'
  let filterRows = [
    { field: 'chapterNumber', op: '==', value: '1' }
  ];

  const templates = {
    // --- READ QUERIES ---
    verses_by_chapter: `// Find all verses in Bhagavad Gita Chapter 2
{
  "action": "query",
  "collection": "verses",
  "where": [
    ["scriptureId", "==", "gita"],
    ["chapterNumber", "==", 2]
  ],
  "limit": 50
}`,
    mahavakyas: `// Find all Upanishadic Mahavakyas across all scriptures
{
  "action": "query",
  "collection": "verses",
  "where": [
    ["isMahavakya", "==", true]
  ],
  "limit": 50
}`,
    search_verses: `// Search verses for Sanskrit keyword
{
  "action": "query",
  "collection": "verses",
  "search": "आत्मा",
  "limit": 30
}`,
    lexicon_category: `// Find Tattva lexicon terms
{
  "action": "query",
  "collection": "dictionary",
  "where": [
    ["category", "==", "Tattva"]
  ],
  "limit": 40
}`,

    // --- MUTATIONS: UPDATES ---
    update_verse_ne_hi: `// Update/Patch Nepali and Hindi translations for a specific verse
{
  "action": "update",
  "collection": "verses",
  "id": "kapil_1_1",
  "data": {
    "translations": {
      "ne": {
        "meaning": "नेपाली अर्थ: ॐ कपिल मुनिलाई नमस्कार छ।",
        "commentary": "नेपाली भाष्य: कपिल मुनि सांख्य दर्शनका प्रतिष्ठाता हुनुहुन्छ।",
        "contemplation": "आफ्नो भित्री साक्षी स्वरूपमा स्थित हुनुहोस्।",
        "anvaya": "ॐ कपिलमुनये नमः"
      },
      "hi": {
        "meaning": "हिन्दी अर्थ: ॐ कपिल मुनि को नमस्कार है।",
        "commentary": "हिन्दी भाष्य: सांख्य और वेदान्त का समन्वय यहाँ प्रकट होता है।",
        "contemplation": "साक्षी चैतन्य का ध्यान करें।"
      }
    }
  }
}`,
    batch_update_commentary: `// Batch update verses matching criteria
{
  "action": "batchUpdate",
  "collection": "verses",
  "where": [
    ["scriptureId", "==", "kapil"],
    ["chapterNumber", "==", 1]
  ],
  "data": {
    "isMahavakya": false
  }
}`,

    // --- MUTATIONS: INSERTS ---
    insert_scripture: `// Insert a newly added Scripture (e.g. Kapil Upanishads)
{
  "action": "insert",
  "collection": "scriptures",
  "id": "kapil",
  "data": {
    "titleEnglish": "Kapil Upanishads",
    "titleSanskrit": "कपिलोपनिषत्",
    "category": "UPANISHADS",
    "vedaOrigin": "Samkhya / Śruti Tradition",
    "summary": "Sacred dialogue of Sage Kapila expounding knowledge of the Self and liberation.",
    "centralTheme": "Jnana Yoga and discriminative discernment between Purusha and Prakriti.",
    "badgeSymbol": "ॐ",
    "authorOrRishi": "Sage Kapila",
    "totalChapters": 1,
    "totalVerses": 1
  }
}`,
    insert_chapter: `// Insert Chapter 1 for a Scripture
{
  "action": "insert",
  "collection": "chapters",
  "id": "kapil_ch_1",
  "data": {
    "scriptureId": "kapil",
    "chapterNumber": 1,
    "titleEnglish": "Chapter 1: The Discernment of Truth",
    "titleSanskrit": "प्रथमोऽध्यायः (तत्त्वविवेकः)",
    "summary": "Sage Kapila introduces the nature of consciousness and freedom from suffering.",
    "verseCount": 1
  }
}`,
    insert_verse: `// Insert Verse 1 in Chapter 1
{
  "action": "insert",
  "collection": "verses",
  "id": "kapil_1_1",
  "data": {
    "scriptureId": "kapil",
    "chapterNumber": 1,
    "verseNumber": 1,
    "reference": "Kapil Up. 1.1",
    "sanskritVerse": "ॐ कपिलमुनये नमः। तत्त्वज्ञानं प्रवक्ष्यामि॥",
    "transliteration": "oṁ kapilamunaye namaḥ | tattvajñānaṁ pravakṣyāmi ||",
    "anvaya": "ॐ कपिलमुनये नमः, तत्त्वज्ञानं प्रवक्ष्यामि",
    "asItIsMeaning": "Salutations to Sage Kapila. I shall expound the knowledge of Reality.",
    "vedanticExplanation": "Sage Kapila represents the supreme discerning intellect abiding in the witness Self.",
    "contemplationQuestion": "Who is the eternal Knower observing all changing thoughts?",
    "isMahavakya": false,
    "translations": {
      "ne": {
        "meaning": "नेपाली सरलार्थ: ॐ कपिल मुनिलाई नमस्कार छ। अब म तत्त्वज्ञानको व्याख्या गर्नेछु।",
        "commentary": "नेपाली भाष्य: कपिल मुनि सांख्य वेदान्तका प्रतिष्ठाता हुनुहुन्छ।"
      },
      "hi": {
        "meaning": "हिन्दी सरलार्थ: ॐ कपिल मुनि को नमस्कार है। मैं तत्त्वज्ञान का प्रतिपादन करूँगा।",
        "commentary": "हिन्दी भाष्य: आत्मज्ञान ही समस्त दुःखों की आत्यन्तिक निवृत्ति का उपाय है।"
      }
    }
  }
}`,
    insert_dict_term: `// Insert Sanskrit Lexicon Word with English & Devanagari
{
  "action": "insert",
  "collection": "dictionary",
  "id": "viveka",
  "data": {
    "sanskritWord": "विवेकः",
    "transliteration": "Viveka",
    "category": "Sadhana",
    "grammaticalCategory": "पुंल्लिङ्गम् (Masculine Noun)",
    "rootAndBreakdown": "वि + विच् (to separate / discern) + घञ्",
    "literalMeaning": "Discrimination or discernment",
    "vedanticMeaning": "Nitya-anitya-vastu-viveka: the ability to distinguish between the eternal real Self and non-eternal transient objects.",
    "classicalAnalogy": "Swan separating milk from water (हंस-क्षीर-न्याय)"
  }
}`,
    insert_faq: `// Insert Acharya FAQ with English, Nepali, and Hindi
{
  "action": "insert",
  "collection": "faqs",
  "id": "faq_witness_consciousness",
  "data": {
    "category": "SELF_INQUIRY",
    "questionEnglish": "What is the Witness Consciousness (Sakshi)?",
    "quickAnswerEnglish": "The Sakshi is the changeless, aware presence that illuminates the waking, dreaming, and deep sleep states without being affected by them.",
    "questionNepali": "साक्षी चैतन्य (साक्षी) भनेको के हो?",
    "quickAnswerNepali": "साक्षी त्यो निर्विकार, चेतन तत्त्व हो जसले जाग्रत्, स्वप्न र सुषुप्ति तिनै अवस्थालाई कुनै विकार बिना नै प्रकाशित गर्दछ।",
    "questionHindi": "साक्षी चैतन्य क्या है?",
    "quickAnswerHindi": "साक्षी वह निर्विकार चेतना है जो जाग्रत, स्वप्न और सुषुप्ति तीनों अवस्थाओं को बिना किसी विकार के प्रकाशित करती है।",
    "primaryVerseId": "mandukya_1_7"
  }
}`,

    // --- SCRIPT QUERIES ---
    missing_commentaries: `// JavaScript query: find verses missing Nepali commentary
const snap = await db.collection('verses').limit(100).get();
const list = snap.docs.map(d => ({ id: d.id, ...d.data() }));
return list.filter(v => !v.translations?.ne?.commentary).slice(0, 30);`,
    count_summary: `// JavaScript query: count active records across all collections
const counts = {};
for (const col of COLLECTIONS) {
  const snap = await db.collection(col).count().get();
  counts[col] = snap.data().count;
}
return [counts];`
  };

  function detectAndSetScriptMode(text) {
    if (!text) return;
    const clean = text.toLowerCase();
    const isMutation = clean.includes('"action": "update"') ||
                       clean.includes('"action": "patch"') ||
                       clean.includes('"action": "insert"') ||
                       clean.includes('"action": "add"') ||
                       clean.includes('"action": "create"') ||
                       clean.includes('"action": "delete"') ||
                       clean.includes('"action": "remove"') ||
                       clean.includes('"action": "batchupdate"');
    
    const radio = document.querySelector(`input[name="queryMode"][value="${isMutation ? 'mutation' : 'query'}"]`);
    if (radio) radio.checked = true;

    const badge = document.getElementById('scriptModeBadge');
    if (badge) {
      if (isMutation) {
        badge.className = 'script-mode-badge badge-mutation';
        badge.innerHTML = '⚡ DATABASE UPDATE / MUTATION DETECTED';
      } else {
        badge.className = 'script-mode-badge badge-query';
        badge.innerHTML = '🔍 READ QUERY (SAFE)';
      }
    }

    const runBtn = document.getElementById('btnRunQuery');
    if (runBtn) {
      runBtn.innerHTML = isMutation ? '<span data-icon="terminal"></span> Execute Update on Database' : '<span data-icon="terminal"></span> Run Query';
      hydrateIcons(runBtn);
    }
  }

  function onScriptInput() {
    const input = document.getElementById('queryScriptInput');
    if (input) detectAndSetScriptMode(input.value);
  }

  const payloadPresets = {
    update_ne: {
      translations: {
        ne: {
          meaning: "नेपाली सरलार्थ...",
          commentary: "नेपाली भाष्य एवं वेदान्तिक व्याख्या...",
          contemplation: "नेपाली निदिध्यासन मनन प्रश्न...",
          anvaya: "नेपाली अन्वय..."
        }
      }
    },
    update_hi: {
      translations: {
        hi: {
          meaning: "हिन्दी सरलार्थ...",
          commentary: "हिन्दी भाष्य एवं वेदान्तिक व्याख्या...",
          contemplation: "हिन्दी निदिध्यासन मनन प्रश्न...",
          anvaya: "हिन्दी अन्वय..."
        }
      }
    },
    update_en: {
      translations: {
        en: {
          meaning: "Direct English meaning as it is...",
          commentary: "Comprehensive Vedantic purport and commentary...",
          contemplation: "Contemplative inquiry question..."
        }
      }
    },
    word_breakdown: {
      wordBreakdown: [
        {
          sanskrit: "आत्मा",
          transliteration: "ātmā",
          meaning: "The inner Self",
          grammar: "प्रथमा एकवचन (Masculine Nominative Singular)"
        },
        {
          sanskrit: "सत्यम्",
          transliteration: "satyam",
          meaning: "Truth / Reality",
          grammar: "नपुंसकलिङ्ग (Neuter)"
        }
      ]
    },
    scripture_meta: {
      titleEnglish: "Kapil Upanishad",
      titleSanskrit: "कपिलोपनिषत्",
      category: "UPANISHADS",
      vedaOrigin: "Samkhya / Śruti",
      summary: "Dialogue expounding Self-knowledge and discernment.",
      centralTheme: "Purusha-Prakriti Viveka",
      badgeSymbol: "ॐ",
      totalChapters: 1,
      totalVerses: 1
    },
    dict_term: {
      sanskritWord: "अध्यासः",
      transliteration: "Adhyāsa",
      category: "Epistemology",
      grammaticalCategory: "पुंल्लिङ्गम्",
      rootAndBreakdown: "अधि + आस् + घञ्",
      literalMeaning: "Superimposition",
      vedanticMeaning: "Apparent presentation to consciousness, by memory, of something previously observed in some other thing.",
      classicalAnalogy: "Rope and Snake (रज्जु-सर्प न्याय)"
    },
    faq_item: {
      category: "SELF_INQUIRY",
      questionEnglish: "Who am I according to Vedanta?",
      quickAnswerEnglish: "You are the eternal witness consciousness, not the temporary physical body or thoughts.",
      questionNepali: "वेदान्त अनुसार म को हुँ?",
      quickAnswerNepali: "तपाईं नित्य साक्षी चैतन्य हुनुहुन्छ, नाशवान शरीर वा मन होइन।",
      questionHindi: "वेदान्त के अनुसार मैं कौन हूँ?",
      quickAnswerHindi: "आप नित्य साक्षी चैतन्य हैं, नश्वर शरीर या मन नहीं।"
    }
  };

  function loadTemplate(key) {
    const input = document.getElementById('queryScriptInput');
    if (input && templates[key]) {
      input.value = templates[key];
      detectAndSetScriptMode(templates[key]);
    }
  }

  function setViewMode(mode) {
    viewMode = mode;
    document.getElementById('btnViewJson')?.classList.toggle('active', mode === 'json');
    document.getElementById('btnViewTable')?.classList.toggle('active', mode === 'table');
    renderResult();
  }

  // --- VISUAL QUERY & MUTATION BUILDER ---
  function onOperationChange(op) {
    const idGroup = document.getElementById('qbIdGroup');
    const filtersGroup = document.getElementById('qbFiltersGroup');
    const payloadGroup = document.getElementById('qbPayloadGroup');
    const searchGroup = document.getElementById('qbSearchGroup');

    // Toggle fields based on operation
    if (op === 'query') {
      if (idGroup) idGroup.classList.add('hidden');
      if (filtersGroup) filtersGroup.classList.remove('hidden');
      if (payloadGroup) payloadGroup.classList.add('hidden');
      if (searchGroup) searchGroup.classList.remove('hidden');
    } else if (op === 'update') {
      if (idGroup) idGroup.classList.remove('hidden');
      if (filtersGroup) filtersGroup.classList.add('hidden');
      if (payloadGroup) payloadGroup.classList.remove('hidden');
      if (searchGroup) searchGroup.classList.add('hidden');
    } else if (op === 'insert') {
      if (idGroup) idGroup.classList.remove('hidden');
      if (filtersGroup) filtersGroup.classList.add('hidden');
      if (payloadGroup) payloadGroup.classList.remove('hidden');
      if (searchGroup) searchGroup.classList.add('hidden');
    } else if (op === 'batchUpdate') {
      if (idGroup) idGroup.classList.add('hidden');
      if (filtersGroup) filtersGroup.classList.remove('hidden');
      if (payloadGroup) payloadGroup.classList.remove('hidden');
      if (searchGroup) searchGroup.classList.add('hidden');
    } else if (op === 'delete') {
      if (idGroup) idGroup.classList.remove('hidden');
      if (filtersGroup) filtersGroup.classList.add('hidden');
      if (payloadGroup) payloadGroup.classList.add('hidden');
      if (searchGroup) searchGroup.classList.add('hidden');
    }

    // Auto update the code editor
    generateScriptFromBuilder();
  }

  function addFilterRow(field = '', op = '==', val = '') {
    filterRows.push({ field, op, value: val });
    renderFilterRows();
    generateScriptFromBuilder();
  }

  function removeFilterRow(index) {
    filterRows.splice(index, 1);
    renderFilterRows();
    generateScriptFromBuilder();
  }

  function renderFilterRows() {
    const container = document.getElementById('qbFiltersContainer');
    if (!container) return;

    if (filterRows.length === 0) {
      container.innerHTML = '<div class="empty-state-hint">No filter conditions set. Click "+ Add Filter" below.</div>';
      return;
    }

    container.innerHTML = filterRows.map((row, idx) => `
      <div class="qb-filter-row" data-idx="${idx}">
        <input type="text" class="form-control qb-filter-field" placeholder="Field (e.g. scriptureId)" value="${escapeHtml(row.field)}" oninput="QueryConsole.updateFilterRow(${idx}, 'field', this.value)">
        <select class="form-control qb-filter-op" onchange="QueryConsole.updateFilterRow(${idx}, 'op', this.value)">
          <option value="==" ${row.op === '==' ? 'selected' : ''}>== (Equals)</option>
          <option value="!=" ${row.op === '!=' ? 'selected' : ''}>!= (Not equal)</option>
          <option value="<" ${row.op === '<' ? 'selected' : ''}>&lt; (Less than)</option>
          <option value="<=" ${row.op === '<=' ? 'selected' : ''}>&le; (Less or equal)</option>
          <option value=">" ${row.op === '>' ? 'selected' : ''}>&gt; (Greater than)</option>
          <option value=">=" ${row.op === '>=' ? 'selected' : ''}>&ge; (Greater or equal)</option>
          <option value="array-contains" ${row.op === 'array-contains' ? 'selected' : ''}>array-contains</option>
          <option value="in" ${row.op === 'in' ? 'selected' : ''}>in (List match)</option>
        </select>
        <input type="text" class="form-control qb-filter-val" placeholder="Value (e.g. gita or 2)" value="${escapeHtml(row.value)}" oninput="QueryConsole.updateFilterRow(${idx}, 'value', this.value)">
        <button type="button" class="btn btn-icon btn-del-row" onclick="QueryConsole.removeFilterRow(${idx})" title="Remove condition">✕</button>
      </div>
    `).join('');
  }

  function updateFilterRow(index, key, value) {
    if (filterRows[index]) {
      filterRows[index][key] = value;
      generateScriptFromBuilder();
    }
  }

  function applyPayloadPreset(presetKey) {
    const textarea = document.getElementById('qbPayloadJson');
    if (textarea && payloadPresets[presetKey]) {
      textarea.value = JSON.stringify(payloadPresets[presetKey], null, 2);
      generateScriptFromBuilder();
    }
  }

  function generateScriptFromBuilder() {
    const op = document.getElementById('qbOperation')?.value || 'query';
    const col = document.getElementById('qbCollection')?.value || 'verses';
    const docId = (document.getElementById('qbDocId')?.value || '').trim();
    const search = (document.getElementById('qbSearch')?.value || '').trim();
    const limit = Number(document.getElementById('qbLimit')?.value || 50);

    let payload = {};
    const payloadText = (document.getElementById('qbPayloadJson')?.value || '').trim();
    if (payloadText) {
      try {
        payload = JSON.parse(payloadText);
      } catch {
        // invalid JSON in progress, don't crash
      }
    }

    const whereClauses = [];
    for (const row of filterRows) {
      if (row.field.trim()) {
        let val = row.value.trim();
        // Coerce numbers or booleans
        if (val === 'true') val = true;
        else if (val === 'false') val = false;
        else if (!isNaN(Number(val)) && val !== '') val = Number(val);
        whereClauses.push([row.field.trim(), row.op, val]);
      }
    }

    let outputObj = {
      action: op,
      collection: col
    };

    if (op === 'query') {
      if (whereClauses.length > 0) outputObj.where = whereClauses;
      if (search) outputObj.search = search;
      outputObj.limit = limit;
    } else if (op === 'update') {
      if (docId) outputObj.id = docId;
      outputObj.data = payload;
    } else if (op === 'insert') {
      if (docId) outputObj.id = docId;
      outputObj.data = payload;
    } else if (op === 'batchUpdate') {
      if (whereClauses.length > 0) outputObj.where = whereClauses;
      outputObj.data = payload;
    } else if (op === 'delete') {
      if (docId) outputObj.id = docId;
      outputObj.soft = true;
    }

    const scriptInput = document.getElementById('queryScriptInput');
    if (scriptInput) {
      scriptInput.value = JSON.stringify(outputObj, null, 2);
    }

    // Auto set the radio button
    const isMutation = op !== 'query';
    const radio = document.querySelector(`input[name="queryMode"][value="${isMutation ? 'mutation' : 'query'}"]`);
    if (radio) radio.checked = true;
  }

  // --- SCRIPT EXECUTION ---
  async function runScript(dryRun = false) {
    const scriptInput = document.getElementById('queryScriptInput');
    const script = (scriptInput?.value || '').trim();
    if (!script) {
      showNotification('Please enter a query or script to execute.', 'error');
      scriptInput?.focus();
      return;
    }

    // Safety confirmation for live mutations
    const mode = document.querySelector('input[name="queryMode"]:checked')?.value || 'query';
    const isMutationScript = script.includes('"action": "update"') ||
                             script.includes('"action": "insert"') ||
                             script.includes('"action": "delete"') ||
                             script.includes('"action": "batchUpdate"') ||
                             script.includes('.set(') ||
                             script.includes('.delete(') ||
                             script.includes('.commit(');

    if (!dryRun && (mode === 'mutation' || isMutationScript)) {
      const confirmed = window.confirm(
        '⚠️ LIVE DATABASE MODIFICATION CONFIRMATION\n\n' +
        'You are about to execute a database write/update on Firebase Firestore.\n\n' +
        'Do you want to proceed with applying these changes to live records?'
      );
      if (!confirmed) return;
    }

    const btn = document.getElementById('btnRunQuery');
    const originalText = btn.innerHTML;
    btn.disabled = true;
    btn.innerHTML = dryRun ? 'Simulating preview…' : 'Executing operation…';

    const statusEl = document.getElementById('queryStatusText');
    if (statusEl) statusEl.textContent = dryRun ? 'Simulating dry run…' : 'Executing on database…';

    try {
      const res = await fetch('/api/query/run', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'X-Requested-With': 'AtmaDeepaAdmin' },
        body: JSON.stringify({ script, mode, dryRun })
      });
      const data = await res.json();
      if (!data.success) throw new Error(data.error || 'Execution failed.');

      lastResult = data.rows || data.result || (data.before ? { before: data.before, patch: data.patch } : data);
      const duration = data.executionTimeMs || 0;
      const count = Array.isArray(lastResult) ? lastResult.length : (lastResult ? 1 : 0);

      if (statusEl) {
        if (data.dryRun) {
          statusEl.innerHTML = `<strong class="text-accent">🧪 DRY-RUN PREVIEW:</strong> ${escapeHtml(data.message || 'Simulation completed without modifying data.')} (${duration}ms)`;
        } else if (data.action && data.action !== 'query') {
          statusEl.innerHTML = `<strong class="text-success">✅ SUCCESS:</strong> ${escapeHtml(data.message || 'Operation committed successfully.')} (${duration}ms)`;
        } else {
          statusEl.innerHTML = `<strong>Query successful:</strong> ${count} record${count === 1 ? '' : 's'} returned in ${duration}ms`;
        }
      }
      renderResult();
      showNotification(data.dryRun ? 'Dry-run preview completed!' : (data.message || 'Query executed successfully!'));
    } catch (err) {
      if (statusEl) statusEl.innerHTML = `<span class="text-error">Error: ${escapeHtml(err.message)}</span>`;
      document.getElementById('queryResultsOutput').innerHTML = `<div class="query-error-state">${escapeHtml(err.message)}</div>`;
      showNotification('Error: ' + err.message, 'error');
    } finally {
      btn.disabled = false;
      btn.innerHTML = originalText;
    }
  }

  function renderResult() {
    const container = document.getElementById('queryResultsOutput');
    if (!container) return;
    if (!lastResult) {
      container.innerHTML = '<div class="empty-state-muted">Run a query or execute an update to inspect results here.</div>';
      return;
    }

    if (viewMode === 'json') {
      container.innerHTML = `<pre class="query-json-code"><code>${escapeHtml(JSON.stringify(lastResult, null, 2))}</code></pre>`;
      return;
    }

    // Table View
    const rows = Array.isArray(lastResult) ? lastResult : [lastResult];
    if (!rows.length) {
      container.innerHTML = '<div class="empty-state-muted">0 records matched your query.</div>';
      return;
    }

    const allKeys = Array.from(new Set(rows.flatMap(r => (r && typeof r === 'object') ? Object.keys(r) : []))).slice(0, 8);
    container.innerHTML = `
      <div class="table-container">
        <table class="data-table">
          <thead>
            <tr>${allKeys.map(k => `<th>${escapeHtml(k)}</th>`).join('')}</tr>
          </thead>
          <tbody>
            ${rows.map(row => `
              <tr>
                ${allKeys.map(k => {
                  let val = row[k];
                  if (val && typeof val === 'object') val = JSON.stringify(val).slice(0, 50) + '…';
                  return `<td>${escapeHtml(String(val ?? ''))}</td>`;
                }).join('')}
              </tr>
            `).join('')}
          </tbody>
        </table>
      </div>
    `;
  }

  function exportResult() {
    if (!lastResult) return;
    const url = URL.createObjectURL(new Blob([JSON.stringify(lastResult, null, 2)], { type: 'application/json' }));
    const a = document.createElement('a');
    a.href = url;
    a.download = `atmadeepa-query-${Date.now()}.json`;
    a.click();
    setTimeout(() => URL.revokeObjectURL(url), 1000);
  }

  function init() {
    renderFilterRows();
    const input = document.getElementById('queryScriptInput');
    if (input) detectAndSetScriptMode(input.value);
  }

  return {
    init,
    loadTemplate,
    setViewMode,
    runScript,
    exportResult,
    onOperationChange,
    addFilterRow,
    removeFilterRow,
    updateFilterRow,
    applyPayloadPreset,
    generateScriptFromBuilder,
    detectAndSetScriptMode,
    onScriptInput
  };
})();

window.QueryConsole = QueryConsole;

document.addEventListener('DOMContentLoaded', () => {
  QueryConsole.init();
});
