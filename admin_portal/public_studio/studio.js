'use strict';

/* ============================================================================
 * AtmaDeepa Scripture Studio — Fast Multi-Language Desktop UX & AI Form Pipeline
 * ============================================================================ */

const PREFS_KEY = 'atmadeepa_studio_prefs_v1';
const DEFAULT_PREFS = {
  theme: 'light', // light | dark | system
  density: 'comfortable', // comfortable | compact
  devFontSize: 15,
  defaultLang: 'all', // all | en | ne | hi | sa
  autoSave: true,
  autoSaveDelayMs: 650,
  sidebarCollapsed: false,
  aiPaneOpen: true,
  rememberLastView: true,
  lastNav: null,
};

const state = {
  tab: 'scriptures', // scriptures | dictionary | concepts | faqs | canon | assets
  langView: 'all', // all | en | ne | hi | sa
  tree: null,
  expanded: new Set(),
  selection: null, // { type: 'category'|'scripture'|'chapter'|'verse'|'reading_block'|'vidhi_step'|'generic', id, scriptureId, chapterNumber, collection }
  activeRecord: null,
  verseSubtab: 'all', // all | en | ne | hi | words | extras
  inlineTableMode: false,
  genericItems: [],
  assetFolder: 'all',
  assetData: null,
  aiStatus: null,
  aiPending: null,
  activeJobId: null,
  jobTimer: null,
  autoSaveTimer: null,
  prefs: { ...DEFAULT_PREFS },
  navHistory: [],
  navIndex: -1,
  restoringHistory: false,
};

function loadPrefs() {
  try {
    const raw = localStorage.getItem(PREFS_KEY);
    if (raw) state.prefs = { ...DEFAULT_PREFS, ...JSON.parse(raw) };
  } catch {}
}

function savePrefs(patch = {}) {
  state.prefs = { ...state.prefs, ...patch };
  try {
    localStorage.setItem(PREFS_KEY, JSON.stringify(state.prefs));
  } catch {}
  applyPrefs();
}

function resolveEffectiveTheme(mode) {
  if (mode === 'dark') return 'dark';
  if (mode === 'light') return 'light';
  return window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
}

function applyPrefs() {
  const p = state.prefs;
  const theme = resolveEffectiveTheme(p.theme);
  document.documentElement.setAttribute('data-theme', theme);
  document.documentElement.setAttribute('data-density', p.density || 'comfortable');
  document.documentElement.style.setProperty('--dev-font-size', `${Number(p.devFontSize) || 15}px`);

  const sidebar = $('sidebar');
  if (sidebar) sidebar.classList.toggle('collapsed', Boolean(p.sidebarCollapsed));
  const btnSide = $('btnToggleSidebar');
  if (btnSide) btnSide.classList.toggle('active', !p.sidebarCollapsed);

  const aiPane = $('aiPane');
  const btnAi = $('btnToggleAi');
  if (aiPane && btnAi) {
    aiPane.classList.toggle('hidden', p.aiPaneOpen === false);
    btnAi.classList.toggle('active', p.aiPaneOpen !== false);
  }
}

function toggleSidebar(forceState) {
  const nextCollapsed = forceState !== undefined ? forceState : !state.prefs.sidebarCollapsed;
  savePrefs({ sidebarCollapsed: nextCollapsed });
}

function updateNavButtons() {
  const back = $('btnNavBack');
  const fwd = $('btnNavForward');
  if (back) back.disabled = state.navIndex <= 0;
  if (fwd) fwd.disabled = state.navIndex < 0 || state.navIndex >= state.navHistory.length - 1;
}

function recordNav(entry) {
  if (state.restoringHistory) return;
  const sig = JSON.stringify(entry);
  const current = state.navHistory[state.navIndex];
  if (current && JSON.stringify(current) === sig) return;
  if (state.navIndex < state.navHistory.length - 1) {
    state.navHistory = state.navHistory.slice(0, state.navIndex + 1);
  }
  state.navHistory.push(entry);
  if (state.navHistory.length > 80) {
    state.navHistory.shift();
  }
  state.navIndex = state.navHistory.length - 1;
  updateNavButtons();
  if (state.prefs.rememberLastView) {
    savePrefs({ lastNav: entry });
  }
}

async function restoreNavEntry(entry) {
  if (!entry) return;
  state.restoringHistory = true;
  try {
    if (entry.tab && entry.tab !== state.tab) {
      switchTab(entry.tab);
    }
    if (entry.tab === 'home') {
      await renderHomeDashboard();
      return;
    }
    if (entry.tab === 'assets') {
      state.assetFolder = entry.folder || 'all';
      await loadAssetsManager();
      return;
    }
    if (entry.type === 'category') {
      openCategoryForm(entry.id === 'new' ? null : entry.id);
    } else if (entry.type === 'scripture') {
      await openScripture(entry.id);
    } else if (entry.type === 'chapter') {
      await openChapter(entry.id);
    } else if (entry.type === 'verse') {
      await openVerse(entry.id);
    } else if (entry.type === 'reading_block') {
      await openReadingBlock(entry.id);
    } else if (entry.type === 'vidhi_step') {
      await openVidhiStep(entry.id);
    } else if (entry.type === 'generic') {
      await loadGenericList(entry.collection);
      const item = entry.id && entry.id !== 'new' ? state.genericItems.find(x => x.id === entry.id) : null;
      openGenericEditor(entry.collection, item || null);
    } else if (entry.tab === 'scriptures') {
      renderSidebar();
      $('editorContent').classList.add('hidden');
      $('emptyState').classList.remove('hidden');
      state.selection = null;
    } else if (entry.tab) {
      await loadGenericList(entry.tab);
    }
  } catch (err) {
    toast(`Could not restore view: ${err.message}`, 'err');
  } finally {
    state.restoringHistory = false;
    updateNavButtons();
  }
}

async function navigateHistory(delta) {
  const nextIdx = state.navIndex + delta;
  if (nextIdx < 0 || nextIdx >= state.navHistory.length) return;
  state.navIndex = nextIdx;
  updateNavButtons();
  await restoreNavEntry(state.navHistory[nextIdx]);
}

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

function flashInput(el) {
  if (!el) return;
  el.classList.remove('ai-filled-flash');
  void el.offsetWidth;
  el.classList.add('ai-filled-flash');
}

function setFieldVal(id, value, overwrite = true) {
  const el = $(id);
  if (!el || value === undefined || value === null) return false;
  const str = String(value).trim();
  if (!str) return false;
  if (!overwrite && String(el.value || '').trim()) return false;
  el.value = str;
  flashInput(el);
  return true;
}

function renderAiFormToolbar(formType, placeholder = 'Optional hint, topic, or paste raw text in any language...') {
  return `
    <div class="ai-form-bar" data-aiform="${esc(formType)}">
      <span class="ai-form-bar-title">✦ AI Form Auto-Fill</span>
      <input type="text" id="aiFormHint_${esc(formType)}" placeholder="${esc(placeholder)}" />
      <button type="button" class="btn btn-ai btn-sm" id="btnAiFillEmpty_${esc(formType)}" title="Keep existing fields and auto-fill all empty fields &amp; languages (EN, NE, HI, SA)">✦ Auto-Fill Empty Languages</button>
      <button type="button" class="btn btn-ai solid btn-sm" id="btnAiFillAll_${esc(formType)}" title="Auto-fill &amp; overwrite all fields in this form across EN, NE, HI, SA">✦ Auto-Fill Full Form</button>
      <button type="button" class="btn btn-ok btn-sm" id="btnAiFillSave_${esc(formType)}" title="Auto-fill all fields and save to database immediately">⚡ AI Fill &amp; Save</button>
    </div>
  `;
}

function bindAiFormToolbar(formType) {
  const hintEl = $(`aiFormHint_${formType}`);
  const btnEmpty = $(`btnAiFillEmpty_${formType}`);
  const btnAll = $(`btnAiFillAll_${formType}`);
  const btnSave = $(`btnAiFillSave_${formType}`);
  if (btnEmpty) btnEmpty.onclick = () => runFormAutoFillForActive({ formType, overwrite: false, autoSave: false, instruction: hintEl?.value || '' });
  if (btnAll) btnAll.onclick = () => runFormAutoFillForActive({ formType, overwrite: true, autoSave: false, instruction: hintEl?.value || '' });
  if (btnSave) btnSave.onclick = () => runFormAutoFillForActive({ formType, overwrite: true, autoSave: true, instruction: hintEl?.value || '' });
  if (hintEl) {
    hintEl.addEventListener('keydown', e => {
      if (e.key === 'Enter') {
        e.preventDefault();
        runFormAutoFillForActive({ formType, overwrite: false, autoSave: false, instruction: hintEl.value });
      }
    });
  }
}

function displayTitleForScripture(sc) {
  const lv = state.langView;
  if (lv === 'en') return sc.titleEnglish;
  if (lv === 'sa') return sc.titleSanskrit || sc.titleEnglish;
  if (lv === 'ne') return sc.titles?.ne || sc.translations?.ne?.title || sc.titleSanskrit || sc.titleEnglish;
  if (lv === 'hi') return sc.titles?.hi || sc.translations?.hi?.title || sc.titleSanskrit || sc.titleEnglish;
  const sub = sc.titles?.ne || sc.titleSanskrit || '';
  return sub && sub !== sc.titleEnglish ? `${sc.titleEnglish} · ${sub}` : sc.titleEnglish;
}

function displayTitleForChapter(ch) {
  const lv = state.langView;
  if (lv === 'en') return ch.titleEnglish;
  if (lv === 'sa') return ch.titleSanskrit || ch.titleEnglish;
  if (lv === 'ne') return ch.titles?.ne || ch.titleSanskrit || ch.titleEnglish;
  if (lv === 'hi') return ch.titles?.hi || ch.titleSanskrit || ch.titleEnglish;
  const sub = ch.titles?.ne || ch.titleSanskrit || '';
  return sub && sub !== ch.titleEnglish ? `${ch.titleEnglish} · ${sub}` : ch.titleEnglish;
}

function displayPreviewForUnit(u) {
  const lv = state.langView;
  if (u.previewByLang) {
    if (lv !== 'all' && u.previewByLang[lv]) return u.previewByLang[lv];
    return u.previewByLang.sa || u.previewByLang.ne || u.previewByLang.en || u.preview || '';
  }
  return u.preview || '';
}

// ---- Initialization ----
async function init() {
  loadPrefs();
  state.langView = state.prefs.defaultLang || 'all';
  if ($('studioLangSelect')) $('studioLangSelect').value = state.langView;
  applyPrefs();
  if (window.matchMedia) {
    window.matchMedia('(prefers-color-scheme: dark)').addEventListener('change', () => {
      if (state.prefs.theme === 'system') applyPrefs();
    });
  }

  bindGlobalEvents();
  await Promise.all([refreshTree(), refreshAiStatus()]);
  if (state.tree?.categories?.length) {
    state.expanded.add(`cat:${state.tree.categories[0].code}`);
    renderSidebar();
  }
  if (state.prefs.rememberLastView && state.prefs.lastNav && state.prefs.lastNav.tab !== 'home') {
    await restoreNavEntry(state.prefs.lastNav);
    recordNav(state.prefs.lastNav);
  } else {
    switchTab('home');
    await renderHomeDashboard();
  }
  updateQuickChips();
}

function bindGlobalEvents() {
  // Brand Logo -> Home Dashboard
  $('brandHome')?.addEventListener('click', async () => {
    switchTab('home');
    await renderHomeDashboard();
  });

  // Back / Forward / Sidebar Collapse
  $('btnToggleSidebar')?.addEventListener('click', () => toggleSidebar());
  $('btnNavBack')?.addEventListener('click', () => navigateHistory(-1));
  $('btnNavForward')?.addEventListener('click', () => navigateHistory(1));

  // Mouse side buttons for Back / Forward
  window.addEventListener('mouseup', e => {
    if (e.button === 3) { e.preventDefault(); navigateHistory(-1); }
    else if (e.button === 4) { e.preventDefault(); navigateHistory(1); }
  });

  // Top Collection Tabs
  $('collectionTabs').addEventListener('click', async e => {
    const btn = e.target.closest('[data-tab]');
    if (!btn) return;
    state.tab = btn.dataset.tab;
    document.querySelectorAll('.nav-tab').forEach(b => b.classList.toggle('active', b === btn));
    $('scriptureTreeBtns').classList.toggle('hidden', !['home', 'scriptures'].includes(state.tab));
    $('treeFilter').value = '';
    if (state.tab === 'home') {
      renderSidebar();
      await renderHomeDashboard();
    } else if (state.tab === 'scriptures') {
      renderSidebar();
      recordNav({ tab: 'scriptures', type: state.selection?.type || 'home', id: state.selection?.id });
    } else if (state.tab === 'assets') {
      await loadAssetsManager();
    } else {
      await loadGenericList(state.tab);
      recordNav({ tab: state.tab, type: 'list' });
    }
  });

  // Global Topbar Language View Combo Box
  $('studioLangSelect')?.addEventListener('change', e => {
    state.langView = e.target.value || 'all';
    if (state.tab === 'home') { renderSidebar(); renderHomeDashboard(); }
    else if (state.tab === 'scriptures') renderSidebar();
    else if (state.tab === 'assets') renderAssetsWorkspace();
    else renderGenericSidebar();

    // Sync active editor view if open
    if (state.selection?.type === 'verse') {
      const targetTab = ['all', 'en', 'ne', 'hi'].includes(state.langView) ? state.langView : 'all';
      switchVerseSubtab(targetTab);
    } else if (state.selection?.type === 'chapter' && state.activeRecord) {
      openChapter(state.activeRecord.id);
    }
  });

  $('treeFilter').addEventListener('input', () => {
    if (state.tab === 'scriptures' || state.tab === 'home') renderSidebar();
    else if (state.tab === 'assets') loadAssetsManager();
    else renderGenericSidebar();
  });

  // Top Bar Buttons
  $('btnNewCategory').addEventListener('click', () => openCategoryForm(null));
  $('btnNewScripture').addEventListener('click', () => openNewScriptureModal());
  $('qsNewCategory').addEventListener('click', () => openCategoryForm(null));
  $('qsNewScripture').addEventListener('click', () => openNewScriptureModal());
  $('qsOpenAi').addEventListener('click', () => {
    savePrefs({ aiPaneOpen: true });
    $('aiPromptInput').focus();
  });
  $('qsOpenSync').addEventListener('click', () => openSyncModal());

  $('btnToggleAi').addEventListener('click', () => {
    const currentlyHidden = $('aiPane').classList.contains('hidden');
    savePrefs({ aiPaneOpen: currentlyHidden });
  });

  $('btnUndo').addEventListener('click', handleUndo);
  $('btnAudit').addEventListener('click', openAuditModal);
  $('btnSync').addEventListener('click', openSyncModal);
  $('btnStudioSettings')?.addEventListener('click', () => openStudioSettingsModal('general'));
  $('btnAiSettings').addEventListener('click', () => openStudioSettingsModal('ai'));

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
  $('btnAiAutoFillActive')?.addEventListener('click', () => {
    runFormAutoFillForActive({
      overwrite: true,
      autoSave: false,
      instruction: $('aiPromptInput').value.trim(),
    });
  });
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
    } else if (e.ctrlKey && e.key.toLowerCase() === 'b') {
      e.preventDefault();
      toggleSidebar();
    } else if (e.ctrlKey && e.key === '[') {
      e.preventDefault();
      navigateHistory(-1);
    } else if (e.ctrlKey && e.key === ']') {
      e.preventDefault();
      navigateHistory(1);
    } else if (e.ctrlKey && e.key.toLowerCase() === 's') {
      e.preventDefault();
      triggerActiveSave(true);
    } else if (e.ctrlKey && e.key === 'Enter' && state.selection?.type === 'verse' && document.activeElement !== $('aiPromptInput')) {
      e.preventDefault();
      saveAndNextVerse();
    } else if (e.altKey && e.key === 'ArrowLeft') {
      e.preventDefault();
      if (state.selection?.type === 'verse') navigateAdjacentVerse(-1);
      else navigateHistory(-1);
    } else if (e.altKey && e.key === 'ArrowRight') {
      e.preventDefault();
      if (state.selection?.type === 'verse') navigateAdjacentVerse(1);
      else navigateHistory(1);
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
  if (state.tab === 'scriptures' || state.tab === 'home') renderSidebar();
  refreshAuditBadge();
}

