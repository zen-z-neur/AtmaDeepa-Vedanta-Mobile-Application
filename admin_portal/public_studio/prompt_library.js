'use strict';

/* ============================================================================
 * AtmaDeepa Studio — Standard AI Prompts Reference & One-Click Launcher
 * Every sample prompt here is aligned with ai_bot.js schemas & batch rules.
 * ============================================================================ */

(function attachPromptLibrary(global) {
  const PROMPT_CATEGORIES = [
    { id: 'all', label: 'All Prompts' },
    { id: 'scriptures', label: 'Scriptures & Chapters' },
    { id: 'verses', label: 'Verses & Translations' },
    { id: 'dictionary', label: 'Dictionary & Vocab' },
    { id: 'knowledge', label: 'Concepts, FAQs & Canon' },
    { id: 'calendar', label: 'Calendar & Categories' },
    { id: 'deletions', label: 'Bulk & Single Deletes' },
    { id: 'queries', label: 'Audits & Queries' },
    { id: 'source', label: 'From Source Text' },
  ];

  const STANDARD_PROMPTS = [
    // ---- 1. SCRIPTURES & CHAPTERS ----
    {
      id: 'sc_new_shloka_book',
      category: 'scriptures',
      title: 'Create a New Shloka Scripture + Full Batch Plan',
      length: 'Detailed',
      mode: 'prompt',
      contextRec: 'No Context',
      does: 'Creates category/scripture metadata (EN, NE, HI, SA), generates all chapter outlines, and prepares a complete Batch Execution Plan for every shloka.',
      prompt: 'Create the scripture "Bhaja Govindam" (id: bhaja_govindam) under category PRAKARANA_GRANTHAS with SHLOKA_STUDY engine, complete Sanskrit/English/Nepali/Hindi metadata, create Chapter 1, and build an executionPlan to generate all 31 traditional shlokas (verses 1 to 31) with IAST, wordBreakdown, meaning, commentary, and contemplation in EN, NE, and HI.',
    },
    {
      id: 'sc_fill_all_chapters',
      category: 'scriptures',
      title: 'Fill All Missing Verses Across All Chapters (Atma Bodha)',
      length: 'Detailed',
      mode: 'prompt',
      contextRec: 'Any',
      does: 'Keeps existing verses untouched and creates a batch plan across every chapter (e.g. Ch 1–6) to populate remaining shlokas with EN/NE/HI & word breakdown.',
      prompt: 'Fill all missing verses across all chapters (Chapters 1 to 6) of "Atma Bodha" (id: atmabodha) using Adi Shankaracharya\'s authentic 68 Sanskrit shlokas distributed sequentially across all 6 existing chapters matching each chapter theme. Include Sanskrit Devanagari, IAST transliteration, Anvaya (EN/NE/HI), complete wordBreakdown (EN/NE/HI), meaning, Vedantic commentary, and contemplation question in English, Nepali, and Hindi.',
    },
    {
      id: 'sc_regenerate_all_chapters',
      category: 'scriptures',
      title: 'Generate / Overwrite All Verses Across All Chapters',
      length: 'Detailed',
      mode: 'prompt',
      contextRec: 'Any',
      does: 'Regenerates every verse in every chapter cleanly from scratch using action="generate_verses" in chunked safe batches of 5.',
      prompt: 'Generate all verses across all chapters (Chapters 1 to 6) of "Atma Bodha" (id: atmabodha) from scratch, overwriting any existing verses cleanly so all 68 authentic shlokas fit sequentially across the 6 chapters (Ch 1: 1-11, Ch 2: 1-11, Ch 3: 1-11, Ch 4: 1-12, Ch 5: 1-11, Ch 6: 1-12). Populate Devanagari, IAST, Anvaya, wordBreakdown, meaning, commentary, and contemplation in EN, NE, and HI using action="generate_verses".',
    },
    {
      id: 'sc_single_ch_short',
      category: 'scriptures',
      title: 'Generate All Verses in One Specific Chapter (Short)',
      length: 'Short',
      mode: 'prompt',
      contextRec: 'With Context (or Name Scripture)',
      does: 'Strict single-chapter lock: populates all shlokas in the named chapter only without touching other chapters.',
      prompt: 'Fill all missing verses in Chapter 2 of atmabodha (verses 1 to 11) across Sanskrit, IAST, English, Nepali, and Hindi.',
    },
    {
      id: 'sc_katha_blocks',
      category: 'scriptures',
      title: 'Create Direct-Reading Katha Chapters & Reading Blocks',
      length: 'Detailed',
      mode: 'prompt',
      contextRec: 'Any',
      does: 'Uses DIRECT_READING engine (`reading_blocks`) for prose stories/Puranas/Kathas across English, Nepali, and Hindi narrative translations.',
      prompt: 'Create reading_blocks for Chapter 1 of swasthani_vrata_katha (blocks 1 to 10) matching DIRECT_READING engine, with authentic Nepali primary narrative, embedded Sanskrit shlokas where appropriate, English & Hindi translations, and concise Advaita/devotional reflection.',
    },
    {
      id: 'sc_vidhi_steps',
      category: 'scriptures',
      title: 'Generate Ritual Puja / Sadhana Vidhi Steps',
      length: 'Detailed',
      mode: 'prompt',
      contextRec: 'Any',
      does: 'Generates ordered `vidhi_steps` (SAMAGRI, SANKALPA, PUJA_STEP, MANTRA, AARTI) with mantras, EN/NE/HI instructions, and inner symbolism.',
      prompt: 'Create Chapter 1 of a RITUAL_VIDHI guide for "Nitya Sandhya & Dhyana Vidhi" and plan 10 vidhi_steps (steps 1 to 10) covering Samagri, Sankalpa, Asana, Pranayama, Gayatri Mantra, and Shanti Patha with Sanskrit mantras, IAST, EN/NE/HI titles & instructions, and Vedantic symbolism.',
    },
    {
      id: 'sc_extra_section',
      category: 'scriptures',
      title: 'Add Preliminary / Concluding Section (Purvanga / Phalashruti)',
      length: 'Short',
      mode: 'prompt',
      contextRec: 'With Context (Open Scripture)',
      does: 'Adds a non-chapter devotional section (`is_chapter: false`) like Mangalacharanam or Phalashruti without shifting chapter numbers.',
      prompt: 'Add a preliminary Mangalacharanam / Shanti Patha section (is_chapter: false, sectionType: MANGALACHARANA, sortOrder: 10) to the currently open scripture with Sanskrit, English, Nepali, and Hindi titles and chapterBody invocation.',
    },

    // ---- 2. VERSES & TRANSLATIONS ----
    {
      id: 'v_range',
      category: 'verses',
      title: 'Generate a Specific Range of Verses',
      length: 'Short',
      mode: 'prompt',
      contextRec: 'Any',
      does: 'Strict range lock: processes only the exact numbered range requested (works cleanly in small or chunked batch mode).',
      prompt: 'Generate verses 1 to 18 of Isha Upanishad (isha) Chapter 1 with complete Sanskrit, IAST, Anvaya, multilingual wordBreakdown, meaning, commentary, and contemplation in EN, NE, and HI.',
    },
    {
      id: 'v_refine_current',
      category: 'verses',
      title: 'Refine & Translate Open Verse in All 3 Languages',
      length: 'Short',
      mode: 'prompt',
      contextRec: 'With Context (Open Verse)',
      does: 'Keeps your open shloka Sanskrit intact and upgrades its English, Nepali Devanagari, and Hindi Devanagari commentary, contemplation, and word-by-word table.',
      prompt: 'Refine this open verse: keep sanskritVerse intact, ensure clean IAST transliteration, Anvaya in EN/NE/HI, complete wordBreakdown (directMeaning, directMeaningNe, directMeaningHi), and deep yet readable Vedantic commentary & contemplation in English, Nepali, and Hindi.',
    },
    {
      id: 'v_translate_chapter',
      category: 'verses',
      title: 'Translate Existing Verses Missing Nepali or Hindi',
      length: 'Short',
      mode: 'prompt',
      contextRec: 'With Context (Open Scripture/Chapter)',
      does: 'Launches `translate_existing` batch job: preserves all Sanskrit & English data and fills Nepali & Hindi meanings, commentaries, and word meanings.',
      prompt: 'Translate all existing verses in Katha Upanishad (katha) Chapter 1 into natural Nepali and Hindi Devanagari while keeping Sanskrit verses and English meanings untouched.',
    },
    {
      id: 'v_mahavakya',
      category: 'verses',
      title: 'Update Single Verse & Mark as Mahavakya',
      length: 'Short',
      mode: 'prompt',
      contextRec: 'With Context (or Specific Address)',
      does: 'Updates specific verse flags (`isMahavakya: true`, `mahavakyaText`) alongside deeper Advaita commentary.',
      prompt: 'Update Chandogya Upanishad 6.8.7 (or the current verse): set isMahavakya=true, mahavakyaText="तत् त्वम् असि (Tat Tvam Asi)", and enrich the EN, NE, and HI commentary explaining identity of Jiva and Brahman.',
    },

    // ---- 3. DICTIONARY & SANSKRIT VOCABULARY ----
    {
      id: 'dict_single',
      category: 'dictionary',
      title: 'Add 1 Specific Sanskrit Dictionary Word (Full Bilingual)',
      length: 'Short',
      mode: 'prompt',
      contextRec: 'No Context (or Dictionary)',
      does: 'Creates a single complete `dictionary` record with Sanskrit headword, IAST, Dhatu breakdown, category, grammar, literal/Vedantic meanings, and analogy in EN, NE, and HI.',
      prompt: 'Add the Sanskrit term "अध्यासः" (Adhyāsaḥ) to the dictionary with Dhatu root breakdown, category "Tattva (Ontology)", grammar, literal meaning, Advaita Vedantic meaning (superimposition), and classical snake-rope analogy across English, Nepali Devanagari, and Hindi Devanagari.',
    },
    {
      id: 'dict_bulk_small',
      category: 'dictionary',
      title: 'Add 8 Sanskrit Vocabulary Terms Directly (1-Click Apply)',
      length: 'Short',
      mode: 'prompt',
      contextRec: 'Any',
      does: 'Generates up to 12 new dictionary entries in a single response (avoiding duplicates already in DB) ready to review and click Apply to Studio.',
      prompt: 'Add 8 essential Sanskrit dictionary vocabulary words from Tattvabodha / Sadhana Chatushtaya (such as Viveka, Vairagya, Shama, Dama, Titiksha, Shraddha, Samadhana, Mumukshutva — skip any already in dictionary) with complete EN, NE, and HI meanings, grammar, roots, and classical analogies.',
    },
    {
      id: 'dict_bulk_large',
      category: 'dictionary',
      title: 'Bulk Generate 25+ New Dictionary Words (Autonomous Batches)',
      length: 'Detailed',
      mode: 'prompt',
      contextRec: 'No Context',
      does: 'Automatically triggers a chunked `bulk_generate_collection` Batch Plan so 25–100 unique words generate cleanly in chunks of 8 without timeouts or duplicates.',
      prompt: 'Add 25 important Advaita Vedanta & Upanishadic Sanskrit dictionary words related to Consciousness, Mind, Koshas, Pramanas, and Liberation in English, Nepali Devanagari, and Hindi Devanagari without duplicating any existing dictionary entries.',
    },
    {
      id: 'dict_translate_all',
      category: 'dictionary',
      title: 'Batch Translate All Dictionary Words Missing Nepali & Hindi',
      length: 'Short',
      mode: 'prompt',
      contextRec: 'Any',
      does: 'Scans all dictionary rows missing NE/HI translations and runs `bulk_translate_collection` in batches, preserving existing English meanings.',
      prompt: 'Translate all dictionary words missing Nepali or Hindi translations into natural Nepali and Hindi Devanagari while preserving existing English fields and IDs.',
    },
    {
      id: 'dict_from_scripture',
      category: 'dictionary',
      title: 'Extract Key Sanskrit Vocabulary From Any Scripture',
      length: 'Short',
      mode: 'prompt',
      contextRec: 'With Context (or Name Scripture)',
      does: 'Finds important philosophical terms used in the named scripture and adds complete dictionary entries with linked `keyVerses`.',
      prompt: 'Extract 8 key Sanskrit philosophical terms from Atmabodha (skip any already in dictionary), link relevant verse IDs if known, and add them to dictionary across EN, NE, and HI.',
    },

    // ---- 4. CONCEPTS, FAQS & 108 CANON ----
    {
      id: 'con_add_bilingual',
      category: 'knowledge',
      title: 'Create New Advaita Vedanta Concepts (EN / NE / HI)',
      length: 'Detailed',
      mode: 'prompt',
      contextRec: 'Any',
      does: 'Creates structured `concepts` records with core definition, memorable modern analogy, deep explanation, and practical daily insight in all 3 languages.',
      prompt: 'Create 3 Vedanta concepts in "concepts": (1) Pancha Kosha (Five Sheaths), (2) Avidya / Maya (Cosmic Ignorance), and (3) Avastha Traya (Three States of Consciousness). Populate titleSanskrit, subtitle, coreDefinition, vivid modern analogy, deepExplanation, and practicalInsight across English, Nepali, and Hindi.',
    },
    {
      id: 'faq_bulk',
      category: 'knowledge',
      title: 'Generate Seeker FAQs Linked to Scriptural Authority',
      length: 'Short',
      mode: 'prompt',
      contextRec: 'Any',
      does: 'Adds clear, non-dogmatic seeker Q&A entries in `faqs` across EN, NE, and HI with citation (`scriptureReference`).',
      prompt: 'Generate 5 practical seeker FAQs on overcoming fear, attachment, and confusion through Advaita Vedanta, citing Bhagavad Gita or Upanishad references, completely in English, Nepali, and Hindi.',
    },
    {
      id: 'canon_enrich',
      category: 'knowledge',
      title: 'Translate / Enrich 108 Upanishad Canon Entries',
      length: 'Short',
      mode: 'prompt',
      contextRec: 'No Context',
      does: 'Runs a `bulk_translate_collection` job on the `canon` table to fill Nepali & Hindi Upanishad names and brief themes.',
      prompt: 'Translate all 108 Canon Upanishad entries missing Nepali or Hindi names and briefTheme into clean Nepali and Hindi Devanagari while preserving canon numbers and linked scripture IDs.',
    },

    // ---- 5. CALENDAR & CATEGORIES ----
    {
      id: 'cal_festival',
      category: 'calendar',
      title: 'Create Festival / Jayanti Calendar Event With Scriptures',
      length: 'Detailed',
      mode: 'prompt',
      contextRec: 'No Context',
      does: 'Creates a `calendar_events` entry with region, lunar tithi (or AD date), early reminder copy, cultural notes (EN/NE/HI), and `recommendedScriptureIds`.',
      prompt: 'Create a calendar_events record for "Adi Shankaracharya Jayanti" (category: JAYANTI, region: BOTH, dateType: LUNAR_TITHI, lunarMonth: 2 Vaishakha, lunarPaksha: SHUKLA, lunarTithi: 5, earlyReminderDays: 2, recommendedScriptureIds: ["atmabodha", "aparokshanubhuti", "vivekachudamani"]) with inspiring EN, NE, and HI titles, subtitles, home headlines, descriptions, and cultural notes.',
    },
    {
      id: 'cat_create',
      category: 'calendar',
      title: 'Create or Update a Library Category Stream',
      length: 'Short',
      mode: 'prompt',
      contextRec: 'No Context',
      does: 'Upserts a category inside `categories` with realm (`CORE_VEDANTA` or `SACRED_HERITAGE`), Sanskrit title, stream label, and description.',
      prompt: 'Create category code "STOTRA_SAMHITA" under realm SACRED_HERITAGE with titleEnglish "Sacred Hymns & Stotras", titleSanskrit "स्तोत्रसंहिता", stream "Bhakti & Advaita Hymns", and description of classical stotras by Adi Shankaracharya and sages.',
    },

    // ---- 6. BULK & SINGLE DELETIONS ----
    {
      id: 'del_all_verses_sc',
      category: 'deletions',
      title: 'Delete All Verses Across All Chapters of a Scripture',
      length: 'Short',
      mode: 'prompt',
      contextRec: 'No Context (or Open Scripture)',
      does: 'Uses `bulkDeletes` safely to wipe all verse/block rows for the scripture across all chapters while keeping the scripture & chapter records intact (Undo-safe!).',
      prompt: 'Delete all the verses from Atma Bodha (atmabodha) from all chapters.',
    },
    {
      id: 'del_single_ch_verses',
      category: 'deletions',
      title: 'Clear Content From Only One Chapter',
      length: 'Short',
      mode: 'prompt',
      contextRec: 'Any',
      does: 'Clears verses/reading blocks only in the named chapter (`bulkDeletes` with `chapterNumber`), keeping all other chapters safe.',
      prompt: 'Delete all verses from Chapter 3 of atmabodha (keep the chapter record and all other chapters unchanged).',
    },
    {
      id: 'del_dict_filtered',
      category: 'deletions',
      title: 'Delete Specific or Filtered Dictionary Entries',
      length: 'Short',
      mode: 'prompt',
      contextRec: 'No Context (or Dictionary)',
      does: 'Resolves single entries by Sanskrit word / ID (`deletions`) or removes matching groups via `bulkDeletes`.',
      prompt: 'Delete the dictionary entry for "अविद्यापरीक्षा" (or delete any test/duplicate entries matching "test" in dictionary).',
    },

    // ---- 7. READ-ONLY AUDITS & QUERIES ----
    {
      id: 'q_audit_missing',
      category: 'queries',
      title: 'Audit Missing Nepali / Hindi Translations Across All Tables',
      length: 'Short',
      mode: 'prompt',
      contextRec: 'No Context',
      does: 'Read-only report (`queryAnswer` only — changes zero records). Lists exact tables, scriptures, and counts needing NE/HI translations.',
      prompt: 'Audit the entire database without changing anything: report exact counts of scriptures, chapters, verses, dictionary words, concepts, and FAQs missing Nepali or Hindi translations.',
    },
    {
      id: 'q_catalog_summary',
      category: 'queries',
      title: 'Summarize Scriptures, Engines & Chapter Coverage',
      length: 'Short',
      mode: 'prompt',
      contextRec: 'No Context',
      does: 'Gives an organized overview of Core Vedanta vs Sacred Heritage books, engines (`SHLOKA_STUDY`, `DIRECT_READING`, `RITUAL_VIDHI`), and empty chapters.',
      prompt: 'Give a structured read-only summary of all scriptures grouped by realm and contentEngine, highlighting any books that have 0 verses or incomplete chapters.',
    },

    // ---- 8. FROM SOURCE TEXT TEMPLATES ----
    {
      id: 'src_shlokas',
      category: 'source',
      title: 'Import Authentic Shlokas Verbatim (Verses)',
      length: 'Short',
      mode: 'source',
      sourceTarget: 'verses',
      sourceMode: 'preserve_upsert',
      contextRec: 'From Source Text tab',
      does: 'Preserves your exact pasted Devanagari verses character-for-character and auto-generates IAST, Anvaya, word breakdowns, and EN/NE/HI translations.',
      prompt: `ॐ सह नाववतु । सह नौ भुनक्तु । सह वीर्यं करवावहै ।\nतेजस्वि नावधीतमस्तु मा विद्विषावहै ॥ १ ॥\n\nॐ शान्तिः शान्तिः शान्तिः ॥ २ ॥`,
    },
    {
      id: 'src_dict_list',
      category: 'source',
      title: 'Import a Bulk List of Sanskrit Terms Into Dictionary',
      length: 'Short',
      mode: 'source',
      sourceTarget: 'dictionary',
      sourceMode: 'preserve_upsert',
      contextRec: 'From Source Text → Dictionary Terms',
      does: 'Parses plain Sanskrit words or notes (even 20–50 lines — auto-chunked!) into complete EN/NE/HI Dictionary records without duplicates.',
      prompt: `साक्षी (Sakshi) - Silent witness awareness\nतटस्थ (Tatastha) - Detached observer\nजीवन्मुक्त (Jivanmukta) - Liberated while embodied\nप्रज्ञा (Prajna) - Direct non-dual wisdom`,
    },
    {
      id: 'src_chapter_body',
      category: 'source',
      title: 'Format & Translate Pasted Katha Story Into Chapter Body',
      length: 'Short',
      mode: 'source',
      sourceTarget: 'chapter_body',
      sourceMode: 'translate_or_clean',
      contextRec: 'From Source Text → Book Chapter Body',
      does: 'Preserves pasted Nepali/Hindi story prose verbatim inside `chapterBody`, wraps headings/shlokas in Studio tags, and translates cleanly.',
      prompt: 'Paste your authentic Katha paragraphs or discourse text here, select the Scripture & Chapter #, and AI will format & translate into selected languages while keeping source text intact.',
    },
  ];

  function renderPromptLibraryModal(ctx = {}) {
    const {
      openModal,
      closeModal,
      setAiMode,
      applyPromptToAi,
      runPromptNow,
      toast,
      esc,
    } = ctx;

    const modalBox = document.getElementById('modalBox');
    modalBox?.classList.add('modal-wide');

    let activeCat = 'all';
    let searchQ = '';

    openModal('Standard AI Prompts & Command Guide', `
      <div class="prompt-lib-wrap">
        <div class="prompt-lib-top">
          <div class="prompt-lib-intro">
            Every prompt format below works directly with AtmaDeepa Studio's AI compiler — individual edits, bulk batch plans, Sanskrit Dictionary vocabulary, Knowledge, Calendar, Source Imports, and safe Undo-able bulk deletes.
          </div>
          <div class="prompt-lib-search-row">
            <input type="text" id="promptLibSearch" placeholder="Filter prompts by operation, table, or keyword (e.g. dictionary, delete, atmabodha, translate)..." />
          </div>
          <div class="prompt-lib-cats" id="promptLibCats">
            ${PROMPT_CATEGORIES.map(c => `<button type="button" class="seg-btn ${c.id === activeCat ? 'active' : ''}" data-pcat="${esc(c.id)}">${esc(c.label)}</button>`).join('')}
          </div>
        </div>
        <div class="prompt-lib-list" id="promptLibList"></div>
      </div>
    `);

    // Ensure modal-wide is removed cleanly whenever modal closes
    const backdrop = document.getElementById('modalBackdrop');
    if (backdrop) {
      const obs = new MutationObserver(() => {
        if (backdrop.classList.contains('hidden')) {
          modalBox?.classList.remove('modal-wide');
          obs.disconnect();
        }
      });
      obs.observe(backdrop, { attributes: true, attributeFilter: ['class'] });
    }

    const renderList = () => {
      const listEl = document.getElementById('promptLibList');
      if (!listEl) return;
      const q = searchQ.trim().toLowerCase();
      const filtered = STANDARD_PROMPTS.filter(item => {
        if (activeCat !== 'all' && item.category !== activeCat) return false;
        if (!q) return true;
        return `${item.title} ${item.does} ${item.prompt} ${item.category} ${item.contextRec}`.toLowerCase().includes(q);
      });

      if (!filtered.length) {
        listEl.innerHTML = '<div class="muted" style="padding:20px;text-align:center">No matching standard prompts found.</div>';
        return;
      }

      listEl.innerHTML = filtered.map(item => `
        <div class="prompt-card" data-pid="${esc(item.id)}">
          <div class="prompt-card-head">
            <div class="prompt-card-title-row">
              <strong>${esc(item.title)}</strong>
              <div class="prompt-card-badges">
                <span class="pill">${esc(PROMPT_CATEGORIES.find(c => c.id === item.category)?.label || item.category)}</span>
                <span class="pill ${item.length === 'Detailed' ? 'pill-warn' : 'pill-ok'}">${esc(item.length)}</span>
                <span class="muted" style="font-size:11px">${esc(item.contextRec)}</span>
              </div>
            </div>
            <p class="prompt-card-desc">${esc(item.does)}</p>
          </div>
          <pre class="prompt-card-code">${esc(item.prompt)}</pre>
          <div class="prompt-card-actions">
            <button type="button" class="btn btn-xs" data-pact="copy" data-pid="${esc(item.id)}">Copy</button>
            <button type="button" class="btn btn-xs btn-ai" data-pact="use" data-pid="${esc(item.id)}">${item.mode === 'source' ? 'Load in Source Tab' : 'Use in AI Box'}</button>
            ${item.mode === 'prompt' ? `<button type="button" class="btn btn-xs btn-ai solid" data-pact="run" data-pid="${esc(item.id)}">Run &amp; Preview</button>` : ''}
          </div>
        </div>
      `).join('');

      listEl.querySelectorAll('[data-pact]').forEach(btn => {
        btn.onclick = async () => {
          const item = STANDARD_PROMPTS.find(p => p.id === btn.dataset.pid);
          if (!item) return;
          const act = btn.dataset.pact;

          if (act === 'copy') {
            try {
              await navigator.clipboard.writeText(item.prompt);
              toast?.('Prompt copied to clipboard!', 'ok');
            } catch {
              toast?.('Prompt ready — click "Use in AI Box" to insert directly.', 'ok');
            }
            return;
          }

          closeModal?.();
          if (item.mode === 'source') {
            setAiMode?.('source', { target: item.sourceTarget, updateMode: item.sourceMode, text: item.prompt });
            toast?.('Loaded template into From Source Text tab!', 'ok');
            return;
          }

          if (act === 'use') {
            applyPromptToAi?.(item.prompt);
            toast?.('Prompt inserted — edit details if needed and click Run AI.', 'ok');
          } else if (act === 'run') {
            applyPromptToAi?.(item.prompt);
            await runPromptNow?.();
          }
        };
      });
    };

    document.getElementById('promptLibCats')?.addEventListener('click', e => {
      const btn = e.target.closest('[data-pcat]');
      if (!btn) return;
      activeCat = btn.dataset.pcat;
      document.querySelectorAll('#promptLibCats [data-pcat]').forEach(b => b.classList.toggle('active', b === btn));
      renderList();
    });

    document.getElementById('promptLibSearch')?.addEventListener('input', e => {
      searchQ = e.target.value;
      renderList();
    });

    renderList();
    setTimeout(() => document.getElementById('promptLibSearch')?.focus(), 40);
  }

  global.AtmaPromptLibrary = {
    PROMPT_CATEGORIES,
    STANDARD_PROMPTS,
    renderPromptLibraryModal,
  };
})(window);
