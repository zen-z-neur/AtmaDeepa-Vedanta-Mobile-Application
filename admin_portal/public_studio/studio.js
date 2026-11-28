'use strict';

/* ============================================================================
 * AtmaDeepa Scripture Studio — Fast Local Desktop UX Controller
 * ============================================================================ */

const state = {
  tab: 'scriptures', // scriptures | dictionary | concepts | faqs | canon
  tree: null,
  expanded: new Set(),
  selection: null, // { type: 'category'|'scripture'|'chapter'|'verse'|'generic', id, scriptureId, chapterNumber, collection }
  activeRecord: null,
  verseSubtab: 'en', // en | ne | hi | words | extras
  genericItems: [],
  aiStatus: null,
  aiPending: null,
  activeJobId: null,
  jobTimer: null,
  autoSaveTimer: null,
};

// ---- Helpers ----
const $ = id => document.getElementById(id);
const esc = s => String(s ?? '').replace(/[&<>"']/g, m => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[m]));

async function api(url, opts = {}) {
  const res = await fetch(url, {
    headers: { 'Content-Type': 'application/json', ...(opts.headers || {}) },
    ...opts,
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(data.error || `Request failed (${res.status})`);
  return data;
}

function toast(msg, kind = '') {
  const el = document.createElement('div');
  el.className = `toast ${kind}`;
  el.textContent = msg;
  $('toastContainer').appendChild(el);
  setTimeout(() => el.remove(), 3500);
}

function setSaveStatus(text) {
  $('statusSave').textContent = text;
}

function openModal(title, html) {
  $('modalTitle').textContent = title;
  $('modalBody').innerHTML = html;
  $('modalBackdrop').classList.remove('hidden');
}

function closeModal() {
  $('modalBackdrop').classList.add('hidden');
}

// ---- Initialization ----
async function init() {
  bindGlobalEvents();
  await Promise.all([refreshTree(), refreshAiStatus()]);
  // Auto-expand first category on initial launch
  if (state.tree?.categories?.length) {
    state.expanded.add(`cat:${state.tree.categories[0].code}`);
    renderSidebar();
  }
  updateQuickChips();
}

function bindGlobalEvents() {
  // Top Collection Tabs
  $('collectionTabs').addEventListener('click', async e => {
    const btn = e.target.closest('[data-tab]');
    if (!btn) return;
    state.tab = btn.dataset.tab;
    document.querySelectorAll('.nav-tab').forEach(b => b.classList.toggle('active', b === btn));
    $('scriptureTreeBtns').classList.toggle('hidden', state.tab !== 'scriptures');
    $('treeFilter').value = '';
    if (state.tab === 'scriptures') {
      renderSidebar();
    } else {
      await loadGenericList(state.tab);
    }
  });

  $('treeFilter').addEventListener('input', () => {
    if (state.tab === 'scriptures') renderSidebar();
    else renderGenericSidebar();
  });

  // Top Bar Buttons
  $('btnNewCategory').addEventListener('click', () => openCategoryForm(null));
  $('btnNewScripture').addEventListener('click', () => openNewScriptureModal());
  $('qsNewCategory').addEventListener('click', () => openCategoryForm(null));
  $('qsNewScripture').addEventListener('click', () => openNewScriptureModal());
  $('qsOpenAi').addEventListener('click', () => {
    $('aiPane').classList.remove('hidden');
    $('btnToggleAi').classList.add('active');
    $('aiPromptInput').focus();
  });
  $('qsOpenSync').addEventListener('click', () => openSyncModal());

  $('btnToggleAi').addEventListener('click', () => {
    const hidden = $('aiPane').classList.toggle('hidden');
    $('btnToggleAi').classList.toggle('active', !hidden);
  });

  $('btnUndo').addEventListener('click', handleUndo);
  $('btnAudit').addEventListener('click', openAuditModal);
  $('btnSync').addEventListener('click', openSyncModal);
  $('btnAiSettings').addEventListener('click', openAiSettingsModal);

  // Modal Close
  $('modalClose').addEventListener('click', closeModal);
  $('modalBackdrop').addEventListener('click', e => {
    if (e.target === $('modalBackdrop')) closeModal();
  });

  // Global Instant Search
  let searchTimer = null;
  $('globalSearch').addEventListener('input', e => {
    clearTimeout(searchTimer);
    const q = e.target.value.trim();
    if (!q) {
      $('searchDropdown').classList.add('hidden');
      return;
    }
    searchTimer = setTimeout(async () => {
      try {
        const { results } = await api(`/api/search?q=${encodeURIComponent(q)}`);
        renderSearchResults(results);
      } catch {}
    }, 150);
  });

  document.addEventListener('click', e => {
    if (!e.target.closest('.global-search-wrap')) {
      $('searchDropdown').classList.add('hidden');
    }
  });

  // AI Mode Tabs
  document.querySelectorAll('.ai-mode-tab').forEach(btn => {
    btn.addEventListener('click', () => {
      const mode = btn.dataset.aimode;
      document.querySelectorAll('.ai-mode-tab').forEach(b => b.classList.toggle('active', b === btn));
      $('aiModePrompt').classList.toggle('hidden', mode !== 'prompt');
      $('aiModeSource').classList.toggle('hidden', mode !== 'source');
    });
  });

  $('btnAiSend').addEventListener('click', handleAiPrompt);
  $('aiPromptInput').addEventListener('keydown', e => {
    if (e.ctrlKey && e.key === 'Enter') {
      e.preventDefault();
      handleAiPrompt();
    }
  });

  $('aiSourceFile').addEventListener('change', async e => {
    const file = e.target.files?.[0];
    if (!file) return;
    $('aiSourceText').value = await file.text();
    toast(`Loaded ${file.name}`);
  });
  $('btnAiParseSource').addEventListener('click', handleAiSourceImport);
  $('btnCancelJob').addEventListener('click', handleCancelJob);

  // Desktop Keyboard Shortcuts
  document.addEventListener('keydown', e => {
    if (e.ctrlKey && e.key.toLowerCase() === 'k') {
      e.preventDefault();
      $('globalSearch').focus();
      $('globalSearch').select();
    } else if (e.ctrlKey && e.key.toLowerCase() === 's') {
      e.preventDefault();
      triggerActiveSave(false);
    } else if (e.ctrlKey && e.key === 'Enter' && state.selection?.type === 'verse' && document.activeElement !== $('aiPromptInput')) {
      e.preventDefault();
      saveAndNextVerse();
    } else if (e.altKey && e.key === 'ArrowLeft' && state.selection?.type === 'verse') {
      e.preventDefault();
      navigateAdjacentVerse(-1);
    } else if (e.altKey && e.key === 'ArrowRight' && state.selection?.type === 'verse') {
      e.preventDefault();
      navigateAdjacentVerse(1);
    } else if (e.key === 'Escape') {
      closeModal();
      $('searchDropdown').classList.add('hidden');
    }
  });
}

// ---- Tree & Sidebar Rendering ----
async function refreshTree() {
  state.tree = await api('/api/tree');
  const c = state.tree.summary.counts;
  $('statusCounts').textContent = `${state.tree.categories.length} Categories • ${c.scriptures} Scriptures • ${c.chapters} Chapters • ${c.verses} Verses • ${c.reading_blocks || 0} Blocks • ${c.vidhi_steps || 0} Steps`;
  populateSourceScriptureSelect();
  if (state.tab === 'scriptures') renderSidebar();
  refreshAuditBadge();
}

async function refreshAuditBadge() {
  try {
    const report = await api('/api/audit');
    const btn = $('btnAudit');
    if (report.errorCount > 0) {
      btn.textContent = `✕ ${report.errorCount} Errors`;
      btn.style.color = 'var(--danger)';
    } else if (report.warningCount > 0) {
      btn.textContent = `⚠ ${report.warningCount} Notes`;
      btn.style.color = 'var(--warn)';
    } else {
      btn.textContent = '✓ All Valid';
      btn.style.color = 'var(--ok)';
    }
  } catch {}
}

function populateSourceScriptureSelect() {
  const sel = $('aiSourceScripture');
  if (!sel || !state.tree) return;
  const prev = sel.value;
  const opts = [];
  for (const cat of state.tree.categories) {
    for (const sc of cat.scriptures) {
      opts.push(`<option value="${esc(sc.id)}">${esc(sc.titleEnglish)} (${esc(cat.titleEnglish)})</option>`);
    }
  }
  sel.innerHTML = opts.join('');
  if (prev && [...sel.options].some(o => o.value === prev)) sel.value = prev;
  else if (state.selection?.scriptureId) sel.value = state.selection.scriptureId;
}

function renderSidebar() {
  const body = $('sidebarBody');
  if (!state.tree) return;
  const filter = $('treeFilter').value.trim().toLowerCase();
  const html = [];

  const realmGroups = [
    { code: 'CORE_VEDANTA', title: 'Core Vedanta (Priority)' },
    { code: 'SACRED_HERITAGE', title: 'Sacred Heritage (Vedic & Cultural)' },
  ];

  for (const rg of realmGroups) {
    const realmCats = state.tree.categories.filter(c => (c.realm || 'CORE_VEDANTA') === rg.code);
    if (!realmCats.length) continue;
    html.push(`<div class="tree-realm-header">${esc(rg.title)}</div>`);

    for (const cat of realmCats) {
      const catKey = `cat:${cat.code}`;
      const matchingScriptures = cat.scriptures.filter(sc => {
        if (!filter) return true;
        if (`${cat.titleEnglish} ${sc.titleEnglish} ${sc.titleSanskrit} ${sc.id} ${sc.regionOrigin || ''}`.toLowerCase().includes(filter)) return true;
        return sc.chapters.some(ch => `${ch.titleEnglish} ${ch.titleSanskrit} ch ${ch.chapterNumber}`.toLowerCase().includes(filter));
      });
      if (filter && !matchingScriptures.length && !cat.titleEnglish.toLowerCase().includes(filter)) continue;

      const catOpen = filter ? true : state.expanded.has(catKey);
      const catSel = state.selection?.type === 'category' && state.selection.id === cat.code;

      html.push(`
        <div class="tree-row tree-cat ${catSel ? 'selected' : ''}" data-action="cat" data-code="${esc(cat.code)}">
          <span class="tree-caret" data-toggle="${esc(catKey)}">${catOpen ? '▼' : '▸'}</span>
          <span class="tree-label">📁 ${esc(cat.titleEnglish)}</span>
          <span class="tree-badge">${cat.scriptures.length}</span>
          <button class="tree-inline-add" data-add-sc="${esc(cat.code)}" title="Add Scripture to ${esc(cat.titleEnglish)}">+</button>
        </div>
      `);

      if (catOpen) {
        for (const sc of matchingScriptures) {
          const scKey = `sc:${sc.id}`;
          const scOpen = filter ? true : state.expanded.has(scKey);
          const scSel = state.selection?.type === 'scripture' && state.selection.id === sc.id;
          const engineTag = sc.contentEngine === 'DIRECT_READING'
            ? `<span class="engine-pill ${sc.authenticityTier === 'FOLK_CULTURAL' ? 'folk' : 'direct'}">${sc.authenticityTier === 'FOLK_CULTURAL' ? 'Folk' : 'Direct'}</span>`
            : sc.contentEngine === 'RITUAL_VIDHI'
              ? '<span class="engine-pill vidhi">Vidhi</span>'
              : '';
          html.push(`
            <div class="tree-row tree-scripture ${scSel ? 'selected' : ''}" data-action="scripture" data-id="${esc(sc.id)}">
              <span class="tree-caret" data-toggle="${esc(scKey)}">${scOpen ? '▼' : '▸'}</span>
              <span class="tree-label">📖 ${esc(sc.titleEnglish)}</span>
              ${engineTag}
              <span class="tree-badge">${sc.totalUnits ?? sc.totalVerses ?? 0}</span>
              <button class="tree-inline-add" data-add-ch="${esc(sc.id)}" title="Add Chapter">+Ch</button>
            </div>
          `);

          if (scOpen) {
            for (const ch of sc.chapters) {
              const chKey = `ch:${ch.id}`;
              const chOpen = state.expanded.has(chKey);
              const chSel = state.selection?.type === 'chapter' && state.selection.id === ch.id;
              const addBtn = sc.contentEngine === 'DIRECT_READING'
                ? `<button class="tree-inline-add" data-add-b="${esc(sc.id)}" data-chnum="${ch.chapterNumber}" title="Add Reading Block">+B</button>`
                : sc.contentEngine === 'RITUAL_VIDHI'
                  ? `<button class="tree-inline-add" data-add-st="${esc(sc.id)}" data-chnum="${ch.chapterNumber}" title="Add Vidhi Step">+S</button>`
                  : `<button class="tree-inline-add" data-add-v="${esc(sc.id)}" data-chnum="${ch.chapterNumber}" title="Add Verse">+V</button>`;

              html.push(`
                <div class="tree-row tree-chapter ${chSel ? 'selected' : ''}" data-action="chapter" data-id="${esc(ch.id)}" data-sc="${esc(sc.id)}">
                  <span class="tree-caret" data-toggle="${esc(chKey)}">${chOpen ? '▼' : '▸'}</span>
                  <span class="tree-label">📄 Ch ${ch.chapterNumber}: ${esc(ch.titleEnglish)}</span>
                  <span class="tree-badge">${ch.unitCount ?? ch.verseCount ?? 0}</span>
                  ${addBtn}
                </div>
              `);

              if (chOpen) {
                if (sc.contentEngine === 'DIRECT_READING') {
                  for (const b of (ch.readingBlocks || [])) {
                    const bSel = state.selection?.type === 'reading_block' && state.selection.id === b.id;
                    html.push(`
                      <div class="tree-row tree-verse ${bSel ? 'selected' : ''}" data-action="block" data-id="${esc(b.id)}" data-sc="${esc(sc.id)}" data-chnum="${ch.chapterNumber}">
                        <span class="tree-label">§${b.blockNumber} [${esc(b.blockType)}] ${esc(b.preview)}</span>
                      </div>
                    `);
                  }
                } else if (sc.contentEngine === 'RITUAL_VIDHI') {
                  for (const st of (ch.vidhiSteps || [])) {
                    const stSel = state.selection?.type === 'vidhi_step' && state.selection.id === st.id;
                    html.push(`
                      <div class="tree-row tree-verse ${stSel ? 'selected' : ''}" data-action="step" data-id="${esc(st.id)}" data-sc="${esc(sc.id)}" data-chnum="${ch.chapterNumber}">
                        <span class="tree-label">#${st.stepNumber} [${esc(st.stepType)}] ${esc(st.preview)}</span>
                      </div>
                    `);
                  }
                } else {
                  for (const v of ch.verses) {
                    const vSel = state.selection?.type === 'verse' && state.selection.id === v.id;
                    html.push(`
                      <div class="tree-row tree-verse ${vSel ? 'selected' : ''}" data-action="verse" data-id="${esc(v.id)}" data-sc="${esc(sc.id)}" data-chnum="${ch.chapterNumber}">
                        <span class="tree-label">${ch.chapterNumber}.${v.verseNumber} ${esc(v.preview)}</span>
                        <span class="lang-dots" title="EN / NE / HI">
                          <span class="lang-dot ${v.hasEn ? 'on' : ''}"></span>
                          <span class="lang-dot ${v.hasNe ? 'on' : ''}"></span>
                          <span class="lang-dot ${v.hasHi ? 'on' : ''}"></span>
                        </span>
                      </div>
                    `);
                  }
                }
              }
            }
          }
        }
      }
    }
  }

  body.innerHTML = html.join('');
  body.onclick = async e => {
    const addSc = e.target.closest('[data-add-sc]');
    if (addSc) { e.stopPropagation(); openNewScriptureModal(addSc.dataset.addSc); return; }

    const addCh = e.target.closest('[data-add-ch]');
    if (addCh) { e.stopPropagation(); await quickAddChapter(addCh.dataset.addCh); return; }

    const addV = e.target.closest('[data-add-v]');
    if (addV) { e.stopPropagation(); await quickAddVerse(addV.dataset.addV, Number(addV.dataset.chnum)); return; }

    const addB = e.target.closest('[data-add-b]');
    if (addB) { e.stopPropagation(); await quickAddReadingBlock(addB.dataset.addB, Number(addB.dataset.chnum)); return; }

    const addSt = e.target.closest('[data-add-st]');
    if (addSt) { e.stopPropagation(); await quickAddVidhiStep(addSt.dataset.addSt, Number(addSt.dataset.chnum)); return; }

    const toggle = e.target.closest('[data-toggle]');
    if (toggle) {
      e.stopPropagation();
      const k = toggle.dataset.toggle;
      if (state.expanded.has(k)) state.expanded.delete(k);
      else state.expanded.add(k);
      renderSidebar();
      return;
    }

    const row = e.target.closest('[data-action]');
    if (!row) return;
    const act = row.dataset.action;
    if (act === 'cat') {
      state.expanded.add(`cat:${row.dataset.code}`);
      openCategoryForm(row.dataset.code);
    } else if (act === 'scripture') {
      state.expanded.add(`sc:${row.dataset.id}`);
      await openScripture(row.dataset.id);
    } else if (act === 'chapter') {
      state.expanded.add(`ch:${row.dataset.id}`);
      await openChapter(row.dataset.id);
    } else if (act === 'verse') {
      await openVerse(row.dataset.id);
    } else if (act === 'block') {
      await openReadingBlock(row.dataset.id);
    } else if (act === 'step') {
      await openVidhiStep(row.dataset.id);
    }
  };
}

// ---- Category Editor ----
function openCategoryForm(code) {
  const cat = code ? state.tree.categories.find(c => c.code === code) : null;
  state.selection = { type: 'category', id: code || 'new' };
  renderSidebar();
  updateAiContext();

  $('emptyState').classList.add('hidden');
  const el = $('editorContent');
  el.classList.remove('hidden');
  el.innerHTML = `
    <div class="card">
      <div class="editor-header">
        <div>
          <div class="editor-breadcrumb">Library › Category</div>
          <h2 class="editor-title">${cat ? esc(cat.titleEnglish) : 'New Scripture Category'}</h2>
        </div>
        <div class="editor-actions">
          ${cat ? `<button class="btn btn-primary" id="btnAddScHere">+ Add Scripture Here</button>` : ''}
          ${cat ? `<button class="btn btn-danger" id="btnDelCat">Delete</button>` : ''}
          <button class="btn btn-ok" id="btnSaveCat">Save Category</button>
        </div>
      </div>
      <div class="form-grid">
        <label>English Category Name *
          <input type="text" id="catTitleEn" value="${esc(cat?.titleEnglish || '')}" placeholder="e.g. Puranas & Vrata Katha" />
        </label>
        <label>Sanskrit / Devanagari Name
          <input type="text" id="catTitleSa" class="devanagari" value="${esc(cat?.titleSanskrit || '')}" placeholder="e.g. पुराणानि" />
        </label>
        <label>Tradition / Stream Label
          <input type="text" id="catStream" value="${esc(cat?.stream || '')}" placeholder="e.g. Smṛti / Devotional Tradition" />
        </label>
        <label>Realm
          <select id="catRealm">
            <option value="CORE_VEDANTA" ${(cat?.realm || 'SACRED_HERITAGE') === 'CORE_VEDANTA' ? 'selected' : ''}>Core Vedanta</option>
            <option value="SACRED_HERITAGE" ${(cat?.realm || 'SACRED_HERITAGE') === 'SACRED_HERITAGE' ? 'selected' : ''}>Sacred Heritage</option>
          </select>
        </label>
        <label>Sort Order
          <input type="number" id="catOrder" value="${cat?.sortOrder ?? (state.tree.categories.length + 1)}" min="1" />
        </label>
        <label>Short Description
          <textarea id="catDesc" rows="2" placeholder="Brief description shown in the app...">${esc(cat?.description || '')}</textarea>
        </label>
      </div>
    </div>
    ${cat ? `
      <div class="card">
        <div class="editor-header">
          <h3 style="margin:0">Scriptures in ${esc(cat.titleEnglish)} (${cat.scriptures.length})</h3>
        </div>
        <table class="data-table">
          <thead><tr><th>English Title</th><th>Sanskrit</th><th>Chapters</th><th>Verses</th></tr></thead>
          <tbody>
            ${cat.scriptures.map(s => `
              <tr data-open-sc="${esc(s.id)}">
                <td><strong>${esc(s.titleEnglish)}</strong></td>
                <td class="devanagari">${esc(s.titleSanskrit)}</td>
                <td>${s.totalChapters}</td>
                <td>${s.totalVerses}</td>
              </tr>
            `).join('') || '<tr><td colspan="4" class="muted">No scriptures yet. Click "+ Add Scripture Here".</td></tr>'}
          </tbody>
        </table>
      </div>
    ` : ''}
  `;

  $('btnSaveCat').onclick = async () => {
    try {
      const saved = await api('/api/categories', {
        method: 'POST',
        body: JSON.stringify({
          code: cat?.code || $('catTitleEn').value,
          realm: $('catRealm').value,
          titleEnglish: $('catTitleEn').value,
          titleSanskrit: $('catTitleSa').value,
          stream: $('catStream').value,
          sortOrder: Number($('catOrder').value) || 1,
          description: $('catDesc').value,
        }),
      });
      await refreshTree();
      openCategoryForm(saved.code);
      toast('Category saved!', 'ok');
    } catch (err) { toast(err.message, 'err'); }
  };

  if (cat) {
    $('btnAddScHere').onclick = () => openNewScriptureModal(cat.code);
    $('btnDelCat').onclick = async () => {
      if (!confirm(`Delete category "${cat.titleEnglish}"?`)) return;
      try {
        await api(`/api/categories/${encodeURIComponent(cat.code)}`, { method: 'DELETE' });
        state.selection = null;
        await refreshTree();
        $('editorContent').classList.add('hidden');
        $('emptyState').classList.remove('hidden');
        toast('Category deleted');
      } catch (err) { toast(err.message, 'err'); }
    };
    el.querySelectorAll('[data-open-sc]').forEach(tr => {
      tr.onclick = () => openScripture(tr.dataset.openSc);
    });
  }
}

// ---- New Scripture Quick Modal ----
function openNewScriptureModal(defaultCatCode) {
  const catOpts = state.tree.categories.map(c =>
    `<option value="${esc(c.code)}" ${c.code === defaultCatCode ? 'selected' : ''}>${esc(c.titleEnglish)} (${c.realm === 'CORE_VEDANTA' ? 'Vedanta' : 'Heritage'})</option>`
  ).join('');
  const defaultCat = state.tree.categories.find(c => c.code === defaultCatCode);
  const defaultRealm = defaultCat?.realm || 'SACRED_HERITAGE';
  openModal('Create New Scripture / Kathā', `
    <div class="form-grid">
      <label>English Title *
        <input type="text" id="newScEn" placeholder="e.g. Swasthani Vrata Katha" autofocus />
      </label>
      <label>Native / Sanskrit / Nepali Title
        <input type="text" id="newScSa" class="devanagari" placeholder="e.g. श्री स्वस्थानी व्रत कथा" />
      </label>
      <label>Realm
        <select id="newScRealm">
          <option value="CORE_VEDANTA" ${defaultRealm === 'CORE_VEDANTA' ? 'selected' : ''}>Core Vedanta (App Priority)</option>
          <option value="SACRED_HERITAGE" ${defaultRealm === 'SACRED_HERITAGE' ? 'selected' : ''}>Sacred Heritage (Vedic & Cultural)</option>
        </select>
      </label>
      <label>Category
        <select id="newScCat">${catOpts}</select>
      </label>
      <label>Content Format (Engine)
        <select id="newScEngine">
          <option value="SHLOKA_STUDY">Shloka / Sutra Study (verses table)</option>
          <option value="DIRECT_READING">Direct Reading / Kathā / Story (reading_blocks)</option>
          <option value="RITUAL_VIDHI">Ritual / Pūjā Vidhi Guide (vidhi_steps)</option>
        </select>
      </label>
      <label>Authenticity Tier
        <select id="newScTier">
          <option value="CANONICAL_SHASTRIC">Canonical Śāstric Scripture</option>
          <option value="TRADITIONAL_PARAMPARA">Traditional Vrata & Paramparā</option>
          <option value="FOLK_CULTURAL">Folk & Cultural Story (Lok Kathā)</option>
          <option value="MORAL_WISDOM">Moral & Wisdom Tale</option>
        </select>
      </label>
      <label>Region Origin
        <select id="newScRegion">
          <option value="UNIVERSAL">Universal (Pan-Vedic)</option>
          <option value="NEPAL">Nepal</option>
          <option value="INDIA">India</option>
          <option value="HIMALAYAN">Himalayan</option>
          <option value="MITHILA">Mithila</option>
          <option value="NEWAR">Newar</option>
        </select>
      </label>
      <label>Primary Authored Language
        <select id="newScLang">
          <option value="sa">Sanskrit (sa)</option>
          <option value="ne">Nepali (ne)</option>
          <option value="hi">Hindi (hi)</option>
          <option value="en">English (en)</option>
        </select>
      </label>
      <div class="col-span-2 check-grid">
        <label class="check-inline"><input type="checkbox" id="newScHasSanskrit" checked /> Has Original Sanskrit</label>
        <label class="check-inline"><input type="checkbox" id="newScHasShlokas" checked /> Contains Shlokas / Mantras</label>
        <label class="check-inline"><input type="checkbox" id="newScHasChapters" checked /> Multi-Chapter Book</label>
        <label class="check-inline"><input type="checkbox" id="newScLocalized" /> Localized / Regional Text</label>
      </div>
      <label>Author / Rishi / Tradition
        <input type="text" id="newScAuthor" placeholder="e.g. Skanda Purana / Oral Tradition" />
      </label>
      <label>Short Summary
        <input type="text" id="newScSummary" placeholder="Brief overview..." />
      </label>
    </div>
    <div style="display:flex;justify-content:flex-end;gap:8px;margin-top:14px">
      <button class="btn" onclick="closeModal()">Cancel</button>
      <button class="btn btn-primary" id="btnConfirmNewSc">Create &amp; Open Editor</button>
    </div>
  `);
  $('newScEngine').onchange = () => {
    const eng = $('newScEngine').value;
    if (eng === 'DIRECT_READING') {
      $('newScHasSanskrit').checked = false;
      $('newScLang').value = 'ne';
    } else if (eng === 'SHLOKA_STUDY') {
      $('newScHasSanskrit').checked = true;
      $('newScHasShlokas').checked = true;
    }
  };
  $('newScTier').onchange = () => {
    if ($('newScTier').value === 'FOLK_CULTURAL') {
      $('newScEngine').value = 'DIRECT_READING';
      $('newScHasSanskrit').checked = false;
      $('newScHasShlokas').checked = false;
      $('newScLocalized').checked = true;
      $('newScRegion').value = 'NEPAL';
      $('newScLang').value = 'ne';
    }
  };
  $('btnConfirmNewSc').onclick = async () => {
    try {
      const sc = await api('/api/scriptures', {
        method: 'POST',
        body: JSON.stringify({
          titleEnglish: $('newScEn').value,
          titleSanskrit: $('newScSa').value || $('newScEn').value,
          realm: $('newScRealm').value,
          category: $('newScCat').value,
          contentEngine: $('newScEngine').value,
          authenticityTier: $('newScTier').value,
          regionOrigin: $('newScRegion').value,
          primaryLanguage: $('newScLang').value,
          hasSanskrit: $('newScHasSanskrit').checked,
          hasShlokas: $('newScHasShlokas').checked,
          hasChapters: $('newScHasChapters').checked,
          isLocalized: $('newScLocalized').checked,
          authorOrRishi: $('newScAuthor').value,
          summary: $('newScSummary').value,
          createFirstChapter: true,
        }),
      });
      closeModal();
      state.expanded.add(`cat:${sc.category}`);
      state.expanded.add(`sc:${sc.id}`);
      await refreshTree();
      await openScripture(sc.id);
      toast(`Created "${sc.titleEnglish}"!`, 'ok');
    } catch (err) { toast(err.message, 'err'); }
  };
}

// ---- Scripture Editor ----
async function openScripture(id) {
  const sc = await api(`/api/scriptures/${encodeURIComponent(id)}`);
  state.selection = { type: 'scripture', id: sc.id, scriptureId: sc.id };
  state.activeRecord = sc;
  state.expanded.add(`cat:${sc.category}`);
  state.expanded.add(`sc:${sc.id}`);
  renderSidebar();
  updateAiContext();
  populateSourceScriptureSelect();

  $('emptyState').classList.add('hidden');
  const el = $('editorContent');
  el.classList.remove('hidden');

  const catOpts = state.tree.categories.map(c =>
    `<option value="${esc(c.code)}" ${c.code === sc.category ? 'selected' : ''}>${esc(c.titleEnglish)}</option>`
  ).join('');
  const localCover = `/covers/${encodeURIComponent(sc.id)}.jpg`;
  const avail = Array.isArray(sc.availableLanguages) ? sc.availableLanguages : ['en', 'hi', 'ne'];
  const layers = sc.enabledLayers || {};
  const titles = sc.titles || {};
  const isLayerOn = (key, def = true) => layers[key] !== undefined ? Boolean(layers[key]) : def;

  el.innerHTML = `
    <div class="card">
      <div class="editor-header">
        <div>
          <div class="editor-breadcrumb">${esc(sc.realm || 'CORE_VEDANTA')} › ${esc(sc.category)} › ${esc(sc.contentEngine || 'SHLOKA_STUDY')}</div>
          <h2 class="editor-title">${esc(sc.titleEnglish)} <span class="devanagari muted">${esc(sc.titleSanskrit)}</span></h2>
        </div>
        <div class="editor-actions">
          ${sc.contentEngine === 'SHLOKA_STUDY' ? `
            <button class="btn btn-ai" id="btnAiGenChapters">✦ AI Generate Chapters</button>
            <button class="btn" id="btnExportScCsv">⬇ Export CSV</button>
            <button class="btn" id="btnImportScCsv">⬆ Import CSV</button>
          ` : ''}
          <button class="btn btn-ok" id="btnSaveSc">Save (Ctrl+S)</button>
          <button class="btn btn-danger" id="btnDelSc">Delete</button>
        </div>
      </div>

      <div class="form-grid">
        <label>English Title *
          <input type="text" id="scEn" value="${esc(sc.titleEnglish)}" />
        </label>
        <label>Sanskrit / Native Title
          <input type="text" id="scSa" class="devanagari" value="${esc(sc.titleSanskrit)}" />
        </label>
        <label>Nepali Title (Optional override)
          <input type="text" id="scTitleNe" class="devanagari" value="${esc(titles.ne || '')}" placeholder="नेपाली शीर्षक..." />
        </label>
        <label>Hindi Title (Optional override)
          <input type="text" id="scTitleHi" class="devanagari" value="${esc(titles.hi || '')}" placeholder="हिन्दी शीर्षक..." />
        </label>
        <label>Realm
          <select id="scRealm">
            <option value="CORE_VEDANTA" ${sc.realm === 'CORE_VEDANTA' ? 'selected' : ''}>Core Vedanta</option>
            <option value="SACRED_HERITAGE" ${sc.realm === 'SACRED_HERITAGE' ? 'selected' : ''}>Sacred Heritage</option>
          </select>
        </label>
        <label>Category
          <select id="scCat">${catOpts}</select>
        </label>
        <label>Content Format (Engine)
          <select id="scEngine">
            <option value="SHLOKA_STUDY" ${sc.contentEngine === 'SHLOKA_STUDY' ? 'selected' : ''}>Shloka / Sutra Study (verses)</option>
            <option value="DIRECT_READING" ${sc.contentEngine === 'DIRECT_READING' ? 'selected' : ''}>Direct Reading / Kathā (reading_blocks)</option>
            <option value="RITUAL_VIDHI" ${sc.contentEngine === 'RITUAL_VIDHI' ? 'selected' : ''}>Ritual / Pūjā Vidhi (vidhi_steps)</option>
          </select>
        </label>
        <label>Authenticity Tier
          <select id="scTier">
            <option value="CANONICAL_SHASTRIC" ${sc.authenticityTier === 'CANONICAL_SHASTRIC' ? 'selected' : ''}>Canonical Śāstric</option>
            <option value="TRADITIONAL_PARAMPARA" ${sc.authenticityTier === 'TRADITIONAL_PARAMPARA' ? 'selected' : ''}>Traditional Vrata & Paramparā</option>
            <option value="FOLK_CULTURAL" ${sc.authenticityTier === 'FOLK_CULTURAL' ? 'selected' : ''}>Folk & Cultural Story (Lok Kathā)</option>
            <option value="MORAL_WISDOM" ${sc.authenticityTier === 'MORAL_WISDOM' ? 'selected' : ''}>Moral & Wisdom Tale</option>
          </select>
        </label>
        <label>Region Origin
          <select id="scRegion">
            ${['UNIVERSAL', 'NEPAL', 'INDIA', 'HIMALAYAN', 'MITHILA', 'NEWAR'].map(r => `<option value="${r}" ${sc.regionOrigin === r ? 'selected' : ''}>${r}</option>`).join('')}
          </select>
        </label>
        <label>Primary Language
          <select id="scPrimaryLang">
            ${['sa', 'ne', 'hi', 'en'].map(l => `<option value="${l}" ${sc.primaryLanguage === l ? 'selected' : ''}>${l.toUpperCase()}</option>`).join('')}
          </select>
        </label>

        <div class="col-span-2">
          <div class="studio-section-title">Structure &amp; Localization Capabilities</div>
          <div class="check-grid">
            <label class="check-inline"><input type="checkbox" id="scHasSanskrit" ${sc.hasSanskrit !== false ? 'checked' : ''} /> Has Original Sanskrit</label>
            <label class="check-inline"><input type="checkbox" id="scHasShlokas" ${sc.hasShlokas !== false ? 'checked' : ''} /> Contains Shlokas / Mantras</label>
            <label class="check-inline"><input type="checkbox" id="scHasChapters" ${sc.hasChapters !== false ? 'checked' : ''} /> Multi-Chapter Work</label>
            <label class="check-inline"><input type="checkbox" id="scLocalized" ${sc.isLocalized ? 'checked' : ''} /> Localized / Regional Text</label>
          </div>
        </div>

        <div class="col-span-2">
          <div class="studio-section-title">Available Languages &amp; Study Layers</div>
          <div class="check-grid">
            <label class="check-inline"><input type="checkbox" id="scLangEn" ${avail.includes('en') ? 'checked' : ''} /> English (EN)</label>
            <label class="check-inline"><input type="checkbox" id="scLangNe" ${avail.includes('ne') ? 'checked' : ''} /> Nepali (NE)</label>
            <label class="check-inline"><input type="checkbox" id="scLangHi" ${avail.includes('hi') ? 'checked' : ''} /> Hindi (HI)</label>
            <label class="check-inline"><input type="checkbox" id="scLayerMeaning" ${isLayerOn('meaning', true) ? 'checked' : ''} /> Layer: As-It-Is Meaning</label>
            <label class="check-inline"><input type="checkbox" id="scLayerWords" ${isLayerOn('word_breakdown', sc.contentEngine === 'SHLOKA_STUDY') ? 'checked' : ''} /> Layer: Word-by-Word</label>
            <label class="check-inline"><input type="checkbox" id="scLayerAnvaya" ${isLayerOn('anvaya', sc.contentEngine === 'SHLOKA_STUDY') ? 'checked' : ''} /> Layer: Anvaya</label>
            <label class="check-inline"><input type="checkbox" id="scLayerContemplation" ${isLayerOn('contemplation', sc.contentEngine === 'SHLOKA_STUDY') ? 'checked' : ''} /> Layer: Contemplation</label>
            <label class="check-inline"><input type="checkbox" id="scLayerCommentary" ${isLayerOn('commentary', true) ? 'checked' : ''} /> Layer: Vedantic Explanation</label>
          </div>
        </div>

        <label>Author / Rishi
          <input type="text" id="scAuthor" value="${esc(sc.authorOrRishi || '')}" />
        </label>
        <label>Veda / Scriptural Origin
          <input type="text" id="scOrigin" value="${esc(sc.vedaOrigin || '')}" />
        </label>
        <label>Central Theme
          <input type="text" id="scTheme" value="${esc(sc.centralTheme || '')}" />
        </label>
        <label>Summary
          <textarea id="scSummary" rows="2">${esc(sc.summary || '')}</textarea>
        </label>
        <div class="col-span-2 cover-box">
          <img class="cover-thumb" id="scCoverImg" src="${esc(sc.thumbnailUrl || localCover)}" onerror="this.src='data:image/svg+xml,<svg xmlns=%22http://www.w3.org/2000/svg%22 width=%2268%22 height=%2292%22><rect width=%22100%25%22 height=%22100%25%22 fill=%22%23e5e7eb%22/><text x=%2250%25%22 y=%2255%25%22 text-anchor=%22middle%22 font-size=%2222%22>ॐ</text></svg>'" />
          <div style="flex:1">
            <label>Cover Image (Any image format: JPG, PNG, WEBP, AVIF, GIF, SVG, etc. — auto-saved to cloud_data/covers)
              <input type="file" id="scCoverFile" accept="image/*" />
            </label>
            <div class="muted" style="margin-top:4px">Badge symbol: <input type="text" id="scSymbol" value="${esc(sc.badgeSymbol || 'ॐ')}" style="width:60px;display:inline-block" /> &nbsp; Sort order: <input type="number" id="scOrder" value="${sc.sortOrder ?? 1}" style="width:70px;display:inline-block" /></div>
          </div>
        </div>
      </div>
    </div>

    <div class="card">
      <div class="editor-header">
        <h3 style="margin:0">Chapters (${sc.chapters.length}) • ${sc.totalUnits ?? sc.totalVerses ?? 0} ${sc.contentEngine === 'DIRECT_READING' ? 'Reading Blocks' : sc.contentEngine === 'RITUAL_VIDHI' ? 'Vidhi Steps' : 'Verses'}</h3>
        <button class="btn btn-primary" id="btnAddChapter">+ Add Chapter</button>
      </div>
      <table class="data-table">
        <thead><tr><th style="width:60px">#</th><th>English Title</th><th>Native / Sanskrit Title</th><th style="width:90px">Units</th></tr></thead>
        <tbody>
          ${sc.chapters.map(ch => `
            <tr data-open-ch="${esc(ch.id)}">
              <td><strong>Ch ${ch.chapterNumber}</strong></td>
              <td>${esc(ch.titleEnglish)}</td>
              <td class="devanagari">${esc(ch.titleSanskrit)}</td>
              <td>${ch.unitCount ?? ch.verseCount ?? 0}</td>
            </tr>
          `).join('') || '<tr><td colspan="4" class="muted">No chapters yet. Click "+ Add Chapter".</td></tr>'}
        </tbody>
      </table>
    </div>
  `;

  el.querySelectorAll('input:not([type=file]), select, textarea').forEach(inp => {
    inp.addEventListener('input', () => scheduleAutoSave());
    if (inp.type === 'checkbox' || inp.tagName === 'SELECT') {
      inp.addEventListener('change', () => scheduleAutoSave());
    }
  });

  $('btnSaveSc').onclick = () => saveCurrentScripture(true);
  $('btnAddChapter').onclick = () => quickAddChapter(sc.id);
  if ($('btnExportScCsv')) {
    $('btnExportScCsv').onclick = () => {
      window.location.href = `/api/csv/export?scriptureId=${encodeURIComponent(sc.id)}`;
    };
  }
  if ($('btnImportScCsv')) $('btnImportScCsv').onclick = () => openCsvImportModal(sc.id);
  if ($('btnAiGenChapters')) $('btnAiGenChapters').onclick = () => openAiBookJobModal(sc);

  $('scCoverFile').onchange = async e => {
    const file = e.target.files?.[0];
    if (!file) return;
    const reader = new FileReader();
    reader.onload = async () => {
      try {
        const res = await api(`/api/scriptures/${encodeURIComponent(sc.id)}/cover`, {
          method: 'POST',
          body: JSON.stringify({ dataUrl: reader.result, filename: file.name }),
        });
        $('scCoverImg').src = `/covers/${encodeURIComponent(res.filename)}?t=${Date.now()}`;
        toast('Cover image uploaded & linked!', 'ok');
      } catch (err) { toast(err.message, 'err'); }
    };
    reader.readAsDataURL(file);
  };

  $('btnDelSc').onclick = async () => {
    if (!confirm(`Delete "${sc.titleEnglish}" and ALL its chapters and content? (A backup will be created so you can Undo.)`)) return;
    await api(`/api/scriptures/${encodeURIComponent(sc.id)}`, { method: 'DELETE' });
    state.selection = null;
    await refreshTree();
    $('editorContent').classList.add('hidden');
    $('emptyState').classList.remove('hidden');
    toast('Scripture deleted (Undo available)');
  };

  el.querySelectorAll('[data-open-ch]').forEach(tr => {
    tr.onclick = () => openChapter(tr.dataset.openCh);
  });
}

async function saveCurrentScripture(showToast = false) {
  if (state.selection?.type !== 'scripture' || !$('scEn')) return;
  setSaveStatus('Saving...');
  try {
    const availableLanguages = [];
    if ($('scLangEn').checked) availableLanguages.push('en');
    if ($('scLangHi').checked) availableLanguages.push('hi');
    if ($('scLangNe').checked) availableLanguages.push('ne');
    if (!availableLanguages.length) availableLanguages.push($('scPrimaryLang').value || 'en');

    const titles = {};
    if ($('scTitleNe').value.trim()) titles.ne = $('scTitleNe').value.trim();
    if ($('scTitleHi').value.trim()) titles.hi = $('scTitleHi').value.trim();

    const saved = await api('/api/scriptures', {
      method: 'POST',
      body: JSON.stringify({
        id: state.selection.id,
        titleEnglish: $('scEn').value,
        titleSanskrit: $('scSa').value,
        titles,
        realm: $('scRealm').value,
        category: $('scCat').value,
        contentEngine: $('scEngine').value,
        authenticityTier: $('scTier').value,
        regionOrigin: $('scRegion').value,
        primaryLanguage: $('scPrimaryLang').value,
        hasSanskrit: $('scHasSanskrit').checked,
        hasShlokas: $('scHasShlokas').checked,
        hasChapters: $('scHasChapters').checked,
        isLocalized: $('scLocalized').checked,
        availableLanguages,
        enabledLayers: {
          meaning: $('scLayerMeaning').checked,
          word_breakdown: $('scLayerWords').checked,
          anvaya: $('scLayerAnvaya').checked,
          contemplation: $('scLayerContemplation').checked,
          commentary: $('scLayerCommentary').checked,
        },
        authorOrRishi: $('scAuthor').value,
        vedaOrigin: $('scOrigin').value,
        centralTheme: $('scTheme').value,
        summary: $('scSummary').value,
        badgeSymbol: $('scSymbol').value,
        sortOrder: Number($('scOrder').value) || 1,
      }),
    });
    state.activeRecord = saved;
    await refreshTree();
    setSaveStatus('Saved locally ✓');
    if (showToast) toast('Scripture saved!', 'ok');
  } catch (err) {
    setSaveStatus('Save error');
    toast(err.message, 'err');
  }
}

async function quickAddChapter(scriptureId) {
  try {
    const ch = await api('/api/chapters', {
      method: 'POST',
      body: JSON.stringify({ scriptureId }),
    });
    state.expanded.add(`sc:${scriptureId}`);
    state.expanded.add(`ch:${ch.id}`);
    await refreshTree();
    await openChapter(ch.id);
    toast(`Added Chapter ${ch.chapterNumber}`, 'ok');
  } catch (err) { toast(err.message, 'err'); }
}

// ---- Chapter Editor ----
async function openChapter(id) {
  const ch = await api(`/api/chapters/${encodeURIComponent(id)}`);
  const sc = ch.scripture || { contentEngine: 'SHLOKA_STUDY', hasShlokas: true, hasSanskrit: true, primaryLanguage: 'sa' };
  const engine = sc.contentEngine || 'SHLOKA_STUDY';
  state.selection = { type: 'chapter', id: ch.id, scriptureId: ch.scriptureId, chapterNumber: ch.chapterNumber };
  state.activeRecord = ch;
  state.expanded.add(`sc:${ch.scriptureId}`);
  state.expanded.add(`ch:${ch.id}`);
  renderSidebar();
  updateAiContext();

  $('emptyState').classList.add('hidden');
  const el = $('editorContent');
  el.classList.remove('hidden');

  const vr = ch.vedanticReflection || {};
  const chTitles = ch.titles || {};

  let headerActions = '';
  let contentSection = '';

  if (engine === 'DIRECT_READING') {
    const blocks = ch.readingBlocks || [];
    headerActions = `
      <button class="btn btn-primary" id="btnAddBlock">+ New Story Block</button>
      <button class="btn" id="btnBulkStory">📋 Bulk Paste Story</button>
    `;
    contentSection = `
      <div class="card">
        <div class="editor-header">
          <h3 style="margin:0">Reading Blocks (${blocks.length})</h3>
          <span class="muted">Continuous prose &amp; optional embedded shlokas</span>
        </div>
        <table class="data-table">
          <thead><tr><th style="width:65px">Block</th><th style="width:130px">Type</th><th>Story / Narrative Text</th><th style="width:90px">Vedantic</th></tr></thead>
          <tbody>
            ${blocks.map(b => {
              const preview = b.primaryText || b.contentTranslations?.ne || b.contentTranslations?.en || b.sanskritText || '';
              const hasVed = Object.values(b.vedanticExplanation || {}).some(x => String(x || '').trim());
              return `
                <tr data-open-b="${esc(b.id)}">
                  <td><strong>§${b.blockNumber}</strong></td>
                  <td><span class="engine-pill ${b.blockType === 'EMBEDDED_SHLOKA' ? 'direct' : ''}">${esc(b.blockType)}</span></td>
                  <td class="devanagari">${esc(String(preview).slice(0, 95))}</td>
                  <td>${hasVed ? '✓' : '—'}</td>
                </tr>
              `;
            }).join('') || '<tr><td colspan="4" class="muted">No story blocks yet. Click "+ New Story Block" or "Bulk Paste Story".</td></tr>'}
          </tbody>
        </table>
      </div>
    `;
  } else if (engine === 'RITUAL_VIDHI') {
    const steps = ch.vidhiSteps || [];
    headerActions = `<button class="btn btn-primary" id="btnAddStep">+ New Vidhi Step</button>`;
    contentSection = `
      <div class="card">
        <div class="editor-header">
          <h3 style="margin:0">Ritual Steps (${steps.length})</h3>
          <span class="muted">Ordered Samagri, Sankalpa, Puja &amp; Aarti steps</span>
        </div>
        <table class="data-table">
          <thead><tr><th style="width:65px">Step</th><th style="width:120px">Type</th><th>Title &amp; Instruction</th></tr></thead>
          <tbody>
            ${steps.map(st => `
              <tr data-open-st="${esc(st.id)}">
                <td><strong>#${st.stepNumber}</strong></td>
                <td><span class="engine-pill vidhi">${esc(st.stepType)}</span></td>
                <td><strong>${esc(st.titleTranslations?.en || st.titleTranslations?.ne || `Step ${st.stepNumber}`)}</strong><br/><span class="muted">${esc((st.instructionTranslations?.en || st.instructionTranslations?.ne || '').slice(0, 90))}</span></td>
              </tr>
            `).join('') || '<tr><td colspan="3" class="muted">No ritual steps yet. Click "+ New Vidhi Step".</td></tr>'}
          </tbody>
        </table>
      </div>
    `;
  } else {
    headerActions = `
      <button class="btn btn-primary" id="btnAddVerse">+ New Verse</button>
      <button class="btn" id="btnBulkPaste">📋 Bulk Paste Shlokas</button>
      <button class="btn btn-ai" id="btnAiTranslateCh">✦ AI Translate Chapter</button>
      <button class="btn" id="btnExportChCsv">⬇ CSV</button>
    `;
    contentSection = `
      <div class="card">
        <div class="editor-header">
          <h3 style="margin:0">Verses (${ch.verses.length})</h3>
          <span class="muted">Click any row to edit • Green dots = EN / NE / HI ready</span>
        </div>
        <table class="data-table">
          <thead><tr><th style="width:65px">Verse</th><th>Sanskrit / Source</th><th>Meaning</th><th style="width:75px">Langs</th></tr></thead>
          <tbody>
            ${ch.verses.map(v => {
              const hasEn = Boolean((v.asItIsMeaning || v.translations?.en?.meaning || '').trim());
              const hasNe = Boolean(v.translations?.ne?.meaning?.trim());
              const hasHi = Boolean(v.translations?.hi?.meaning?.trim());
              return `
                <tr data-open-v="${esc(v.id)}">
                  <td><strong>${ch.chapterNumber}.${v.verseNumber}</strong></td>
                  <td class="devanagari">${esc((v.sanskritVerse || '').split('\n')[0].slice(0, 65))}</td>
                  <td>${esc((v.asItIsMeaning || v.translations?.en?.meaning || v.translations?.ne?.meaning || '').slice(0, 80))}</td>
                  <td>
                    <span class="lang-dots">
                      <span class="lang-dot ${hasEn ? 'on' : ''}" title="English"></span>
                      <span class="lang-dot ${hasNe ? 'on' : ''}" title="Nepali"></span>
                      <span class="lang-dot ${hasHi ? 'on' : ''}" title="Hindi"></span>
                    </span>
                  </td>
                </tr>
              `;
            }).join('') || '<tr><td colspan="4" class="muted">No verses yet. Click "+ New Verse", "Bulk Paste Shlokas", or use the AI Assistant!</td></tr>'}
          </tbody>
        </table>
      </div>
    `;
  }

  el.innerHTML = `
    <div class="card">
      <div class="editor-header">
        <div>
          <div class="editor-breadcrumb">
            <a href="#" id="bcScripture" style="color:var(--primary);text-decoration:none">${esc(ch.scriptureId)}</a> › Chapter ${ch.chapterNumber} (${esc(engine)})
          </div>
          <h2 class="editor-title">Ch ${ch.chapterNumber}: ${esc(ch.titleEnglish)}</h2>
        </div>
        <div class="editor-actions">
          ${headerActions}
          <button class="btn btn-ok" id="btnSaveCh">Save</button>
          <button class="btn btn-danger" id="btnDelCh">Delete</button>
        </div>
      </div>

      <div class="form-grid">
        <label>English Chapter Title
          <input type="text" id="chEn" value="${esc(ch.titleEnglish)}" />
        </label>
        <label>Sanskrit / Native Title
          <input type="text" id="chSa" class="devanagari" value="${esc(ch.titleSanskrit)}" />
        </label>
        <label>Nepali Chapter Title (Optional)
          <input type="text" id="chTitleNe" class="devanagari" value="${esc(chTitles.ne || '')}" placeholder="अध्याय शीर्षक (नेपाली)..." />
        </label>
        <label>Hindi Chapter Title (Optional)
          <input type="text" id="chTitleHi" class="devanagari" value="${esc(chTitles.hi || '')}" placeholder="अध्याय शीर्षक (हिन्दी)..." />
        </label>
        <label class="col-span-2">Chapter Summary
          <textarea id="chSummary" rows="2">${esc(ch.summary || '')}</textarea>
        </label>
        ${sc.realm !== 'CORE_VEDANTA' ? `
          <div class="col-span-2">
            <div class="studio-section-title">Optional Chapter-End Vedantic Explanation (Shown Collapsed to Readers)</div>
            <div class="form-grid-3">
              <label>English Vedantic Reflection
                <textarea id="chVedEn" rows="3" placeholder="Inner Advaita / symbolic meaning...">${esc(vr.en || '')}</textarea>
              </label>
              <label>नेपाली वेदान्त चिन्तन
                <textarea id="chVedNe" class="devanagari" rows="3" placeholder="अध्यात्मिक वेदान्त अर्थ...">${esc(vr.ne || '')}</textarea>
              </label>
              <label>हिन्दी वेदान्त चिन्तन
                <textarea id="chVedHi" class="devanagari" rows="3" placeholder="आध्यात्मिक वेदान्त अर्थ...">${esc(vr.hi || '')}</textarea>
              </label>
            </div>
          </div>
        ` : ''}
      </div>
    </div>
    ${contentSection}
  `;

  $('bcScripture').onclick = e => { e.preventDefault(); openScripture(ch.scriptureId); };
  el.querySelectorAll('input, textarea').forEach(inp => inp.addEventListener('input', () => scheduleAutoSave()));
  $('btnSaveCh').onclick = () => saveCurrentChapter(true);
  $('btnDelCh').onclick = async () => {
    if (!confirm(`Delete Chapter ${ch.chapterNumber} and all its content? (Undo available)`)) return;
    await api(`/api/chapters/${encodeURIComponent(ch.id)}`, { method: 'DELETE' });
    await refreshTree();
    await openScripture(ch.scriptureId);
    toast('Chapter deleted');
  };

  if (engine === 'DIRECT_READING') {
    $('btnAddBlock').onclick = () => quickAddReadingBlock(ch.scriptureId, ch.chapterNumber);
    $('btnBulkStory').onclick = () => openBulkStoryModal(ch, sc);
    el.querySelectorAll('[data-open-b]').forEach(tr => {
      tr.onclick = () => openReadingBlock(tr.dataset.openB);
    });
  } else if (engine === 'RITUAL_VIDHI') {
    $('btnAddStep').onclick = () => quickAddVidhiStep(ch.scriptureId, ch.chapterNumber);
    el.querySelectorAll('[data-open-st]').forEach(tr => {
      tr.onclick = () => openVidhiStep(tr.dataset.openSt);
    });
  } else {
    $('btnAddVerse').onclick = () => quickAddVerse(ch.scriptureId, ch.chapterNumber);
    $('btnBulkPaste').onclick = () => openBulkPasteModal(ch);
    $('btnExportChCsv').onclick = () => {
      window.location.href = `/api/csv/export?scriptureId=${encodeURIComponent(ch.scriptureId)}&chapterNumber=${ch.chapterNumber}`;
    };
    $('btnAiTranslateCh').onclick = async () => {
      if (!ch.verses.length) return toast('Add verses to this chapter first.', 'err');
      await startBackgroundJob({
        type: 'translate_chapters',
        scriptureId: ch.scriptureId,
        chapterNumbers: [ch.chapterNumber],
      });
    };
    el.querySelectorAll('[data-open-v]').forEach(tr => {
      tr.onclick = () => openVerse(tr.dataset.openV);
    });
  }
}

async function saveCurrentChapter(showToast = false) {
  if (state.selection?.type !== 'chapter' || !$('chEn')) return;
  setSaveStatus('Saving...');
  try {
    const titles = {};
    if ($('chTitleNe')?.value.trim()) titles.ne = $('chTitleNe').value.trim();
    if ($('chTitleHi')?.value.trim()) titles.hi = $('chTitleHi').value.trim();
    const vedanticReflection = {};
    if ($('chVedEn')?.value.trim()) vedanticReflection.en = $('chVedEn').value.trim();
    if ($('chVedNe')?.value.trim()) vedanticReflection.ne = $('chVedNe').value.trim();
    if ($('chVedHi')?.value.trim()) vedanticReflection.hi = $('chVedHi').value.trim();

    await api('/api/chapters', {
      method: 'POST',
      body: JSON.stringify({
        id: state.selection.id,
        scriptureId: state.selection.scriptureId,
        chapterNumber: state.selection.chapterNumber,
        titleEnglish: $('chEn').value,
        titleSanskrit: $('chSa').value,
        titles,
        summary: $('chSummary').value,
        vedanticReflection,
      }),
    });
    await refreshTree();
    setSaveStatus('Saved locally ✓');
    if (showToast) toast('Chapter saved!', 'ok');
  } catch (err) {
    setSaveStatus('Save error');
    toast(err.message, 'err');
  }
}

async function quickAddReadingBlock(scriptureId, chapterNumber) {
  try {
    const b = await api('/api/reading-blocks', {
      method: 'POST',
      body: JSON.stringify({
        scriptureId,
        chapterNumber,
        blockType: 'PROSE',
        primaryText: '...',
        contentTranslations: { ne: '...' },
      }),
    });
    await refreshTree();
    await openReadingBlock(b.id);
    toast(`Created Reading Block ${chapterNumber}.${b.blockNumber}`, 'ok');
  } catch (err) { toast(err.message, 'err'); }
}

async function openReadingBlock(id) {
  const b = await api(`/api/reading-blocks/${encodeURIComponent(id)}`);
  const sc = await api(`/api/scriptures/${encodeURIComponent(b.scriptureId)}`);
  state.selection = { type: 'reading_block', id: b.id, scriptureId: b.scriptureId, chapterNumber: b.chapterNumber || 1 };
  state.activeRecord = b;
  state.expanded.add(`sc:${b.scriptureId}`);
  const chId = findChapterId(b.scriptureId, b.chapterNumber || 1);
  if (chId) state.expanded.add(`ch:${chId}`);
  renderSidebar();
  updateAiContext();

  $('emptyState').classList.add('hidden');
  const el = $('editorContent');
  el.classList.remove('hidden');

  const ct = b.contentTranslations || {};
  const ve = b.vedanticExplanation || {};
  const showShlokaFields = sc.hasShlokas || b.blockType === 'EMBEDDED_SHLOKA' || b.blockType === 'PHALASHRUTI';

  el.innerHTML = `
    <div class="card">
      <div class="editor-header">
        <div>
          <div class="editor-breadcrumb">
            <a href="#" id="rbBcSc" style="color:var(--primary);text-decoration:none">${esc(b.scriptureId)}</a> ›
            <a href="#" id="rbBcCh" style="color:var(--primary);text-decoration:none">Chapter ${b.chapterNumber || 1}</a> ›
            Block ${b.blockNumber}
          </div>
          <h2 class="editor-title">Reading Block §${b.blockNumber}</h2>
        </div>
        <div class="editor-actions">
          <button class="btn btn-ok" id="btnSaveRb">Save (Ctrl+S)</button>
          <button class="btn btn-danger" id="btnDelRb">Delete</button>
        </div>
      </div>

      <div class="form-grid">
        <label>Block Type
          <select id="rbType">
            ${['PROSE', 'HEADING', 'DIALOGUE', 'EMBEDDED_SHLOKA', 'PHALASHRUTI', 'MORAL'].map(t =>
              `<option value="${t}" ${b.blockType === t ? 'selected' : ''}>${t}</option>`
            ).join('')}
          </select>
        </label>
        <label>Audio URL / Path (Optional)
          <input type="text" id="rbAudio" value="${esc(b.audioAssetUrl || '')}" />
        </label>

        ${showShlokaFields ? `
          <label class="col-span-2">Embedded Sanskrit Shloka / Mantra (Optional)
            <textarea id="rbSanskrit" class="devanagari" rows="3" placeholder="Optional Sanskrit shloka or mantra...">${esc(b.sanskritText || '')}</textarea>
          </label>
          <label class="col-span-2">Transliteration (Optional)
            <input type="text" id="rbTranslit" value="${esc(b.transliteration || '')}" />
          </label>
        ` : ''}

        <label class="col-span-2">Primary Narrative Text (Used as default fallback)
          <textarea id="rbPrimary" class="devanagari" rows="4" placeholder="Write story paragraph in Nepali/Hindi/English...">${esc(b.primaryText || '')}</textarea>
        </label>
        <label class="col-span-2">नेपाली (Nepali Text)
          <textarea id="rbNe" class="devanagari" rows="4">${esc(ct.ne || '')}</textarea>
        </label>
        <label>हिन्दी (Hindi Text)
          <textarea id="rbHi" class="devanagari" rows="4">${esc(ct.hi || '')}</textarea>
        </label>
        <label>English Text
          <textarea id="rbEn" rows="4">${esc(ct.en || '')}</textarea>
        </label>

        <div class="col-span-2">
          <div class="studio-section-title">Optional Block-Level Vedantic Explanation</div>
          <div class="form-grid-3">
            <label>English Vedantic Note
              <textarea id="rbVedEn" rows="3">${esc(ve.en || '')}</textarea>
            </label>
            <label>नेपाली वेदान्त टिप्पणी
              <textarea id="rbVedNe" class="devanagari" rows="3">${esc(ve.ne || '')}</textarea>
            </label>
            <label>हिन्दी वेदान्त टिप्पणी
              <textarea id="rbVedHi" class="devanagari" rows="3">${esc(ve.hi || '')}</textarea>
            </label>
          </div>
        </div>
      </div>
    </div>
  `;

  $('rbBcSc').onclick = e => { e.preventDefault(); openScripture(b.scriptureId); };
  $('rbBcCh').onclick = e => { e.preventDefault(); if (chId) openChapter(chId); };
  $('btnSaveRb').onclick = () => saveCurrentReadingBlock(true);
  $('btnDelRb').onclick = async () => {
    if (!confirm(`Delete Block §${b.blockNumber}?`)) return;
    await api(`/api/reading-blocks/${encodeURIComponent(b.id)}`, { method: 'DELETE' });
    await refreshTree();
    if (chId) openChapter(chId);
    toast('Reading block deleted');
  };
  el.querySelectorAll('input, select, textarea').forEach(inp => inp.addEventListener('input', () => scheduleAutoSave()));
}

async function saveCurrentReadingBlock(showToast = false) {
  if (state.selection?.type !== 'reading_block' || !$('rbPrimary')) return;
  const b = state.activeRecord;
  setSaveStatus('Saving...');
  try {
    const contentTranslations = {};
    if ($('rbNe').value.trim()) contentTranslations.ne = $('rbNe').value.trim();
    if ($('rbHi').value.trim()) contentTranslations.hi = $('rbHi').value.trim();
    if ($('rbEn').value.trim()) contentTranslations.en = $('rbEn').value.trim();
    const vedanticExplanation = {};
    if ($('rbVedEn').value.trim()) vedanticExplanation.en = $('rbVedEn').value.trim();
    if ($('rbVedNe').value.trim()) vedanticExplanation.ne = $('rbVedNe').value.trim();
    if ($('rbVedHi').value.trim()) vedanticExplanation.hi = $('rbVedHi').value.trim();

    const saved = await api('/api/reading-blocks', {
      method: 'POST',
      body: JSON.stringify({
        id: b.id,
        scriptureId: b.scriptureId,
        chapterNumber: b.chapterNumber || 1,
        blockNumber: b.blockNumber,
        blockType: $('rbType').value,
        primaryText: $('rbPrimary').value,
        sanskritText: $('rbSanskrit')?.value || '',
        transliteration: $('rbTranslit')?.value || '',
        audioAssetUrl: $('rbAudio').value,
        contentTranslations,
        vedanticExplanation,
      }),
    });
    state.activeRecord = saved;
    await refreshTree();
    setSaveStatus('Saved locally ✓');
    if (showToast) toast('Reading block saved!', 'ok');
  } catch (err) {
    setSaveStatus('Save error');
    toast(err.message, 'err');
  }
}

function openBulkStoryModal(ch, sc) {
  const defaultLang = sc.primaryLanguage || 'ne';
  openModal(`Bulk Paste Story — ${ch.scriptureId} Ch ${ch.chapterNumber}`, `
    <p class="muted" style="margin-top:0">Paste story paragraphs separated by a blank line. No Sanskrit required — each paragraph becomes a numbered <code>reading_block</code>.</p>
    <div class="form-row-2" style="margin-bottom:8px">
      <label>Language
        <select id="bulkStoryLang">
          <option value="ne" ${defaultLang === 'ne' ? 'selected' : ''}>Nepali (ne)</option>
          <option value="hi" ${defaultLang === 'hi' ? 'selected' : ''}>Hindi (hi)</option>
          <option value="en" ${defaultLang === 'en' ? 'selected' : ''}>English (en)</option>
        </select>
      </label>
      <label>Block Type
        <select id="bulkStoryType">
          <option value="PROSE">PROSE</option>
          <option value="DIALOGUE">DIALOGUE</option>
          <option value="MORAL">MORAL</option>
        </select>
      </label>
    </div>
    <textarea id="bulkStoryText" class="devanagari" rows="11" placeholder="कथाको पहिलो अनुच्छेद...&#10;&#10;दोस्रो अनुच्छेद..."></textarea>
    <div style="display:flex;justify-content:flex-end;gap:8px;margin-top:12px">
      <button class="btn" onclick="closeModal()">Cancel</button>
      <button class="btn btn-primary" id="btnRunBulkStory">Create Story Blocks</button>
    </div>
  `);
  $('btnRunBulkStory').onclick = async () => {
    try {
      const res = await api('/api/reading-blocks/bulk-paste', {
        method: 'POST',
        body: JSON.stringify({
          scriptureId: ch.scriptureId,
          chapterNumber: ch.chapterNumber,
          language: $('bulkStoryLang').value,
          blockType: $('bulkStoryType').value,
          rawText: $('bulkStoryText').value,
        }),
      });
      closeModal();
      await refreshTree();
      await openChapter(ch.id);
      toast(`Created ${res.count} story blocks!`, 'ok');
    } catch (err) { toast(err.message, 'err'); }
  };
}

async function quickAddVidhiStep(scriptureId, chapterNumber) {
  try {
    const st = await api('/api/vidhi-steps', {
      method: 'POST',
      body: JSON.stringify({
        scriptureId,
        chapterNumber,
        stepType: 'PUJA_STEP',
        titleTranslations: { en: 'New Step' },
        instructionTranslations: { en: '...' },
      }),
    });
    await refreshTree();
    await openVidhiStep(st.id);
    toast(`Created Vidhi Step #${st.stepNumber}`, 'ok');
  } catch (err) { toast(err.message, 'err'); }
}

async function openVidhiStep(id) {
  const st = await api(`/api/vidhi-steps/${encodeURIComponent(id)}`);
  state.selection = { type: 'vidhi_step', id: st.id, scriptureId: st.scriptureId, chapterNumber: st.chapterNumber || 1 };
  state.activeRecord = st;
  const chId = findChapterId(st.scriptureId, st.chapterNumber || 1);
  renderSidebar();
  updateAiContext();

  $('emptyState').classList.add('hidden');
  const el = $('editorContent');
  el.classList.remove('hidden');

  const tt = st.titleTranslations || {};
  const it = st.instructionTranslations || {};
  const vs = st.vedanticSymbolism || {};

  el.innerHTML = `
    <div class="card">
      <div class="editor-header">
        <div>
          <div class="editor-breadcrumb">
            <a href="#" id="stBcSc" style="color:var(--primary);text-decoration:none">${esc(st.scriptureId)}</a> ›
            <a href="#" id="stBcCh" style="color:var(--primary);text-decoration:none">Chapter ${st.chapterNumber || 1}</a> ›
            Step ${st.stepNumber}
          </div>
          <h2 class="editor-title">Vidhi Step #${st.stepNumber}</h2>
        </div>
        <div class="editor-actions">
          <button class="btn btn-ok" id="btnSaveSt">Save (Ctrl+S)</button>
          <button class="btn btn-danger" id="btnDelSt">Delete</button>
        </div>
      </div>
      <div class="form-grid">
        <label>Step Type
          <select id="stType">
            ${['SAMAGRI', 'SANKALPA', 'PUJA_STEP', 'MANTRA', 'AARTI', 'VISARJANA'].map(t =>
              `<option value="${t}" ${st.stepType === t ? 'selected' : ''}>${t}</option>`
            ).join('')}
          </select>
        </label>
        <label>Audio URL / Path (Optional)
          <input type="text" id="stAudio" value="${esc(st.audioAssetUrl || '')}" />
        </label>
        <label>Title (English)
          <input type="text" id="stTitleEn" value="${esc(tt.en || '')}" />
        </label>
        <label>Title (Nepali / Hindi)
          <input type="text" id="stTitleNe" class="devanagari" value="${esc(tt.ne || '')}" />
        </label>
        <label class="col-span-2">Instruction (English)
          <textarea id="stInstEn" rows="3">${esc(it.en || '')}</textarea>
        </label>
        <label class="col-span-2">निर्देश (Nepali)
          <textarea id="stInstNe" class="devanagari" rows="3">${esc(it.ne || '')}</textarea>
        </label>
        <label class="col-span-2">Mantra Sanskrit (Optional)
          <textarea id="stMantra" class="devanagari" rows="2">${esc(st.mantraSanskrit || '')}</textarea>
        </label>
        <label class="col-span-2">Optional Vedantic Symbolism (English)
          <textarea id="stSymEn" rows="2">${esc(vs.en || '')}</textarea>
        </label>
      </div>
    </div>
  `;
  $('stBcSc').onclick = e => { e.preventDefault(); openScripture(st.scriptureId); };
  $('stBcCh').onclick = e => { e.preventDefault(); if (chId) openChapter(chId); };
  $('btnSaveSt').onclick = () => saveCurrentVidhiStep(true);
  $('btnDelSt').onclick = async () => {
    if (!confirm(`Delete Step #${st.stepNumber}?`)) return;
    await api(`/api/vidhi-steps/${encodeURIComponent(st.id)}`, { method: 'DELETE' });
    await refreshTree();
    if (chId) openChapter(chId);
    toast('Step deleted');
  };
  el.querySelectorAll('input, select, textarea').forEach(inp => inp.addEventListener('input', () => scheduleAutoSave()));
}

async function saveCurrentVidhiStep(showToast = false) {
  if (state.selection?.type !== 'vidhi_step' || !$('stTitleEn')) return;
  const st = state.activeRecord;
  setSaveStatus('Saving...');
  try {
    const saved = await api('/api/vidhi-steps', {
      method: 'POST',
      body: JSON.stringify({
        id: st.id,
        scriptureId: st.scriptureId,
        chapterNumber: st.chapterNumber || 1,
        stepNumber: st.stepNumber,
        stepType: $('stType').value,
        audioAssetUrl: $('stAudio').value,
        titleTranslations: { en: $('stTitleEn').value.trim(), ne: $('stTitleNe').value.trim() },
        instructionTranslations: { en: $('stInstEn').value.trim(), ne: $('stInstNe').value.trim() },
        mantraSanskrit: $('stMantra').value,
        vedanticSymbolism: { en: $('stSymEn').value.trim() },
      }),
    });
    state.activeRecord = saved;
    await refreshTree();
    setSaveStatus('Saved locally ✓');
    if (showToast) toast('Vidhi step saved!', 'ok');
  } catch (err) {
    setSaveStatus('Save error');
    toast(err.message, 'err');
  }
}

async function quickAddVerse(scriptureId, chapterNumber) {
  try {
    const v = await api('/api/verses', {
      method: 'POST',
      body: JSON.stringify({ scriptureId, chapterNumber, sanskritVerse: 'ॐ ' }),
    });
    await refreshTree();
    await openVerse(v.id);
    $('vSanskrit')?.focus();
    toast(`Created Verse ${chapterNumber}.${v.verseNumber}`, 'ok');
  } catch (err) { toast(err.message, 'err'); }
}

// ---- Verse Writing Desk ----
async function openVerse(id) {
  const v = await api(`/api/verses/${encodeURIComponent(id)}`);
  state.selection = { type: 'verse', id: v.id, scriptureId: v.scriptureId, chapterNumber: v.chapterNumber };
  state.activeRecord = v;
  state.expanded.add(`sc:${v.scriptureId}`);
  // Find chapter ID to keep it open
  for (const cat of state.tree.categories) {
    for (const sc of cat.scriptures) {
      if (sc.id === v.scriptureId) {
        state.expanded.add(`cat:${cat.code}`);
        const ch = sc.chapters.find(c => c.chapterNumber === v.chapterNumber);
        if (ch) state.expanded.add(`ch:${ch.id}`);
      }
    }
  }
  renderSidebar();
  updateAiContext();

  $('emptyState').classList.add('hidden');
  const el = $('editorContent');
  el.classList.remove('hidden');

  const trEn = v.translations?.en || {};
  const trNe = v.translations?.ne || {};
  const trHi = v.translations?.hi || {};
  const words = Array.isArray(v.wordBreakdown) ? v.wordBreakdown : [];

  el.innerHTML = `
    <div class="card">
      <div class="editor-header">
        <div>
          <div class="editor-breadcrumb">
            <a href="#" id="vBcSc" style="color:var(--primary);text-decoration:none">${esc(v.scriptureId)}</a> ›
            <a href="#" id="vBcCh" style="color:var(--primary);text-decoration:none">Chapter ${v.chapterNumber}</a> ›
            Verse ${v.verseNumber}
          </div>
          <h2 class="editor-title">${esc(v.reference || `${v.scriptureId} ${v.chapterNumber}.${v.verseNumber}`)}</h2>
        </div>
        <div class="editor-actions">
          <button class="btn btn-sm" id="btnPrevV" title="Alt+Left">◀ Prev</button>
          <button class="btn btn-sm" id="btnNextV" title="Alt+Right">Next ▶</button>
          <button class="btn btn-ai btn-sm" id="btnAiFillVerse">✦ AI Auto-Fill Translations &amp; Words</button>
          <button class="btn btn-primary btn-sm" id="btnSaveNextV" title="Ctrl+Enter">Save &amp; Next →</button>
          <button class="btn btn-danger btn-sm" id="btnDelV">Delete</button>
        </div>
      </div>

      <div class="form-grid">
        <label class="col-span-2">Sanskrit / Original Shloka (Devanagari) *
          <textarea id="vSanskrit" class="devanagari" rows="3" placeholder="Enter original shloka in Devanagari...">${esc(v.sanskritVerse || '')}</textarea>
        </label>
        <label>Transliteration (IAST / Roman)
          <textarea id="vTranslit" rows="2" placeholder="oṁ īśā vāsyam...">${esc(v.transliteration || '')}</textarea>
        </label>
        <label>Anvaya (Prose Word Order)
          <textarea id="vAnvaya" class="devanagari" rows="2" placeholder="Natural prose order...">${esc(v.anvaya || '')}</textarea>
        </label>
      </div>

      <div class="subtabs" id="verseSubtabs">
        <button class="subtab ${state.verseSubtab === 'en' ? 'active' : ''}" data-vtab="en">English</button>
        <button class="subtab ${state.verseSubtab === 'ne' ? 'active' : ''}" data-vtab="ne">नेपाली (Nepali)</button>
        <button class="subtab ${state.verseSubtab === 'hi' ? 'active' : ''}" data-vtab="hi">हिन्दी (Hindi)</button>
        <button class="subtab ${state.verseSubtab === 'words' ? 'active' : ''}" data-vtab="words">Word-by-Word (${words.length})</button>
        <button class="subtab ${state.verseSubtab === 'extras' ? 'active' : ''}" data-vtab="extras">Extras</button>
      </div>

      <!-- English -->
      <div class="vtab-panel ${state.verseSubtab === 'en' ? '' : 'hidden'}" data-vpanel="en">
        <div class="form-grid">
          <label class="col-span-2">Direct Meaning (As-It-Is)
            <textarea id="vEnMeaning" rows="3">${esc(v.asItIsMeaning || trEn.meaning || '')}</textarea>
          </label>
          <label class="col-span-2">Vedantic Explanation / Commentary
            <textarea id="vEnComm" rows="5">${esc(v.vedanticExplanation || trEn.commentary || '')}</textarea>
          </label>
          <label class="col-span-2">Contemplation Question
            <input type="text" id="vEnQ" value="${esc(v.contemplationQuestion || trEn.contemplation || '')}" />
          </label>
        </div>
      </div>

      <!-- Nepali -->
      <div class="vtab-panel ${state.verseSubtab === 'ne' ? '' : 'hidden'}" data-vpanel="ne">
        <div class="form-grid">
          <label class="col-span-2">नेपाली अर्थ (Meaning)
            <textarea id="vNeMeaning" class="devanagari" rows="3">${esc(trNe.meaning || '')}</textarea>
          </label>
          <label class="col-span-2">नेपाली व्याख्या (Commentary)
            <textarea id="vNeComm" class="devanagari" rows="5">${esc(trNe.commentary || '')}</textarea>
          </label>
          <label class="col-span-2">चिन्तन प्रश्न (Contemplation)
            <input type="text" id="vNeQ" class="devanagari" value="${esc(trNe.contemplation || '')}" />
          </label>
        </div>
      </div>

      <!-- Hindi -->
      <div class="vtab-panel ${state.verseSubtab === 'hi' ? '' : 'hidden'}" data-vpanel="hi">
        <div class="form-grid">
          <label class="col-span-2">हिन्दी अर्थ (Meaning)
            <textarea id="vHiMeaning" class="devanagari" rows="3">${esc(trHi.meaning || '')}</textarea>
          </label>
          <label class="col-span-2">हिन्दी व्याख्या (Commentary)
            <textarea id="vHiComm" class="devanagari" rows="5">${esc(trHi.commentary || '')}</textarea>
          </label>
          <label class="col-span-2">चिन्तन प्रश्न (Contemplation)
            <input type="text" id="vHiQ" class="devanagari" value="${esc(trHi.contemplation || '')}" />
          </label>
        </div>
      </div>

      <!-- Word-by-Word -->
      <div class="vtab-panel ${state.verseSubtab === 'words' ? '' : 'hidden'}" data-vpanel="words">
        <div style="margin-bottom:8px;display:flex;justify-content:space-between;align-items:center">
          <span class="muted">Word-by-word Sanskrit breakdown</span>
          <button class="btn btn-sm" id="btnAddWordRow">+ Add Word</button>
        </div>
        <div id="wordRowsList"></div>
      </div>

      <!-- Extras -->
      <div class="vtab-panel ${state.verseSubtab === 'extras' ? '' : 'hidden'}" data-vpanel="extras">
        <div class="form-grid">
          <label>Reference Label
            <input type="text" id="vRef" value="${esc(v.reference || '')}" />
          </label>
          <label>Key Concepts (comma-separated)
            <input type="text" id="vConcepts" value="${esc((v.keyConcepts || []).join(', '))}" />
          </label>
          <label>Audio URL / Path
            <input type="text" id="vAudio" value="${esc(v.audioAssetUrl || '')}" />
          </label>
          <label style="flex-direction:row;align-items:center;gap:8px;margin-top:18px">
            <input type="checkbox" id="vIsMaha" ${v.isMahavakya ? 'checked' : ''} style="width:auto" />
            Is Mahavakya (Great Statement)
          </label>
          <label class="col-span-2">Mahavakya Text
            <input type="text" id="vMahaText" class="devanagari" value="${esc(v.mahavakyaText || '')}" />
          </label>
        </div>
      </div>
    </div>
  `;

  renderWordRows(words);

  // Subtab Switching
  $('verseSubtabs').onclick = e => {
    const b = e.target.closest('[data-vtab]');
    if (!b) return;
    state.verseSubtab = b.dataset.vtab;
    el.querySelectorAll('[data-vtab]').forEach(x => x.classList.toggle('active', x === b));
    el.querySelectorAll('[data-vpanel]').forEach(p => p.classList.toggle('hidden', p.dataset.vpanel !== state.verseSubtab));
  };

  $('btnAddWordRow').onclick = () => {
    appendWordRow({ sanskritWord: '', transliteration: '', grammaticalRole: '', directMeaning: '' });
  };

  $('vBcSc').onclick = e => { e.preventDefault(); openScripture(v.scriptureId); };
  $('vBcCh').onclick = e => {
    e.preventDefault();
    const chId = findChapterId(v.scriptureId, v.chapterNumber);
    if (chId) openChapter(chId);
  };

  $('btnPrevV').onclick = () => navigateAdjacentVerse(-1);
  $('btnNextV').onclick = () => navigateAdjacentVerse(1);
  $('btnSaveNextV').onclick = () => saveAndNextVerse();
  $('btnDelV').onclick = async () => {
    if (!confirm(`Delete Verse ${v.chapterNumber}.${v.verseNumber}?`)) return;
    const chId = findChapterId(v.scriptureId, v.chapterNumber);
    await api(`/api/verses/${encodeURIComponent(v.id)}`, { method: 'DELETE' });
    await refreshTree();
    if (chId) openChapter(chId);
    toast('Verse deleted');
  };

  $('btnAiFillVerse').onclick = () => {
    $('aiPane').classList.remove('hidden');
    $('btnToggleAi').classList.add('active');
    $('aiPromptInput').value = `For the currently open verse (${v.scriptureId} ${v.chapterNumber}.${v.verseNumber}), keep the exact Sanskrit shloka unchanged and generate complete IAST transliteration, anvaya, word-by-word breakdown, English meaning & Vedantic commentary, natural Nepali (ne) translation & commentary, and natural Hindi (hi) translation & commentary.`;
    handleAiPrompt();
  };

  el.querySelectorAll('input, textarea').forEach(inp => {
    inp.addEventListener('input', () => scheduleAutoSave());
  });
}

function renderWordRows(words) {
  const list = $('wordRowsList');
  list.innerHTML = '';
  for (const w of words) appendWordRow(w);
}

function appendWordRow(w) {
  const row = document.createElement('div');
  row.className = 'word-row';
  row.innerHTML = `
    <input type="text" class="devanagari w-sa" placeholder="Sanskrit" value="${esc(w.sanskritWord || '')}" />
    <input type="text" class="w-tr" placeholder="Translit" value="${esc(w.transliteration || '')}" />
    <input type="text" class="w-gr" placeholder="Grammar" value="${esc(w.grammaticalRole || '')}" />
    <input type="text" class="w-mn" placeholder="Direct meaning" value="${esc(w.directMeaning || '')}" />
    <button class="btn btn-xs btn-ghost" title="Remove">✕</button>
  `;
  row.querySelector('button').onclick = () => { row.remove(); scheduleAutoSave(); };
  row.querySelectorAll('input').forEach(i => i.addEventListener('input', () => scheduleAutoSave()));
  $('wordRowsList').appendChild(row);
}

function readWordRows() {
  const rows = [];
  document.querySelectorAll('#wordRowsList .word-row').forEach(r => {
    const sanskritWord = r.querySelector('.w-sa').value.trim();
    const transliteration = r.querySelector('.w-tr').value.trim();
    const grammaticalRole = r.querySelector('.w-gr').value.trim();
    const directMeaning = r.querySelector('.w-mn').value.trim();
    if (sanskritWord || directMeaning) rows.push({ sanskritWord, transliteration, grammaticalRole, directMeaning });
  });
  return rows;
}

async function saveCurrentVerse(showToast = false) {
  if (state.selection?.type !== 'verse' || !$('vSanskrit')) return;
  const v = state.activeRecord;
  setSaveStatus('Saving...');
  try {
    const enMeaning = $('vEnMeaning').value.trim();
    const enComm = $('vEnComm').value.trim();
    const enQ = $('vEnQ').value.trim();
    const neMeaning = $('vNeMeaning').value.trim();
    const neComm = $('vNeComm').value.trim();
    const neQ = $('vNeQ').value.trim();
    const hiMeaning = $('vHiMeaning').value.trim();
    const hiComm = $('vHiComm').value.trim();
    const hiQ = $('vHiQ').value.trim();

    const translations = { ...(v.translations || {}) };
    if (enMeaning || enComm || enQ) translations.en = { ...(translations.en || {}), meaning: enMeaning, commentary: enComm, contemplation: enQ, reviewStatus: 'reviewed' };
    if (neMeaning || neComm || neQ) translations.ne = { ...(translations.ne || {}), meaning: neMeaning, commentary: neComm, contemplation: neQ, reviewStatus: 'reviewed' };
    if (hiMeaning || hiComm || hiQ) translations.hi = { ...(translations.hi || {}), meaning: hiMeaning, commentary: hiComm, contemplation: hiQ, reviewStatus: 'reviewed' };

    const saved = await api('/api/verses', {
      method: 'POST',
      body: JSON.stringify({
        id: v.id,
        scriptureId: v.scriptureId,
        chapterNumber: v.chapterNumber,
        verseNumber: v.verseNumber,
        reference: $('vRef').value,
        sanskritVerse: $('vSanskrit').value,
        transliteration: $('vTranslit').value,
        anvaya: $('vAnvaya').value,
        wordBreakdown: readWordRows(),
        asItIsMeaning: enMeaning,
        vedanticExplanation: enComm,
        contemplationQuestion: enQ,
        keyConcepts: $('vConcepts').value,
        audioAssetUrl: $('vAudio').value,
        isMahavakya: $('vIsMaha').checked,
        mahavakyaText: $('vMahaText').value,
        translations,
      }),
    });
    state.activeRecord = saved;
    await refreshTree();
    setSaveStatus('Saved locally ✓');
    if (showToast) toast('Verse saved!', 'ok');
  } catch (err) {
    setSaveStatus('Save error');
    toast(err.message, 'err');
  }
}

function getChapterVersesList(scriptureId, chapterNumber) {
  for (const cat of state.tree?.categories || []) {
    for (const sc of cat.scriptures) {
      if (sc.id === scriptureId) {
        const ch = sc.chapters.find(c => c.chapterNumber === chapterNumber);
        return ch ? ch.verses : [];
      }
    }
  }
  return [];
}

function findChapterId(scriptureId, chapterNumber) {
  for (const cat of state.tree?.categories || []) {
    for (const sc of cat.scriptures) {
      if (sc.id === scriptureId) {
        return sc.chapters.find(c => c.chapterNumber === chapterNumber)?.id || null;
      }
    }
  }
  return null;
}

async function navigateAdjacentVerse(delta) {
  if (state.selection?.type !== 'verse') return;
  await saveCurrentVerse(false);
  const list = getChapterVersesList(state.selection.scriptureId, state.selection.chapterNumber);
  const idx = list.findIndex(v => v.id === state.selection.id);
  const target = list[idx + delta];
  if (target) await openVerse(target.id);
  else toast(delta > 0 ? 'End of chapter' : 'Start of chapter');
}

async function saveAndNextVerse() {
  if (state.selection?.type !== 'verse') return;
  await saveCurrentVerse(false);
  const list = getChapterVersesList(state.selection.scriptureId, state.selection.chapterNumber);
  const idx = list.findIndex(v => v.id === state.selection.id);
  if (list[idx + 1]) {
    await openVerse(list[idx + 1].id);
  } else {
    await quickAddVerse(state.selection.scriptureId, state.selection.chapterNumber);
  }
}

function scheduleAutoSave() {
  setSaveStatus('Unsaved changes...');
  clearTimeout(state.autoSaveTimer);
  state.autoSaveTimer = setTimeout(() => triggerActiveSave(false), 650);
}

function triggerActiveSave(showToast = true) {
  clearTimeout(state.autoSaveTimer);
  if (state.selection?.type === 'scripture') return saveCurrentScripture(showToast);
  if (state.selection?.type === 'chapter') return saveCurrentChapter(showToast);
  if (state.selection?.type === 'verse') return saveCurrentVerse(showToast);
  if (state.selection?.type === 'reading_block') return saveCurrentReadingBlock(showToast);
  if (state.selection?.type === 'vidhi_step') return saveCurrentVidhiStep(showToast);
}

// ---- Bulk Paste & CSV Import Modals ----
function openBulkPasteModal(ch) {
  openModal(`Bulk Paste Shlokas — ${ch.scriptureId} Ch ${ch.chapterNumber}`, `
    <p class="muted" style="margin-top:0">Paste multiple Sanskrit shlokas separated by a blank line (or <code>॥1॥</code>). Each block becomes a numbered verse instantly.</p>
    <textarea id="bulkPasteText" class="devanagari" rows="12" placeholder="श्लोक १...&#10;&#10;श्लोक २...&#10;&#10;श्लोक ३..."></textarea>
    <div style="display:flex;justify-content:flex-end;gap:8px;margin-top:12px">
      <button class="btn" onclick="closeModal()">Cancel</button>
      <button class="btn btn-primary" id="btnRunBulkPaste">Create Verses Now</button>
    </div>
  `);
  $('btnRunBulkPaste').onclick = async () => {
    try {
      const res = await api('/api/verses/bulk-paste', {
        method: 'POST',
        body: JSON.stringify({
          scriptureId: ch.scriptureId,
          chapterNumber: ch.chapterNumber,
          rawText: $('bulkPasteText').value,
        }),
      });
      closeModal();
      await refreshTree();
      await openChapter(ch.id);
      toast(`Created ${res.count} verses!`, 'ok');
    } catch (err) { toast(err.message, 'err'); }
  };
}

function openCsvImportModal(scriptureId) {
  openModal(`Import Excel / CSV into ${scriptureId}`, `
    <p class="muted" style="margin-top:0">Export CSV first to see the exact column names, edit in Microsoft Excel or Google Sheets, and drop the saved <code>.csv</code> file below.</p>
    <input type="file" id="csvFileInput" accept=".csv,text/csv" />
    <div style="display:flex;justify-content:flex-end;gap:8px;margin-top:14px">
      <button class="btn" onclick="closeModal()">Cancel</button>
      <button class="btn btn-primary" id="btnRunCsvImport">Import Verses</button>
    </div>
  `);
  $('btnRunCsvImport').onclick = async () => {
    const file = $('csvFileInput').files?.[0];
    if (!file) return toast('Choose a .csv file first', 'err');
    try {
      const csvText = await file.text();
      const res = await api('/api/csv/import', {
        method: 'POST',
        body: JSON.stringify({ scriptureId, csvText }),
      });
      closeModal();
      await refreshTree();
      await openScripture(scriptureId);
      toast(`Imported ${res.imported} verses from CSV!`, 'ok');
    } catch (err) { toast(err.message, 'err'); }
  };
}

// ---- Generic Collections (Dictionary, Concepts, FAQs, Canon) ----
const GENERIC_SCHEMAS = {
  dictionary: [
    ['sanskritWord', 'Sanskrit Word *', 'dev'],
    ['transliteration', 'Transliteration *', 'text'],
    ['grammaticalCategory', 'Grammar / Category', 'text'],
    ['category', 'Topic Category', 'text'],
    ['rootAndBreakdown', 'Root & Breakdown', 'text'],
    ['literalMeaning', 'Literal Meaning', 'textarea'],
    ['vedanticMeaning', 'Vedantic Meaning', 'textarea'],
    ['classicalAnalogy', 'Classical Analogy', 'textarea'],
  ],
  concepts: [
    ['titleEnglish', 'English Title *', 'text'],
    ['titleSanskrit', 'Sanskrit Title', 'dev'],
    ['subtitle', 'Subtitle', 'text'],
    ['coreDefinition', 'Core Definition *', 'textarea'],
    ['analogy', 'Analogy', 'textarea'],
    ['deepExplanation', 'Deep Explanation', 'textarea'],
    ['practicalInsight', 'Practical Insight', 'textarea'],
  ],
  faqs: [
    ['category', 'Category', 'text'],
    ['scriptureReference', 'Scripture Reference', 'text'],
    ['questionEnglish', 'Question (English) *', 'textarea'],
    ['quickAnswerEnglish', 'Answer (English) *', 'textarea'],
    ['questionNepali', 'प्रश्न (Nepali)', 'devarea'],
    ['quickAnswerNepali', 'उत्तर (Nepali)', 'devarea'],
    ['questionHindi', 'प्रश्न (Hindi)', 'devarea'],
    ['quickAnswerHindi', 'उत्तर (Hindi)', 'devarea'],
  ],
  canon: [
    ['number', 'Canon Number *', 'number'],
    ['nameEnglish', 'English Name *', 'text'],
    ['nameSanskrit', 'Sanskrit Name *', 'dev'],
    ['veda', 'Veda *', 'text'],
    ['availableScriptureId', 'Linked Scripture ID (optional)', 'text'],
    ['briefTheme', 'Brief Theme', 'textarea'],
  ],
};

async function loadGenericList(collection) {
  const { items } = await api(`/api/collection/${collection}`);
  state.genericItems = items;
  renderGenericSidebar();
}

function renderGenericSidebar() {
  const col = state.tab;
  const filter = $('treeFilter').value.trim().toLowerCase();
  const rows = state.genericItems.filter(it => !filter || JSON.stringify(it).toLowerCase().includes(filter));
  const labelOf = it => it.sanskritWord ? `${it.sanskritWord} (${it.transliteration || ''})`
    : it.titleEnglish || it.questionEnglish || `${it.number}. ${it.nameEnglish}`;

  $('sidebarBody').innerHTML = `
    <div style="padding:4px 4px 8px">
      <button class="btn btn-sm btn-primary btn-block" id="btnNewGeneric">+ New ${col.slice(0, -1).toUpperCase()}</button>
    </div>
    ${rows.map(it => `
      <div class="tree-row ${state.selection?.id === it.id ? 'selected' : ''}" data-gen-id="${esc(it.id)}">
        <span class="tree-label">${esc(labelOf(it))}</span>
      </div>
    `).join('')}
  `;
  $('btnNewGeneric').onclick = () => openGenericEditor(col, null);
  $('sidebarBody').querySelectorAll('[data-gen-id]').forEach(row => {
    row.onclick = () => {
      const item = state.genericItems.find(x => x.id === row.dataset.genId);
      openGenericEditor(col, item);
    };
  });
}

function openGenericEditor(collection, item) {
  state.selection = { type: 'generic', collection, id: item?.id || 'new' };
  renderGenericSidebar();
  $('emptyState').classList.add('hidden');
  const el = $('editorContent');
  el.classList.remove('hidden');

  const fields = GENERIC_SCHEMAS[collection];
  el.innerHTML = `
    <div class="card">
      <div class="editor-header">
        <h2 class="editor-title">${item ? 'Edit' : 'New'} ${esc(collection)}</h2>
        <div class="editor-actions">
          ${item ? `<button class="btn btn-danger" id="btnDelGen">Delete</button>` : ''}
          <button class="btn btn-ok" id="btnSaveGen">Save</button>
        </div>
      </div>
      <div class="form-grid">
        ${fields.map(([key, label, kind]) => {
          const val = item?.[key] ?? '';
          if (kind === 'textarea' || kind === 'devarea') {
            return `<label class="col-span-2">${label}<textarea data-gkey="${key}" rows="3" class="${kind === 'devarea' ? 'devanagari' : ''}">${esc(val)}</textarea></label>`;
          }
          return `<label>${label}<input type="${kind === 'number' ? 'number' : 'text'}" data-gkey="${key}" class="${kind === 'dev' ? 'devanagari' : ''}" value="${esc(val)}" /></label>`;
        }).join('')}
      </div>
    </div>
  `;

  $('btnSaveGen').onclick = async () => {
    const payload = item ? { id: item.id } : {};
    el.querySelectorAll('[data-gkey]').forEach(inp => {
      payload[inp.dataset.gkey] = inp.type === 'number' ? Number(inp.value) : inp.value;
    });
    try {
      const saved = await api(`/api/collection/${collection}`, { method: 'POST', body: JSON.stringify(payload) });
      await loadGenericList(collection);
      await refreshTree();
      openGenericEditor(collection, saved);
      toast('Saved!', 'ok');
    } catch (err) { toast(err.message, 'err'); }
  };

  if (item) {
    $('btnDelGen').onclick = async () => {
      if (!confirm('Delete this item?')) return;
      await api(`/api/collection/${collection}/${encodeURIComponent(item.id)}`, { method: 'DELETE' });
      await loadGenericList(collection);
      await refreshTree();
      $('editorContent').classList.add('hidden');
      $('emptyState').classList.remove('hidden');
      toast('Deleted');
    };
  }
}

// ---- Global Search Results ----
function renderSearchResults(results) {
  const box = $('searchDropdown');
  if (!results.length) {
    box.innerHTML = '<div class="search-item muted">No matching items found.</div>';
    box.classList.remove('hidden');
    return;
  }
  box.innerHTML = results.map(r => `
    <div class="search-item" data-stype="${esc(r.type)}" data-sid="${esc(r.id)}">
      <div class="search-item-title">
        <span>${esc(r.title)}</span>
        <span class="tree-badge">${esc(r.type)}</span>
      </div>
      <div class="search-item-sub">${esc(r.subtitle)}</div>
    </div>
  `).join('');
  box.classList.remove('hidden');

  box.onclick = async e => {
    const item = e.target.closest('.search-item[data-stype]');
    if (!item) return;
    box.classList.add('hidden');
    const t = item.dataset.stype, id = item.dataset.sid;
    if (t === 'scripture') { switchTab('scriptures'); await openScripture(id); }
    else if (t === 'chapter') { switchTab('scriptures'); await openChapter(id); }
    else if (t === 'verse') { switchTab('scriptures'); await openVerse(id); }
    else if (t === 'reading_block') { switchTab('scriptures'); await openReadingBlock(id); }
    else if (t === 'vidhi_step') { switchTab('scriptures'); await openVidhiStep(id); }
    else {
      switchTab(t);
      await loadGenericList(t);
      const found = state.genericItems.find(x => x.id === id);
      if (found) openGenericEditor(t, found);
    }
  };
}

function switchTab(tab) {
  state.tab = tab;
  document.querySelectorAll('.nav-tab').forEach(b => b.classList.toggle('active', b.dataset.tab === tab));
  $('scriptureTreeBtns').classList.toggle('hidden', tab !== 'scriptures');
}

// ---- AI Assistant Controller ----
async function refreshAiStatus() {
  try {
    state.aiStatus = await api('/api/ai/status');
    const dot = $('aiStatusDot');
    dot.className = `ai-status-dot ${state.aiStatus.configured ? 'ok' : 'err'}`;
    dot.title = state.aiStatus.configured ? `Connected (${state.aiStatus.model})` : 'API Key needed — click Settings';
  } catch {}
}

function updateAiContext() {
  const chip = $('aiContextChip');
  if (!state.selection) chip.textContent = 'Context: Whole Library';
  else if (state.selection.type === 'verse') chip.textContent = `Context: Verse ${state.selection.scriptureId} ${state.selection.chapterNumber}.${state.activeRecord?.verseNumber || ''}`;
  else if (state.selection.type === 'chapter') chip.textContent = `Context: ${state.selection.scriptureId} Chapter ${state.selection.chapterNumber}`;
  else if (state.selection.type === 'scripture') chip.textContent = `Context: Scripture "${state.activeRecord?.titleEnglish || state.selection.id}"`;
  else chip.textContent = `Context: ${state.selection.type}`;
  updateQuickChips();
}

function updateQuickChips() {
  const chips = [];
  if (state.selection?.type === 'verse') {
    chips.push(['Translate to NE & HI', 'Translate the currently open verse into natural Nepali (ne) and Hindi (hi) with commentary and word-by-word breakdown.']);
    chips.push(['Simplify Commentary', 'Refine the English, Nepali, and Hindi Vedantic commentary of the current verse so it is warm, clear, and deeply insightful.']);
  } else if (state.selection?.type === 'chapter') {
    chips.push(['Add 5 Verses to Ch', `Generate the next 5 foundational verses for this chapter (${state.selection.scriptureId} Ch ${state.selection.chapterNumber}) with Sanskrit, transliteration, word-by-word, EN/NE/HI translations.`]);
  } else if (state.selection?.type === 'scripture') {
    chips.push(['Generate 5 FAQs', `Generate 5 helpful FAQs in English, Nepali, and Hindi for ${state.activeRecord?.titleEnglish}.`]);
    chips.push(['Generate 3 Concepts', `Generate 3 core Vedantic concepts taught in ${state.activeRecord?.titleEnglish}.`]);
  }
  chips.push(['Create Swasthani Brata Katha', 'Create category Puranas & Vrata Katha, create scripture Swasthani Brata Katha with its chapter outline and sample verses, and prepare a multi-chapter generation plan.']);

  $('aiQuickChips').innerHTML = chips.map(([label, prompt]) =>
    `<button class="chip" data-chip-prompt="${esc(prompt)}">${esc(label)}</button>`
  ).join('');
  $('aiQuickChips').querySelectorAll('[data-chip-prompt]').forEach(btn => {
    btn.onclick = () => { $('aiPromptInput').value = btn.dataset.chipPrompt; $('aiPromptInput').focus(); };
  });
}

async function handleAiPrompt() {
  const prompt = $('aiPromptInput').value.trim();
  if (!prompt) return toast('Type an instruction for the AI first.', 'err');

  const btn = $('btnAiSend');
  btn.disabled = true;
  btn.textContent = '⏳ Thinking & generating structured data...';
  $('aiOutput').innerHTML = '<div class="muted">Calling Gemini AI and validating schema...</div>';

  try {
    const res = await api('/api/ai/prompt', {
      method: 'POST',
      body: JSON.stringify({
        prompt,
        selection: state.selection || {},
      }),
    });
    state.aiPending = res;
    renderAiPreview(res);
  } catch (err) {
    $('aiOutput').innerHTML = `<div class="ai-accuracy-note" style="background:var(--danger-soft);color:var(--danger);border-color:#fca5a5">${esc(err.message)}</div>`;
  } finally {
    btn.disabled = false;
    btn.textContent = '✦ Run AI Command';
  }
}

async function handleAiSourceImport() {
  const scriptureId = $('aiSourceScripture').value;
  const chapterNumber = Number($('aiSourceChapter').value) || 1;
  const startVerseNumber = Number($('aiSourceStartVerse').value) || 1;
  const sourceText = $('aiSourceText').value.trim();
  const instruction = $('aiSourceInstruction').value.trim();
  if (!sourceText) return toast('Paste authentic shlokas first.', 'err');

  const btn = $('btnAiParseSource');
  btn.disabled = true;
  btn.textContent = '⏳ Parsing authentic shlokas & generating translations...';
  $('aiOutput').innerHTML = '<div class="muted">Processing your authentic text chunk-by-chunk...</div>';

  try {
    const res = await api('/api/ai/source-import', {
      method: 'POST',
      body: JSON.stringify({ scriptureId, chapterNumber, startVerseNumber, sourceText, instruction }),
    });
    state.aiPending = res;
    renderAiPreview(res);
  } catch (err) {
    $('aiOutput').innerHTML = `<div class="ai-accuracy-note" style="background:var(--danger-soft);color:var(--danger);border-color:#fca5a5">${esc(err.message)}</div>`;
  } finally {
    btn.disabled = false;
    btn.textContent = '✦ Parse & Auto-Fill Verses';
  }
}

function renderAiPreview(res) {
  const cs = res.changeset || {};
  const pills = [];
  for (const [k, arr] of Object.entries(cs)) {
    if (Array.isArray(arr) && arr.length) pills.push(`<span class="pill">+${arr.length} ${k}</span>`);
  }
  const hasChanges = pills.length > 0;
  const previewRows = [];
  for (const s of cs.scriptures || []) previewRows.push(`<div class="ai-preview-item"><strong>📖 Scripture:</strong> ${esc(s.titleEnglish)} (${esc(s.titleSanskrit)})</div>`);
  for (const ch of cs.chapters || []) previewRows.push(`<div class="ai-preview-item"><strong>📄 Ch ${ch.chapterNumber}:</strong> ${esc(ch.titleEnglish)}</div>`);
  for (const v of (cs.verses || []).slice(0, 15)) {
    previewRows.push(`<div class="ai-preview-item"><strong>Verse ${v.chapterNumber}.${v.verseNumber}:</strong> <span class="devanagari">${esc((v.sanskritVerse || '').slice(0, 70))}</span><br/><span class="muted">${esc((v.asItIsMeaning || '').slice(0, 90))}</span></div>`);
  }
  for (const b of (cs.reading_blocks || []).slice(0, 15)) {
    previewRows.push(`<div class="ai-preview-item"><strong>Block ${b.chapterNumber}.${b.blockNumber} (${esc(b.blockType || 'PROSE')}):</strong> <span class="devanagari">${esc((b.primaryText || b.contentTranslations?.ne || '').slice(0, 90))}</span></div>`);
  }
  if ((cs.verses || []).length > 15) previewRows.push(`<div class="ai-preview-item muted">...and ${cs.verses.length - 15} more verses</div>`);
  for (const f of cs.faqs || []) previewRows.push(`<div class="ai-preview-item"><strong>FAQ:</strong> ${esc(f.questionEnglish)}</div>`);
  for (const c of cs.concepts || []) previewRows.push(`<div class="ai-preview-item"><strong>Concept:</strong> ${esc(c.titleEnglish)}</div>`);
  for (const d of cs.dictionary || []) previewRows.push(`<div class="ai-preview-item"><strong>Word:</strong> ${esc(d.sanskritWord)} (${esc(d.transliteration)})</div>`);

  const multi = res.suggestedMultiChapterJob;

  $('aiOutput').innerHTML = `
    <div class="ai-preview-card">
      <div style="font-weight:600;margin-bottom:4px">${esc(res.reply)}</div>
      ${res.accuracyNote ? `<div class="ai-accuracy-note">⚠ ${esc(res.accuracyNote)}</div>` : ''}
      <div class="ai-counts">${pills.join('') || '<span class="muted">No database mutations proposed.</span>'}</div>
      ${previewRows.length ? `<div class="ai-preview-list">${previewRows.join('')}</div>` : ''}
      ${hasChanges ? `
        <div style="display:flex;gap:6px;margin-top:8px">
          <button class="btn btn-ok" style="flex:1;justify-content:center" id="btnApplyAi">✓ Apply to Studio</button>
          <button class="btn" id="btnDiscardAi">Discard</button>
        </div>
      ` : ''}
      ${multi ? `
        <div style="margin-top:10px;padding-top:10px;border-top:1px dashed #c4b5fd">
          <div style="font-size:12px;font-weight:700;color:var(--ai);margin-bottom:5px">⚡ Full Book Auto-Generator Ready</div>
          <p class="muted" style="margin:0 0 6px">Apply the outline first, then auto-generate all chapters of <strong>${esc(multi.scriptureTitle || multi.scriptureId)}</strong> cleanly one-by-one without timeouts.</p>
          <label style="margin-bottom:6px">Verses per chapter:
            <input type="number" id="multiJobVpc" value="${multi.versesPerChapter || 5}" min="1" max="15" />
          </label>
          <button class="btn btn-ai solid btn-block" id="btnStartMultiJob">⚡ Apply Outline &amp; Generate All Chapters</button>
        </div>
      ` : ''}
    </div>
  `;

  if (hasChanges) {
    $('btnApplyAi').onclick = async () => {
      await applyPendingChangeset();
    };
    $('btnDiscardAi').onclick = () => {
      state.aiPending = null;
      $('aiOutput').innerHTML = '<div class="muted">Discarded.</div>';
    };
  }
  if (multi) {
    $('btnStartMultiJob').onclick = async () => {
      const vpc = Number($('multiJobVpc').value) || 5;
      await applyPendingChangeset(true);
      await startBackgroundJob({
        type: 'generate_chapters',
        scriptureId: multi.scriptureId,
        versesPerChapter: vpc,
      });
    };
  }
}

async function applyPendingChangeset(keepOutput = false) {
  if (!state.aiPending?.changeset) return;
  try {
    const cs = state.aiPending.changeset;
    const res = await api('/api/ai/apply', {
      method: 'POST',
      body: JSON.stringify({ changeset: cs, label: 'ai_assistant' }),
    });
    await refreshTree();
    // Auto-open the created/updated item for instant feedback!
    if (cs.scriptures?.length) await openScripture(cs.scriptures[0].id);
    else if (cs.verses?.length && state.selection?.type === 'verse') await openVerse(state.selection.id);
    else if (cs.verses?.length) await openVerse(cs.verses[0].id);

    const total = Object.values(res.applied).reduce((a, b) => a + b, 0);
    toast(`Applied ${total} item(s) to Studio! (Undo available)`, 'ok');
    if (!keepOutput) {
      state.aiPending = null;
      $('aiOutput').innerHTML = `<div class="muted" style="color:var(--ok)">✓ Applied ${total} item(s) safely. You can click Undo anytime.</div>`;
    }
  } catch (err) {
    toast(err.message, 'err');
  }
}

function openAiBookJobModal(sc) {
  openModal(`AI Chapter-by-Chapter Generator — ${sc.titleEnglish}`, `
    <p class="muted" style="margin-top:0">Generates or translates chapters one-by-one safely without timeouts. Everything goes to a Preview first before saving.</p>
    <div class="form-grid">
      <label>Action
        <select id="jobTypeSel">
          <option value="generate_chapters">Generate Shlokas &amp; 3-Language Translations for Chapters</option>
          <option value="translate_chapters">Translate Existing Shlokas to English / Nepali / Hindi</option>
        </select>
      </label>
      <label>Verses Per Chapter (for generate mode)
        <input type="number" id="jobVpc" value="5" min="1" max="15" />
      </label>
      <label class="col-span-2">Extra Instruction (optional)
        <input type="text" id="jobInst" placeholder="e.g. Write clear, devotional Nepali & Hindi meanings" />
      </label>
    </div>
    <div style="display:flex;justify-content:flex-end;gap:8px;margin-top:14px">
      <button class="btn" onclick="closeModal()">Cancel</button>
      <button class="btn btn-ai solid" id="btnLaunchBookJob">⚡ Start Chapter-by-Chapter Job</button>
    </div>
  `);
  $('btnLaunchBookJob').onclick = async () => {
    closeModal();
    $('aiPane').classList.remove('hidden');
    $('btnToggleAi').classList.add('active');
    await startBackgroundJob({
      type: $('jobTypeSel').value,
      scriptureId: sc.id,
      versesPerChapter: Number($('jobVpc').value) || 5,
      instruction: $('jobInst').value.trim(),
    });
  };
}

async function startBackgroundJob(payload) {
  try {
    const job = await api('/api/ai/jobs', { method: 'POST', body: JSON.stringify(payload) });
    state.activeJobId = job.id;
    $('aiJobBox').classList.remove('hidden');
    pollJob(job.id);
  } catch (err) { toast(err.message, 'err'); }
}

function pollJob(jobId) {
  clearInterval(state.jobTimer);
  const update = async () => {
    try {
      const job = await api(`/api/ai/jobs/${jobId}`);
      const pct = job.totalSteps ? Math.round((job.completedSteps / job.totalSteps) * 100) : 0;
      $('aiJobTitle').textContent = `${job.scriptureTitle} (${job.completedSteps}/${job.totalSteps} ch)`;
      $('aiJobBar').style.width = `${pct}%`;
      $('aiJobStatus').textContent = `${job.currentLabel} • ${job.versesGenerated} verses ready`;
      $('aiJobLogs').innerHTML = job.logs.slice(-8).map(l => `<div>${esc(l)}</div>`).join('');

      if (job.status !== 'running') {
        clearInterval(state.jobTimer);
        state.activeJobId = null;
        if (job.status === 'completed' || job.versesGenerated > 0) {
          state.aiPending = job.result;
          renderAiPreview(job.result);
          toast(`AI job finished: ${job.versesGenerated} verses ready to apply!`, 'ok');
        } else if (job.error) {
          toast(job.error, 'err');
        }
      }
    } catch { clearInterval(state.jobTimer); }
  };
  update();
  state.jobTimer = setInterval(update, 1800);
}

async function handleCancelJob() {
  if (!state.activeJobId) return;
  await api(`/api/ai/jobs/${state.activeJobId}/cancel`, { method: 'POST' });
  toast('Stopping AI job...');
}

function openAiSettingsModal() {
  const st = state.aiStatus || { model: 'gemini-3.5-flash-lite', models: [] };
  openModal('AI Assistant Settings', `
    <div class="form-grid">
      <label class="col-span-2">Gemini Model
        <select id="setAiModel">
          ${(st.models || []).map(m => `<option value="${esc(m.id)}" ${m.id === st.model ? 'selected' : ''}>${esc(m.label)}</option>`).join('')}
        </select>
      </label>
      <label class="col-span-2">Gemini API Key ${st.firebasePoolSize ? `(Auto-connected to your ${st.firebasePoolSize}-key AtmaDeepa Firebase pool ✓ — leave blank to use pool)` : st.hasEnvKey ? '(Detected from Windows GEMINI_API_KEY ✓ — leave blank to use system key)' : '(Required)'}
        <input type="password" id="setAiKey" placeholder="Optional override: AIza..." />
      </label>
    </div>
    <div style="display:flex;justify-content:flex-end;gap:8px;margin-top:14px">
      <button class="btn" onclick="closeModal()">Close</button>
      <button class="btn btn-primary" id="btnSaveAiSet">Save Settings</button>
    </div>
  `);
  $('btnSaveAiSet').onclick = async () => {
    try {
      const payload = { model: $('setAiModel').value };
      if ($('setAiKey').value.trim()) payload.apiKey = $('setAiKey').value.trim();
      state.aiStatus = await api('/api/ai/config', { method: 'POST', body: JSON.stringify(payload) });
      await refreshAiStatus();
      closeModal();
      toast('AI Settings saved!', 'ok');
    } catch (err) { toast(err.message, 'err'); }
  };
}

// ---- Undo & Health Audit ----
async function handleUndo() {
  try {
    const { backups } = await api('/api/backups');
    if (!backups.length) return toast('No backup snapshot to undo yet.');
    if (!confirm(`Restore workspace to previous backup (${backups[0].name})?`)) return;
    await api('/api/undo', { method: 'POST', body: JSON.stringify({ name: backups[0].name }) });
    await refreshTree();
    $('editorContent').classList.add('hidden');
    $('emptyState').classList.remove('hidden');
    state.selection = null;
    toast('Restored previous snapshot!', 'ok');
  } catch (err) { toast(err.message, 'err'); }
}

async function openAuditModal() {
  const report = await api('/api/audit');
  openModal('Scripture Health Check', `
    <div style="display:flex;gap:10px;margin-bottom:12px">
      <span class="pill" style="background:${report.errorCount ? 'var(--danger-soft)' : 'var(--ok-soft)'};color:${report.errorCount ? 'var(--danger)' : 'var(--ok)'}">Errors: ${report.errorCount}</span>
      <span class="pill" style="background:var(--warn-soft);color:var(--warn)">Warnings: ${report.warningCount}</span>
    </div>
    ${report.errors.length ? `<h4>Errors (Must fix before publish)</h4><div class="ai-preview-list">${report.errors.map(e => `<div class="ai-preview-item" style="display:flex;justify-content:space-between;align-items:center"><span>${esc(e.message)}</span><button class="btn btn-xs" data-jump-type="${esc(e.type)}" data-jump-id="${esc(e.id)}">Open</button></div>`).join('')}</div>` : '<p style="color:var(--ok);font-weight:600">✓ Zero blocking errors! Your scripture database is structurally clean.</p>'}
    ${report.warnings.length ? `<h4>Warnings (Optional refinements — showing first 50)</h4><div class="ai-preview-list">${report.warnings.slice(0, 50).map(w => `<div class="ai-preview-item" style="display:flex;justify-content:space-between;align-items:center"><span>${esc(w.message)}</span><button class="btn btn-xs" data-jump-type="${esc(w.type)}" data-jump-id="${esc(w.id)}">Open</button></div>`).join('')}</div>` : ''}
  `);
  $('modalBody').querySelectorAll('[data-jump-id]').forEach(btn => {
    btn.onclick = async () => {
      closeModal();
      const t = btn.dataset.jumpType, id = btn.dataset.jumpId;
      if (t === 'scripture') await openScripture(id);
      else if (t === 'chapter') await openChapter(id);
      else if (t === 'verse') await openVerse(id);
      else if (t === 'reading_block') await openReadingBlock(id);
      else if (t === 'vidhi_step') await openVidhiStep(id);
    };
  });
}

// ---- Sync & Publish Dialog ----
async function openSyncModal() {
  openModal('☁ Cloud Sync & Publish to App', '<div class="muted">Connecting to Firebase project atmadipa-1b2a1...</div>');
  try {
    const st = await api('/api/cloud/status');
    const cols = ['scriptures', 'chapters', 'verses', 'reading_blocks', 'vidhi_steps', 'dictionary', 'concepts', 'faqs', 'canon'];
    $('modalBody').innerHTML = `
      <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:10px">
        <div>
          <strong>Firebase Project:</strong> <code>${esc(st.projectId)}</code>
          &nbsp;•&nbsp;
          ${st.connected ? '<span style="color:var(--ok);font-weight:700">● Connected</span>' : `<span style="color:var(--danger)">● Offline (${esc(st.error)})</span>`}
        </div>
        <div class="muted">Live Release: <strong>${esc(st.latestRelease?.version || 'None')}</strong></div>
      </div>

      <table class="data-table">
        <thead><tr><th>Collection</th><th>Your PC Studio</th><th>Live Firebase Cloud</th><th>Latest Release (${esc(st.latestRelease?.version || '-')})</th></tr></thead>
        <tbody>
          ${cols.map(c => `
            <tr>
              <td><strong>${c}</strong></td>
              <td>${st.localCounts?.[c] ?? 0}</td>
              <td>${st.cloudCounts ? st.cloudCounts[c] : '—'}</td>
              <td>${st.latestRelease?.counts?.[c] ?? '—'}</td>
            </tr>
          `).join('')}
        </tbody>
      </table>

      <div class="sync-grid">
        <div class="sync-card">
          <h4>1. Build Free App Bundle (Recommended)</h4>
          <p>Packs all scriptures into 1 compressed file (<code>cloud_data/content/ui_fixture.json.gz</code>${st.bundle ? ` — currently ${st.bundle.sizeMB} MB` : ''}). <strong>Uses 0 Firebase writes!</strong></p>
          <button class="btn btn-ok" id="btnBuildBundle">📦 Build Compressed Bundle Now</button>
        </div>

        <div class="sync-card">
          <h4>2. Smart Sync Changes to Firebase</h4>
          <p>Only writes <strong>changed/new</strong> docs to save free quota. Pending changes: <strong>${st.delta.toWrite} writes, ${st.delta.toDelete} deletes</strong> (${st.delta.unchanged} unchanged).</p>
          <button class="btn btn-primary" id="btnPushDelta" ${st.connected ? '' : 'disabled'}>⬆ Sync Changes to Firestore</button>
        </div>

        <div class="sync-card">
          <h4>3. Publish Live App Release</h4>
          <p>Updates <code>content_releases/latest</code> + refreshes the compressed bundle so mobile apps see a new version.</p>
          <div class="form-row-2">
            <input type="text" id="pubVersion" value="${esc(st.suggestedNextVersion)}" placeholder="1.0.6" />
            <input type="text" id="pubNotes" placeholder="Release notes..." />
          </div>
          <button class="btn btn-primary" id="btnPublishRel" ${st.connected ? '' : 'disabled'}>🚀 Publish Release</button>
        </div>

        <div class="sync-card">
          <h4>4. Pull from Live Firebase</h4>
          <p>Bring your latest Nepali/Hindi translations or edits from live Firestore into this PC Studio (auto-creates a backup first).</p>
          <div style="display:flex;gap:6px">
            <button class="btn" id="btnPullMerge" style="flex:1" ${st.connected ? '' : 'disabled'}>⬇ Smart Merge</button>
            <button class="btn" id="btnPullReplace" style="flex:1" ${st.connected ? '' : 'disabled'}>⬇ Replace Local</button>
          </div>
        </div>
      </div>
      <div id="syncOpLog" style="margin-top:12px;font-size:12.5px"></div>
    `;

    const logEl = $('syncOpLog');
    const runOp = async (btn, fn) => {
      btn.disabled = true;
      logEl.innerHTML = '<span class="muted">Working... please wait...</span>';
      try {
        const msg = await fn();
        logEl.innerHTML = `<span style="color:var(--ok);font-weight:600">✓ ${esc(msg)}</span>`;
        toast(msg, 'ok');
      } catch (err) {
        logEl.innerHTML = `<span style="color:var(--danger);font-weight:600">✕ ${esc(err.message)}</span>`;
        toast(err.message, 'err');
      } finally {
        btn.disabled = false;
      }
    };

    $('btnBuildBundle').onclick = () => runOp($('btnBuildBundle'), async () => {
      const r = await api('/api/cloud/export-bundle', { method: 'POST' });
      return `Built ui_fixture.json.gz (${r.gzipMB} MB from ${r.rawMB} MB raw, ${r.counts.verses} verses)!`;
    });

    $('btnPushDelta').onclick = () => runOp($('btnPushDelta'), async () => {
      const r = await api('/api/cloud/push-delta', { method: 'POST' });
      return `Synced to Firebase: ${r.written} written, ${r.deleted} deleted, ${r.unchanged} skipped (quota saved!).`;
    });

    $('btnPublishRel').onclick = () => runOp($('btnPublishRel'), async () => {
      const version = $('pubVersion').value.trim();
      const releaseNotes = $('pubNotes').value.trim();
      if (!confirm(`Publish live release v${version} to AtmaDeepa mobile apps?`)) throw new Error('Cancelled.');
      const r = await api('/api/cloud/publish-release', { method: 'POST', body: JSON.stringify({ version, releaseNotes }) });
      return `Published live release v${r.version} (${r.counts.scriptures} scriptures, ${r.counts.verses} verses)!`;
    });

    $('btnPullMerge').onclick = () => runOp($('btnPullMerge'), async () => {
      const r = await api('/api/cloud/pull', { method: 'POST', body: JSON.stringify({ mode: 'merge' }) });
      await refreshTree();
      return `Merged live Firebase data (${r.pulledCounts.scriptures} scriptures, ${r.pulledCounts.verses} verses) into your local Studio!`;
    });

    $('btnPullReplace').onclick = () => runOp($('btnPullReplace'), async () => {
      if (!confirm('Replace local Studio workspace with live Firebase collections? (Backup created automatically)')) throw new Error('Cancelled.');
      const r = await api('/api/cloud/pull', { method: 'POST', body: JSON.stringify({ mode: 'replace' }) });
      await refreshTree();
      return `Replaced local workspace from live Firebase (${r.pulledCounts.verses} verses).`;
    });
  } catch (err) {
    $('modalBody').innerHTML = `<div style="color:var(--danger)">${esc(err.message)}</div>`;
  }
}

init();