async function refreshAuditBadge() {
  try {
    const report = await api('/api/audit');
    const btn = $('btnAudit');
    if (report.errorCount > 0) {
      btn.textContent = `✕ ${report.errorCount}`;
      btn.title = `${report.errorCount} database error(s) — click to review`;
      btn.style.color = 'var(--danger)';
    } else if (report.warningCount > 0) {
      btn.textContent = `⚠ ${report.warningCount}`;
      btn.title = `${report.warningCount} completeness note(s) — click to review`;
      btn.style.color = 'var(--warn)';
    } else {
      btn.textContent = '✓';
      btn.title = 'Database Health Check: All Valid';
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
        if (`${cat.titleEnglish} ${sc.titleEnglish} ${sc.titleSanskrit} ${sc.titles?.ne || ''} ${sc.titles?.hi || ''} ${sc.id} ${sc.regionOrigin || ''}`.toLowerCase().includes(filter)) return true;
        return sc.chapters.some(ch => `${ch.titleEnglish} ${ch.titleSanskrit} ${ch.titles?.ne || ''} ch ${ch.chapterNumber}`.toLowerCase().includes(filter));
      });
      if (filter && !matchingScriptures.length && !cat.titleEnglish.toLowerCase().includes(filter)) continue;

      const catOpen = filter ? true : state.expanded.has(catKey);
      const catSel = state.selection?.type === 'category' && state.selection.id === cat.code;
      const catTitle = state.langView === 'ne' && cat.titles?.ne ? cat.titles.ne
        : state.langView === 'hi' && cat.titles?.hi ? cat.titles.hi
        : state.langView === 'sa' && cat.titleSanskrit ? cat.titleSanskrit
        : cat.titleEnglish;

      html.push(`
        <div class="tree-row tree-cat ${catSel ? 'selected' : ''}" data-action="cat" data-code="${esc(cat.code)}">
          <span class="tree-caret" data-toggle="${esc(catKey)}">${catOpen ? '▼' : '▸'}</span>
          <span class="tree-label">📁 ${esc(catTitle)}</span>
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
              <span class="tree-label">📖 ${esc(displayTitleForScripture(sc))}</span>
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
                  <span class="tree-label">📄 Ch ${ch.chapterNumber}: ${esc(displayTitleForChapter(ch))}</span>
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
                        <span class="tree-label">§${b.blockNumber} [${esc(b.blockType)}] ${esc(displayPreviewForUnit(b))}</span>
                        <span class="lang-dots" title="EN / NE / HI">
                          <span class="lang-dot ${b.hasEn ? 'on' : ''}"></span>
                          <span class="lang-dot ${b.hasNe ? 'on' : ''}"></span>
                          <span class="lang-dot ${b.hasHi ? 'on' : ''}"></span>
                        </span>
                      </div>
                    `);
                  }
                } else if (sc.contentEngine === 'RITUAL_VIDHI') {
                  for (const st of (ch.vidhiSteps || [])) {
                    const stSel = state.selection?.type === 'vidhi_step' && state.selection.id === st.id;
                    html.push(`
                      <div class="tree-row tree-verse ${stSel ? 'selected' : ''}" data-action="step" data-id="${esc(st.id)}" data-sc="${esc(sc.id)}" data-chnum="${ch.chapterNumber}">
                        <span class="tree-label">#${st.stepNumber} [${esc(st.stepType)}] ${esc(displayPreviewForUnit(st))}</span>
                        <span class="lang-dots" title="EN / NE / HI">
                          <span class="lang-dot ${st.hasEn ? 'on' : ''}"></span>
                          <span class="lang-dot ${st.hasNe ? 'on' : ''}"></span>
                          <span class="lang-dot ${st.hasHi ? 'on' : ''}"></span>
                        </span>
                      </div>
                    `);
                  }
                } else {
                  for (const v of ch.verses) {
                    const vSel = state.selection?.type === 'verse' && state.selection.id === v.id;
                    html.push(`
                      <div class="tree-row tree-verse ${vSel ? 'selected' : ''}" data-action="verse" data-id="${esc(v.id)}" data-sc="${esc(sc.id)}" data-chnum="${ch.chapterNumber}">
                        <span class="tree-label">${ch.chapterNumber}.${v.verseNumber} ${esc(displayPreviewForUnit(v))}</span>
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

// ---- Category Editor (All Languages) ----
function openCategoryForm(code) {
  const cat = code ? state.tree.categories.find(c => c.code === code) : null;
  state.selection = { type: 'category', id: code || 'new' };
  recordNav({ tab: 'scriptures', type: 'category', id: code || 'new' });
  state.activeRecord = cat;
  renderSidebar();
  updateAiContext();

  const titles = cat?.titles || {};
  const streams = cat?.streams || {};
  const descs = cat?.descriptions || {};

  $('emptyState').classList.add('hidden');
  const el = $('editorContent');
  el.classList.remove('hidden');
  el.innerHTML = `
    <div class="card">
      <div class="editor-header">
        <div>
          <div class="editor-breadcrumb">Library › Category (All Languages)</div>
          <h2 class="editor-title">${cat ? esc(cat.titleEnglish) : 'New Scripture Category'} <span class="devanagari muted">${esc(cat?.titleSanskrit || '')}</span></h2>
        </div>
        <div class="editor-actions">
          ${cat ? `<button class="btn btn-primary" id="btnAddScHere">+ Add Scripture Here</button>` : ''}
          ${cat ? `<button class="btn btn-danger" id="btnDelCat">Delete</button>` : ''}
          <button class="btn btn-ok" id="btnSaveCat">Save Category</button>
        </div>
      </div>

      ${renderAiFormToolbar('category', 'Enter category name or idea (e.g. "Puranas & Mahatmyas") and click ✦ Auto-Fill...')}

      <div class="form-grid" style="margin-bottom:12px">
        <label>Realm
          <select id="catRealm">
            <option value="CORE_VEDANTA" ${(cat?.realm || 'SACRED_HERITAGE') === 'CORE_VEDANTA' ? 'selected' : ''}>Core Vedanta</option>
            <option value="SACRED_HERITAGE" ${(cat?.realm || 'SACRED_HERITAGE') === 'SACRED_HERITAGE' ? 'selected' : ''}>Sacred Heritage</option>
          </select>
        </label>
        <label>Sort Order &amp; Sanskrit / Devanagari Name
          <div class="form-row-2">
            <input type="number" id="catOrder" value="${cat?.sortOrder ?? (state.tree.categories.length + 1)}" min="1" />
            <input type="text" id="catTitleSa" class="devanagari" value="${esc(cat?.titleSanskrit || '')}" placeholder="संस्कृत नाम (e.g. पुराणानि)" />
          </div>
        </label>
      </div>

      <div class="lang-card-grid">
        <div class="lang-col-card">
          <div class="lang-col-header"><span>English (EN)</span><span class="lang-badge ${cat?.titleEnglish ? 'ready' : ''}">EN</span></div>
          <label>Category Name (English) *
            <input type="text" id="catTitleEn" value="${esc(cat?.titleEnglish || '')}" placeholder="e.g. Puranas & Mahatmyas" />
          </label>
          <label>Tradition / Stream Label (English)
            <input type="text" id="catStream" value="${esc(cat?.stream || streams.en || '')}" placeholder="e.g. Paurāṇika Tradition" />
          </label>
          <label>Description (English)
            <textarea id="catDesc" rows="3" placeholder="Brief description in English...">${esc(cat?.description || descs.en || '')}</textarea>
          </label>
        </div>

        <div class="lang-col-card">
          <div class="lang-col-header"><span>नेपाली (Nepali)</span><span class="lang-badge ${titles.ne || descs.ne ? 'ready' : ''}">NE</span></div>
          <label>श्रेणीको नाम (Nepali)
            <input type="text" id="catTitleNe" class="devanagari" value="${esc(titles.ne || '')}" placeholder="उदा. पुराण तथा माहात्म्य" />
          </label>
          <label>परम्परा / धारा (Nepali)
            <input type="text" id="catStreamNe" class="devanagari" value="${esc(streams.ne || '')}" placeholder="उदा. पौराणिक परम्परा" />
          </label>
          <label>विवरण (Nepali)
            <textarea id="catDescNe" class="devanagari" rows="3" placeholder="नेपालीमा संक्षिप्त विवरण...">${esc(descs.ne || '')}</textarea>
          </label>
        </div>

        <div class="lang-col-card">
          <div class="lang-col-header"><span>हिन्दी (Hindi)</span><span class="lang-badge ${titles.hi || descs.hi ? 'ready' : ''}">HI</span></div>
          <label>श्रेणी का नाम (Hindi)
            <input type="text" id="catTitleHi" class="devanagari" value="${esc(titles.hi || '')}" placeholder="उदा. पुराण एवं माहात्म्य" />
          </label>
          <label>परम्परा / धारा (Hindi)
            <input type="text" id="catStreamHi" class="devanagari" value="${esc(streams.hi || '')}" placeholder="उदा. पौराणिक परम्परा" />
          </label>
          <label>विवरण (Hindi)
            <textarea id="catDescHi" class="devanagari" rows="3" placeholder="हिन्दी में संक्षिप्त विवरण...">${esc(descs.hi || '')}</textarea>
          </label>
        </div>
      </div>
    </div>
    ${cat ? `
      <div class="card">
        <div class="editor-header">
          <h3 style="margin:0">Scriptures in ${esc(cat.titleEnglish)} (${cat.scriptures.length})</h3>
        </div>
        <table class="data-table">
          <thead><tr><th>English Title</th><th>Sanskrit / Native</th><th>Nepali Title</th><th>Hindi Title</th><th>Ch</th><th>Units</th></tr></thead>
          <tbody>
            ${cat.scriptures.map(s => `
              <tr data-open-sc="${esc(s.id)}">
                <td><strong>${esc(s.titleEnglish)}</strong></td>
                <td class="devanagari">${esc(s.titleSanskrit)}</td>
                <td class="devanagari">${esc(s.titles?.ne || s.translations?.ne?.title || '—')}</td>
                <td class="devanagari">${esc(s.titles?.hi || s.translations?.hi?.title || '—')}</td>
                <td>${s.totalChapters}</td>
                <td>${s.totalUnits ?? s.totalVerses}</td>
              </tr>
            `).join('') || '<tr><td colspan="6" class="muted">No scriptures yet. Click "+ Add Scripture Here".</td></tr>'}
          </tbody>
        </table>
      </div>
    ` : ''}
  `;

  bindAiFormToolbar('category');

  $('btnSaveCat').onclick = () => saveCurrentCategory(cat, true);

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

async function saveCurrentCategory(cat, showToast = false) {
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
        titles: {
          en: $('catTitleEn').value.trim(),
          sa: $('catTitleSa').value.trim(),
          ne: $('catTitleNe')?.value.trim() || '',
          hi: $('catTitleHi')?.value.trim() || '',
        },
        streams: {
          en: $('catStream').value.trim(),
          ne: $('catStreamNe')?.value.trim() || '',
          hi: $('catStreamHi')?.value.trim() || '',
        },
        descriptions: {
          en: $('catDesc').value.trim(),
          ne: $('catDescNe')?.value.trim() || '',
          hi: $('catDescHi')?.value.trim() || '',
        },
      }),
    });
    await refreshTree();
    openCategoryForm(saved.code);
    if (showToast) toast('Category saved in all languages!', 'ok');
  } catch (err) { toast(err.message, 'err'); }
}

// ---- New Scripture Quick Modal (With AI Auto-Fill) ----
function openNewScriptureModal(defaultCatCode) {
  const catOpts = state.tree.categories.map(c =>
    `<option value="${esc(c.code)}" ${c.code === defaultCatCode ? 'selected' : ''}>${esc(c.titleEnglish)} (${c.realm === 'CORE_VEDANTA' ? 'Vedanta' : 'Heritage'})</option>`
  ).join('');
  const defaultCat = state.tree.categories.find(c => c.code === defaultCatCode);
  const defaultRealm = defaultCat?.realm || 'SACRED_HERITAGE';
  openModal('Create New Scripture / Kathā (Multi-Language + AI Auto-Fill)', `
    <div class="ai-form-bar">
      <span class="ai-form-bar-title">✦ AI Auto-Fill</span>
      <input type="text" id="newScAiHint" placeholder='Type scripture/story name (e.g. "Swasthani Vrata Katha" or "Durga Saptashati")...' />
      <button type="button" class="btn btn-ai solid btn-sm" id="btnNewScAiFill">✦ AI Fill Form (EN · NE · HI)</button>
    </div>
    <div class="form-grid">
      <label>English Title *
        <input type="text" id="newScEn" placeholder="e.g. Swasthani Vrata Katha" autofocus />
      </label>
      <label>Sanskrit / Native Title
        <input type="text" id="newScSa" class="devanagari" placeholder="e.g. श्री स्वस्थानी व्रत कथा" />
      </label>
      <label>नेपाली शीर्षक (Nepali Title)
        <input type="text" id="newScTitleNe" class="devanagari" placeholder="नेपाली शीर्षक..." />
      </label>
      <label>हिन्दी शीर्षक (Hindi Title)
        <input type="text" id="newScTitleHi" class="devanagari" placeholder="हिन्दी शीर्षक..." />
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
      <label>Author / Rishi (English)
        <input type="text" id="newScAuthor" placeholder="e.g. Skanda Purana / Oral Tradition" />
      </label>
      <label>Central Theme (English)
        <input type="text" id="newScTheme" placeholder="Central spiritual theme..." />
      </label>
      <label class="col-span-2">Summary (English)
        <textarea id="newScSummary" rows="2" placeholder="Brief overview in English..."></textarea>
      </label>
      <label>सारांश (Nepali Summary)
        <textarea id="newScSummaryNe" class="devanagari" rows="2" placeholder="नेपालीमा सारांश..."></textarea>
      </label>
      <label>सारांश (Hindi Summary)
        <textarea id="newScSummaryHi" class="devanagari" rows="2" placeholder="हिन्दी में सारांश..."></textarea>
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
  $('btnNewScAiFill').onclick = async () => {
    const btn = $('btnNewScAiFill');
    const hint = $('newScAiHint').value.trim() || $('newScEn').value.trim() || $('newScSa').value.trim();
    if (!hint) return toast('Enter a scripture name or hint first.', 'err');
    btn.disabled = true;
    btn.textContent = '⏳ Auto-Filling...';
    try {
      const res = await api('/api/ai/autofill-form', {
        method: 'POST',
        body: JSON.stringify({
          formType: 'scripture',
          currentFormValues: {
            titleEnglish: $('newScEn').value,
            titleSanskrit: $('newScSa').value,
            category: $('newScCat').value,
          },
          instruction: hint,
        }),
      });
      const d = res.formData || {};
      setFieldVal('newScEn', d.titleEnglish, true);
      setFieldVal('newScSa', d.titleSanskrit, true);
      setFieldVal('newScTitleNe', d.titleNepali, true);
      setFieldVal('newScTitleHi', d.titleHindi, true);
      if (d.realm) $('newScRealm').value = d.realm;
      if (d.category && [...$('newScCat').options].some(o => o.value === d.category)) $('newScCat').value = d.category;
      if (d.contentEngine) $('newScEngine').value = d.contentEngine;
      if (d.authenticityTier) $('newScTier').value = d.authenticityTier;
      if (d.regionOrigin) $('newScRegion').value = d.regionOrigin;
      if (d.primaryLanguage) $('newScLang').value = d.primaryLanguage;
      if (typeof d.hasSanskrit === 'boolean') $('newScHasSanskrit').checked = d.hasSanskrit;
      if (typeof d.hasShlokas === 'boolean') $('newScHasShlokas').checked = d.hasShlokas;
      if (typeof d.hasChapters === 'boolean') $('newScHasChapters').checked = d.hasChapters;
      if (typeof d.isLocalized === 'boolean') $('newScLocalized').checked = d.isLocalized;
      setFieldVal('newScAuthor', d.authorEnglish, true);
      setFieldVal('newScTheme', d.centralThemeEnglish, true);
      setFieldVal('newScSummary', d.summaryEnglish, true);
      setFieldVal('newScSummaryNe', d.summaryNepali, true);
      setFieldVal('newScSummaryHi', d.summaryHindi, true);
      toast('✦ Auto-filled New Scripture form in English, Nepali & Hindi!', 'ok');
    } catch (err) {
      toast(err.message, 'err');
    } finally {
      btn.disabled = false;
      btn.textContent = '✦ AI Fill Form (EN · NE · HI)';
    }
  };
  $('btnConfirmNewSc').onclick = async () => {
    try {
      const titles = {};
      if ($('newScTitleNe').value.trim()) titles.ne = $('newScTitleNe').value.trim();
      if ($('newScTitleHi').value.trim()) titles.hi = $('newScTitleHi').value.trim();
      const translations = {
        en: {
          title: $('newScEn').value.trim(),
          authorOrRishi: $('newScAuthor').value.trim(),
          centralTheme: $('newScTheme').value.trim(),
          summary: $('newScSummary').value.trim(),
        },
        ne: {
          title: $('newScTitleNe').value.trim(),
          summary: $('newScSummaryNe').value.trim(),
        },
        hi: {
          title: $('newScTitleHi').value.trim(),
          summary: $('newScSummaryHi').value.trim(),
        },
      };
      const sc = await api('/api/scriptures', {
        method: 'POST',
        body: JSON.stringify({
          titleEnglish: $('newScEn').value,
          titleSanskrit: $('newScSa').value || $('newScEn').value,
          titles,
          translations,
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
          centralTheme: $('newScTheme').value,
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

// ---- Scripture Editor (Full Multi-Language + AI Form Auto-Fill) ----
async function openScripture(id) {
  const sc = await api(`/api/scriptures/${encodeURIComponent(id)}`);
  state.selection = { type: 'scripture', id: sc.id, scriptureId: sc.id };
  recordNav({ tab: 'scriptures', type: 'scripture', id: sc.id });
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
  const trEn = sc.translations?.en || {};
  const trNe = sc.translations?.ne || {};
  const trHi = sc.translations?.hi || {};
  const isLayerOn = (key, def = true) => layers[key] !== undefined ? Boolean(layers[key]) : def;

  el.innerHTML = `
    <div class="card">
      <div class="editor-header">
        <div>
          <div class="editor-breadcrumb">${esc(sc.realm || 'CORE_VEDANTA')} › ${esc(sc.category)} › ${esc(sc.contentEngine || 'SHLOKA_STUDY')}</div>
          <h2 class="editor-title">${esc(sc.titleEnglish)} <span class="devanagari muted">${esc(sc.titleSanskrit)}</span></h2>
        </div>
        <div class="editor-actions">
          <button class="btn btn-ai" id="btnAiGenChapters">✦ AI Generate / Translate Chapters</button>
          ${sc.contentEngine === 'SHLOKA_STUDY' ? `
            <button class="btn" id="btnExportScCsv">⬇ Export CSV</button>
            <button class="btn" id="btnImportScCsv">⬆ Import CSV</button>
          ` : ''}
          <button class="btn btn-ok" id="btnSaveSc">Save (Ctrl+S)</button>
          <button class="btn btn-danger" id="btnDelSc">Delete</button>
        </div>
      </div>

      ${renderAiFormToolbar('scripture', 'Optional instruction (e.g. "Fill Nepali and Hindi titles, themes, origins, and summaries for this scripture")...')}

      <div class="form-grid">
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
        <label>Region Origin &amp; Primary Language
          <div class="form-row-2">
            <select id="scRegion">
              ${['UNIVERSAL', 'NEPAL', 'INDIA', 'HIMALAYAN', 'MITHILA', 'NEWAR'].map(r => `<option value="${r}" ${sc.regionOrigin === r ? 'selected' : ''}>${r}</option>`).join('')}
            </select>
            <select id="scPrimaryLang">
              ${['sa', 'ne', 'hi', 'en'].map(l => `<option value="${l}" ${sc.primaryLanguage === l ? 'selected' : ''}>Primary: ${l.toUpperCase()}</option>`).join('')}
            </select>
          </div>
        </label>
        <label>Sanskrit / Original Native Title
          <input type="text" id="scSa" class="devanagari" value="${esc(sc.titleSanskrit)}" />
        </label>

        <div class="col-span-2">
          <div class="studio-section-title">Structure, Available Languages &amp; Study Layers</div>
          <div class="check-grid">
            <label class="check-inline"><input type="checkbox" id="scHasSanskrit" ${sc.hasSanskrit !== false ? 'checked' : ''} /> Has Original Sanskrit</label>
            <label class="check-inline"><input type="checkbox" id="scHasShlokas" ${sc.hasShlokas !== false ? 'checked' : ''} /> Contains Shlokas / Mantras</label>
            <label class="check-inline"><input type="checkbox" id="scHasChapters" ${sc.hasChapters !== false ? 'checked' : ''} /> Multi-Chapter Work</label>
            <label class="check-inline"><input type="checkbox" id="scLocalized" ${sc.isLocalized ? 'checked' : ''} /> Localized / Regional Text</label>
            <label class="check-inline"><input type="checkbox" id="scLangEn" ${avail.includes('en') ? 'checked' : ''} /> English (EN)</label>
            <label class="check-inline"><input type="checkbox" id="scLangNe" ${avail.includes('ne') ? 'checked' : ''} /> Nepali (NE)</label>
            <label class="check-inline"><input type="checkbox" id="scLangHi" ${avail.includes('hi') ? 'checked' : ''} /> Hindi (HI)</label>
            <label class="check-inline"><input type="checkbox" id="scLayerMeaning" ${isLayerOn('meaning', true) ? 'checked' : ''} /> Layer: Meaning</label>
            <label class="check-inline"><input type="checkbox" id="scLayerWords" ${isLayerOn('word_breakdown', sc.contentEngine === 'SHLOKA_STUDY') ? 'checked' : ''} /> Layer: Word-by-Word</label>
            <label class="check-inline"><input type="checkbox" id="scLayerAnvaya" ${isLayerOn('anvaya', sc.contentEngine === 'SHLOKA_STUDY') ? 'checked' : ''} /> Layer: Anvaya</label>
            <label class="check-inline"><input type="checkbox" id="scLayerContemplation" ${isLayerOn('contemplation', sc.contentEngine === 'SHLOKA_STUDY') ? 'checked' : ''} /> Layer: Contemplation</label>
            <label class="check-inline"><input type="checkbox" id="scLayerCommentary" ${isLayerOn('commentary', true) ? 'checked' : ''} /> Layer: Vedantic Explanation</label>
          </div>
        </div>

        <div class="col-span-2">
          <div style="display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap;margin-bottom:6px">
            <div class="studio-section-title" style="margin:0">Multi-Language Titles, Summaries, Themes, Authors &amp; Origins (EN · NE · HI)</div>
            ${(!titles.ne || !trNe.summary || !titles.hi || !trHi.summary)
              ? `<button type="button" class="btn btn-ai btn-xs" id="btnQuickFillScLangs" title="Book metadata for Nepali/Hindi is currently blank in the database — click to auto-fill with AI">✦ Fill Missing NE &amp; HI Now</button>`
              : ''}
          </div>
          <div class="lang-card-grid">
            <!-- English Column -->
            <div class="lang-col-card">
              <div class="lang-col-header">
                <span>English (EN)</span>
                <span class="lang-badge ${sc.titleEnglish && sc.summary ? 'ready' : ''}">EN ${sc.titleEnglish && sc.summary ? '✓' : ''}</span>
              </div>
              <label>English Title *
                <input type="text" id="scEn" value="${esc(sc.titleEnglish)}" />
              </label>
              <label>Author / Rishi (English)
                <input type="text" id="scAuthor" value="${esc(sc.authorOrRishi || trEn.authorOrRishi || '')}" />
              </label>
              <label>Veda / Scriptural Origin (English)
                <input type="text" id="scOrigin" value="${esc(sc.vedaOrigin || trEn.vedaOrigin || '')}" />
              </label>
              <label>Central Theme (English)
                <input type="text" id="scTheme" value="${esc(sc.centralTheme || trEn.centralTheme || '')}" />
              </label>
              <label>Overview / Summary (English)
                <textarea id="scSummary" rows="3">${esc(sc.summary || trEn.summary || '')}</textarea>
              </label>
            </div>

            <!-- Nepali Column -->
            <div class="lang-col-card">
              <div class="lang-col-header">
                <span>नेपाली (Nepali)</span>
                <span class="lang-badge ${(titles.ne || trNe.title) && trNe.summary ? 'ready' : ''}">NE ${(titles.ne || trNe.title) && trNe.summary ? '✓' : ''}</span>
              </div>
              <label>नेपाली शीर्षक (Nepali Title)
                <input type="text" id="scTitleNe" class="devanagari" value="${esc(titles.ne || trNe.title || '')}" placeholder="नेपाली शीर्षक..." />
              </label>
              <label>ऋषि / रचयिता (Nepali Author/Rishi)
                <input type="text" id="scAuthorNe" class="devanagari" value="${esc(trNe.authorOrRishi || '')}" placeholder="उदा. महर्षि वेदव्यास..." />
              </label>
              <label>वेद / स्रोत (Nepali Origin)
                <input type="text" id="scOriginNe" class="devanagari" value="${esc(trNe.vedaOrigin || '')}" placeholder="उदा. स्कन्द पुराण / शुक्ल यजुर्वेद..." />
              </label>
              <label>केन्द्रीय विषय (Nepali Central Theme)
                <input type="text" id="scThemeNe" class="devanagari" value="${esc(trNe.centralTheme || '')}" placeholder="मुख्य आध्यात्मिक सन्देश..." />
              </label>
              <label>सारांश / परिचय (Nepali Summary)
                <textarea id="scSummaryNe" class="devanagari" rows="3" placeholder="नेपालीमा ग्रन्थको संक्षिप्त परिचय...">${esc(trNe.summary || '')}</textarea>
              </label>
            </div>

            <!-- Hindi Column -->
            <div class="lang-col-card">
              <div class="lang-col-header">
                <span>हिन्दी (Hindi)</span>
                <span class="lang-badge ${(titles.hi || trHi.title) && trHi.summary ? 'ready' : ''}">HI ${(titles.hi || trHi.title) && trHi.summary ? '✓' : ''}</span>
              </div>
              <label>हिन्दी शीर्षक (Hindi Title)
                <input type="text" id="scTitleHi" class="devanagari" value="${esc(titles.hi || trHi.title || '')}" placeholder="हिन्दी शीर्षक..." />
              </label>
              <label>ऋषि / रचयिता (Hindi Author/Rishi)
                <input type="text" id="scAuthorHi" class="devanagari" value="${esc(trHi.authorOrRishi || '')}" placeholder="उदा. महर्षि वेदव्यास..." />
              </label>
              <label>वेद / स्रोत (Hindi Origin)
                <input type="text" id="scOriginHi" class="devanagari" value="${esc(trHi.vedaOrigin || '')}" placeholder="उदा. स्कन्द पुराण / शुक्ल यजुर्वेद..." />
              </label>
              <label>केन्द्रीय विषय (Hindi Central Theme)
                <input type="text" id="scThemeHi" class="devanagari" value="${esc(trHi.centralTheme || '')}" placeholder="मुख्य आध्यात्मिक संदेश..." />
              </label>
              <label>सारांश / परिचय (Hindi Summary)
                <textarea id="scSummaryHi" class="devanagari" rows="3" placeholder="हिन्दी में ग्रन्थ का संक्षिप्त परिचय...">${esc(trHi.summary || '')}</textarea>
              </label>
            </div>
          </div>
        </div>

        <div class="col-span-2 cover-box">
          <img class="cover-thumb" id="scCoverImg" src="${esc(sc.thumbnailUrl || localCover)}" onerror="this.src='data:image/svg+xml,<svg xmlns=%22http://www.w3.org/2000/svg%22 width=%2268%22 height=%2292%22><rect width=%22100%25%22 height=%22100%25%22 fill=%22%23e5e7eb%22/><text x=%2250%25%22 y=%2255%25%22 text-anchor=%22middle%22 font-size=%2222%22>ॐ</text></svg>'" />
          <div style="flex:1">
            <label>Cover Image (Any format: JPG, PNG, WEBP, etc. — auto-compressed &amp; saved)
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
        <thead><tr><th style="width:60px">#</th><th>English Title</th><th>Sanskrit / Native</th><th>नेपाली (Nepali)</th><th>हिन्दी (Hindi)</th><th style="width:80px">Units</th></tr></thead>
        <tbody>
          ${sc.chapters.map(ch => `
            <tr data-open-ch="${esc(ch.id)}">
              <td><strong>Ch ${ch.chapterNumber}</strong></td>
              <td>${esc(ch.titleEnglish)}</td>
              <td class="devanagari">${esc(ch.titleSanskrit)}</td>
              <td class="devanagari">${esc(ch.titles?.ne || '—')}</td>
              <td class="devanagari">${esc(ch.titles?.hi || '—')}</td>
              <td>${ch.unitCount ?? ch.verseCount ?? 0}</td>
            </tr>
          `).join('') || '<tr><td colspan="6" class="muted">No chapters yet. Click "+ Add Chapter".</td></tr>'}
        </tbody>
      </table>
    </div>
  `;

  bindAiFormToolbar('scripture');
  if ($('btnQuickFillScLangs')) {
    $('btnQuickFillScLangs').onclick = () => runFormAutoFillForActive({ formType: 'scripture', overwrite: false, autoSave: false });
  }

  el.querySelectorAll('input:not([type=file]):not([id^=aiFormHint_]), select, textarea').forEach(inp => {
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
    try {
      const { dataUrl, origBytes, finalBytes, extLabel } = await compressCoverImage(file);
      const res = await api(`/api/scriptures/${encodeURIComponent(sc.id)}/cover`, {
        method: 'POST',
        body: JSON.stringify({ dataUrl, filename: `${sc.id}.${extLabel}` }),
      });
      $('scCoverImg').src = `/covers/${encodeURIComponent(res.filename)}?t=${Date.now()}`;
      const fmt = b => b >= 1024 * 1024 ? `${(b / (1024 * 1024)).toFixed(2)} MB` : `${Math.max(1, Math.round(b / 1024))} KB`;
      const savedPct = origBytes > 0 ? Math.max(0, Math.round((1 - finalBytes / origBytes) * 100)) : 0;
      toast(`Cover compressed & saved! (${fmt(origBytes)} → ${fmt(finalBytes)}, ${savedPct}% smaller)`, 'ok');
    } catch (err) { toast(err.message, 'err'); }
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

async function compressCoverImage(file) {
  const origBytes = file.size || 0;
  const rawDataUrl = await new Promise((resolve, reject) => {
    const r = new FileReader();
    r.onload = () => resolve(r.result);
    r.onerror = () => reject(new Error('Failed to read image file.'));
    r.readAsDataURL(file);
  });

  // Skip canvas re-encoding for vector SVG
  if (file.type === 'image/svg+xml') {
    return { dataUrl: rawDataUrl, origBytes, finalBytes: origBytes, extLabel: 'svg' };
  }

  try {
    const img = await new Promise((resolve, reject) => {
      const im = new Image();
      im.onload = () => resolve(im);
      im.onerror = () => reject(new Error('Decode fallback'));
      im.src = rawDataUrl;
    });

    const maxW = 640;
    const maxH = 960;
    const scale = Math.min(1, maxW / (img.naturalWidth || maxW), maxH / (img.naturalHeight || maxH));
    const targetW = Math.max(1, Math.round((img.naturalWidth || maxW) * scale));
    const targetH = Math.max(1, Math.round((img.naturalHeight || maxH) * scale));

    const canvas = document.createElement('canvas');
    canvas.width = targetW;
    canvas.height = targetH;
    const ctx = canvas.getContext('2d');
    ctx.imageSmoothingEnabled = true;
    ctx.imageSmoothingQuality = 'high';
    ctx.drawImage(img, 0, 0, targetW, targetH);

    const webp = canvas.toDataURL('image/webp', 0.80);
    const jpeg = canvas.toDataURL('image/jpeg', 0.82);
    const candidates = [
      { dataUrl: jpeg, extLabel: 'jpg' },
      ...(webp.startsWith('data:image/webp') ? [{ dataUrl: webp, extLabel: 'webp' }] : []),
    ];
    candidates.sort((a, b) => a.dataUrl.length - b.dataUrl.length);
    const best = candidates[0];
    const approxBytes = Math.round((best.dataUrl.split(',')[1]?.length || 0) * 0.75);

    if (origBytes > 0 && approxBytes >= origBytes) {
      const origExt = (file.name.split('.').pop() || 'jpg').toLowerCase();
      return { dataUrl: rawDataUrl, origBytes, finalBytes: origBytes, extLabel: origExt };
    }
    return { dataUrl: best.dataUrl, origBytes, finalBytes: approxBytes, extLabel: best.extLabel };
  } catch {
    const origExt = (file.name.split('.').pop() || 'img').toLowerCase();
    return { dataUrl: rawDataUrl, origBytes, finalBytes: origBytes, extLabel: origExt };
  }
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

    const titles = {
      en: $('scEn').value.trim(),
      sa: $('scSa').value.trim(),
    };
    if ($('scTitleNe').value.trim()) titles.ne = $('scTitleNe').value.trim();
    if ($('scTitleHi').value.trim()) titles.hi = $('scTitleHi').value.trim();

    const translations = {
      en: {
        title: $('scEn').value.trim(),
        authorOrRishi: $('scAuthor').value.trim(),
        vedaOrigin: $('scOrigin').value.trim(),
        centralTheme: $('scTheme').value.trim(),
        summary: $('scSummary').value.trim(),
      },
      ne: {
        title: $('scTitleNe').value.trim(),
        authorOrRishi: $('scAuthorNe')?.value.trim() || '',
        vedaOrigin: $('scOriginNe')?.value.trim() || '',
        centralTheme: $('scThemeNe')?.value.trim() || '',
        summary: $('scSummaryNe')?.value.trim() || '',
      },
      hi: {
        title: $('scTitleHi').value.trim(),
        authorOrRishi: $('scAuthorHi')?.value.trim() || '',
        vedaOrigin: $('scOriginHi')?.value.trim() || '',
        centralTheme: $('scThemeHi')?.value.trim() || '',
        summary: $('scSummaryHi')?.value.trim() || '',
      },
    };

    const saved = await api('/api/scriptures', {
      method: 'POST',
      body: JSON.stringify({
        id: state.selection.id,
        titleEnglish: $('scEn').value,
        titleSanskrit: $('scSa').value,
        titles,
        translations,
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
    if (showToast) toast('Scripture saved across all languages!', 'ok');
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

// ---- Chapter Editor (All Languages + Quick Inline Spreadsheet Table Editor) ----
async function openChapter(id) {
  const ch = await api(`/api/chapters/${encodeURIComponent(id)}`);
  const sc = ch.scripture || { contentEngine: 'SHLOKA_STUDY', hasShlokas: true, hasSanskrit: true, primaryLanguage: 'sa' };
  const engine = sc.contentEngine || 'SHLOKA_STUDY';
  state.selection = { type: 'chapter', id: ch.id, scriptureId: ch.scriptureId, chapterNumber: ch.chapterNumber };
  state.activeRecord = ch;
  recordNav({ tab: 'scriptures', type: 'chapter', id: ch.id });
  state.expanded.add(`sc:${ch.scriptureId}`);
  state.expanded.add(`ch:${ch.id}`);
  renderSidebar();
  updateAiContext();

  $('emptyState').classList.add('hidden');
  const el = $('editorContent');
  el.classList.remove('hidden');

  const vr = ch.vedanticReflection || {};
  const chTitles = ch.titles || {};
  const chSummaries = ch.summaries || {};

  let headerActions = '';
  let contentSection = '';

  if (engine === 'DIRECT_READING') {
    const blocks = ch.readingBlocks || [];
    headerActions = `
      <button class="btn btn-primary" id="btnAddBlock">+ New Story Block</button>
      <button class="btn" id="btnBulkStory">📋 Bulk Paste Story</button>
      <button class="btn btn-ai" id="btnAiTranslateCh">✦ AI Translate Blocks (EN·NE·HI)</button>
    `;
    contentSection = `
      <div class="card">
        <div class="editor-header">
          <div>
            <h3 style="margin:0">Reading Blocks (${blocks.length}) — All Languages (EN · NE · HI)</h3>
            <span class="muted">Click any row to open full block editor, or click "Quick Inline Edit Table" to edit all languages right here</span>
          </div>
          <div class="editor-actions">
            <button class="btn btn-sm ${state.inlineTableMode ? 'btn-primary' : ''}" id="btnToggleInlineTable">✎ ${state.inlineTableMode ? 'Exit Inline Table' : 'Quick Inline Edit Table (All Languages)'}</button>
            ${state.inlineTableMode ? `<button class="btn btn-sm btn-ok" id="btnSaveInlineTable">✓ Save All Table Edits</button>` : ''}
          </div>
        </div>
        <table class="data-table">
          <thead>
            <tr>
              <th style="width:60px">Block</th>
              <th style="width:110px">Type</th>
              <th>नेपाली (Nepali / Primary)</th>
              <th>हिन्दी (Hindi)</th>
              <th>English</th>
              <th style="width:70px">Langs</th>
            </tr>
          </thead>
          <tbody>
            ${blocks.map(b => {
              const neText = b.contentTranslations?.ne || b.primaryText || '';
              const hiText = b.contentTranslations?.hi || '';
              const enText = b.contentTranslations?.en || '';
              const hasEn = Boolean(enText.trim());
              const hasNe = Boolean(neText.trim());
              const hasHi = Boolean(hiText.trim());
              if (state.inlineTableMode) {
                return `
                  <tr data-inline-b="${esc(b.id)}" data-bnum="${b.blockNumber}" data-btype="${esc(b.blockType)}">
                    <td><strong>§${b.blockNumber}</strong></td>
                    <td><span class="engine-pill">${esc(b.blockType)}</span></td>
                    <td><textarea class="devanagari inl-ne" rows="3">${esc(neText)}</textarea></td>
                    <td><textarea class="devanagari inl-hi" rows="3">${esc(hiText)}</textarea></td>
                    <td><textarea class="inl-en" rows="3">${esc(enText)}</textarea></td>
                    <td><button class="btn btn-xs" data-open-b="${esc(b.id)}">Open</button></td>
                  </tr>
                `;
              }
              return `
                <tr data-open-b="${esc(b.id)}">
                  <td><strong>§${b.blockNumber}</strong></td>
                  <td><span class="engine-pill ${b.blockType === 'EMBEDDED_SHLOKA' ? 'direct' : ''}">${esc(b.blockType)}</span></td>
                  <td class="devanagari">${esc(String(neText).slice(0, 80) || '—')}</td>
                  <td class="devanagari">${esc(String(hiText).slice(0, 80) || '—')}</td>
                  <td>${esc(String(enText).slice(0, 80) || '—')}</td>
                  <td>
                    <span class="lang-dots">
                      <span class="lang-dot ${hasEn ? 'on' : ''}" title="English"></span>
                      <span class="lang-dot ${hasNe ? 'on' : ''}" title="Nepali"></span>
                      <span class="lang-dot ${hasHi ? 'on' : ''}" title="Hindi"></span>
                    </span>
                  </td>
                </tr>
              `;
            }).join('') || '<tr><td colspan="6" class="muted">No story blocks yet. Click "+ New Story Block" or "Bulk Paste Story".</td></tr>'}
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
          <h3 style="margin:0">Ritual Steps (${steps.length}) — All Languages (EN · NE · HI)</h3>
          <span class="muted">Ordered Samagri, Sankalpa, Puja &amp; Aarti steps across English, Nepali &amp; Hindi</span>
        </div>
        <table class="data-table">
          <thead><tr><th style="width:55px">Step</th><th style="width:110px">Type</th><th>English</th><th>नेपाली (Nepali)</th><th>हिन्दी (Hindi)</th></tr></thead>
          <tbody>
            ${steps.map(st => `
              <tr data-open-st="${esc(st.id)}">
                <td><strong>#${st.stepNumber}</strong></td>
                <td><span class="engine-pill vidhi">${esc(st.stepType)}</span></td>
                <td><strong>${esc(st.titleTranslations?.en || '—')}</strong><br/><span class="muted">${esc((st.instructionTranslations?.en || '').slice(0, 70))}</span></td>
                <td class="devanagari"><strong>${esc(st.titleTranslations?.ne || '—')}</strong><br/><span class="muted">${esc((st.instructionTranslations?.ne || '').slice(0, 70))}</span></td>
                <td class="devanagari"><strong>${esc(st.titleTranslations?.hi || '—')}</strong><br/><span class="muted">${esc((st.instructionTranslations?.hi || '').slice(0, 70))}</span></td>
              </tr>
            `).join('') || '<tr><td colspan="5" class="muted">No ritual steps yet. Click "+ New Vidhi Step".</td></tr>'}
          </tbody>
        </table>
      </div>
    `;
  } else {
    headerActions = `
      <button class="btn btn-primary" id="btnAddVerse">+ New Verse</button>
      <button class="btn" id="btnBulkPaste">📋 Bulk Paste Shlokas</button>
      <button class="btn btn-ai" id="btnAiTranslateCh">✦ AI Translate Chapter (EN·NE·HI)</button>
      <button class="btn" id="btnExportChCsv">⬇ CSV</button>
    `;
    contentSection = `
      <div class="card">
        <div class="editor-header">
          <div>
            <h3 style="margin:0">Verses (${ch.verses.length}) — Multi-Language Table (Sanskrit · English · नेपाली · हिन्दी)</h3>
            <span class="muted">Click any row to open full 3-language Verse Desk, or toggle "Quick Inline Edit Table" for rapid spreadsheet editing</span>
          </div>
          <div class="editor-actions">
            <button class="btn btn-sm ${state.inlineTableMode ? 'btn-primary' : ''}" id="btnToggleInlineTable">✎ ${state.inlineTableMode ? 'Exit Inline Table' : 'Quick Inline Edit Table (All Languages)'}</button>
            ${state.inlineTableMode ? `<button class="btn btn-sm btn-ok" id="btnSaveInlineTable">✓ Save All Table Edits</button>` : ''}
          </div>
        </div>
        <table class="data-table">
          <thead>
            <tr>
              <th style="width:58px">Verse</th>
              <th>Sanskrit / Source</th>
              <th>English Meaning</th>
              <th>नेपाली अर्थ (Nepali)</th>
              <th>हिन्दी अर्थ (Hindi)</th>
              <th style="width:70px">Langs</th>
            </tr>
          </thead>
          <tbody>
            ${ch.verses.map(v => {
              const enM = v.asItIsMeaning || v.translations?.en?.meaning || '';
              const neM = v.translations?.ne?.meaning || '';
              const hiM = v.translations?.hi?.meaning || '';
              const hasEn = Boolean(enM.trim());
              const hasNe = Boolean(neM.trim());
              const hasHi = Boolean(hiM.trim());
              if (state.inlineTableMode) {
                return `
                  <tr data-inline-v="${esc(v.id)}" data-vnum="${v.verseNumber}">
                    <td><strong>${ch.chapterNumber}.${v.verseNumber}</strong></td>
                    <td><textarea class="devanagari inl-sa" rows="3">${esc(v.sanskritVerse || '')}</textarea></td>
                    <td><textarea class="inl-en" rows="3">${esc(enM)}</textarea></td>
                    <td><textarea class="devanagari inl-ne" rows="3">${esc(neM)}</textarea></td>
                    <td><textarea class="devanagari inl-hi" rows="3">${esc(hiM)}</textarea></td>
                    <td><button class="btn btn-xs" data-open-v="${esc(v.id)}">Desk</button></td>
                  </tr>
                `;
              }
              return `
                <tr data-open-v="${esc(v.id)}">
                  <td><strong>${ch.chapterNumber}.${v.verseNumber}</strong></td>
                  <td class="devanagari">${esc((v.sanskritVerse || '').split('\n')[0].slice(0, 55))}</td>
                  <td>${esc(enM.slice(0, 65) || '—')}</td>
                  <td class="devanagari">${esc(neM.slice(0, 65) || '—')}</td>
                  <td class="devanagari">${esc(hiM.slice(0, 65) || '—')}</td>
                  <td>
                    <span class="lang-dots">
                      <span class="lang-dot ${hasEn ? 'on' : ''}" title="English"></span>
                      <span class="lang-dot ${hasNe ? 'on' : ''}" title="Nepali"></span>
                      <span class="lang-dot ${hasHi ? 'on' : ''}" title="Hindi"></span>
                    </span>
                  </td>
                </tr>
              `;
            }).join('') || '<tr><td colspan="6" class="muted">No verses yet. Click "+ New Verse", "Bulk Paste Shlokas", or use the AI Assistant!</td></tr>'}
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
          <h2 class="editor-title">Ch ${ch.chapterNumber}: ${esc(ch.titleEnglish)} <span class="devanagari muted">${esc(ch.titleSanskrit || '')}</span></h2>
        </div>
        <div class="editor-actions">
          ${headerActions}
          <button class="btn btn-ok" id="btnSaveCh">Save</button>
          <button class="btn btn-danger" id="btnDelCh">Delete</button>
        </div>
      </div>

      ${renderAiFormToolbar('chapter', 'Optional hint (e.g. "Fill chapter titles, summaries, and Vedantic reflections in English, Nepali, and Hindi")...')}

      <div class="form-grid" style="margin-bottom:10px">
        <label class="col-span-2">Sanskrit / Original Native Chapter Title
          <input type="text" id="chSa" class="devanagari" value="${esc(ch.titleSanskrit)}" />
        </label>
      </div>

      <div class="lang-card-grid">
        <div class="lang-col-card">
          <div class="lang-col-header"><span>English (EN)</span><span class="lang-badge ${ch.titleEnglish ? 'ready' : ''}">EN</span></div>
          <label>English Chapter Title
            <input type="text" id="chEn" value="${esc(ch.titleEnglish)}" />
          </label>
          <label>Chapter Summary (English)
            <textarea id="chSummary" rows="2">${esc(ch.summary || chSummaries.en || '')}</textarea>
          </label>
          <label>Vedantic Explanation / Reflection (English)
            <textarea id="chVedEn" rows="3" placeholder="Inner Advaita / symbolic meaning...">${esc(vr.en || '')}</textarea>
          </label>
        </div>

        <div class="lang-col-card">
          <div class="lang-col-header"><span>नेपाली (Nepali)</span><span class="lang-badge ${chTitles.ne || chSummaries.ne || vr.ne ? 'ready' : ''}">NE</span></div>
          <label>नेपाली अध्याय शीर्षक (Nepali Title)
            <input type="text" id="chTitleNe" class="devanagari" value="${esc(chTitles.ne || '')}" placeholder="अध्याय शीर्षक (नेपाली)..." />
          </label>
          <label>अध्याय सारांश (Nepali Summary)
            <textarea id="chSummaryNe" class="devanagari" rows="2" placeholder="नेपालीमा अध्याय सारांश...">${esc(chSummaries.ne || '')}</textarea>
          </label>
          <label>नेपाली वेदान्त चिन्तन (Nepali Vedantic Reflection)
            <textarea id="chVedNe" class="devanagari" rows="3" placeholder="अध्यात्मिक वेदान्त अर्थ...">${esc(vr.ne || '')}</textarea>
          </label>
        </div>

        <div class="lang-col-card">
          <div class="lang-col-header"><span>हिन्दी (Hindi)</span><span class="lang-badge ${chTitles.hi || chSummaries.hi || vr.hi ? 'ready' : ''}">HI</span></div>
          <label>हिन्दी अध्याय शीर्षक (Hindi Title)
            <input type="text" id="chTitleHi" class="devanagari" value="${esc(chTitles.hi || '')}" placeholder="अध्याय शीर्षक (हिन्दी)..." />
          </label>
          <label>अध्याय सारांश (Hindi Summary)
            <textarea id="chSummaryHi" class="devanagari" rows="2" placeholder="हिन्दी में अध्याय सारांश...">${esc(chSummaries.hi || '')}</textarea>
          </label>
          <label>हिन्दी वेदान्त चिन्तन (Hindi Vedantic Reflection)
            <textarea id="chVedHi" class="devanagari" rows="3" placeholder="आध्यात्मिक वेदान्त अर्थ...">${esc(vr.hi || '')}</textarea>
          </label>
        </div>
      </div>
    </div>
    ${contentSection}
  `;

  bindAiFormToolbar('chapter');

  $('bcScripture').onclick = e => { e.preventDefault(); openScripture(ch.scriptureId); };
  el.querySelectorAll('.card:first-child input:not([id^=aiFormHint_]), .card:first-child textarea').forEach(inp => inp.addEventListener('input', () => scheduleAutoSave()));
  $('btnSaveCh').onclick = () => saveCurrentChapter(true);
  $('btnDelCh').onclick = async () => {
    if (!confirm(`Delete Chapter ${ch.chapterNumber} and all its content? (Undo available)`)) return;
    await api(`/api/chapters/${encodeURIComponent(ch.id)}`, { method: 'DELETE' });
    await refreshTree();
    await openScripture(ch.scriptureId);
    toast('Chapter deleted');
  };

  if ($('btnToggleInlineTable')) {
    $('btnToggleInlineTable').onclick = () => {
      state.inlineTableMode = !state.inlineTableMode;
      openChapter(ch.id);
    };
  }

  if ($('btnSaveInlineTable')) {
    $('btnSaveInlineTable').onclick = async () => {
      const btn = $('btnSaveInlineTable');
      btn.disabled = true;
      btn.textContent = 'Saving...';
      try {
        const changeset = { verses: [], reading_blocks: [] };
        el.querySelectorAll('tr[data-inline-v]').forEach(tr => {
          const vId = tr.dataset.inlineV;
          const vNum = Number(tr.dataset.vnum);
          const sa = tr.querySelector('.inl-sa').value.trim();
          const en = tr.querySelector('.inl-en').value.trim();
          const ne = tr.querySelector('.inl-ne').value.trim();
          const hi = tr.querySelector('.inl-hi').value.trim();
          changeset.verses.push({
            id: vId,
            scriptureId: ch.scriptureId,
            chapterNumber: ch.chapterNumber,
            verseNumber: vNum,
            sanskritVerse: sa,
            asItIsMeaning: en,
            translations: {
              ...(en ? { en: { meaning: en } } : {}),
              ...(ne ? { ne: { meaning: ne } } : {}),
              ...(hi ? { hi: { meaning: hi } } : {}),
            },
          });
        });
        el.querySelectorAll('tr[data-inline-b]').forEach(tr => {
          const bId = tr.dataset.inlineB;
          const bNum = Number(tr.dataset.bnum);
          const bType = tr.dataset.btype || 'PROSE';
          const ne = tr.querySelector('.inl-ne').value.trim();
          const hi = tr.querySelector('.inl-hi').value.trim();
          const en = tr.querySelector('.inl-en').value.trim();
          changeset.reading_blocks.push({
            id: bId,
            scriptureId: ch.scriptureId,
            chapterNumber: ch.chapterNumber,
            blockNumber: bNum,
            blockType: bType,
            primaryText: ne || en || hi,
            contentTranslations: {
              ...(ne ? { ne } : {}),
              ...(hi ? { hi } : {}),
              ...(en ? { en } : {}),
            },
          });
        });
        await api('/api/batch-update', {
          method: 'POST',
          body: JSON.stringify({ changeset, label: `inline_ch_${ch.id}` }),
        });
        await refreshTree();
        await openChapter(ch.id);
        toast('Saved all inline table edits across EN, NE & HI!', 'ok');
      } catch (err) {
        toast(err.message, 'err');
      } finally {
        btn.disabled = false;
        btn.textContent = '✓ Save All Table Edits';
      }
    };
  }

  if (engine === 'DIRECT_READING') {
    $('btnAddBlock').onclick = () => quickAddReadingBlock(ch.scriptureId, ch.chapterNumber);
    $('btnBulkStory').onclick = () => openBulkStoryModal(ch, sc);
    $('btnAiTranslateCh').onclick = async () => {
      if (!(ch.readingBlocks || []).length) return toast('Add story blocks to this chapter first.', 'err');
      await startBackgroundJob({
        type: 'translate_chapters',
        scriptureId: ch.scriptureId,
        chapterNumbers: [ch.chapterNumber],
      });
    };
    el.querySelectorAll('[data-open-b]').forEach(node => {
      node.onclick = e => { e.stopPropagation(); openReadingBlock(node.dataset.openB); };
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
    el.querySelectorAll('[data-open-v]').forEach(node => {
      node.onclick = e => { e.stopPropagation(); openVerse(node.dataset.openV); };
    });
  }
}

async function saveCurrentChapter(showToast = false) {
  if (state.selection?.type !== 'chapter' || !$('chEn')) return;
  setSaveStatus('Saving...');
  try {
    const titles = {
      en: $('chEn').value.trim(),
      sa: $('chSa').value.trim(),
    };
    if ($('chTitleNe')?.value.trim()) titles.ne = $('chTitleNe').value.trim();
    if ($('chTitleHi')?.value.trim()) titles.hi = $('chTitleHi').value.trim();

    const summaries = {
      en: $('chSummary').value.trim(),
    };
    if ($('chSummaryNe')?.value.trim()) summaries.ne = $('chSummaryNe').value.trim();
    if ($('chSummaryHi')?.value.trim()) summaries.hi = $('chSummaryHi').value.trim();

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
        summaries,
        vedanticReflection,
      }),
    });
    await refreshTree();
    setSaveStatus('Saved locally ✓');
    if (showToast) toast('Chapter saved in all languages!', 'ok');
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
  recordNav({ tab: 'scriptures', type: 'reading_block', id: b.id });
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

  el.innerHTML = `
    <div class="card">
      <div class="editor-header">
        <div>
          <div class="editor-breadcrumb">
            <a href="#" id="rbBcSc" style="color:var(--primary);text-decoration:none">${esc(b.scriptureId)}</a> ›
            <a href="#" id="rbBcCh" style="color:var(--primary);text-decoration:none">Chapter ${b.chapterNumber || 1}</a> ›
            Block ${b.blockNumber}
          </div>
          <h2 class="editor-title">Reading Block §${b.blockNumber} (${esc(sc.titleEnglish)})</h2>
        </div>
        <div class="editor-actions">
          <button class="btn btn-ok" id="btnSaveRb">Save (Ctrl+S)</button>
          <button class="btn btn-danger" id="btnDelRb">Delete</button>
        </div>
      </div>

      ${renderAiFormToolbar('reading_block', 'Paste story text in any language or enter a prompt to auto-fill Nepali, Hindi, English & Vedantic notes...')}

      <div class="form-grid" style="margin-bottom:10px">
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

        <label>Embedded Sanskrit Shloka / Mantra (Optional)
          <textarea id="rbSanskrit" class="devanagari" rows="2" placeholder="Optional Sanskrit shloka or mantra...">${esc(b.sanskritText || '')}</textarea>
        </label>
        <label>Transliteration (Optional)
          <textarea id="rbTranslit" rows="2" placeholder="Optional IAST transliteration...">${esc(b.transliteration || '')}</textarea>
        </label>

        <label class="col-span-2">Primary Narrative Text (Default Fallback in ${esc((sc.primaryLanguage || 'ne').toUpperCase())})
          <textarea id="rbPrimary" class="devanagari" rows="3" placeholder="Write story paragraph in Nepali/Hindi/English...">${esc(b.primaryText || '')}</textarea>
        </label>
      </div>

      <div class="studio-section-title">Story / Narrative Text &amp; Optional Vedantic Explanation in All Languages (NE · HI · EN)</div>
      <div class="lang-card-grid">
        <div class="lang-col-card">
          <div class="lang-col-header"><span>नेपाली (Nepali)</span><span class="lang-badge ${ct.ne ? 'ready' : ''}">NE ${ct.ne ? '✓' : ''}</span></div>
          <label>नेपाली कथा / पाठ (Nepali Text)
            <textarea id="rbNe" class="devanagari" rows="5">${esc(ct.ne || '')}</textarea>
          </label>
          <label>नेपाली वेदान्त टिप्पणी (Optional Vedantic Note)
            <textarea id="rbVedNe" class="devanagari" rows="3">${esc(ve.ne || '')}</textarea>
          </label>
        </div>

        <div class="lang-col-card">
          <div class="lang-col-header"><span>हिन्दी (Hindi)</span><span class="lang-badge ${ct.hi ? 'ready' : ''}">HI ${ct.hi ? '✓' : ''}</span></div>
          <label>हिन्दी कथा / पाठ (Hindi Text)
            <textarea id="rbHi" class="devanagari" rows="5">${esc(ct.hi || '')}</textarea>
          </label>
          <label>हिन्दी वेदान्त टिप्पणी (Optional Vedantic Note)
            <textarea id="rbVedHi" class="devanagari" rows="3">${esc(ve.hi || '')}</textarea>
          </label>
        </div>

        <div class="lang-col-card">
          <div class="lang-col-header"><span>English (EN)</span><span class="lang-badge ${ct.en ? 'ready' : ''}">EN ${ct.en ? '✓' : ''}</span></div>
          <label>English Narrative Text
            <textarea id="rbEn" rows="5">${esc(ct.en || '')}</textarea>
          </label>
          <label>English Vedantic Note (Optional)
            <textarea id="rbVedEn" rows="3">${esc(ve.en || '')}</textarea>
          </label>
        </div>
      </div>
    </div>
  `;

  bindAiFormToolbar('reading_block');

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
  el.querySelectorAll('input:not([id^=aiFormHint_]), select, textarea').forEach(inp => inp.addEventListener('input', () => scheduleAutoSave()));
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
        primaryText: $('rbPrimary').value || contentTranslations.ne || contentTranslations.en || contentTranslations.hi || '',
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
    if (showToast) toast('Reading block saved in all languages!', 'ok');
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
  recordNav({ tab: 'scriptures', type: 'vidhi_step', id: st.id });
  const chId = findChapterId(st.scriptureId, st.chapterNumber || 1);
  renderSidebar();
  updateAiContext();

  $('emptyState').classList.add('hidden');
  const el = $('editorContent');
  el.classList.remove('hidden');

  const tt = st.titleTranslations || {};
  const it = st.instructionTranslations || {};
  const mm = st.mantraMeaningTranslations || {};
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

      ${renderAiFormToolbar('vidhi_step', 'Enter ritual step name or mantra (e.g. "Sankalpa" or "Deepa Prajwalana") to auto-fill EN, NE & HI...')}

      <div class="form-grid" style="margin-bottom:10px">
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
        <label>Mantra Sanskrit (Devanagari, Optional)
          <textarea id="stMantra" class="devanagari" rows="2">${esc(st.mantraSanskrit || '')}</textarea>
        </label>
        <label>Mantra Transliteration (IAST, Optional)
          <textarea id="stMantraTranslit" rows="2">${esc(st.mantraTransliteration || '')}</textarea>
        </label>
      </div>

      <div class="studio-section-title">Step Title, Instructions, Mantra Meaning &amp; Vedantic Symbolism (EN · NE · HI)</div>
      <div class="lang-card-grid">
        <div class="lang-col-card">
          <div class="lang-col-header"><span>English (EN)</span><span class="lang-badge ${tt.en && it.en ? 'ready' : ''}">EN ${tt.en && it.en ? '✓' : ''}</span></div>
          <label>Title (English)
            <input type="text" id="stTitleEn" value="${esc(tt.en || '')}" />
          </label>
          <label>Instruction (English)
            <textarea id="stInstEn" rows="3">${esc(it.en || '')}</textarea>
          </label>
          <label>Mantra Meaning (English)
            <textarea id="stMantraMeanEn" rows="2">${esc(mm.en || '')}</textarea>
          </label>
          <label>Optional Vedantic Symbolism (English)
            <textarea id="stSymEn" rows="2">${esc(vs.en || '')}</textarea>
          </label>
        </div>

        <div class="lang-col-card">
          <div class="lang-col-header"><span>नेपाली (Nepali)</span><span class="lang-badge ${tt.ne && it.ne ? 'ready' : ''}">NE ${tt.ne && it.ne ? '✓' : ''}</span></div>
          <label>शीर्षक (Nepali Title)
            <input type="text" id="stTitleNe" class="devanagari" value="${esc(tt.ne || '')}" />
          </label>
          <label>पूजा विधि निर्देश (Nepali Instruction)
            <textarea id="stInstNe" class="devanagari" rows="3">${esc(it.ne || '')}</textarea>
          </label>
          <label>मन्त्रको अर्थ (Nepali Mantra Meaning)
            <textarea id="stMantraMeanNe" class="devanagari" rows="2">${esc(mm.ne || '')}</textarea>
          </label>
          <label>वेदान्त प्रतीक अर्थ (Nepali Symbolism)
            <textarea id="stSymNe" class="devanagari" rows="2">${esc(vs.ne || '')}</textarea>
          </label>
        </div>

        <div class="lang-col-card">
          <div class="lang-col-header"><span>हिन्दी (Hindi)</span><span class="lang-badge ${tt.hi && it.hi ? 'ready' : ''}">HI ${tt.hi && it.hi ? '✓' : ''}</span></div>
          <label>शीर्षक (Hindi Title)
            <input type="text" id="stTitleHi" class="devanagari" value="${esc(tt.hi || '')}" />
          </label>
          <label>पूजा विधि निर्देश (Hindi Instruction)
            <textarea id="stInstHi" class="devanagari" rows="3">${esc(it.hi || '')}</textarea>
          </label>
          <label>मन्त्र का अर्थ (Hindi Mantra Meaning)
            <textarea id="stMantraMeanHi" class="devanagari" rows="2">${esc(mm.hi || '')}</textarea>
          </label>
          <label>वेदान्त प्रतीक अर्थ (Hindi Symbolism)
            <textarea id="stSymHi" class="devanagari" rows="2">${esc(vs.hi || '')}</textarea>
          </label>
        </div>
      </div>
    </div>
  `;
  bindAiFormToolbar('vidhi_step');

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
  el.querySelectorAll('input:not([id^=aiFormHint_]), select, textarea').forEach(inp => inp.addEventListener('input', () => scheduleAutoSave()));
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
        titleTranslations: {
          en: $('stTitleEn').value.trim(),
          ne: $('stTitleNe').value.trim(),
          hi: $('stTitleHi')?.value.trim() || '',
        },
        instructionTranslations: {
          en: $('stInstEn').value.trim(),
          ne: $('stInstNe').value.trim(),
          hi: $('stInstHi')?.value.trim() || '',
        },
        mantraSanskrit: $('stMantra').value,
        mantraTransliteration: $('stMantraTranslit')?.value || '',
        mantraMeaningTranslations: {
          en: $('stMantraMeanEn')?.value.trim() || '',
          ne: $('stMantraMeanNe')?.value.trim() || '',
          hi: $('stMantraMeanHi')?.value.trim() || '',
        },
        vedanticSymbolism: {
          en: $('stSymEn').value.trim(),
          ne: $('stSymNe')?.value.trim() || '',
          hi: $('stSymHi')?.value.trim() || '',
        },
      }),
    });
    state.activeRecord = saved;
    await refreshTree();
    setSaveStatus('Saved locally ✓');
    if (showToast) toast('Vidhi step saved in all languages!', 'ok');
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

function mergeWordsAcrossLangs(v) {
  const enWords = Array.isArray(v.wordBreakdown) ? v.wordBreakdown : (Array.isArray(v.translations?.en?.words) ? v.translations.en.words : []);
  const neWords = Array.isArray(v.translations?.ne?.words) ? v.translations.ne.words : [];
  const hiWords = Array.isArray(v.translations?.hi?.words) ? v.translations.hi.words : [];
  const maxLen = Math.max(enWords.length, neWords.length, hiWords.length);
  const merged = [];
  for (let i = 0; i < maxLen; i++) {
    const ew = enWords[i] || {};
    const nw = neWords[i] || {};
    const hw = hiWords[i] || {};
    merged.push({
      sanskritWord: ew.sanskritWord || nw.sanskritWord || hw.sanskritWord || '',
      transliteration: ew.transliteration || nw.transliteration || hw.transliteration || '',
      grammaticalRole: ew.grammaticalRole || nw.grammaticalRole || hw.grammaticalRole || '',
      directMeaning: ew.directMeaning || ew.meaning || '',
      grammaticalRoleNe: nw.grammaticalRole || '',
      directMeaningNe: nw.directMeaning || nw.meaning || '',
      grammaticalRoleHi: hw.grammaticalRole || '',
      directMeaningHi: hw.directMeaning || hw.meaning || '',
    });
  }
  return merged;
}

function switchVerseSubtab(tab) {
  state.verseSubtab = tab;
  const el = $('editorContent');
  if (!el) return;
  el.querySelectorAll('[data-vtab]').forEach(x => x.classList.toggle('active', x.dataset.vtab === tab));

  const langGridWrap = $('vLangGridWrap');
  const langGrid = $('vLangGrid');
  const wordsPanel = el.querySelector('[data-vpanel="words"]');
  const extrasPanel = el.querySelector('[data-vpanel="extras"]');

  if (['all', 'en', 'ne', 'hi'].includes(tab)) {
    langGridWrap?.classList.remove('hidden');
    wordsPanel?.classList.add('hidden');
    extrasPanel?.classList.add('hidden');
    if (langGrid) {
      langGrid.style.gridTemplateColumns = tab === 'all' ? 'repeat(3, 1fr)' : '1fr';
      langGrid.querySelectorAll('[data-lang-col]').forEach(col => {
        col.classList.toggle('hidden', tab !== 'all' && col.dataset.langCol !== tab);
      });
    }
  } else {
    langGridWrap?.classList.add('hidden');
    wordsPanel?.classList.toggle('hidden', tab !== 'words');
    extrasPanel?.classList.toggle('hidden', tab !== 'extras');
  }
}

// ---- Verse Writing Desk (All Languages Side-by-Side + Multilingual Word Breakdown + AI Form Auto-Fill) ----
async function openVerse(id) {
  const v = await api(`/api/verses/${encodeURIComponent(id)}`);
  state.selection = { type: 'verse', id: v.id, scriptureId: v.scriptureId, chapterNumber: v.chapterNumber };
  state.activeRecord = v;
  recordNav({ tab: 'scriptures', type: 'verse', id: v.id });
  state.expanded.add(`sc:${v.scriptureId}`);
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
  const mergedWords = mergeWordsAcrossLangs(v);
  const enReady = Boolean((v.asItIsMeaning || trEn.meaning || '').trim());
  const neReady = Boolean((trNe.meaning || '').trim());
  const hiReady = Boolean((trHi.meaning || '').trim());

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
          <button class="btn btn-ok btn-sm" id="btnSaveV" title="Ctrl+S">Save</button>
          <button class="btn btn-primary btn-sm" id="btnSaveNextV" title="Ctrl+Enter">Save &amp; Next →</button>
          <button class="btn btn-danger btn-sm" id="btnDelV">Delete</button>
        </div>
      </div>

      ${renderAiFormToolbar('verse', 'Optional instruction or paste raw shloka/meaning here, then click ✦ Auto-Fill to populate EN, NE, HI & Word-by-Word...')}

      <div class="form-grid">
        <label class="col-span-2">Sanskrit / Original Shloka (Devanagari) *
          <textarea id="vSanskrit" class="devanagari" rows="3" placeholder="Enter original shloka in Devanagari...">${esc(v.sanskritVerse || '')}</textarea>
        </label>
        <label>Transliteration (IAST / Roman)
          <textarea id="vTranslit" rows="2" placeholder="oṁ īśā vāsyam...">${esc(v.transliteration || '')}</textarea>
        </label>
        <label>Anvaya (Sanskrit Prose Word Order)
          <textarea id="vAnvaya" class="devanagari" rows="2" placeholder="Natural prose order...">${esc(v.anvaya || trEn.anvaya || '')}</textarea>
        </label>
      </div>

      <div class="subtabs" id="verseSubtabs">
        <button class="subtab ${state.verseSubtab === 'all' ? 'active' : ''}" data-vtab="all">🌐 All Languages Side-by-Side (EN · NE · HI)</button>
        <button class="subtab ${state.verseSubtab === 'en' ? 'active' : ''}" data-vtab="en">English ${enReady ? '✓' : ''}</button>
        <button class="subtab ${state.verseSubtab === 'ne' ? 'active' : ''}" data-vtab="ne">नेपाली (Nepali) ${neReady ? '✓' : ''}</button>
        <button class="subtab ${state.verseSubtab === 'hi' ? 'active' : ''}" data-vtab="hi">हिन्दी (Hindi) ${hiReady ? '✓' : ''}</button>
        <button class="subtab ${state.verseSubtab === 'words' ? 'active' : ''}" data-vtab="words">🔤 Word-by-Word EN·NE·HI (${mergedWords.length})</button>
        <button class="subtab ${state.verseSubtab === 'extras' ? 'active' : ''}" data-vtab="extras">⚙ Extras</button>
      </div>

      <!-- Unified 3-Language Side-by-Side / Single-Language Panel -->
      <div id="vLangGridWrap">
        <div class="lang-card-grid" id="vLangGrid">
          <!-- English -->
          <div class="lang-col-card" data-lang-col="en">
            <div class="lang-col-header">
              <span>English (EN)</span>
              <span class="lang-badge ${enReady ? 'ready' : ''}">EN ${enReady ? '✓' : 'Empty'}</span>
            </div>
            <label>Direct Meaning (As-It-Is — English)
              <textarea id="vEnMeaning" rows="3">${esc(v.asItIsMeaning || trEn.meaning || '')}</textarea>
            </label>
            <label>Vedantic Explanation / Commentary (English)
              <textarea id="vEnComm" rows="5">${esc(v.vedanticExplanation || trEn.commentary || '')}</textarea>
            </label>
            <label>Contemplation Question (English)
              <input type="text" id="vEnQ" value="${esc(v.contemplationQuestion || trEn.contemplation || '')}" />
            </label>
          </div>

          <!-- Nepali -->
          <div class="lang-col-card" data-lang-col="ne">
            <div class="lang-col-header">
              <span>नेपाली (Nepali)</span>
              <span class="lang-badge ${neReady ? 'ready' : ''}">NE ${neReady ? '✓' : 'Empty'}</span>
            </div>
            <label>नेपाली अर्थ (Direct Meaning — Nepali)
              <textarea id="vNeMeaning" class="devanagari" rows="3">${esc(trNe.meaning || '')}</textarea>
            </label>
            <label>नेपाली वेदान्त व्याख्या (Commentary — Nepali)
              <textarea id="vNeComm" class="devanagari" rows="5">${esc(trNe.commentary || '')}</textarea>
            </label>
            <label>चिन्तन प्रश्न (Contemplation — Nepali)
              <input type="text" id="vNeQ" class="devanagari" value="${esc(trNe.contemplation || '')}" />
            </label>
            <label>नेपाली अन्वय (Prose Order — Nepali)
              <textarea id="vNeAnvaya" class="devanagari" rows="2">${esc(trNe.anvaya || v.anvaya || '')}</textarea>
            </label>
          </div>

          <!-- Hindi -->
          <div class="lang-col-card" data-lang-col="hi">
            <div class="lang-col-header">
              <span>हिन्दी (Hindi)</span>
              <span class="lang-badge ${hiReady ? 'ready' : ''}">HI ${hiReady ? '✓' : 'Empty'}</span>
            </div>
            <label>हिन्दी अर्थ (Direct Meaning — Hindi)
              <textarea id="vHiMeaning" class="devanagari" rows="3">${esc(trHi.meaning || '')}</textarea>
            </label>
            <label>हिन्दी वेदान्त व्याख्या (Commentary — Hindi)
              <textarea id="vHiComm" class="devanagari" rows="5">${esc(trHi.commentary || '')}</textarea>
            </label>
            <label>चिन्तन प्रश्न (Contemplation — Hindi)
              <input type="text" id="vHiQ" class="devanagari" value="${esc(trHi.contemplation || '')}" />
            </label>
            <label>हिन्दी अन्वय (Prose Order — Hindi)
              <textarea id="vHiAnvaya" class="devanagari" rows="2">${esc(trHi.anvaya || v.anvaya || '')}</textarea>
            </label>
          </div>
        </div>
      </div>

      <!-- Word-by-Word (All 3 Languages EN / NE / HI) -->
      <div class="vtab-panel hidden" data-vpanel="words">
        <div style="margin-bottom:8px;display:flex;justify-content:space-between;align-items:center">
          <span class="muted">Word-by-word Sanskrit breakdown across English, नेपाली (Nepali), and हिन्दी (Hindi)</span>
          <button class="btn btn-sm" id="btnAddWordRow">+ Add Word</button>
        </div>
        <div class="word-row-header">
          <span>Sanskrit Word</span>
          <span>IAST Translit</span>
          <span>Grammar Role</span>
          <span>English Meaning</span>
          <span>नेपाली अर्थ (Nepali)</span>
          <span>हिन्दी अर्थ (Hindi)</span>
          <span></span>
        </div>
        <div id="wordRowsList"></div>
      </div>

      <!-- Extras -->
      <div class="vtab-panel hidden" data-vpanel="extras">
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

  bindAiFormToolbar('verse');
  renderWordRows(mergedWords);
  switchVerseSubtab(state.verseSubtab);

  $('verseSubtabs').onclick = e => {
    const b = e.target.closest('[data-vtab]');
    if (!b) return;
    switchVerseSubtab(b.dataset.vtab);
  };

  $('btnAddWordRow').onclick = () => {
    appendWordRow({ sanskritWord: '', transliteration: '', grammaticalRole: '', directMeaning: '', directMeaningNe: '', directMeaningHi: '' });
  };

  $('vBcSc').onclick = e => { e.preventDefault(); openScripture(v.scriptureId); };
  $('vBcCh').onclick = e => {
    e.preventDefault();
    const chId = findChapterId(v.scriptureId, v.chapterNumber);
    if (chId) openChapter(chId);
  };

  $('btnPrevV').onclick = () => navigateAdjacentVerse(-1);
  $('btnNextV').onclick = () => navigateAdjacentVerse(1);
  $('btnSaveV').onclick = () => saveCurrentVerse(true);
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
    runFormAutoFillForActive({ formType: 'verse', overwrite: false, autoSave: false });
  };

  el.querySelectorAll('input:not([id^=aiFormHint_]), textarea').forEach(inp => {
    inp.addEventListener('input', () => scheduleAutoSave());
  });
}

function renderWordRows(words) {
  const list = $('wordRowsList');
  if (!list) return;
  list.innerHTML = '';
  for (const w of words) appendWordRow(w);
}

function appendWordRow(w) {
  const row = document.createElement('div');
  row.className = 'word-row';
  row.dataset.grNe = w.grammaticalRoleNe || '';
  row.dataset.grHi = w.grammaticalRoleHi || '';
  row.innerHTML = `
    <input type="text" class="devanagari w-sa" placeholder="संस्कृत शब्द" value="${esc(w.sanskritWord || '')}" />
    <input type="text" class="w-tr" placeholder="IAST" value="${esc(w.transliteration || '')}" />
    <input type="text" class="w-gr" placeholder="Grammar" value="${esc(w.grammaticalRole || '')}" />
    <input type="text" class="w-mn" placeholder="English meaning" value="${esc(w.directMeaning || '')}" />
    <input type="text" class="devanagari w-mn-ne" placeholder="नेपाली अर्थ" value="${esc(w.directMeaningNe || '')}" />
    <input type="text" class="devanagari w-mn-hi" placeholder="हिन्दी अर्थ" value="${esc(w.directMeaningHi || '')}" />
    <button class="btn btn-xs btn-ghost" title="Remove">✕</button>
  `;
  row.querySelector('button').onclick = () => { row.remove(); scheduleAutoSave(); };
  row.querySelectorAll('input').forEach(i => i.addEventListener('input', () => scheduleAutoSave()));
  $('wordRowsList').appendChild(row);
}

function readWordRowsMultilang() {
  const enRows = [];
  const neRows = [];
  const hiRows = [];
  document.querySelectorAll('#wordRowsList .word-row').forEach(r => {
    const sanskritWord = r.querySelector('.w-sa').value.trim();
    const transliteration = r.querySelector('.w-tr').value.trim();
    const grammaticalRole = r.querySelector('.w-gr').value.trim();
    const directMeaning = r.querySelector('.w-mn').value.trim();
    const directMeaningNe = r.querySelector('.w-mn-ne')?.value.trim() || '';
    const directMeaningHi = r.querySelector('.w-mn-hi')?.value.trim() || '';
    const grNe = r.dataset.grNe || grammaticalRole;
    const grHi = r.dataset.grHi || grammaticalRole;
    if (sanskritWord || directMeaning || directMeaningNe || directMeaningHi) {
      enRows.push({ sanskritWord, transliteration, grammaticalRole, directMeaning });
      if (directMeaningNe || sanskritWord) {
        neRows.push({ sanskritWord, transliteration, grammaticalRole: grNe, directMeaning: directMeaningNe || directMeaning });
      }
      if (directMeaningHi || sanskritWord) {
        hiRows.push({ sanskritWord, transliteration, grammaticalRole: grHi, directMeaning: directMeaningHi || directMeaning });
      }
    }
  });
  return { enRows, neRows, hiRows };
}

async function saveCurrentVerse(showToast = false) {
  if (state.selection?.type !== 'verse' || !$('vSanskrit')) return;
  const v = state.activeRecord;
  setSaveStatus('Saving...');
  try {
    const enMeaning = $('vEnMeaning').value.trim();
    const enComm = $('vEnComm').value.trim();
    const enQ = $('vEnQ').value.trim();
    const enAnvaya = $('vAnvaya').value.trim();
    const neMeaning = $('vNeMeaning').value.trim();
    const neComm = $('vNeComm').value.trim();
    const neQ = $('vNeQ').value.trim();
    const neAnvaya = $('vNeAnvaya')?.value.trim() || enAnvaya;
    const hiMeaning = $('vHiMeaning').value.trim();
    const hiComm = $('vHiComm').value.trim();
    const hiQ = $('vHiQ').value.trim();
    const hiAnvaya = $('vHiAnvaya')?.value.trim() || enAnvaya;

    const { enRows, neRows, hiRows } = readWordRowsMultilang();

    const translations = { ...(v.translations || {}) };
    if (enMeaning || enComm || enQ || enAnvaya || enRows.length) {
      translations.en = {
        ...(translations.en || {}),
        meaning: enMeaning,
        commentary: enComm,
        contemplation: enQ,
        anvaya: enAnvaya,
        words: enRows,
        reviewStatus: 'reviewed',
      };
    }
    if (neMeaning || neComm || neQ || neAnvaya || neRows.length) {
      translations.ne = {
        ...(translations.ne || {}),
        meaning: neMeaning,
        commentary: neComm,
        contemplation: neQ,
        anvaya: neAnvaya,
        words: neRows,
        reviewStatus: 'reviewed',
      };
    }
    if (hiMeaning || hiComm || hiQ || hiAnvaya || hiRows.length) {
      translations.hi = {
        ...(translations.hi || {}),
        meaning: hiMeaning,
        commentary: hiComm,
        contemplation: hiQ,
        anvaya: hiAnvaya,
        words: hiRows,
        reviewStatus: 'reviewed',
      };
    }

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
        anvaya: enAnvaya,
        wordBreakdown: enRows,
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
    if (showToast) toast('Verse saved in English, Nepali & Hindi!', 'ok');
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
  if (state.prefs.autoSave === false) {
    setSaveStatus('Unsaved changes (Ctrl+S)');
    return;
  }
  setSaveStatus('Unsaved changes...');
  clearTimeout(state.autoSaveTimer);
  const delay = Math.max(300, Number(state.prefs.autoSaveDelayMs) || 650);
  state.autoSaveTimer = setTimeout(() => triggerActiveSave(false), delay);
}

function triggerActiveSave(showToast = true) {
  clearTimeout(state.autoSaveTimer);
  if (state.selection?.type === 'scripture') return saveCurrentScripture(showToast);
  if (state.selection?.type === 'chapter') return saveCurrentChapter(showToast);
  if (state.selection?.type === 'verse') return saveCurrentVerse(showToast);
  if (state.selection?.type === 'reading_block') return saveCurrentReadingBlock(showToast);
  if (state.selection?.type === 'vidhi_step') return saveCurrentVidhiStep(showToast);
  if (state.selection?.type === 'generic' && $('btnSaveGen')) $('btnSaveGen').click();
}

// ---- AI Form Auto-Fill Pipeline Controller ----
function collectActiveFormValues(formType) {
  if (formType === 'category') {
    return {
      realm: $('catRealm')?.value,
      titleEnglish: $('catTitleEn')?.value,
      titleSanskrit: $('catTitleSa')?.value,
      titleNepali: $('catTitleNe')?.value,
      titleHindi: $('catTitleHi')?.value,
      streamEnglish: $('catStream')?.value,
      descriptionEnglish: $('catDesc')?.value,
    };
  }
  if (formType === 'scripture') {
    return {
      id: state.selection?.id,
      titleEnglish: $('scEn')?.value,
      titleSanskrit: $('scSa')?.value,
      titleNepali: $('scTitleNe')?.value,
      titleHindi: $('scTitleHi')?.value,
      realm: $('scRealm')?.value,
      category: $('scCat')?.value,
      contentEngine: $('scEngine')?.value,
      authenticityTier: $('scTier')?.value,
      regionOrigin: $('scRegion')?.value,
      primaryLanguage: $('scPrimaryLang')?.value,
      authorEnglish: $('scAuthor')?.value,
      originEnglish: $('scOrigin')?.value,
      centralThemeEnglish: $('scTheme')?.value,
      summaryEnglish: $('scSummary')?.value,
      summaryNepali: $('scSummaryNe')?.value,
      summaryHindi: $('scSummaryHi')?.value,
    };
  }
  if (formType === 'chapter') {
    return {
      scriptureId: state.selection?.scriptureId,
      chapterNumber: state.selection?.chapterNumber,
      titleEnglish: $('chEn')?.value,
      titleSanskrit: $('chSa')?.value,
      titleNepali: $('chTitleNe')?.value,
      titleHindi: $('chTitleHi')?.value,
      summaryEnglish: $('chSummary')?.value,
      summaryNepali: $('chSummaryNe')?.value,
      summaryHindi: $('chSummaryHi')?.value,
      vedanticReflectionEnglish: $('chVedEn')?.value,
      vedanticReflectionNepali: $('chVedNe')?.value,
      vedanticReflectionHindi: $('chVedHi')?.value,
    };
  }
  if (formType === 'verse') {
    return {
      scriptureId: state.selection?.scriptureId,
      chapterNumber: state.selection?.chapterNumber,
      verseNumber: state.activeRecord?.verseNumber,
      reference: $('vRef')?.value,
      sanskritVerse: $('vSanskrit')?.value,
      transliteration: $('vTranslit')?.value,
      anvayaEnglish: $('vAnvaya')?.value,
      englishMeaning: $('vEnMeaning')?.value,
      englishCommentary: $('vEnComm')?.value,
      englishContemplation: $('vEnQ')?.value,
      nepaliMeaning: $('vNeMeaning')?.value,
      nepaliCommentary: $('vNeComm')?.value,
      nepaliContemplation: $('vNeQ')?.value,
      hindiMeaning: $('vHiMeaning')?.value,
      hindiCommentary: $('vHiComm')?.value,
      hindiContemplation: $('vHiQ')?.value,
    };
  }
  if (formType === 'reading_block') {
    return {
      scriptureId: state.selection?.scriptureId,
      chapterNumber: state.selection?.chapterNumber,
      blockNumber: state.activeRecord?.blockNumber,
      blockType: $('rbType')?.value,
      primaryText: $('rbPrimary')?.value,
      sanskritText: $('rbSanskrit')?.value,
      transliteration: $('rbTranslit')?.value,
      textNepali: $('rbNe')?.value,
      textHindi: $('rbHi')?.value,
      textEnglish: $('rbEn')?.value,
      vedanticEnglish: $('rbVedEn')?.value,
      vedanticNepali: $('rbVedNe')?.value,
      vedanticHindi: $('rbVedHi')?.value,
    };
  }
  if (formType === 'vidhi_step') {
    return {
      scriptureId: state.selection?.scriptureId,
      chapterNumber: state.selection?.chapterNumber,
      stepNumber: state.activeRecord?.stepNumber,
      stepType: $('stType')?.value,
      mantraSanskrit: $('stMantra')?.value,
      mantraTransliteration: $('stMantraTranslit')?.value,
      titleEnglish: $('stTitleEn')?.value,
      titleNepali: $('stTitleNe')?.value,
      titleHindi: $('stTitleHi')?.value,
      instructionEnglish: $('stInstEn')?.value,
      instructionNepali: $('stInstNe')?.value,
      instructionHindi: $('stInstHi')?.value,
      symbolismEnglish: $('stSymEn')?.value,
      symbolismNepali: $('stSymNe')?.value,
      symbolismHindi: $('stSymHi')?.value,
    };
  }
  // Generic forms (dictionary, concepts, faqs, canon)
  const out = {};
  document.querySelectorAll('#editorContent [data-gkey]').forEach(inp => {
    out[inp.dataset.gkey] = inp.value;
  });
  return out;
}

function applyAutoFillDataToForm(formType, d, overwrite = true) {
  let count = 0;
  const set = (id, val) => { if (setFieldVal(id, val, overwrite)) count++; };

  if (formType === 'category') {
    set('catTitleEn', d.titleEnglish);
    set('catTitleSa', d.titleSanskrit);
    set('catTitleNe', d.titleNepali);
    set('catTitleHi', d.titleHindi);
    set('catStream', d.streamEnglish);
    set('catStreamNe', d.streamNepali);
    set('catStreamHi', d.streamHindi);
    set('catDesc', d.descriptionEnglish);
    set('catDescNe', d.descriptionNepali);
    set('catDescHi', d.descriptionHindi);
    if (d.realm && $('catRealm')) $('catRealm').value = d.realm;
  } else if (formType === 'scripture') {
    set('scEn', d.titleEnglish);
    set('scSa', d.titleSanskrit);
    set('scTitleNe', d.titleNepali);
    set('scTitleHi', d.titleHindi);
    if (d.realm && $('scRealm')) $('scRealm').value = d.realm;
    if (d.category && $('scCat') && [...$('scCat').options].some(o => o.value === d.category)) $('scCat').value = d.category;
    if (d.contentEngine && $('scEngine')) $('scEngine').value = d.contentEngine;
    if (d.authenticityTier && $('scTier')) $('scTier').value = d.authenticityTier;
    if (d.regionOrigin && $('scRegion')) $('scRegion').value = d.regionOrigin;
    if (d.primaryLanguage && $('scPrimaryLang')) $('scPrimaryLang').value = d.primaryLanguage;
    if (typeof d.hasSanskrit === 'boolean' && $('scHasSanskrit')) $('scHasSanskrit').checked = d.hasSanskrit;
    if (typeof d.hasShlokas === 'boolean' && $('scHasShlokas')) $('scHasShlokas').checked = d.hasShlokas;
    if (typeof d.hasChapters === 'boolean' && $('scHasChapters')) $('scHasChapters').checked = d.hasChapters;
    if (typeof d.isLocalized === 'boolean' && $('scLocalized')) $('scLocalized').checked = d.isLocalized;
    set('scSymbol', d.badgeSymbol);
    set('scAuthor', d.authorEnglish);
    set('scAuthorNe', d.authorNepali);
    set('scAuthorHi', d.authorHindi);
    set('scOrigin', d.originEnglish);
    set('scOriginNe', d.originNepali);
    set('scOriginHi', d.originHindi);
    set('scTheme', d.centralThemeEnglish);
    set('scThemeNe', d.centralThemeNepali);
    set('scThemeHi', d.centralThemeHindi);
    set('scSummary', d.summaryEnglish);
    set('scSummaryNe', d.summaryNepali);
    set('scSummaryHi', d.summaryHindi);
  } else if (formType === 'chapter') {
    set('chEn', d.titleEnglish);
    set('chSa', d.titleSanskrit);
    set('chTitleNe', d.titleNepali);
    set('chTitleHi', d.titleHindi);
    set('chSummary', d.summaryEnglish);
    set('chSummaryNe', d.summaryNepali);
    set('chSummaryHi', d.summaryHindi);
    set('chVedEn', d.vedanticReflectionEnglish);
    set('chVedNe', d.vedanticReflectionNepali);
    set('chVedHi', d.vedanticReflectionHindi);
  } else if (formType === 'verse') {
    if ($('vSanskrit')?.value.trim() === 'ॐ') $('vSanskrit').value = '';
    set('vRef', d.reference);
    set('vSanskrit', d.sanskritVerse);
    set('vTranslit', d.transliteration);
    set('vAnvaya', d.anvayaEnglish);
    set('vNeAnvaya', d.anvayaNepali || d.anvayaEnglish);
    set('vHiAnvaya', d.anvayaHindi || d.anvayaEnglish);
    set('vEnMeaning', d.englishMeaning);
    set('vEnComm', d.englishCommentary);
    set('vEnQ', d.englishContemplation);
    set('vNeMeaning', d.nepaliMeaning);
    set('vNeComm', d.nepaliCommentary);
    set('vNeQ', d.nepaliContemplation);
    set('vHiMeaning', d.hindiMeaning);
    set('vHiComm', d.hindiCommentary);
    set('vHiQ', d.hindiContemplation);
    if (Array.isArray(d.keyConcepts) && d.keyConcepts.length) set('vConcepts', d.keyConcepts.join(', '));
    if (typeof d.isMahavakya === 'boolean' && $('vIsMaha')) $('vIsMaha').checked = d.isMahavakya;
    set('vMahaText', d.mahavakyaText);
    if (Array.isArray(d.wordBreakdown) && d.wordBreakdown.length) {
      const existingRows = document.querySelectorAll('#wordRowsList .word-row').length;
      if (overwrite || existingRows === 0) {
        renderWordRows(d.wordBreakdown);
        count += d.wordBreakdown.length;
      }
    }
  } else if (formType === 'reading_block') {
    if ($('rbPrimary')?.value.trim() === '...') $('rbPrimary').value = '';
    if ($('rbNe')?.value.trim() === '...') $('rbNe').value = '';
    if (d.blockType && $('rbType')) $('rbType').value = d.blockType;
    set('rbPrimary', d.primaryText);
    set('rbSanskrit', d.sanskritText);
    set('rbTranslit', d.transliteration);
    set('rbNe', d.textNepali);
    set('rbHi', d.textHindi);
    set('rbEn', d.textEnglish);
    set('rbVedEn', d.vedanticEnglish);
    set('rbVedNe', d.vedanticNepali);
    set('rbVedHi', d.vedanticHindi);
  } else if (formType === 'vidhi_step') {
    if ($('stInstEn')?.value.trim() === '...') $('stInstEn').value = '';
    if (d.stepType && $('stType')) $('stType').value = d.stepType;
    set('stMantra', d.mantraSanskrit);
    set('stMantraTranslit', d.mantraTransliteration);
    set('stTitleEn', d.titleEnglish);
    set('stTitleNe', d.titleNepali);
    set('stTitleHi', d.titleHindi);
    set('stInstEn', d.instructionEnglish);
    set('stInstNe', d.instructionNepali);
    set('stInstHi', d.instructionHindi);
    set('stMantraMeanEn', d.mantraMeaningEnglish);
    set('stMantraMeanNe', d.mantraMeaningNepali);
    set('stMantraMeanHi', d.mantraMeaningHindi);
    set('stSymEn', d.symbolismEnglish);
    set('stSymNe', d.symbolismNepali);
    set('stSymHi', d.symbolismHindi);
  } else {
    // Generic collections (dictionary, concepts, faqs, canon)
    document.querySelectorAll('#editorContent [data-gkey]').forEach(inp => {
      const k = inp.dataset.gkey;
      if (d[k] !== undefined && d[k] !== null && String(d[k]).trim()) {
        if (overwrite || !String(inp.value || '').trim()) {
          inp.value = String(d[k]).trim();
          flashInput(inp);
          count++;
        }
      }
    });
  }
  return count;
}

async function runFormAutoFillForActive({ formType, overwrite = false, autoSave = false, instruction = '' } = {}) {
  const resolvedType = formType || (state.selection?.type === 'generic' ? state.selection.collection : state.selection?.type);
  if (!resolvedType) {
    return toast('Open a category, scripture, chapter, verse, block, step, or item form first.', 'err');
  }

  const currentFormValues = collectActiveFormValues(resolvedType);
  const btnEmpty = $(`btnAiFillEmpty_${resolvedType}`);
  const btnAll = $(`btnAiFillAll_${resolvedType}`);
  const btnSave = $(`btnAiFillSave_${resolvedType}`);
  const activeBtn = autoSave ? btnSave : (overwrite ? btnAll : btnEmpty);
  const origLabel = activeBtn?.textContent;
  if (activeBtn) {
    activeBtn.disabled = true;
    activeBtn.textContent = '⏳ AI Auto-Filling Form (EN·NE·HI)...';
  }
  setSaveStatus('AI generating multilingual fields...');

  try {
    const res = await api('/api/ai/autofill-form', {
      method: 'POST',
      body: JSON.stringify({
        formType: resolvedType,
        currentFormValues,
        selection: state.selection || {},
        instruction,
        overwriteExisting: overwrite,
      }),
    });
    const filledCount = applyAutoFillDataToForm(resolvedType, res.formData || {}, overwrite);
    if (autoSave) {
      await triggerActiveSave(false);
      toast(`✦ AI auto-filled ${filledCount} field(s) in EN, NE & HI and saved to database!`, 'ok');
    } else {
      scheduleAutoSave();
      toast(`✦ AI auto-filled ${filledCount} field(s) across English, Nepali & Hindi!`, 'ok');
    }
  } catch (err) {
    setSaveStatus('AI Auto-Fill error');
    toast(err.message, 'err');
  } finally {
    if (activeBtn) {
      activeBtn.disabled = false;
      activeBtn.textContent = origLabel;
    }
  }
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

// ---- Generic Collections (Dictionary, Concepts, FAQs, Canon — Full Multi-Language EN · NE · HI) ----
async function loadGenericList(collection) {
  const { items } = await api(`/api/collection/${collection}`);
  state.genericItems = items;
  renderGenericSidebar();
}

function renderGenericSidebar() {
  const col = state.tab;
  const filter = $('treeFilter').value.trim().toLowerCase();
  const rows = state.genericItems.filter(it => !filter || JSON.stringify(it).toLowerCase().includes(filter));
  const labelOf = it => {
    if (it.sanskritWord) return `${it.sanskritWord} (${it.transliteration || ''})`;
    if (col === 'concepts') {
      if (state.langView === 'ne' && it.translations?.ne?.title) return it.translations.ne.title;
      if (state.langView === 'hi' && it.translations?.hi?.title) return it.translations.hi.title;
      return `${it.titleEnglish || ''}${it.titleSanskrit ? ` · ${it.titleSanskrit}` : ''}`;
    }
    if (col === 'faqs') {
      if (state.langView === 'ne' && it.questionNepali) return it.questionNepali;
      if (state.langView === 'hi' && it.questionHindi) return it.questionHindi;
      return it.questionEnglish || '';
    }
    return `${it.number}. ${it.nameEnglish}${it.nameSanskrit ? ` (${it.nameSanskrit})` : ''}`;
  };

  $('sidebarBody').innerHTML = `
    <div style="padding:4px 4px 8px">
      <button class="btn btn-sm btn-primary btn-block" id="btnNewGeneric">+ New ${col.slice(0, -1).toUpperCase()}</button>
    </div>
    ${rows.map(it => {
      const hasEn = Boolean(it.literalMeaning || it.coreDefinition || it.questionEnglish || it.briefTheme);
      const hasNe = Boolean(it.translations?.ne || it.questionNepali || it.literalMeaningNepali);
      const hasHi = Boolean(it.translations?.hi || it.questionHindi || it.literalMeaningHindi);
      return `
        <div class="tree-row ${state.selection?.id === it.id ? 'selected' : ''}" data-gen-id="${esc(it.id)}">
          <span class="tree-label">${esc(labelOf(it))}</span>
          <span class="lang-dots" title="EN / NE / HI">
            <span class="lang-dot ${hasEn ? 'on' : ''}"></span>
            <span class="lang-dot ${hasNe ? 'on' : ''}"></span>
            <span class="lang-dot ${hasHi ? 'on' : ''}"></span>
          </span>
        </div>
      `;
    }).join('')}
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
  state.activeRecord = item;
  recordNav({ tab: collection, type: 'generic', collection, id: item?.id || 'new' });
  renderGenericSidebar();
  updateAiContext();
  $('emptyState').classList.add('hidden');
  const el = $('editorContent');
  el.classList.remove('hidden');

  const trEn = item?.translations?.en || {};
  const trNe = item?.translations?.ne || {};
  const trHi = item?.translations?.hi || {};

  let formBodyHtml = '';
  if (collection === 'dictionary') {
    formBodyHtml = `
      <div class="form-grid" style="margin-bottom:10px">
        <label>Sanskrit Word (Devanagari) *
          <input type="text" class="devanagari" data-gkey="sanskritWord" value="${esc(item?.sanskritWord || '')}" />
        </label>
        <label>Transliteration (IAST) *
          <input type="text" data-gkey="transliteration" value="${esc(item?.transliteration || '')}" />
        </label>
        <label>Root &amp; Etymology Breakdown
          <input type="text" class="devanagari" data-gkey="rootAndBreakdown" value="${esc(item?.rootAndBreakdown || '')}" />
        </label>
        <label>Topic Category
          <input type="text" data-gkey="category" value="${esc(item?.category || '')}" />
        </label>
      </div>
      <div class="lang-card-grid">
        <div class="lang-col-card">
          <div class="lang-col-header"><span>English (EN)</span><span class="lang-badge ${item?.literalMeaning ? 'ready' : ''}">EN</span></div>
          <label>Grammatical Category (EN)<input type="text" data-gkey="grammaticalCategoryEnglish" value="${esc(item?.grammaticalCategory || trEn.grammaticalCategory || '')}" /></label>
          <label>Literal Meaning (EN)<textarea rows="3" data-gkey="literalMeaningEnglish">${esc(item?.literalMeaning || trEn.literalMeaning || '')}</textarea></label>
          <label>Vedantic Meaning (EN)<textarea rows="4" data-gkey="vedanticMeaningEnglish">${esc(item?.vedanticMeaning || trEn.vedanticMeaning || '')}</textarea></label>
          <label>Classical Analogy (EN)<textarea rows="3" data-gkey="classicalAnalogyEnglish">${esc(item?.classicalAnalogy || trEn.classicalAnalogy || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>नेपाली (Nepali)</span><span class="lang-badge ${trNe.literalMeaning ? 'ready' : ''}">NE</span></div>
          <label>व्याकरण कोटि (Nepali Grammar)<input type="text" class="devanagari" data-gkey="grammaticalCategoryNepali" value="${esc(trNe.grammaticalCategory || '')}" /></label>
          <label>शाब्दिक अर्थ (Nepali Literal Meaning)<textarea class="devanagari" rows="3" data-gkey="literalMeaningNepali">${esc(trNe.literalMeaning || '')}</textarea></label>
          <label>वेदान्त अर्थ (Nepali Vedantic Meaning)<textarea class="devanagari" rows="4" data-gkey="vedanticMeaningNepali">${esc(trNe.vedanticMeaning || '')}</textarea></label>
          <label>शास्त्रीय दृष्टान्त (Nepali Analogy)<textarea class="devanagari" rows="3" data-gkey="classicalAnalogyNepali">${esc(trNe.classicalAnalogy || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>हिन्दी (Hindi)</span><span class="lang-badge ${trHi.literalMeaning ? 'ready' : ''}">HI</span></div>
          <label>व्याकरण कोटि (Hindi Grammar)<input type="text" class="devanagari" data-gkey="grammaticalCategoryHindi" value="${esc(trHi.grammaticalCategory || '')}" /></label>
          <label>शाब्दिक अर्थ (Hindi Literal Meaning)<textarea class="devanagari" rows="3" data-gkey="literalMeaningHindi">${esc(trHi.literalMeaning || '')}</textarea></label>
          <label>वेदान्त अर्थ (Hindi Vedantic Meaning)<textarea class="devanagari" rows="4" data-gkey="vedanticMeaningHindi">${esc(trHi.vedanticMeaning || '')}</textarea></label>
          <label>शास्त्रीय दृष्टान्त (Hindi Analogy)<textarea class="devanagari" rows="3" data-gkey="classicalAnalogyHindi">${esc(trHi.classicalAnalogy || '')}</textarea></label>
        </div>
      </div>
    `;
  } else if (collection === 'concepts') {
    formBodyHtml = `
      <div class="form-grid" style="margin-bottom:10px">
        <label class="col-span-2">Sanskrit Concept Title *
          <input type="text" class="devanagari" data-gkey="titleSanskrit" value="${esc(item?.titleSanskrit || '')}" />
        </label>
      </div>
      <div class="lang-card-grid">
        <div class="lang-col-card">
          <div class="lang-col-header"><span>English (EN)</span><span class="lang-badge ${item?.titleEnglish ? 'ready' : ''}">EN</span></div>
          <label>English Title *<input type="text" data-gkey="titleEnglish" value="${esc(item?.titleEnglish || trEn.title || '')}" /></label>
          <label>Subtitle (EN)<input type="text" data-gkey="subtitleEnglish" value="${esc(item?.subtitle || trEn.subtitle || '')}" /></label>
          <label>Core Definition (EN) *<textarea rows="3" data-gkey="coreDefinitionEnglish">${esc(item?.coreDefinition || trEn.coreDefinition || '')}</textarea></label>
          <label>Analogy (EN)<textarea rows="3" data-gkey="analogyEnglish">${esc(item?.analogy || trEn.analogy || '')}</textarea></label>
          <label>Deep Explanation (EN)<textarea rows="4" data-gkey="deepExplanationEnglish">${esc(item?.deepExplanation || trEn.deepExplanation || '')}</textarea></label>
          <label>Practical Insight (EN)<textarea rows="2" data-gkey="practicalInsightEnglish">${esc(item?.practicalInsight || trEn.practicalInsight || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>नेपाली (Nepali)</span><span class="lang-badge ${trNe.coreDefinition ? 'ready' : ''}">NE</span></div>
          <label>नेपाली शीर्षक (Title)<input type="text" class="devanagari" data-gkey="titleNepali" value="${esc(trNe.title || '')}" /></label>
          <label>उपशीर्षक (Subtitle)<input type="text" class="devanagari" data-gkey="subtitleNepali" value="${esc(trNe.subtitle || '')}" /></label>
          <label>मूल परिभाषा (Core Definition)<textarea class="devanagari" rows="3" data-gkey="coreDefinitionNepali">${esc(trNe.coreDefinition || '')}</textarea></label>
          <label>दृष्टान्त (Analogy)<textarea class="devanagari" rows="3" data-gkey="analogyNepali">${esc(trNe.analogy || '')}</textarea></label>
          <label>गहिरो व्याख्या (Deep Explanation)<textarea class="devanagari" rows="4" data-gkey="deepExplanationNepali">${esc(trNe.deepExplanation || '')}</textarea></label>
          <label>व्यावहारिक बोध (Practical Insight)<textarea class="devanagari" rows="2" data-gkey="practicalInsightNepali">${esc(trNe.practicalInsight || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>हिन्दी (Hindi)</span><span class="lang-badge ${trHi.coreDefinition ? 'ready' : ''}">HI</span></div>
          <label>हिन्दी शीर्षक (Title)<input type="text" class="devanagari" data-gkey="titleHindi" value="${esc(trHi.title || '')}" /></label>
          <label>उपशीर्षक (Subtitle)<input type="text" class="devanagari" data-gkey="subtitleHindi" value="${esc(trHi.subtitle || '')}" /></label>
          <label>मूल परिभाषा (Core Definition)<textarea class="devanagari" rows="3" data-gkey="coreDefinitionHindi">${esc(trHi.coreDefinition || '')}</textarea></label>
          <label>दृष्टान्त (Analogy)<textarea class="devanagari" rows="3" data-gkey="analogyHindi">${esc(trHi.analogy || '')}</textarea></label>
          <label>गहन व्याख्या (Deep Explanation)<textarea class="devanagari" rows="4" data-gkey="deepExplanationHindi">${esc(trHi.deepExplanation || '')}</textarea></label>
          <label>व्यावहारिक बोध (Practical Insight)<textarea class="devanagari" rows="2" data-gkey="practicalInsightHindi">${esc(trHi.practicalInsight || '')}</textarea></label>
        </div>
      </div>
    `;
  } else if (collection === 'faqs') {
    formBodyHtml = `
      <div class="form-grid" style="margin-bottom:10px">
        <label>Category
          <input type="text" data-gkey="category" value="${esc(item?.category || '')}" />
        </label>
        <label>Scripture Reference
          <input type="text" data-gkey="scriptureReference" value="${esc(item?.scriptureReference || '')}" />
        </label>
      </div>
      <div class="lang-card-grid">
        <div class="lang-col-card">
          <div class="lang-col-header"><span>English (EN)</span><span class="lang-badge ${item?.questionEnglish ? 'ready' : ''}">EN</span></div>
          <label>Question (English) *<textarea rows="3" data-gkey="questionEnglish">${esc(item?.questionEnglish || '')}</textarea></label>
          <label>Answer (English) *<textarea rows="5" data-gkey="quickAnswerEnglish">${esc(item?.quickAnswerEnglish || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>नेपाली (Nepali)</span><span class="lang-badge ${item?.questionNepali ? 'ready' : ''}">NE</span></div>
          <label>प्रश्न (Nepali)<textarea class="devanagari" rows="3" data-gkey="questionNepali">${esc(item?.questionNepali || '')}</textarea></label>
          <label>उत्तर (Nepali)<textarea class="devanagari" rows="5" data-gkey="quickAnswerNepali">${esc(item?.quickAnswerNepali || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>हिन्दी (Hindi)</span><span class="lang-badge ${item?.questionHindi ? 'ready' : ''}">HI</span></div>
          <label>प्रश्न (Hindi)<textarea class="devanagari" rows="3" data-gkey="questionHindi">${esc(item?.questionHindi || '')}</textarea></label>
          <label>उत्तर (Hindi)<textarea class="devanagari" rows="5" data-gkey="quickAnswerHindi">${esc(item?.quickAnswerHindi || '')}</textarea></label>
        </div>
      </div>
    `;
  } else {
    // canon
    formBodyHtml = `
      <div class="form-grid" style="margin-bottom:10px">
        <label>Canon Number *<input type="number" data-gkey="number" value="${esc(item?.number ?? '')}" /></label>
        <label>Sanskrit Name *<input type="text" class="devanagari" data-gkey="nameSanskrit" value="${esc(item?.nameSanskrit || '')}" /></label>
        <label>Veda *<input type="text" data-gkey="veda" value="${esc(item?.veda || '')}" /></label>
        <label>Linked Scripture ID (optional)<input type="text" data-gkey="availableScriptureId" value="${esc(item?.availableScriptureId || '')}" /></label>
      </div>
      <div class="lang-card-grid">
        <div class="lang-col-card">
          <div class="lang-col-header"><span>English (EN)</span></div>
          <label>English Name *<input type="text" data-gkey="nameEnglish" value="${esc(item?.nameEnglish || '')}" /></label>
          <label>Brief Theme (English)<textarea rows="3" data-gkey="briefThemeEnglish">${esc(item?.briefTheme || trEn.briefTheme || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>नेपाली (Nepali)</span></div>
          <label>नेपाली नाम<input type="text" class="devanagari" data-gkey="nameNepali" value="${esc(trNe.name || '')}" /></label>
          <label>मुख्य विषय (Nepali Theme)<textarea class="devanagari" rows="3" data-gkey="briefThemeNepali">${esc(trNe.briefTheme || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>हिन्दी (Hindi)</span></div>
          <label>हिन्दी नाम<input type="text" class="devanagari" data-gkey="nameHindi" value="${esc(trHi.name || '')}" /></label>
          <label>मुख्य विषय (Hindi Theme)<textarea class="devanagari" rows="3" data-gkey="briefThemeHindi">${esc(trHi.briefTheme || '')}</textarea></label>
        </div>
      </div>
    `;
  }

  el.innerHTML = `
    <div class="card">
      <div class="editor-header">
        <h2 class="editor-title">${item ? 'Edit' : 'New'} ${esc(collection)} (All Languages: EN · NE · HI)</h2>
        <div class="editor-actions">
          ${item ? `<button class="btn btn-danger" id="btnDelGen">Delete</button>` : ''}
          <button class="btn btn-ok" id="btnSaveGen">Save (Ctrl+S)</button>
        </div>
      </div>
      ${renderAiFormToolbar(collection, `Enter a ${collection.slice(0, -1)} term, topic, or question and click ✦ Auto-Fill to populate English, Nepali & Hindi...`)}
      ${formBodyHtml}
    </div>
  `;

  bindAiFormToolbar(collection);

  $('btnSaveGen').onclick = async () => {
    const raw = {};
    el.querySelectorAll('[data-gkey]').forEach(inp => {
      raw[inp.dataset.gkey] = inp.type === 'number' ? Number(inp.value) : inp.value.trim();
    });

    const payload = item ? { ...item, id: item.id } : {};
    if (collection === 'dictionary') {
      Object.assign(payload, {
        sanskritWord: raw.sanskritWord,
        transliteration: raw.transliteration,
        rootAndBreakdown: raw.rootAndBreakdown,
        category: raw.category,
        grammaticalCategory: raw.grammaticalCategoryEnglish,
        literalMeaning: raw.literalMeaningEnglish,
        vedanticMeaning: raw.vedanticMeaningEnglish,
        classicalAnalogy: raw.classicalAnalogyEnglish,
        translations: {
          en: {
            grammaticalCategory: raw.grammaticalCategoryEnglish,
            literalMeaning: raw.literalMeaningEnglish,
            vedanticMeaning: raw.vedanticMeaningEnglish,
            classicalAnalogy: raw.classicalAnalogyEnglish,
          },
          ne: {
            grammaticalCategory: raw.grammaticalCategoryNepali,
            literalMeaning: raw.literalMeaningNepali,
            vedanticMeaning: raw.vedanticMeaningNepali,
            classicalAnalogy: raw.classicalAnalogyNepali,
          },
          hi: {
            grammaticalCategory: raw.grammaticalCategoryHindi,
            literalMeaning: raw.literalMeaningHindi,
            vedanticMeaning: raw.vedanticMeaningHindi,
            classicalAnalogy: raw.classicalAnalogyHindi,
          },
        },
      });
    } else if (collection === 'concepts') {
      Object.assign(payload, {
        titleSanskrit: raw.titleSanskrit,
        titleEnglish: raw.titleEnglish,
        subtitle: raw.subtitleEnglish,
        coreDefinition: raw.coreDefinitionEnglish,
        analogy: raw.analogyEnglish,
        deepExplanation: raw.deepExplanationEnglish,
        practicalInsight: raw.practicalInsightEnglish,
        translations: {
          en: {
            title: raw.titleEnglish,
            subtitle: raw.subtitleEnglish,
            coreDefinition: raw.coreDefinitionEnglish,
            analogy: raw.analogyEnglish,
            deepExplanation: raw.deepExplanationEnglish,
            practicalInsight: raw.practicalInsightEnglish,
          },
          ne: {
            title: raw.titleNepali,
            subtitle: raw.subtitleNepali,
            coreDefinition: raw.coreDefinitionNepali,
            analogy: raw.analogyNepali,
            deepExplanation: raw.deepExplanationNepali,
            practicalInsight: raw.practicalInsightNepali,
          },
          hi: {
            title: raw.titleHindi,
            subtitle: raw.subtitleHindi,
            coreDefinition: raw.coreDefinitionHindi,
            analogy: raw.analogyHindi,
            deepExplanation: raw.deepExplanationHindi,
            practicalInsight: raw.practicalInsightHindi,
          },
        },
      });
    } else if (collection === 'faqs') {
      Object.assign(payload, raw, {
        translations: {
          en: { question: raw.questionEnglish, answer: raw.quickAnswerEnglish },
          ne: { question: raw.questionNepali, answer: raw.quickAnswerNepali },
          hi: { question: raw.questionHindi, answer: raw.quickAnswerHindi },
        },
      });
    } else if (collection === 'canon') {
      Object.assign(payload, {
        number: raw.number,
        nameEnglish: raw.nameEnglish,
        nameSanskrit: raw.nameSanskrit,
        veda: raw.veda,
        availableScriptureId: raw.availableScriptureId,
        briefTheme: raw.briefThemeEnglish,
        translations: {
          en: { name: raw.nameEnglish, briefTheme: raw.briefThemeEnglish },
          ne: { name: raw.nameNepali, briefTheme: raw.briefThemeNepali },
          hi: { name: raw.nameHindi, briefTheme: raw.briefThemeHindi },
        },
      });
    }

    try {
      const saved = await api(`/api/collection/${collection}`, { method: 'POST', body: JSON.stringify(payload) });
      await loadGenericList(collection);
      await refreshTree();
      openGenericEditor(collection, saved);
      setSaveStatus('Saved locally ✓');
      toast('Saved across English, Nepali & Hindi!', 'ok');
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
  $('scriptureTreeBtns').classList.toggle('hidden', !['home', 'scriptures'].includes(tab));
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
  else if (state.selection.type === 'reading_block') chip.textContent = `Context: Reading Block ${state.selection.scriptureId} ${state.selection.chapterNumber}.${state.activeRecord?.blockNumber || ''}`;
  else if (state.selection.type === 'vidhi_step') chip.textContent = `Context: Vidhi Step ${state.selection.scriptureId} #${state.activeRecord?.stepNumber || ''}`;
  else if (state.selection.type === 'chapter') chip.textContent = `Context: ${state.selection.scriptureId} Chapter ${state.selection.chapterNumber}`;
  else if (state.selection.type === 'scripture') chip.textContent = `Context: Scripture "${state.activeRecord?.titleEnglish || state.selection.id}"`;
  else chip.textContent = `Context: ${state.selection.type}`;
  updateQuickChips();
}

function updateQuickChips() {
  const chips = [];
  if (state.selection?.type === 'verse') {
    chips.push(['✦ Auto-Fill Verse Form (EN·NE·HI)', '__AUTOFILL_ACTIVE__']);
    chips.push(['Refine Commentary (3 Langs)', 'Refine the English, Nepali, and Hindi Vedantic commentary of the current verse so it is warm, clear, and deeply insightful.']);
  } else if (state.selection?.type === 'reading_block') {
    chips.push(['✦ Auto-Fill Block Form (EN·NE·HI)', '__AUTOFILL_ACTIVE__']);
  } else if (state.selection?.type === 'vidhi_step') {
    chips.push(['✦ Auto-Fill Step Form (EN·NE·HI)', '__AUTOFILL_ACTIVE__']);
  } else if (state.selection?.type === 'chapter') {
    chips.push(['✦ Auto-Fill Chapter Form', '__AUTOFILL_ACTIVE__']);
    chips.push(['Add 5 Verses to Ch', `Generate the next 5 foundational verses for this chapter (${state.selection.scriptureId} Ch ${state.selection.chapterNumber}) with Sanskrit, transliteration, word-by-word, EN/NE/HI translations.`]);
  } else if (state.selection?.type === 'scripture') {
    chips.push(['✦ Auto-Fill Scripture Form (EN·NE·HI)', '__AUTOFILL_ACTIVE__']);
    chips.push(['Generate 5 FAQs', `Generate 5 helpful FAQs in English, Nepali, and Hindi for ${state.activeRecord?.titleEnglish}.`]);
    chips.push(['Generate 3 Concepts', `Generate 3 core Vedantic concepts taught in ${state.activeRecord?.titleEnglish}.`]);
  }
  chips.push(['Create Swasthani Brata Katha', 'Create category Puranas & Vrata Katha, create scripture Swasthani Brata Katha with its chapter outline and sample verses, and prepare a multi-chapter generation plan.']);

  $('aiQuickChips').innerHTML = chips.map(([label, prompt]) =>
    `<button class="chip" data-chip-prompt="${esc(prompt)}">${esc(label)}</button>`
  ).join('');
  $('aiQuickChips').querySelectorAll('[data-chip-prompt]').forEach(btn => {
    btn.onclick = () => {
      if (btn.dataset.chipPrompt === '__AUTOFILL_ACTIVE__') {
        runFormAutoFillForActive({ overwrite: false, autoSave: false, instruction: $('aiPromptInput').value.trim() });
      } else {
        $('aiPromptInput').value = btn.dataset.chipPrompt;
        $('aiPromptInput').focus();
      }
    };
  });
}

async function handleAiPrompt() {
  const prompt = $('aiPromptInput').value.trim();
  if (!prompt) return toast('Type an instruction for the AI first.', 'err');

  const btn = $('btnAiSend');
  btn.disabled = true;
  btn.textContent = '⏳ Thinking...';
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
  if (!sourceText) return toast('Paste authentic shlokas or story text first.', 'err');

  const btn = $('btnAiParseSource');
  btn.disabled = true;
  btn.textContent = '⏳ Parsing authentic text & generating EN/NE/HI translations...';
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
    previewRows.push(`<div class="ai-preview-item"><strong>Verse ${v.chapterNumber}.${v.verseNumber}:</strong> <span class="devanagari">${esc((v.sanskritVerse || '').slice(0, 70))}</span><br/><span class="muted">EN: ${esc((v.asItIsMeaning || '').slice(0, 70))} | NE: ${esc((v.translations?.ne?.meaning || '').slice(0, 70))}</span></div>`);
  }
  for (const b of (cs.reading_blocks || []).slice(0, 15)) {
    previewRows.push(`<div class="ai-preview-item"><strong>Block ${b.chapterNumber}.${b.blockNumber} (${esc(b.blockType || 'PROSE')}):</strong> <span class="devanagari">${esc((b.primaryText || b.contentTranslations?.ne || '').slice(0, 90))}</span></div>`);
  }
  for (const st of (cs.vidhi_steps || []).slice(0, 15)) {
    previewRows.push(`<div class="ai-preview-item"><strong>Step #${st.stepNumber} (${esc(st.stepType || 'PUJA_STEP')}):</strong> ${esc(st.titleTranslations?.en || st.titleTranslations?.ne || '')}</div>`);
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
          <label style="margin-bottom:6px">Units per chapter:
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
    if (cs.scriptures?.length) await openScripture(cs.scriptures[0].id);
    else if (cs.verses?.length && state.selection?.type === 'verse') await openVerse(state.selection.id);
    else if (cs.verses?.length) await openVerse(cs.verses[0].id);
    else if (cs.reading_blocks?.length) await openReadingBlock(cs.reading_blocks[0].id);
    else if (cs.vidhi_steps?.length) await openVidhiStep(cs.vidhi_steps[0].id);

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
    <p class="muted" style="margin-top:0">Generates or translates chapters one-by-one safely across English, Nepali &amp; Hindi without timeouts. Everything goes to a Preview first before saving.</p>
    <div class="form-grid">
      <label>Action
        <select id="jobTypeSel">
          <option value="generate_chapters">Generate Content &amp; 3-Language Translations (EN · NE · HI) for Chapters</option>
          <option value="translate_chapters">Translate Existing Content to English / Nepali / Hindi</option>
        </select>
      </label>
      <label>Units Per Chapter (for generate mode)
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
      $('aiJobStatus').textContent = `${job.currentLabel} • ${job.versesGenerated} units ready`;
      $('aiJobLogs').innerHTML = job.logs.slice(-8).map(l => `<div>${esc(l)}</div>`).join('');

      if (job.status !== 'running') {
        clearInterval(state.jobTimer);
        state.activeJobId = null;
        if (job.status === 'completed' || job.versesGenerated > 0) {
          state.aiPending = job.result;
          renderAiPreview(job.result);
          toast(`AI job finished: ${job.versesGenerated} unit(s) ready to apply!`, 'ok');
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

const TIER_LABEL = { free: 'Free', paid: 'Paid', 'free+paid': 'Free tier + Paid', local: 'Local / offline', custom: 'Your endpoint' };

function openStudioSettingsModal(focusSection = 'general') {
  const p = state.prefs;
  const st = state.aiStatus || { provider: 'gemini', model: 'gemini-3.5-flash-lite', models: [], providers: [] };
  openModal('⚙ Studio Settings', `
    <div style="display:flex;flex-direction:column;gap:14px">
      <div class="card" style="margin:0">
        <div class="studio-section-title">Appearance &amp; Display</div>
        <div class="form-grid">
          <label>Color Theme
            <select id="setTheme">
              <option value="light" ${p.theme === 'light' ? 'selected' : ''}>☀ Light Mode</option>
              <option value="dark" ${p.theme === 'dark' ? 'selected' : ''}>🌙 Dark Mode</option>
              <option value="system" ${p.theme === 'system' ? 'selected' : ''}>💻 Match Windows Theme</option>
            </select>
          </label>
          <label>UI Spacing / Density
            <select id="setDensity">
              <option value="comfortable" ${p.density === 'comfortable' ? 'selected' : ''}>Comfortable</option>
              <option value="compact" ${p.density === 'compact' ? 'selected' : ''}>Compact (More rows visible)</option>
            </select>
          </label>
          <label>Devanagari / Sanskrit Font Size (<span id="setFontVal">${Number(p.devFontSize) || 15}px</span>)
            <input type="range" id="setDevFont" min="13" max="22" step="1" value="${Number(p.devFontSize) || 15}" style="padding:0" />
          </label>
          <label>Default Studio Language View
            <select id="setDefLang">
              <option value="all" ${p.defaultLang === 'all' ? 'selected' : ''}>🌐 All (EN·NE·HI)</option>
              <option value="en" ${p.defaultLang === 'en' ? 'selected' : ''}>EN · English</option>
              <option value="ne" ${p.defaultLang === 'ne' ? 'selected' : ''}>NE · नेपाली</option>
              <option value="hi" ${p.defaultLang === 'hi' ? 'selected' : ''}>HI · हिन्दी</option>
              <option value="sa" ${p.defaultLang === 'sa' ? 'selected' : ''}>SA · संस्कृत</option>
            </select>
          </label>
        </div>
      </div>

      <div class="card" style="margin:0">
        <div class="studio-section-title">Editor &amp; Workspace Behavior</div>
        <div class="check-grid">
          <label class="check-inline"><input type="checkbox" id="setAutoSave" ${p.autoSave !== false ? 'checked' : ''} /> Auto-Save changes while typing</label>
          <label class="check-inline"><input type="checkbox" id="setRememberNav" ${p.rememberLastView !== false ? 'checked' : ''} /> Reopen last page on startup</label>
          <label class="check-inline"><input type="checkbox" id="setSideCollapsed" ${p.sidebarCollapsed ? 'checked' : ''} /> Collapse Left Library Panel (Ctrl+B)</label>
          <label class="check-inline"><input type="checkbox" id="setAiOpen" ${p.aiPaneOpen !== false ? 'checked' : ''} /> Show AI Assistant Panel</label>
        </div>
        <div class="form-grid" style="margin-top:8px">
          <label>Auto-Save Delay
            <select id="setAutoDelay">
              <option value="650" ${Number(p.autoSaveDelayMs) === 650 ? 'selected' : ''}>Fast (0.65 sec)</option>
              <option value="1500" ${Number(p.autoSaveDelayMs) === 1500 ? 'selected' : ''}>Relaxed (1.5 sec)</option>
              <option value="3000" ${Number(p.autoSaveDelayMs) === 3000 ? 'selected' : ''}>Calm (3 sec)</option>
            </select>
          </label>
          <div style="display:flex;align-items:flex-end;gap:6px">
            <button type="button" class="btn btn-sm" id="btnManualBackup">💾 Create Backup Now</button>
            <button type="button" class="btn btn-sm" id="btnResetPrefs">↺ Reset UI Prefs</button>
          </div>
        </div>
      </div>

      <div class="card" style="margin:0;${focusSection === 'ai' ? 'border-color:var(--ai)' : ''}">
        <div class="studio-section-title" style="color:var(--ai)">✦ AI Scripture Assistant</div>
        <div class="form-grid">
          <label class="col-span-2">AI Provider
            <select id="setAiProvider">
              ${(st.providers || []).map(pr => `<option value="${esc(pr.id)}" ${pr.id === st.provider ? 'selected' : ''}>${esc(pr.label)} — ${esc(TIER_LABEL[pr.tier] || pr.tier)}${pr.hasKey ? ' ✓' : ''}</option>`).join('')}
            </select>
          </label>
          <label class="col-span-2">Model
            <select id="setAiModel"></select>
          </label>
          <label class="col-span-2 hidden" id="setAiCustomModelWrap">Custom model ID
            <input type="text" id="setAiCustomModel" placeholder="e.g. my-model-name" />
          </label>
          <label class="col-span-2 hidden" id="setAiBaseWrap">Endpoint base URL
            <input type="text" id="setAiBase" placeholder="https://host/v1" />
          </label>
          <label class="col-span-2" id="setAiKeyWrap"><span id="setAiKeyLabel">API Key</span>
            <input type="password" id="setAiKey" />
          </label>
          <div class="col-span-2" style="display:flex;gap:8px;flex-wrap:wrap;align-items:center">
            <a class="btn btn-sm" id="btnOpenKeyPage" href="#" target="_blank" rel="noopener noreferrer">🔑 Get API key ↗</a>
            <a class="btn btn-sm" id="btnOpenModelDocs" href="#" target="_blank" rel="noopener noreferrer">📖 All models &amp; pricing ↗</a>
            <span class="muted" id="setAiKeyState"></span>
          </div>
        </div>
      </div>
    </div>

    <div style="display:flex;justify-content:flex-end;gap:8px;margin-top:14px">
      <button class="btn" onclick="closeModal()">Close</button>
      <button class="btn btn-primary" id="btnSaveStudioSet">Save Settings</button>
    </div>
  `);

  // Live preview for Theme, Density & Font Size!
  $('setTheme').onchange = e => savePrefs({ theme: e.target.value });
  $('setDensity').onchange = e => savePrefs({ density: e.target.value });
  $('setDevFont').oninput = e => {
    $('setFontVal').textContent = `${e.target.value}px`;
    savePrefs({ devFontSize: Number(e.target.value) });
  };

  const refreshProviderUi = () => {
    const pr = (st.providers || []).find(x => x.id === $('setAiProvider').value) || {};
    const saved = (st.savedModels || {})[pr.id] || (pr.id === st.provider ? st.model : '') || (pr.models?.[0]?.id || '');
    const inList = (pr.models || []).some(m => m.id === saved);
    const tierTag = t => ({ free: '🆓 Free', paid: '💳 Paid', 'free+paid': '🆓 Free tier / 💳 Paid', local: '🖥 Local' }[t] || '');
    $('setAiModel').innerHTML = (pr.models || []).map(m =>
      `<option value="${esc(m.id)}" ${m.id === saved ? 'selected' : ''}>${esc(m.label)} · ${tierTag(m.tier)}</option>`).join('')
      + `<option value="__custom__" ${!inList && saved ? 'selected' : ''}>✎ Other / custom model ID…</option>`;
    $('setAiCustomModelWrap').classList.toggle('hidden', $('setAiModel').value !== '__custom__');
    $('setAiCustomModel').value = !inList ? saved : '';
    $('setAiBaseWrap').classList.toggle('hidden', !(pr.customBase || pr.id === 'ollama'));
    $('setAiBase').value = (st.baseUrls || {})[pr.id] || '';
    $('setAiBase').placeholder = pr.baseUrl || 'https://host/v1';
    $('setAiKeyWrap').classList.toggle('hidden', Boolean(pr.noKey));
    $('setAiKey').placeholder = pr.hasKey ? 'Saved ✓ — leave blank to keep' : (pr.keyHint || 'API key');
    $('setAiKeyLabel').textContent = `${pr.label || 'Provider'} API Key` + (pr.id === 'gemini' && st.firebasePoolSize ? ` (auto-connected to ${st.firebasePoolSize}-key Firebase pool ✓ — blank to use pool)` : '');
    $('setAiKeyState').textContent = pr.noKey ? 'No key needed — make sure Ollama is running.' : (pr.hasKey ? 'Key saved ✓' : 'No key saved yet');
    const keyBtn = $('btnOpenKeyPage'); keyBtn.href = pr.keyUrl || '#'; keyBtn.classList.toggle('hidden', !pr.keyUrl);
    keyBtn.textContent = pr.noKey ? '⬇ Install Ollama ↗' : '🔑 Get API key ↗';
    const docBtn = $('btnOpenModelDocs'); docBtn.href = pr.docsUrl || '#'; docBtn.classList.toggle('hidden', !pr.docsUrl);
  };
  $('setAiProvider').onchange = refreshProviderUi;
  $('setAiModel').onchange = () => $('setAiCustomModelWrap').classList.toggle('hidden', $('setAiModel').value !== '__custom__');
  refreshProviderUi();

  $('btnManualBackup').onclick = async () => {
    try {
      await api('/api/cloud/export-bundle', { method: 'POST' });
      toast('Updated local bundle & manifest!', 'ok');
    } catch (err) { toast(err.message, 'err'); }
  };

  $('btnResetPrefs').onclick = () => {
    savePrefs({ ...DEFAULT_PREFS, lastNav: state.prefs.lastNav });
    closeModal();
    openStudioSettingsModal(focusSection);
    toast('Preferences reset to default.');
  };

  $('btnSaveStudioSet').onclick = async () => {
    try {
      savePrefs({
        theme: $('setTheme').value,
        density: $('setDensity').value,
        devFontSize: Number($('setDevFont').value) || 15,
        defaultLang: $('setDefLang').value,
        autoSave: $('setAutoSave').checked,
        autoSaveDelayMs: Number($('setAutoDelay').value) || 650,
        sidebarCollapsed: $('setSideCollapsed').checked,
        aiPaneOpen: $('setAiOpen').checked,
        rememberLastView: $('setRememberNav').checked,
      });

      const customModel = $('setAiCustomModel').value.trim();
      const modelVal = $('setAiModel').value === '__custom__' ? customModel : $('setAiModel').value;
      const payload = { provider: $('setAiProvider').value, model: modelVal };
      if ($('setAiKey').value.trim()) payload.apiKey = $('setAiKey').value.trim();
      if (!$('setAiBaseWrap').classList.contains('hidden')) payload.baseUrl = $('setAiBase').value.trim();
      state.aiStatus = await api('/api/ai/config', { method: 'POST', body: JSON.stringify(payload) });
      await refreshAiStatus();
      closeModal();
      toast('Studio settings saved!', 'ok');
    } catch (err) { toast(err.message, 'err'); }
  };
}
const openAiSettingsModal = () => openStudioSettingsModal('ai');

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
      <span class="pill" style="background:var(--warn-soft);color:${report.warn}">Warnings: ${report.warningCount}</span>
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
    const rd = st.releaseDelta || {};
    const changedCols = Object.entries(st.delta?.byCollection || {})
      .filter(([, counts]) => (counts.write || 0) + (counts.delete || 0) > 0)
      .map(([col, counts]) => `${col}: ${counts.write ? `+${counts.write}` : ''}${counts.delete ? ` -${counts.delete}` : ''}`.trim());
    const deltaBreakdown = changedCols.length ? changedCols.join(' · ') : 'Everything already synced';
    const relLabel = rd.recommendedMode === 'delta'
      ? `⚡ Fast Delta Patch (${(rd.toUpsert || 0) + (rd.toDelete || 0)} changed of ${rd.totalRecords || 0} docs, base v${rd.lastPublishedVersion})`
      : `Full Snapshot Baseline (${rd.totalRecords || 0} docs — future updates will be fast deltas!)`;

    $('modalBody').innerHTML = `
      <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:10px">
        <div>
          <strong>Firebase Project:</strong> <code>${esc(st.projectId)}</code>
          &nbsp;•&nbsp;
          ${st.connected ? '<span style="color:var(--ok);font-weight:700">● Connected</span>' : `<span style="color:var(--danger)">● Offline (${esc(st.error)})</span>`}
        </div>
        <div class="muted">Live Release: <strong>${esc(st.latestRelease?.version || 'None')}</strong>${st.latestRelease?.releaseMode ? ` (${esc(st.latestRelease.releaseMode)})` : ''}</div>
      </div>

      <table class="data-table">
        <thead><tr><th>Collection</th><th>Your PC Studio</th><th>Pending Delta</th><th>Live Firebase Cloud</th><th>Latest Release (${esc(st.latestRelease?.version || '-')})</th></tr></thead>
        <tbody>
          ${cols.map(c => {
            const dc = st.delta?.byCollection?.[c] || { write: 0, delete: 0 };
            const dText = (dc.write || dc.delete)
              ? `<span style="color:var(--primary);font-weight:700">${dc.write ? `~${dc.write} ` : ''}${dc.delete ? `-${dc.delete}` : ''}</span>`
              : '<span class="muted">0</span>';
            return `
              <tr>
                <td><strong>${c}</strong></td>
                <td>${st.localCounts?.[c] ?? 0}</td>
                <td>${dText}</td>
                <td>${st.cloudCounts ? st.cloudCounts[c] : '—'}</td>
                <td>${st.latestRelease?.counts?.[c] ?? '—'}</td>
              </tr>
            `;
          }).join('')}
        </tbody>
      </table>

      <div class="sync-grid">
        <div class="sync-card">
          <h4>1. Build Free App Bundle &amp; Push Covers to GitHub</h4>
          <p>Packs scriptures into <code>ui_fixture.json.gz</code>${st.bundle ? ` (${st.bundle.sizeMB} MB)` : ''}, rebuilds <code>manifest.json</code>, and pushes <code>cloud_data/</code> to GitHub so phones auto-sync added, updated &amp; deleted covers.</p>
          <div style="display:flex;gap:6px">
            <button class="btn btn-ok" id="btnBuildBundle" style="flex:1">📦 Build Bundle</button>
            <button class="btn btn-primary" id="btnPushGithub" style="flex:1">⬆ Push Assets to GitHub</button>
          </div>
        </div>

        <div class="sync-card">
          <h4>2. Smart Sync Changes to Firebase</h4>
          <p>Only writes <strong>changed/new</strong> docs (${esc(deltaBreakdown)}). Pending: <strong>${st.delta.toWrite} writes, ${st.delta.toDelete} deletes</strong> (${st.delta.unchanged} skipped).</p>
          <label class="check-inline" style="font-size:11.5px;margin-bottom:4px"><input type="checkbox" id="chkPushGitDelta" ${st.mediaStatus?.mediaChanged ? 'checked' : ''} /> Push changed covers/media to GitHub (${st.mediaStatus?.mediaChanged || 0} media file(s))</label>
          <button class="btn btn-primary" id="btnPushDelta" ${st.connected ? '' : 'disabled'}>⚡ Sync Changes Only (${st.delta.toWrite + st.delta.toDelete} ops)</button>
        </div>

        <div class="sync-card">
          <h4>3. Publish Live App Release</h4>
          <p>${esc(relLabel)}</p>
          <div class="form-row-2">
            <input type="text" id="pubVersion" value="${esc(st.suggestedNextVersion)}" placeholder="1.0.6" />
            <input type="text" id="pubNotes" placeholder="Release notes..." />
          </div>
          <div style="display:flex;flex-wrap:wrap;gap:10px;margin:4px 0">
            <label class="check-inline" style="font-size:11.5px"><input type="checkbox" id="chkFullSnapshot" ${rd.recommendedMode === 'full' ? 'checked' : ''} /> Force Full Snapshot</label>
            <label class="check-inline" style="font-size:11.5px"><input type="checkbox" id="chkPushGitRelease" /> Also Git Push Bundle/Assets</label>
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
      return `Built ui_fixture.json.gz (${r.gzipMB} MB from ${r.rawMB} MB raw, ${r.counts.verses} verses) & updated manifest.json!`;
    });

    $('btnPushGithub').onclick = () => runOp($('btnPushGithub'), async () => {
      const r = await api('/api/cloud/push-github', { method: 'POST' });
      return r.message;
    });

    $('btnPushDelta').onclick = () => runOp($('btnPushDelta'), async () => {
      const pushAssets = $('chkPushGitDelta')?.checked ? true : false;
      const r = await api('/api/cloud/push-delta', { method: 'POST', body: JSON.stringify({ pushAssets }) });
      const ghNote = r.githubSync?.pushed ? ` + pushed ${r.githubSync.changedCount} cover/asset file(s) to GitHub` : '';
      return `Synced in ${(r.durationMs / 1000).toFixed(2)}s: ${r.written} written, ${r.deleted} deleted, ${r.unchanged} unchanged${ghNote}!`;
    });

    $('btnPublishRel').onclick = () => runOp($('btnPublishRel'), async () => {
      const version = $('pubVersion').value.trim();
      const releaseNotes = $('pubNotes').value.trim();
      const releaseMode = $('chkFullSnapshot')?.checked ? 'full' : 'delta';
      const pushGitHub = Boolean($('chkPushGitRelease')?.checked);
      if (!confirm(`Publish live release v${version} (${releaseMode.toUpperCase()}) to AtmaDeepa mobile apps?`)) throw new Error('Cancelled.');
      const r = await api('/api/cloud/publish-release', {
        method: 'POST',
        body: JSON.stringify({ version, releaseNotes, releaseMode, pushGitHub }),
      });
      return `Published v${r.version} (${r.releaseMode}) in ${(r.durationMs / 1000).toFixed(2)}s — wrote ${r.writtenDocs} docs (vs ${r.totalRecords} total)!`;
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

// ============================================================================
// Asset Manager (Covers, Concepts, Inner States, Audio, Bundles & GitHub Sync)
// ============================================================================
const ASSET_FOLDERS = [
  ['all', '🗂 All Cloud Assets'],
  ['covers', '📖 Book Covers'],
  ['missing', '⚠ Missing Scripture Covers'],
  ['concepts', '💡 Concept Illustrations'],
  ['inner_states', '🪷 Inner State Cards'],
  ['Scriptures', '🕉 Scripture Banners'],
  ['audio', '🔊 Audio & Chants'],
  ['content', '📦 App Data Bundles'],
];

function fmtBytes(b) {
  if (b >= 1024 * 1024) return `${(b / (1024 * 1024)).toFixed(2)} MB`;
  return `${Math.max(1, Math.round(b / 1024))} KB`;
}

async function compressImageBlobOrUrl(src, maxW = 640, maxH = 960) {
  const img = await new Promise((resolve, reject) => {
    const im = new Image();
    im.crossOrigin = 'anonymous';
    im.onload = () => resolve(im);
    im.onerror = () => reject(new Error('Could not decode image.'));
    im.src = src;
  });
  const scale = Math.min(1, maxW / (img.naturalWidth || maxW), maxH / (img.naturalHeight || maxH));
  const w = Math.max(1, Math.round((img.naturalWidth || maxW) * scale));
  const h = Math.max(1, Math.round((img.naturalHeight || maxH) * scale));
  const canvas = document.createElement('canvas');
  canvas.width = w;
  canvas.height = h;
  const ctx = canvas.getContext('2d');
  ctx.imageSmoothingEnabled = true;
  ctx.imageSmoothingQuality = 'high';
  ctx.drawImage(img, 0, 0, w, h);
  const webp = canvas.toDataURL('image/webp', 0.80);
  const jpeg = canvas.toDataURL('image/jpeg', 0.82);
  const candidates = [
    { dataUrl: jpeg, ext: 'jpg' },
    ...(webp.startsWith('data:image/webp') ? [{ dataUrl: webp, ext: 'webp' }] : []),
  ].sort((a, b) => a.dataUrl.length - b.dataUrl.length);
  return candidates[0];
}

async function loadAssetsManager() {
  const q = $('treeFilter').value.trim();
  state.assetData = await api(`/api/assets?folder=${encodeURIComponent(state.assetFolder)}&q=${encodeURIComponent(q)}`);
  recordNav({ tab: 'assets', folder: state.assetFolder });
  renderAssetsSidebar();
  renderAssetsWorkspace();
}

function renderAssetsSidebar() {
  const data = state.assetData;
  if (!data) return;
  const fc = data.foldersCount || {};
  $('sidebarBody').innerHTML = `
    <div style="padding:4px 4px 8px">
      <button class="btn btn-sm btn-primary btn-block" id="btnSideUploadAsset">+ Upload New Asset</button>
    </div>
    ${ASSET_FOLDERS.map(([key, label]) => {
      const count = key === 'missing' ? (data.missingCovers?.length || 0) : (fc[key] ?? 0);
      return `
        <div class="tree-row ${state.assetFolder === key ? 'selected' : ''}" data-afolder="${esc(key)}">
          <span class="tree-label">${esc(label)}</span>
          <span class="tree-badge">${count}</span>
        </div>
      `;
    }).join('')}
  `;
  $('btnSideUploadAsset').onclick = () => openUploadAssetModal();
  $('sidebarBody').querySelectorAll('[data-afolder]').forEach(row => {
    row.onclick = () => {
      state.assetFolder = row.dataset.afolder;
      loadAssetsManager();
    };
  });
}

function renderAssetsWorkspace() {
  const data = state.assetData;
  if (!data) return;
  $('emptyState').classList.add('hidden');
  const el = $('editorContent');
  el.classList.remove('hidden');

  const pending = data.pendingPushCount || 0;
  const folderLabel = ASSET_FOLDERS.find(x => x[0] === state.assetFolder)?.[1] || 'Assets';

  let bodyHtml = '';
  if (state.assetFolder === 'missing') {
    bodyHtml = `
      <div class="card">
        <h3 style="margin:0 0 8px">Scriptures Without a Cover (${data.missingCovers.length})</h3>
        <table class="data-table">
          <thead><tr><th>Scripture</th><th>Category</th><th style="width:160px">Action</th></tr></thead>
          <tbody>
            ${data.missingCovers.map(s => `
              <tr>
                <td><strong>${esc(s.titleEnglish)}</strong> <span class="devanagari muted">${esc(s.titleSanskrit)}</span></td>
                <td>${esc(s.category)}</td>
                <td><button class="btn btn-sm btn-primary" data-upload-missing="${esc(s.id)}">📷 Upload Cover</button></td>
              </tr>
            `).join('') || '<tr><td colspan="3" style="color:var(--ok);font-weight:600">✓ Every scripture has a cover image!</td></tr>'}
          </tbody>
        </table>
      </div>
    `;
  } else {
    bodyHtml = `
      <div class="asset-grid">
        ${data.assets.map(a => {
          const statusBadge = a.gitStatus
            ? `<span class="asset-badge-corner">${a.gitStatus === '??' ? 'New' : 'Updated'}</span>`
            : `<span class="asset-badge-corner ok">Synced</span>`;
          const preview = a.isImage
            ? `<img src="${esc(a.url)}" loading="lazy" alt="${esc(a.filename)}" />`
            : a.isAudio
              ? `<audio controls preload="none" src="${esc(a.url)}"></audio>`
              : `<div class="muted" style="font-weight:700">📦 ${esc(a.ext.toUpperCase())}</div>`;
          return `
            <div class="asset-card">
              <div class="asset-preview ${a.isAudio ? 'audio-preview' : ''}">${preview}${statusBadge}</div>
              <div class="asset-body">
                <div class="asset-name">${esc(a.filename)}</div>
                <div class="asset-meta">${esc(a.folder)} • ${fmtBytes(a.bytes)}${a.isLargeImage ? ' <span style="color:var(--warn);font-weight:700">(Large)</span>' : ''}</div>
                ${a.linkedTo ? `<div class="asset-meta" style="color:var(--primary)">🔗 ${esc(a.linkedTo.title)}</div>` : ''}
                <div class="asset-actions">
                  <button class="btn btn-xs" data-areplace="${esc(a.relPath)}" data-afolder="${esc(a.folder)}" data-alink="${esc(a.linkedTo?.id || '')}">↻ Replace</button>
                  ${a.isImage && a.isLargeImage ? `<button class="btn btn-xs btn-ai" data-ashrink="${esc(a.relPath)}" data-aurl="${esc(a.url)}" data-afolder="${esc(a.folder)}" data-alink="${esc(a.linkedTo?.id || '')}">⚡ Shrink</button>` : ''}
                  <button class="btn btn-xs btn-danger" data-adel="${esc(a.relPath)}">✕</button>
                </div>
              </div>
            </div>
          `;
        }).join('') || '<div class="card muted">No matching assets in this folder.</div>'}
      </div>
    `;
  }

  el.innerHTML = `
    <div class="card">
      <div class="editor-header" style="margin-bottom:0;border-bottom:none;padding-bottom:0">
        <div>
          <div class="editor-breadcrumb">App Media &amp; Data Manager (<code>cloud_data/</code>)</div>
          <h2 class="editor-title">${esc(folderLabel)} (${state.assetFolder === 'missing' ? data.missingCovers.length : data.assets.length})</h2>
        </div>
        <div class="editor-actions">
          <button class="btn btn-primary" id="btnAssetUploadTop">+ Upload / Add Asset</button>
          <button class="btn btn-ok" id="btnAssetRebuild">📦 Rebuild Bundle &amp; Manifest</button>
          <button class="btn ${pending ? 'btn-primary' : ''}" id="btnAssetPushAll">
            ☁ Push Assets to GitHub ${pending ? `(${pending} pending)` : '✓'}
          </button>
          <button class="btn btn-ai solid" id="btnAssetPushBoth" title="Push images to GitHub AND sync updated scripture links to Firebase">🚀 Sync Everything Live</button>
        </div>
      </div>
    </div>
    ${bodyHtml}
  `;

  $('btnAssetUploadTop').onclick = () => openUploadAssetModal();
  $('btnAssetRebuild').onclick = async () => {
    try {
      const r = await api('/api/cloud/export-bundle', { method: 'POST' });
      await loadAssetsManager();
      toast(`Rebuilt bundle (${r.gzipMB} MB) & manifest.json!`, 'ok');
    } catch (err) { toast(err.message, 'err'); }
  };
  $('btnAssetPushAll').onclick = async () => {
    const btn = $('btnAssetPushAll');
    btn.disabled = true;
    try {
      const r = await api('/api/cloud/push-github', { method: 'POST' });
      await loadAssetsManager();
      toast(r.message, 'ok');
    } catch (err) { toast(err.message, 'err'); }
    finally { btn.disabled = false; }
  };
  $('btnAssetPushBoth').onclick = async () => {
    const btn = $('btnAssetPushBoth');
    btn.disabled = true;
    try {
      const r = await api('/api/cloud/push-delta', { method: 'POST' });
      await loadAssetsManager();
      const gh = r.githubSync?.pushed ? ` + ${r.githubSync.changedCount} file(s) pushed to GitHub` : '';
      toast(`All synced! Firebase: ${r.written} updated${gh}`, 'ok');
    } catch (err) { toast(err.message, 'err'); }
    finally { btn.disabled = false; }
  };

  el.querySelectorAll('[data-upload-missing]').forEach(btn => {
    btn.onclick = () => openUploadAssetModal({ defaultFolder: 'covers', defaultScriptureId: btn.dataset.uploadMissing });
  });

  el.querySelectorAll('[data-areplace]').forEach(btn => {
    btn.onclick = () => {
      const rel = btn.dataset.areplace;
      const folder = btn.dataset.afolder;
      const linkId = btn.dataset.alink;
      const parts = rel.split('/');
      const filename = parts.pop();
      const subfolder = parts.slice(1).join('/');
      const inp = document.createElement('input');
      inp.type = 'file';
      inp.accept = folder === 'audio' ? 'audio/*' : folder === 'content' ? '*/*' : 'image/*';
      inp.onchange = async () => {
        const f = inp.files?.[0];
        if (!f) return;
        await uploadAndCompressAsset({ file: f, folder, subfolder, targetFilename: filename, linkScriptureId: linkId });
      };
      inp.click();
    };
  });

  el.querySelectorAll('[data-ashrink]').forEach(btn => {
    btn.onclick = async () => {
      const rel = btn.dataset.ashrink;
      const folder = btn.dataset.afolder;
      const linkId = btn.dataset.alink;
      const parts = rel.split('/');
      const origName = parts.pop();
      const stem = origName.replace(/\.[^.]+$/, '');
      const subfolder = parts.slice(1).join('/');
      try {
        const maxDim = folder === 'covers' ? [640, 960] : [1080, 1080];
        const { dataUrl, ext } = await compressImageBlobOrUrl(btn.dataset.aurl, maxDim[0], maxDim[1]);
        const newName = `${stem}.${ext}`;
        await api('/api/assets/upload', {
          method: 'POST',
          body: JSON.stringify({ folder, subfolder, filename: newName, dataUrl, linkScriptureId: linkId || undefined }),
        });
        if (newName !== origName && !linkId) {
          await api('/api/assets/delete', { method: 'POST', body: JSON.stringify({ relPath: rel }) });
        }
        await loadAssetsManager();
        toast(`Compressed ${origName} → ${newName}!`, 'ok');
      } catch (err) { toast(err.message, 'err'); }
    };
  });

  el.querySelectorAll('[data-adel]').forEach(btn => {
    btn.onclick = async () => {
      const rel = btn.dataset.adel;
      if (!confirm(`Delete "${rel}"? Mobile apps will also remove it from their cache on next sync.`)) return;
      try {
        await api('/api/assets/delete', { method: 'POST', body: JSON.stringify({ relPath: rel }) });
        await loadAssetsManager();
        toast(`Deleted ${rel}`);
      } catch (err) { toast(err.message, 'err'); }
    };
  });
}

function openUploadAssetModal({ defaultFolder, defaultScriptureId } = {}) {
  const folder = defaultFolder || (['covers', 'concepts', 'inner_states', 'Scriptures', 'audio', 'content'].includes(state.assetFolder) ? state.assetFolder : 'covers');
  const scriptures = [];
  for (const cat of state.tree?.categories || []) {
    for (const sc of cat.scriptures) scriptures.push(sc);
  }
  openModal('Upload / Add App Asset', `
    <div class="form-grid">
      <label>Destination Folder
        <select id="upAssetFolder">
          <option value="covers" ${folder === 'covers' ? 'selected' : ''}>📖 Book Covers (covers/)</option>
          <option value="concepts" ${folder === 'concepts' ? 'selected' : ''}>💡 Concept Illustrations (concepts/)</option>
          <option value="inner_states" ${folder === 'inner_states' ? 'selected' : ''}>🪷 Inner States (inner_states/)</option>
          <option value="Scriptures" ${folder === 'Scriptures' ? 'selected' : ''}>🕉 Scripture Banners (Scriptures/)</option>
          <option value="audio" ${folder === 'audio' ? 'selected' : ''}>🔊 Audio &amp; Chants (audio/)</option>
          <option value="content" ${folder === 'content' ? 'selected' : ''}>📦 App Bundles (content/)</option>
        </select>
      </label>
      <label id="upLinkWrap">Link to Scripture Cover (optional)
        <select id="upAssetLink">
          <option value="">-- Don't auto-link / Use filename --</option>
          ${scriptures.map(s => `<option value="${esc(s.id)}" ${s.id === defaultScriptureId ? 'selected' : ''}>${esc(s.titleEnglish)}</option>`).join('')}
        </select>
      </label>
      <label class="col-span-2">Choose File (Images are auto-compressed to smallest size!)
        <input type="file" id="upAssetFile" />
      </label>
    </div>
    <div style="display:flex;justify-content:flex-end;gap:8px;margin-top:14px">
      <button class="btn" onclick="closeModal()">Cancel</button>
      <button class="btn btn-primary" id="btnRunAssetUpload">Upload &amp; Optimize</button>
    </div>
  `);
  const toggleLink = () => {
    $('upLinkWrap').style.display = $('upAssetFolder').value === 'covers' ? '' : 'none';
  };
  toggleLink();
  $('upAssetFolder').onchange = toggleLink;
  $('btnRunAssetUpload').onclick = async () => {
    const file = $('upAssetFile').files?.[0];
    if (!file) return toast('Choose a file first.', 'err');
    const targetFolder = $('upAssetFolder').value;
    const linkScriptureId = targetFolder === 'covers' ? $('upAssetLink').value : '';
    closeModal();
    await uploadAndCompressAsset({ file, folder: targetFolder, linkScriptureId });
  };
}

async function uploadAndCompressAsset({ file, folder, subfolder = '', targetFilename = '', linkScriptureId = '' }) {
  try {
    let dataUrl;
    let finalName = targetFilename || file.name;
    const origBytes = file.size || 0;
    let finalBytes = origBytes;

    if (file.type.startsWith('image/') && file.type !== 'image/svg+xml') {
      const maxDim = folder === 'covers' ? [640, 960] : [1080, 1080];
      const compressed = await compressCoverImage(file);
      if (folder !== 'covers') {
        const rawUrl = await new Promise((res, rej) => { const r = new FileReader(); r.onload = () => res(r.result); r.onerror = rej; r.readAsDataURL(file); });
        const best = await compressImageBlobOrUrl(rawUrl, maxDim[0], maxDim[1]);
        dataUrl = best.dataUrl;
        finalBytes = Math.round((dataUrl.split(',')[1]?.length || 0) * 0.75);
        const stem = finalName.replace(/\.[^.]+$/, '');
        finalName = `${stem}.${best.ext}`;
      } else {
        dataUrl = compressed.dataUrl;
        finalBytes = compressed.finalBytes;
        const stem = (linkScriptureId || finalName.replace(/\.[^.]+$/, ''));
        finalName = `${stem}.${compressed.extLabel}`;
      }
    } else {
      dataUrl = await new Promise((res, rej) => {
        const r = new FileReader();
        r.onload = () => res(r.result);
        r.onerror = rej;
        r.readAsDataURL(file);
      });
    }

    await api('/api/assets/upload', {
      method: 'POST',
      body: JSON.stringify({ folder, subfolder, filename: finalName, dataUrl, linkScriptureId }),
    });
    await Promise.all([refreshTree(), loadAssetsManager()]);
    const savedPct = origBytes > 0 && finalBytes < origBytes ? ` (${fmtBytes(origBytes)} → ${fmtBytes(finalBytes)})` : '';
    toast(`Saved ${folder}/${finalName}${savedPct}!`, 'ok');
  } catch (err) {
    toast(err.message, 'err');
  }
}

// ============================================================================
// Home Dashboard (Overview, Language Progress, Action Checklist & Bookshelf)
// ============================================================================
async function renderHomeDashboard() {
  state.selection = null;
  recordNav({ tab: 'home' });
  updateAiContext();

  $('emptyState').classList.add('hidden');
  const el = $('editorContent');
  el.classList.remove('hidden');

  try {
    const d = await api('/api/dashboard');
    const c = d.summary?.counts || {};
    const cov = d.coverage || {};
    const totalUnits = (c.verses || 0) + (c.reading_blocks || 0) + (c.vidhi_steps || 0);
    const missingCovers = d.assets?.missingCovers || [];
    const pendingPush = d.assets?.pendingPushCount || 0;

    const todos = [];
    for (const m of missingCovers) {
      todos.push({
        label: `<strong>${esc(m.titleEnglish)}</strong> has no book cover image yet`,
        btnText: 'Upload Cover',
        action: `data-dash-cover="${esc(m.id)}"`,
      });
    }
    if (pendingPush > 0) {
      todos.push({
        label: `<strong>${pendingPush}</strong> local asset file(s) in <code>cloud_data/</code> waiting to push to GitHub`,
        btnText: 'Push Assets Now',
        action: 'data-dash-push="1"',
      });
    }
    for (const m of (d.missingMetadata || []).slice(0, 4)) {
      const miss = [!m.hasNeMeta ? 'Nepali' : '', !m.hasHiMeta ? 'Hindi' : ''].filter(Boolean).join(' & ');
      todos.push({
        label: `<strong>${esc(m.titleEnglish)}</strong> book summary/title missing in ${miss}`,
        btnText: 'Open & Auto-Fill',
        action: `data-dash-sc="${esc(m.id)}"`,
      });
    }
    if (d.audit?.errorCount > 0) {
      todos.push({
        label: `<span style="color:var(--danger)"><strong>${d.audit.errorCount}</strong> structural error(s) found by Health Check</span>`,
        btnText: 'Fix Errors',
        action: 'data-dash-audit="1"',
      });
    }

    el.innerHTML = `
      <div class="dash-wrap">
        <div class="dash-hero">
          <div>
            <h1 class="dash-hero-title">AtmaDeepa Scripture Studio</h1>
            <p class="dash-hero-sub">
              ${d.summary?.categoriesCount || 0} Categories · ${c.scriptures || 0} Scriptures · ${totalUnits} Content Units ·
              ${d.audit?.errorCount === 0 ? '<span style="color:var(--ok);font-weight:600">✓ Database Healthy</span>' : `<span style="color:var(--danger);font-weight:600">${d.audit.errorCount} Error(s)</span>`}
            </p>
          </div>
          <div style="display:flex;gap:8px;flex-wrap:wrap">
            <button class="btn btn-sm btn-primary" id="dashNewSc">+ New Scripture</button>
            <button class="btn btn-sm" id="dashNewCat">+ Category</button>
            <button class="btn btn-sm" id="dashAssets">🖼 Assets</button>
            <button class="btn btn-sm btn-ai" id="dashAi">✦ Ask AI</button>
            <button class="btn btn-sm btn-ok" id="dashSync">☁ Sync &amp; Publish</button>
          </div>
        </div>

        <div class="dash-stats">
          <div class="stat-card">
            <div class="stat-label">Library Size</div>
            <div class="stat-val">${c.scriptures || 0} <span class="muted" style="font-size:13px;font-weight:500">Scriptures</span></div>
            <div class="stat-sub">${d.summary?.categoriesCount || 0} Categories · ${c.chapters || 0} Chapters</div>
          </div>

          <div class="stat-card">
            <div class="stat-label">Total Content Units</div>
            <div class="stat-val">${totalUnits.toLocaleString()}</div>
            <div class="stat-sub">${c.verses || 0} Verses · ${c.reading_blocks || 0} Blocks · ${c.vidhi_steps || 0} Vidhi</div>
          </div>

          <div class="stat-card">
            <div class="stat-label">Verse Translation Coverage</div>
            <div class="lang-meter">
              <div class="lang-meter-row"><span style="width:24px">EN</span><div class="lang-meter-track"><div class="lang-meter-fill" style="width:${cov.en?.pct || 0}%"></div></div><span>${cov.en?.pct || 0}%</span></div>
              <div class="lang-meter-row"><span style="width:24px">NE</span><div class="lang-meter-track"><div class="lang-meter-fill" style="width:${cov.ne?.pct || 0}%"></div></div><span>${cov.ne?.pct || 0}%</span></div>
              <div class="lang-meter-row"><span style="width:24px">HI</span><div class="lang-meter-track"><div class="lang-meter-fill" style="width:${cov.hi?.pct || 0}%"></div></div><span>${cov.hi?.pct || 0}%</span></div>
            </div>
          </div>

          <div class="stat-card">
            <div class="stat-label">Cloud Media &amp; Sync</div>
            <div class="stat-val">${d.assets?.total || 0} <span class="muted" style="font-size:13px;font-weight:500">Assets</span></div>
            <div class="stat-sub">${d.assets?.covers || 0} Covers · ${d.assets?.audio || 0} Audio · ${pendingPush} Pending Push</div>
          </div>
        </div>

        <div class="dash-two-col">
          <div class="card" style="margin:0">
            <div class="editor-header" style="margin-bottom:10px;padding-bottom:8px">
              <h3 style="margin:0;font-size:14px">Needs Attention</h3>
              <span class="muted">${todos.length ? `${todos.length} item(s)` : 'All caught up ✓'}</span>
            </div>
            ${todos.length
              ? todos.map(t => `<div class="todo-row"><span>${t.label}</span><button class="btn btn-xs btn-primary" ${t.action}>${esc(t.btnText)}</button></div>`).join('')
              : '<div style="color:var(--ok);font-weight:600;font-size:13px">✓ All covers, health checks, and assets are clean!</div>'}
          </div>

          <div class="card" style="margin:0">
            <div class="editor-header" style="margin-bottom:10px;padding-bottom:8px">
              <h3 style="margin:0;font-size:14px">Reference &amp; Knowledge Collections</h3>
              <span class="muted">Click to manage</span>
            </div>
            <div class="coll-strip">
              <div class="coll-pill-card" data-dash-tab="dictionary"><span>📖 Dictionary</span><span class="tree-badge">${c.dictionary || 0}</span></div>
              <div class="coll-pill-card" data-dash-tab="concepts"><span>💡 Concepts</span><span class="tree-badge">${c.concepts || 0}</span></div>
              <div class="coll-pill-card" data-dash-tab="faqs"><span>❓ FAQs</span><span class="tree-badge">${c.faqs || 0}</span></div>
              <div class="coll-pill-card" data-dash-tab="canon"><span>🏛 Upanishad Canon</span><span class="tree-badge">${c.canon || 0}</span></div>
              <div class="coll-pill-card" data-dash-tab="assets"><span>🖼 Media Assets</span><span class="tree-badge">${d.assets?.total || 0}</span></div>
              <div class="coll-pill-card" id="dashOpenHealth"><span>✓ Health Audit</span><span class="tree-badge">${d.audit?.warningCount || 0} notes</span></div>
            </div>
          </div>
        </div>

        <div class="card" style="margin:0">
          <div class="editor-header" style="margin-bottom:10px;padding-bottom:8px">
            <h3 style="margin:0;font-size:14px">Your Scripture Bookshelf (${d.bookshelf.length})</h3>
            <span class="muted">Click any book to edit chapters, shlokas &amp; translations</span>
          </div>
          <div class="dash-books">
            ${d.bookshelf.map(b => `
              <div class="book-tile" data-dash-sc="${esc(b.id)}">
                <div class="book-tile-cover">
                  ${b.coverUrl
                    ? `<img src="${esc(b.coverUrl)}" loading="lazy" alt="${esc(b.titleEnglish)}" />`
                    : `<span class="devanagari" style="font-size:26px;color:var(--accent-warm)">${esc(b.badgeSymbol || 'ॐ')}</span>`}
                </div>
                <div class="book-tile-title">${esc(displayTitleForScripture(b))}</div>
                <div class="book-tile-meta">${b.totalChapters} Ch · ${b.totalUnits} Units</div>
              </div>
            `).join('')}
          </div>
        </div>
      </div>
    `;

    $('dashNewSc').onclick = () => openNewScriptureModal();
    $('dashNewCat').onclick = () => openCategoryForm(null);
    $('dashAssets').onclick = async () => { switchTab('assets'); await loadAssetsManager(); };
    $('dashAi').onclick = () => { savePrefs({ aiPaneOpen: true }); $('aiPromptInput').focus(); };
    $('dashSync').onclick = () => openSyncModal();
    $('dashOpenHealth').onclick = () => openAuditModal();

    el.querySelectorAll('[data-dash-sc]').forEach(node => {
      node.onclick = async () => { switchTab('scriptures'); await openScripture(node.dataset.dashSc); };
    });
    el.querySelectorAll('[data-dash-tab]').forEach(node => {
      node.onclick = async () => {
        const t = node.dataset.dashTab;
        switchTab(t);
        if (t === 'assets') await loadAssetsManager();
        else await loadGenericList(t);
      };
    });
    el.querySelectorAll('[data-dash-cover]').forEach(btn => {
      btn.onclick = () => openUploadAssetModal({ defaultFolder: 'covers', defaultScriptureId: btn.dataset.dashCover });
    });
    el.querySelectorAll('[data-dash-push]').forEach(btn => {
      btn.onclick = async () => {
        btn.disabled = true;
        try {
          const r = await api('/api/cloud/push-github', { method: 'POST' });
          toast(r.message, 'ok');
          await renderHomeDashboard();
        } catch (err) { toast(err.message, 'err'); btn.disabled = false; }
      };
    });
    el.querySelectorAll('[data-dash-audit]').forEach(btn => {
      btn.onclick = () => openAuditModal();
    });
  } catch (err) {
    el.innerHTML = `<div class="card" style="color:var(--danger)">Failed to load dashboard: ${esc(err.message)}</div>`;
  }
}

init();
