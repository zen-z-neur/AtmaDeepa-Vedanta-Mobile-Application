'use strict';

/* ============================================================================
 * AtmaDeepa Studio — Minimal Authoring & Database Studio Controller
 * ============================================================================ */

const PREFS_KEY = 'atmadeepa_studio_prefs_v2';
const DEFAULT_PREFS = {
  theme: 'light', // light | dark | system
  density: 'comfortable', // comfortable | compact
  devFontSize: 15,
  defaultLang: 'all', // all | en | ne | hi | sa
  devMode: false, // Standard vs Developer Mode
  autoSave: true,
  autoSaveDelayMs: 650,
  sidebarCollapsed: false,
  sidebarWidth: 260,
  aiPaneOpen: true,
  aiPaneWidth: 345,
  rememberLastView: true,
  lastNav: null,
};

const KNOWLEDGE_COLLECTIONS = ['dictionary', 'concepts', 'faqs', 'canon'];
const DICTIONARY_CATEGORIES = [
  'Tattva (Ontology)',
  'Pramana (Epistemology)',
  'Sadhana (Practice)',
  'Consciousness (चेतना)',
  'Moksha (Liberation)',
  'Cosmology (सृष्टि)',
];

const state = {
  tab: 'home', // home | scriptures | knowledge | calendar_events | assets | database | workflows
  knowledgeCollection: 'dictionary', // dictionary | concepts | faqs | canon
  langView: 'all', // all | en | ne | hi | sa
  tree: null,
  expanded: new Set(),
  selection: null,
  activeRecord: null,
  verseSubtab: 'all', // all | en | ne | hi | words | extras
  inlineTableMode: false,
  bookBodyLang: null,
  bookBodyPreview: false,
  chapterBodyAiInstruction: '',
  rbLang: null,
  rbPreview: false,
  genericItems: [],
  assetFolder: 'all',
  assetData: null,
  assetLimit: 48,
  navEpoch: 0,
  activeGenericSaveFn: null,
  aiStatus: null,
  aiUseContext: true,
  aiPending: null,
  activeJobId: null,
  jobTimer: null,
  autoSaveTimer: null,
  isDirty: false,
  editEpoch: 0,
  saveQueue: Promise.resolve(),
  auditTimer: null,
  prefs: { ...DEFAULT_PREFS },
  navHistory: [],
  navIndex: -1,
  restoringHistory: false,
  history: { canUndo: false, canRedo: false, undoCount: 0, redoCount: 0, undoLabel: null, redoLabel: null },
  homeShelf: {
    view: 'grouped', // grouped | grid
    realm: 'all', // all | CORE_VEDANTA | SACRED_HERITAGE
    category: 'all',
    status: 'all', // all | SHLOKA_STUDY | DIRECT_READING | RITUAL_VIDHI | needs_work | missing_cover
    sort: 'category', // category | title | needs_work | units_desc
    query: '',
    showEmptyCats: false,
  },
  knowledgeOverview: {
    query: '',
    subfilter: 'all',
    status: 'all', // all | missing_lang | complete | missing_art
    view: 'auto', // auto | cards | table
  },
};

function updateHistoryButtons(h) {
  if (!h) return;
  state.history = { ...state.history, ...h };
  const uBtn = $('btnUndo'), rBtn = $('btnRedo');
  if (uBtn) {
    uBtn.disabled = !state.history.canUndo;
    uBtn.title = state.history.canUndo
      ? `Undo: ${state.history.undoLabel || 'last change'} (Ctrl+Z)`
      : 'Nothing to undo (Ctrl+Z)';
  }
  if (rBtn) {
    rBtn.disabled = !state.history.canRedo;
    rBtn.title = state.history.canRedo
      ? `Redo: ${state.history.redoLabel || 'undone change'} (Ctrl+Shift+Z)`
      : 'Nothing to redo (Ctrl+Shift+Z)';
  }
}

async function refreshHistoryState() {
  try {
    const res = await fetch('/api/history');
    if (res.ok) updateHistoryButtons(await res.json());
  } catch {}
}

const $ = id => document.getElementById(id);
const esc = s => String(s ?? '').replace(/[&<>"']/g, m => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[m]));
const ico = (name, size = 14) => (window.svgIcon ? window.svgIcon(name, size) : '');

// ---- Preferences & Developer Mode ----
function loadPrefs() {
  try {
    const raw = localStorage.getItem(PREFS_KEY) || localStorage.getItem('atmadeepa_studio_prefs_v1');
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
  document.documentElement.setAttribute('data-theme', resolveEffectiveTheme(p.theme));
  document.documentElement.setAttribute('data-density', p.density || 'comfortable');
  document.documentElement.style.setProperty('--dev-font-size', `${Number(p.devFontSize) || 15}px`);

  const devOn = Boolean(p.devMode);
  document.body.setAttribute('data-dev-mode', devOn ? 'true' : 'false');
  document.querySelectorAll('#modeSwitch [data-mode]').forEach(btn => {
    btn.classList.toggle('active', (btn.dataset.mode === 'developer') === devOn);
  });

  const sidebarW = Math.min(480, Math.max(210, Number(p.sidebarWidth) || DEFAULT_PREFS.sidebarWidth));
  const aiW = Math.min(640, Math.max(280, Number(p.aiPaneWidth) || DEFAULT_PREFS.aiPaneWidth));
  document.documentElement.style.setProperty('--sidebar-width', `${sidebarW}px`);
  document.documentElement.style.setProperty('--ai-width', `${aiW}px`);

  const sidebar = $('sidebar');
  if (sidebar) sidebar.classList.toggle('collapsed', Boolean(p.sidebarCollapsed));
  $('resizerLeft')?.classList.toggle('hidden', Boolean(p.sidebarCollapsed));
  $('btnToggleSidebar')?.classList.toggle('active', !p.sidebarCollapsed);

  syncAiPaneVisibility();
}

function syncAiPaneVisibility() {
  const aiPane = $('aiPane');
  const btnAi = $('btnToggleAi');
  if (!aiPane || !btnAi) return;
  const onFullAgentTab = state.tab === 'ai_agent' || state.tab === 'vaani';
  const aiHidden = onFullAgentTab || state.prefs.aiPaneOpen === false;
  aiPane.classList.toggle('hidden', aiHidden);
  $('resizerRight')?.classList.toggle('hidden', aiHidden);
  btnAi.classList.toggle('hidden', onFullAgentTab);
  btnAi.classList.toggle('active', !aiHidden);
}

function toggleDevMode(nextVal) {
  const devMode = nextVal !== undefined ? Boolean(nextVal) : !state.prefs.devMode;
  savePrefs({ devMode });
  if (!devMode && (state.tab === 'database' || state.tab === 'workflows')) {
    switchTab('home');
    renderHomeDashboard();
  } else if (state.selection?.type === 'scripture' && state.activeRecord) {
    openScripture(state.activeRecord.id);
  } else if (state.selection?.type === 'chapter' && state.activeRecord) {
    openChapter(state.activeRecord.id);
  } else if (state.aiPending) {
    renderAiPreview(state.aiPending);
  }
  toast(devMode ? 'Developer Mode enabled — Database Schema & Workflows unlocked' : 'Switched to Standard Author Mode');
}

function toggleSidebar(forceState) {
  const nextCollapsed = forceState !== undefined ? forceState : !state.prefs.sidebarCollapsed;
  savePrefs({ sidebarCollapsed: nextCollapsed });
}

function initPanelResizers() {
  const bindResizer = (handleId, side) => {
    const handle = $(handleId);
    if (!handle) return;
    handle.addEventListener('dblclick', () => {
      if (side === 'left') savePrefs({ sidebarWidth: DEFAULT_PREFS.sidebarWidth });
      else savePrefs({ aiPaneWidth: DEFAULT_PREFS.aiPaneWidth });
      toast(`Reset ${side === 'left' ? 'Explorer' : 'AI Assistant'} panel width.`);
    });
    handle.addEventListener('pointerdown', e => {
      if (e.button !== 0) return;
      e.preventDefault();
      const workspace = document.querySelector('.workspace');
      const totalW = workspace ? workspace.getBoundingClientRect().width : window.innerWidth;
      const startX = e.clientX;
      const startLeft = $('sidebar')?.getBoundingClientRect().width || Number(state.prefs.sidebarWidth) || 260;
      const startRight = $('aiPane')?.getBoundingClientRect().width || Number(state.prefs.aiPaneWidth) || 345;
      const otherWidth = side === 'left'
        ? ($('aiPane')?.classList.contains('hidden') ? 0 : startRight)
        : ($('sidebar')?.classList.contains('collapsed') ? 0 : startLeft);
      const minCenter = 340;
      let finalWidth = side === 'left' ? startLeft : startRight;

      handle.classList.add('dragging');
      document.body.classList.add('resizing-panels');
      try { handle.setPointerCapture(e.pointerId); } catch {}

      const onMove = ev => {
        const dx = ev.clientX - startX;
        if (side === 'left') {
          const maxW = Math.min(480, Math.max(210, totalW - otherWidth - minCenter));
          finalWidth = Math.round(Math.min(maxW, Math.max(210, startLeft + dx)));
          document.documentElement.style.setProperty('--sidebar-width', `${finalWidth}px`);
        } else {
          const maxW = Math.min(640, Math.max(280, totalW - otherWidth - minCenter));
          finalWidth = Math.round(Math.min(maxW, Math.max(280, startRight - dx)));
          document.documentElement.style.setProperty('--ai-width', `${finalWidth}px`);
        }
      };

      const onUp = () => {
        handle.classList.remove('dragging');
        document.body.classList.remove('resizing-panels');
        handle.removeEventListener('pointermove', onMove);
        handle.removeEventListener('pointerup', onUp);
        handle.removeEventListener('pointercancel', onUp);
        if (side === 'left') savePrefs({ sidebarWidth: finalWidth });
        else savePrefs({ aiPaneWidth: finalWidth });
      };
      handle.addEventListener('pointermove', onMove);
      handle.addEventListener('pointerup', onUp);
      handle.addEventListener('pointercancel', onUp);
    });
  };
  bindResizer('resizerLeft', 'left');
  bindResizer('resizerRight', 'right');
}

// ---- Navigation History ----
function updateNavButtons() {
  const back = $('btnNavBack');
  const fwd = $('btnNavForward');
  if (back) back.disabled = state.navIndex <= 0;
  if (fwd) fwd.disabled = state.navIndex < 0 || state.navIndex >= state.navHistory.length - 1;
}

const RECENT_WORK_KEY = 'atmadeepa_recent_work_v1';

function getRecentWorkList() {
  try {
    const raw = JSON.parse(localStorage.getItem(RECENT_WORK_KEY) || '[]');
    return Array.isArray(raw) ? raw : [];
  } catch {
    return [];
  }
}

function trackRecentWork(entry) {
  if (!entry || !entry.id || entry.id === 'new') return;
  const trackable = ['scripture', 'chapter', 'verse', 'reading_block', 'vidhi_step', 'generic'];
  if (!trackable.includes(entry.type)) return;
  const r = state.activeRecord || {};
  let label = entry.id;
  let sub = entry.type.replace('_', ' ');
  if (entry.type === 'scripture') {
    label = r.titleEnglish || entry.id;
    sub = 'Scripture';
  } else if (entry.type === 'chapter') {
    label = r.titleEnglish || `Chapter ${r.chapterNumber || entry.id}`;
    sub = r.scriptureId ? `${r.scriptureId} · Ch ${r.chapterNumber || ''}` : 'Chapter';
  } else if (entry.type === 'verse') {
    label = `${r.scriptureId || ''} ${r.chapterNumber || ''}.${r.verseNumber || ''}`.trim() || entry.id;
    sub = 'Verse';
  } else if (entry.type === 'reading_block') {
    label = `${r.scriptureId || ''} Ch ${r.chapterNumber || ''} §${r.blockNumber || ''}`.trim() || entry.id;
    sub = 'Reading Block';
  } else if (entry.type === 'vidhi_step') {
    label = r.titleTranslations?.en || `Step ${r.stepNumber || ''}` || entry.id;
    sub = 'Vidhi Step';
  } else if (entry.type === 'generic') {
    label = r.word || r.title || r.question || r.sanskritWord || r.id || entry.id;
    sub = entry.collection || state.knowledgeCollection || 'Item';
  }
  const key = `${entry.type}:${entry.collection || ''}:${entry.id}`;
  const list = getRecentWorkList().filter(x => x.key !== key);
  list.unshift({ key, label, sub, entry, ts: Date.now() });
  try { localStorage.setItem(RECENT_WORK_KEY, JSON.stringify(list.slice(0, 6))); } catch {}
}

function recordNav(entry) {
  if (state.restoringHistory) return;
  trackRecentWork(entry);
  const sig = JSON.stringify(entry);
  const current = state.navHistory[state.navIndex];
  if (current && JSON.stringify(current) === sig) return;
  if (state.navIndex < state.navHistory.length - 1) {
    state.navHistory = state.navHistory.slice(0, state.navIndex + 1);
  }
  state.navHistory.push(entry);
  if (state.navHistory.length > 80) state.navHistory.shift();
  state.navIndex = state.navHistory.length - 1;
  updateNavButtons();
  if (state.prefs.rememberLastView) savePrefs({ lastNav: entry });
}

async function restoreNavEntry(entry) {
  if (!entry) return;
  state.restoringHistory = true;
  try {
    const rawTab = entry.tab;
    const mappedTab = KNOWLEDGE_COLLECTIONS.includes(rawTab) ? 'knowledge' : rawTab;
    if (KNOWLEDGE_COLLECTIONS.includes(rawTab)) state.knowledgeCollection = rawTab;
    if (mappedTab && mappedTab !== state.tab) switchTab(mappedTab);

    if (mappedTab === 'home') { await renderHomeDashboard(); return; }
    if (mappedTab === 'assets') { state.assetFolder = entry.folder || 'all'; await loadAssetsManager(); return; }
    if (mappedTab === 'vaani') { await openVaaniTab({ mode: entry.mode, scriptureId: entry.scriptureId }); return; }
    if (mappedTab === 'ai_agent') { await openAiAgentTab({ mode: entry.mode }); return; }
    if (mappedTab === 'database' && state.prefs.devMode) { await openDatabaseTab(); return; }
    if (mappedTab === 'workflows' && state.prefs.devMode) { await openWorkflowsTab(); return; }

    if (entry.type === 'category') openCategoryForm(entry.id === 'new' ? null : entry.id);
    else if (entry.type === 'scripture') await openScripture(entry.id);
    else if (entry.type === 'chapter') await openChapter(entry.id);
    else if (entry.type === 'verse') await openVerse(entry.id);
    else if (entry.type === 'reading_block') await openReadingBlock(entry.id);
    else if (entry.type === 'vidhi_step') await openVidhiStep(entry.id);
    else if (entry.type === 'generic') {
      const col = entry.collection || state.knowledgeCollection;
      if (KNOWLEDGE_COLLECTIONS.includes(col)) state.knowledgeCollection = col;
      await loadGenericList(col);
      const item = entry.id && entry.id !== 'new' ? state.genericItems.find(x => x.id === entry.id) : null;
      openGenericEditor(col, item || null);
    } else if (mappedTab === 'calendar_events') {
      await loadGenericList('calendar_events');
      renderCalendarDataTable();
    } else if (mappedTab === 'knowledge') {
      await loadGenericList(state.knowledgeCollection);
      renderKnowledgeOverview(state.knowledgeCollection);
    } else if (mappedTab === 'scriptures') {
      renderSidebar();
      await renderLibraryWorkspace();
    } else {
      renderSidebar();
      $('editorContent').classList.add('hidden');
      $('emptyState').classList.remove('hidden');
      state.selection = null;
      updateAiContext();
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
  await flushPendingSave();
  state.navIndex = nextIdx;
  updateNavButtons();
  await restoreNavEntry(state.navHistory[nextIdx]);
}

// ---- Activity, API & Utilities ----
const activeTasks = new Map();
let nextTaskId = 1;

function renderActivityBar() {
  const topTrack = $('globalProgressTrack');
  const box = $('statusActivity');
  const textEl = $('statusActivityText');
  const fillEl = $('statusMiniFill');
  const pctEl = $('statusActivityPct');
  if (!topTrack || !box) return;
  if (activeTasks.size === 0) {
    topTrack.classList.remove('active');
    box.classList.add('hidden');
    return;
  }
  topTrack.classList.add('active');
  box.classList.remove('hidden');
  const list = Array.from(activeTasks.values());
  const latest = list[list.length - 1];
  textEl.textContent = list.length > 1 ? `${latest.label} (+${list.length - 1})` : latest.label;
  if (typeof latest.pct === 'number' && Number.isFinite(latest.pct)) {
    const clamped = Math.max(0, Math.min(100, Math.round(latest.pct)));
    fillEl.classList.remove('indeterminate');
    fillEl.style.width = `${clamped}%`;
    pctEl.textContent = `${clamped}%`;
  } else {
    fillEl.classList.add('indeterminate');
    fillEl.style.width = '';
    pctEl.textContent = '';
  }
}

function beginActivity(label = 'Working...', pct = null) {
  const id = nextTaskId++;
  activeTasks.set(id, { label, pct });
  renderActivityBar();
  return id;
}

function updateActivity(id, label, pct = null) {
  if (!activeTasks.has(id)) return;
  const cur = activeTasks.get(id);
  activeTasks.set(id, { label: label ?? cur.label, pct });
  renderActivityBar();
}

function endActivity(id) {
  activeTasks.delete(id);
  renderActivityBar();
}

async function withActivity(label, fn) {
  const id = beginActivity(label);
  try {
    return await fn(pct => updateActivity(id, label, pct), newLabel => updateActivity(id, newLabel, null));
  } finally {
    endActivity(id);
  }
}

function beginAiAbort() {
  if (state.aiAbortController) {
    try { state.aiAbortController.abort(); } catch {}
  }
  const ctrl = new AbortController();
  state.aiAbortController = ctrl;
  const cancelBtn = $('btnCancelStatusAi');
  if (cancelBtn) {
    cancelBtn.classList.remove('hidden');
    cancelBtn.onclick = () => cancelActiveAiRequest();
  }
  return ctrl;
}

function endAiAbort(ctrl) {
  if (state.aiAbortController === ctrl) {
    state.aiAbortController = null;
    $('btnCancelStatusAi')?.classList.add('hidden');
  }
}

function cancelActiveAiRequest() {
  if (state.aiAbortController) {
    try { state.aiAbortController.abort(); } catch {}
    state.aiAbortController = null;
  }
  $('btnCancelStatusAi')?.classList.add('hidden');
}

function renderProgressBoxHtml(label, pct = null, { cancelId = '' } = {}) {
  const hasPct = typeof pct === 'number' && Number.isFinite(pct);
  const clamped = hasPct ? Math.max(0, Math.min(100, Math.round(pct))) : 0;
  return `
    <div class="op-progress-box">
      <div class="op-progress-head">
        <span>${esc(label)}</span>
        <span style="display:inline-flex;align-items:center;gap:8px">
          <span class="muted">${hasPct ? `${clamped}%` : 'Processing...'}</span>
          ${cancelId ? `<button type="button" class="btn btn-xs btn-danger" id="${esc(cancelId)}">Cancel</button>` : ''}
        </span>
      </div>
      <div class="op-progress-track">
        <div class="op-progress-fill ${hasPct ? '' : 'indeterminate'}" style="${hasPct ? `width:${clamped}%` : ''}"></div>
      </div>
    </div>
  `;
}

function defaultActivityLabel(url) {
  if (url.includes('/api/ai/')) return 'AI processing...';
  if (url.includes('/api/cloud/push-github')) return 'Pushing assets to GitHub...';
  if (url.includes('/api/cloud/push-delta')) return 'Syncing to Firebase...';
  if (url.includes('/api/cloud/publish-release')) return 'Publishing release...';
  if (url.includes('/api/cloud/export-bundle')) return 'Building bundles...';
  if (url.includes('/api/cloud/pull')) return 'Pulling from Firebase...';
  if (url.includes('/api/assets/upload')) return 'Uploading asset...';
  if (url.includes('/api/schema') || url.includes('/api/table')) return 'Loading schema...';
  if (url.includes('/api/dashboard')) return 'Loading overview...';
  if (url.includes('/api/tree')) return 'Refreshing library...';
  return 'Working...';
}

async function api(url, opts = {}) {
  const silent = Boolean(opts.silent);
  const taskId = silent ? null : beginActivity(opts.activityLabel || defaultActivityLabel(url));
  try {
    const res = await fetch(url, {
      headers: { 'Content-Type': 'application/json', ...(opts.headers || {}) },
      ...opts,
    });
    const data = await res.json().catch(() => ({}));
    if (!res.ok) throw new Error(data.error || `Request failed (${res.status})`);
    if (data?.history) updateHistoryButtons(data.history);
    else if (data?.summary?.history) updateHistoryButtons(data.summary.history);
    else if ((opts.method === 'POST' || opts.method === 'DELETE') && !url.includes('/api/ai/prompt') && !url.includes('/api/ai/autofill') && !url.includes('/api/ai/source-import')) {
      refreshHistoryState();
    }
    return data;
  } catch (err) {
    if (err?.name === 'AbortError') {
      const abortErr = new Error('AI processing cancelled.');
      abortErr.isAbort = true;
      throw abortErr;
    }
    throw err;
  } finally {
    if (taskId !== null) endActivity(taskId);
  }
}

function toast(msg, kind = '') {
  const el = document.createElement('div');
  el.className = `toast ${kind}`;
  el.textContent = msg;
  $('toastContainer').appendChild(el);
  setTimeout(() => el.remove(), 3500);
}

function setSaveStatus(text) {
  if ($('statusSave')) $('statusSave').textContent = text;
}

let _syncQuotaTimer = null;
function stopSyncQuotaTimer() {
  if (_syncQuotaTimer) { clearInterval(_syncQuotaTimer); _syncQuotaTimer = null; }
}
function openModal(title, html) {
  $('modalTitle').textContent = title;
  $('modalBody').innerHTML = html;
  $('modalBackdrop').classList.remove('hidden');
}
function closeModal() {
  stopSyncQuotaTimer();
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

// Clean single-row AI Assist Toolbar embedded in every form
function renderAiFormToolbar(formType, placeholder = formType === 'chapter'
  ? 'Optional hint (e.g. fill chapter titles, summaries & reflections in EN, NE, HI)...'
  : 'Optional instruction, topic, or paste text to auto-fill...') {
  return `
    <div class="ai-form-bar" data-aiform="${esc(formType)}">
      <span class="ai-form-bar-title">${ico('sparkles', 14)} AI Assist</span>
      <input type="text" id="aiFormHint_${esc(formType)}" placeholder="${esc(placeholder)}" />
      <div class="ai-form-actions">
        <button type="button" class="btn btn-ai btn-sm" id="btnAiFillEmpty_${esc(formType)}" title="Keep filled inputs and populate missing languages/fields">Fill Empty</button>
        <button type="button" class="btn btn-ai solid btn-sm" id="btnAiFillAll_${esc(formType)}" title="Auto-fill &amp; refine all fields across EN, NE, HI">Full Fill</button>
        <button type="button" class="btn btn-ok btn-sm" id="btnAiFillSave_${esc(formType)}" title="Auto-fill and save immediately">Fill &amp; Save</button>
        <button type="button" class="btn btn-danger btn-sm hidden" id="btnAiCancel_${esc(formType)}" title="Cancel AI processing">Cancel</button>
        ${formType === 'chapter' ? '' : `<button type="button" class="btn btn-ghost btn-xs" id="btnAiOpenSource_${esc(formType)}" title="Open From Source Text updater in AI drawer">From Source</button>`}
      </div>
    </div>
  `;
}

function bindAiFormToolbar(formType) {
  const hintEl = $(`aiFormHint_${formType}`);
  const btnEmpty = $(`btnAiFillEmpty_${formType}`);
  const btnAll = $(`btnAiFillAll_${formType}`);
  const btnSave = $(`btnAiFillSave_${formType}`);
  const btnSrc = $(`btnAiOpenSource_${formType}`);
  if (btnEmpty) btnEmpty.onclick = () => runFormAutoFillForActive({ formType, overwrite: false, autoSave: false, instruction: hintEl?.value || '' });
  if (btnAll) btnAll.onclick = () => runFormAutoFillForActive({ formType, overwrite: true, autoSave: false, instruction: hintEl?.value || '' });
  if (btnSave) btnSave.onclick = () => runFormAutoFillForActive({ formType, overwrite: true, autoSave: true, instruction: hintEl?.value || '' });
  if (btnSrc) btnSrc.onclick = () => openSourceModeForActive(formType);
  if (hintEl) {
    hintEl.addEventListener('keydown', e => {
      if (e.key === 'Enter') {
        e.preventDefault();
        runFormAutoFillForActive({ formType, overwrite: false, autoSave: false, instruction: hintEl.value });
      }
    });
  }
}

function buildCurrentSourcePatch(formType = 'auto') {
  let targetType = 'auto';
  if (['dictionary', 'concepts', 'faqs', 'canon', 'calendar_events'].includes(formType)) {
    targetType = formType;
  } else if (formType === 'chapter' && state.activeRecord?.scripture?.contentEngine === 'DIRECT_READING') {
    targetType = 'chapter_body';
  } else if (formType === 'reading_block') {
    targetType = 'reading_blocks';
  } else if (formType === 'vidhi_step') {
    targetType = 'vidhi_steps';
  } else if (formType === 'verse') {
    targetType = 'verses';
  } else if (state.tab === 'knowledge' && state.knowledgeCollection) {
    targetType = state.knowledgeCollection;
  } else if (state.tab === 'calendar_events') {
    targetType = 'calendar_events';
  }

  const scId = state.selection?.scriptureId || (state.selection?.type === 'scripture' ? state.selection.id : '');
  const chNum = state.selection?.chapterNumber || 1;
  return {
    targetType,
    ...(scId ? { scriptureId: scId } : {}),
    chapterNumber: chNum,
  };
}

function openSourceModeForActive(formType = 'auto') {
  openAiAgentTab({
    mode: 'source_import',
    sourcePatch: buildCurrentSourcePatch(formType),
  });
}

// ---- Title Helpers ----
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

const SECTION_TYPES_UI = {
  CHAPTER: {
    code: 'CHAPTER',
    is_chapter: true,
    label: 'अध्यायः · Main Chapter (Counted)',
    sa: 'अध्यायः',
    defaultEn: 'Main Chapter',
    ne: 'अध्याय',
    hi: 'अध्याय',
    badge: 'Ch',
    meaning: 'Numbered main chapter — counted in scripture chapter & unit totals.',
  },
  PURVANGA: {
    code: 'PURVANGA',
    is_chapter: false,
    label: 'पूर्वाङ्गम् · Preliminary / Opening (Not Counted)',
    sa: 'पूर्वाङ्गम्',
    defaultEn: 'Preliminary (Pūrvāṅga)',
    ne: 'पूर्वाङ्ग',
    hi: 'पूर्वांग',
    badge: 'पूर्वाङ्ग',
    meaning: 'Opening preliminary section before Chapter 1 — shown in TOC, excluded from main chapter counts.',
  },
  MANGALACHARANA: {
    code: 'MANGALACHARANA',
    is_chapter: false,
    label: 'मङ्गलाचरणम् · Invocation / Opening Prayer',
    sa: 'मङ्गलाचरणम्',
    defaultEn: 'Invocation (Maṅgalācaraṇa)',
    ne: 'मङ्गलाचरण',
    hi: 'मंगलाचरण',
    badge: 'मङ्गल',
    meaning: 'Opening auspicious invocation/prayer — shown in TOC, excluded from main chapter counts.',
  },
  STUTI: {
    code: 'STUTI',
    is_chapter: false,
    label: 'स्तुतिः · Hymn of Praise (Stuti)',
    sa: 'स्तुतिः',
    defaultEn: 'Stuti (Hymn of Praise)',
    ne: 'स्तुति',
    hi: 'स्तुति',
    badge: 'स्तुति',
    meaning: 'Devotional hymn of praise — shown in TOC, excluded from main chapter counts.',
  },
  DHYANA: {
    code: 'DHYANA',
    is_chapter: false,
    label: 'ध्यानम् · Dhyāna / Meditation Verse',
    sa: 'ध्यानम्',
    defaultEn: 'Dhyāna (Meditation)',
    ne: 'ध्यान',
    hi: 'ध्यान',
    badge: 'ध्यान',
    meaning: 'Meditation / contemplation / nyāsa verses — shown in TOC, excluded from main chapter counts.',
  },
  UTTARANGA: {
    code: 'UTTARANGA',
    is_chapter: false,
    label: 'उत्तराङ्गम् · Concluding Section (After Chapters)',
    sa: 'उत्तराङ्गम्',
    defaultEn: 'Concluding (Uttarāṅga)',
    ne: 'उत्तराङ्ग',
    hi: 'उत्तरांग',
    badge: 'उत्तराङ्ग',
    meaning: 'Concluding section after main chapters — shown in TOC, excluded from main chapter counts.',
  },
  PHALASHRUTI: {
    code: 'PHALASHRUTI',
    is_chapter: false,
    label: 'फलश्रुतिः · Closing Fruit / Kṣamā Prārthanā',
    sa: 'फलश्रुतिः',
    defaultEn: 'Phalaśruti (Closing Fruit)',
    ne: 'फलश्रुति',
    hi: 'फलश्रुति',
    badge: 'फलश्रुति',
    meaning: 'Closing Phalaśruti / Kṣamā Prārthanā — shown in TOC, excluded from main chapter counts.',
  },
};

function defaultTitlesForSectionRole(roleCode, chapterNum = 1) {
  const m = SECTION_TYPES_UI[String(roleCode || 'CHAPTER').toUpperCase()] || SECTION_TYPES_UI.CHAPTER;
  if (m.is_chapter) {
    const n = Number(chapterNum) || 1;
    return {
      sa: `अध्यायः ${n}`,
      en: `Chapter ${n}`,
      ne: `अध्याय ${n}`,
      hi: `अध्याय ${n}`,
    };
  }
  return { sa: m.sa, en: m.defaultEn, ne: m.ne, hi: m.hi };
}

function isGenericSectionTitle(val) {
  const s = String(val || '').trim();
  if (!s) return true;
  if (/^(chapter|new chapter|main chapter)\s*\d*$/i.test(s)) return true;
  if (/^(अध्यायः?|प्रथमः?\s*अध्यायः?)\s*[\d०-९]*$/u.test(s)) return true;
  for (const m of Object.values(SECTION_TYPES_UI)) {
    if (s === m.sa || s === m.defaultEn || s === m.ne || s === m.hi) return true;
  }
  return false;
}

function sectionBadgeText(ch) {
  if (!ch || ch.is_chapter !== false) return `Ch ${ch?.displayChapterNumber || ch?.chapterNumber || 1}`;
  const t = String(ch.sectionType || 'PURVANGA').toUpperCase();
  return SECTION_TYPES_UI[t]?.badge || 'Extra';
}

function sectionRoleTitle(ch) {
  if (!ch || ch.is_chapter !== false) return `Chapter ${ch?.chapterNumber || 1}`;
  const t = SECTION_TYPES_UI[String(ch.sectionType || 'PURVANGA').toUpperCase()];
  return t ? t.label : 'Extra Section';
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
  initPanelResizers();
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
  updateAiContext();
}

function bindGlobalEvents() {
  $('brandHome')?.addEventListener('click', async () => {
    await flushPendingSave();
    switchTab('home');
    await renderHomeDashboard();
  });

  // Mode Toggle (Standard vs Developer)
  $('modeSwitch')?.addEventListener('click', e => {
    const btn = e.target.closest('[data-mode]');
    if (!btn) return;
    toggleDevMode(btn.dataset.mode === 'developer');
  });

  $('btnToggleSidebar')?.addEventListener('click', () => toggleSidebar());
  $('btnTreeLocate')?.addEventListener('click', () => revealActiveInTree());
  $('btnTreeCollapseAll')?.addEventListener('click', () => { state.expanded.clear(); renderSidebar(); });
  $('btnClearTreeFilter')?.addEventListener('click', () => {
    $('treeFilter').value = '';
    $('btnClearTreeFilter').classList.add('hidden');
    if (state.tab === 'scriptures' || state.tab === 'home') renderSidebar();
    else if (state.tab === 'assets') loadAssetsManager();
    else if (state.tab === 'vaani') window.AtmaVaaniStudio?.renderVaaniSidebar(getAiAgentCtx());
    else if (state.tab === 'ai_agent') window.AtmaAiAgentStudio?.renderAgentSidebar(getAiAgentCtx());
    else if (state.tab === 'database') openDatabaseTab();
    else renderGenericSidebar();
  });
  $('btnNavBack')?.addEventListener('click', () => navigateHistory(-1));
  $('btnNavForward')?.addEventListener('click', () => navigateHistory(1));

  window.addEventListener('mouseup', e => {
    if (e.button === 3) { e.preventDefault(); navigateHistory(-1); }
    else if (e.button === 4) { e.preventDefault(); navigateHistory(1); }
  });

  // Top Navigation Tabs
  $('collectionTabs')?.addEventListener('click', async e => {
    const btn = e.target.closest('[data-tab]');
    if (!btn) return;
    await flushPendingSave();
    const tab = btn.dataset.tab;
    switchTab(tab);
    $('treeFilter').value = '';
    $('btnClearTreeFilter')?.classList.add('hidden');

    if (tab === 'home') {
      renderSidebar();
      await renderHomeDashboard();
    } else if (tab === 'scriptures') {
      renderSidebar();
      await renderLibraryWorkspace();
    } else if (tab === 'knowledge') {
      await openKnowledgeCollection(state.knowledgeCollection);
    } else if (tab === 'calendar_events') {
      await loadGenericList('calendar_events');
      renderCalendarDataTable();
      recordNav({ tab: 'calendar_events', type: 'list' });
    } else if (tab === 'assets') {
      await loadAssetsManager();
    } else if (tab === 'vaani') {
      await openVaaniTab();
    } else if (tab === 'ai_agent') {
      await openAiAgentTab();
    } else if (tab === 'database') {
      await openDatabaseTab();
    } else if (tab === 'workflows') {
      await openWorkflowsTab();
    }
  });

  // Global Language View Switcher
  $('studioLangSelect')?.addEventListener('change', async e => {
    const nextLang = e.target.value || 'all';
    await flushPendingSave();
    state.langView = nextLang;
    if (state.tab === 'home') { renderSidebar(); renderHomeDashboard(); }
    else if (state.tab === 'scriptures') {
      renderSidebar();
      if (!state.selection || state.selection.type === 'library') await renderLibraryWorkspace();
    } else if (state.tab === 'assets') renderAssetsWorkspace();
    else if (state.tab === 'vaani') await openVaaniTab();
    else if (state.tab === 'ai_agent') await openAiAgentTab();
    else if (state.tab === 'knowledge') {
      renderGenericSidebar();
      if (state.selection?.type === 'knowledge_overview') renderKnowledgeOverview(state.knowledgeCollection);
    } else if (state.tab === 'calendar_events') {
      renderGenericSidebar();
      if (!state.selection || state.selection.type !== 'generic') renderCalendarDataTable();
    }

    if (state.selection?.type === 'verse') {
      const targetTab = ['all', 'en', 'ne', 'hi'].includes(state.langView) ? state.langView : 'all';
      switchVerseSubtab(targetTab);
    } else if (state.selection?.type === 'chapter' && state.activeRecord) {
      await openChapter(state.activeRecord.id);
    }
  });

  $('treeFilter')?.addEventListener('input', () => {
    $('btnClearTreeFilter')?.classList.toggle('hidden', !$('treeFilter').value.trim());
    if (state.tab === 'scriptures' || state.tab === 'home') renderSidebar();
    else if (state.tab === 'assets') loadAssetsManager();
    else if (state.tab === 'vaani') window.AtmaVaaniStudio?.renderVaaniSidebar(getAiAgentCtx());
    else if (state.tab === 'ai_agent') window.AtmaAiAgentStudio?.renderAgentSidebar(getAiAgentCtx());
    else if (state.tab === 'database') openDatabaseTab();
    else renderGenericSidebar();
  });

  // Quick Buttons
  $('btnNewCategory')?.addEventListener('click', () => openCategoryForm(null));
  $('btnNewScripture')?.addEventListener('click', () => openNewScriptureModal());
  $('qsNewCategory')?.addEventListener('click', () => openCategoryForm(null));
  $('qsNewScripture')?.addEventListener('click', () => openNewScriptureModal());
  $('qsOpenAi')?.addEventListener('click', () => { savePrefs({ aiPaneOpen: true }); $('aiPromptInput')?.focus(); });
  $('qsOpenSync')?.addEventListener('click', () => openSyncModal());
  $('btnToggleAi')?.addEventListener('click', () => {
    const currentlyHidden = $('aiPane')?.classList.contains('hidden');
    savePrefs({ aiPaneOpen: currentlyHidden });
  });

  $('btnUndo')?.addEventListener('click', handleUndo);
  $('btnRedo')?.addEventListener('click', handleRedo);
  $('btnAudit')?.addEventListener('click', openAuditModal);
  $('btnSync')?.addEventListener('click', openSyncModal);
  $('btnStudioSettings')?.addEventListener('click', () => openStudioSettingsModal('general'));
  $('btnAiPrompts')?.addEventListener('click', () => openAiPromptsModal());
  $('btnAiSettings')?.addEventListener('click', () => openStudioSettingsModal('ai'));

  // Modal Close
  let modalDownOnBackdrop = false;
  $('modalClose')?.addEventListener('click', closeModal);
  $('modalBackdrop')?.addEventListener('mousedown', e => { modalDownOnBackdrop = (e.target === $('modalBackdrop')); });
  $('modalBackdrop')?.addEventListener('click', e => {
    const shouldClose = modalDownOnBackdrop && e.target === $('modalBackdrop');
    modalDownOnBackdrop = false;
    if (shouldClose) closeModal();
  });

  // Global Instant Search
  let searchTimer = null;
  $('globalSearch')?.addEventListener('input', e => {
    clearTimeout(searchTimer);
    const q = e.target.value.trim();
    if (!q) { $('searchDropdown')?.classList.add('hidden'); return; }
    searchTimer = setTimeout(async () => {
      try {
        const { results } = await api(`/api/search?q=${encodeURIComponent(q)}`);
        renderSearchResults(results);
      } catch {}
    }, 150);
  });
  document.addEventListener('click', e => {
    if (!e.target.closest('.global-search-wrap')) $('searchDropdown')?.classList.add('hidden');
  });

  // AI Context Toggle (With Context vs Without Context)
  $('aiContextToggle')?.addEventListener('click', e => {
    const btn = e.target.closest('[data-usectx]');
    if (!btn) return;
    state.aiUseContext = btn.dataset.usectx === '1';
    $('aiContextToggle').querySelectorAll('[data-usectx]').forEach(b => b.classList.toggle('active', b === btn));
    updateAiContext();
  });

  $('btnAiSend')?.addEventListener('click', handleAiPrompt);
  $('btnAiAutoFillActive')?.addEventListener('click', () => {
    runFormAutoFillForActive({ overwrite: true, autoSave: false, instruction: $('aiPromptInput')?.value.trim() || '' });
  });
  $('aiPromptInput')?.addEventListener('keydown', e => {
    if (e.ctrlKey && e.key === 'Enter') { e.preventDefault(); handleAiPrompt(); }
  });
  $('btnDrawerOpenSource')?.addEventListener('click', () => openSourceModeForActive('auto'));
  $('btnDrawerOpenBatch')?.addEventListener('click', () => {
    const scId = state.selection?.scriptureId || (state.selection?.type === 'scripture' ? state.selection.id : '');
    openAiAgentTab(scId ? { mode: 'existing_scripture', scriptureId: scId } : { mode: 'mission' });
  });
  $('btnCancelJob')?.addEventListener('click', handleCancelJob);
  $('btnPauseResumeJob')?.addEventListener('click', handlePauseResumeJob);
  $('btnRetryJob')?.addEventListener('click', handleRetryJob);
  $('btnOpenAiAgentTab')?.addEventListener('click', () => openAiAgentTab());
  $('btnOpenJobInAgent')?.addEventListener('click', () => openAiAgentTab({ mode: 'queue' }));

  // Keyboard Shortcuts
  document.addEventListener('keydown', e => {
    const mod = e.ctrlKey || e.metaKey;
    const key = e.key.toLowerCase();
    if (mod && key === 'k') {
      e.preventDefault(); $('globalSearch')?.focus(); $('globalSearch')?.select();
    } else if (mod && key === 'b') {
      e.preventDefault(); toggleSidebar();
    } else if (mod && e.key === '[') {
      e.preventDefault(); navigateHistory(-1);
    } else if (mod && e.key === ']') {
      e.preventDefault(); navigateHistory(1);
    } else if (mod && key === 's') {
      e.preventDefault(); triggerActiveSave(true);
    } else if (mod && !e.altKey && (key === 'z' || (key === 'y' && !e.shiftKey))) {
      const ae = document.activeElement;
      const isTextControl = ae && (
        ae.tagName === 'TEXTAREA' ||
        ae.isContentEditable ||
        (ae.tagName === 'INPUT' && !['checkbox', 'radio', 'range', 'button', 'submit', 'reset', 'file'].includes(ae.type))
      );
      const isAuxPromptOrSearch = isTextControl && (
        Boolean(ae.closest('.ai-pane')) ||
        ['globalSearch', 'treeFilter', 'assetFilter'].includes(ae.id) ||
        Boolean(ae.closest('.modal-backdrop:not(.hidden)'))
      );
      // Inside search/AI-prompt/modal inputs -> always keep native text undo; inside open editor fields -> keep native text undo while typing uncommitted edits (state.isDirty)
      if (isAuxPromptOrSearch || (isTextControl && state.isDirty)) {
        return;
      }
      e.preventDefault();
      if ((key === 'z' && e.shiftKey) || (key === 'y' && !e.shiftKey)) {
        handleRedo();
      } else if (key === 'z' && !e.shiftKey) {
        handleUndo();
      }
    } else if (mod && e.key === 'Enter' && state.selection?.type === 'verse' && document.activeElement !== $('aiPromptInput')) {
      e.preventDefault(); saveAndNextVerse();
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
      $('searchDropdown')?.classList.add('hidden');
      closeTocContextMenu();
    }
  });

  window.addEventListener('beforeunload', e => {
    if (!state.isDirty && !state.autoSaveTimer) return;
    if (state.prefs.autoSave === false) { e.preventDefault(); e.returnValue = ''; return; }
    flushPendingSaveKeepalive();
  });
}

function switchTab(tab) {
  state.navEpoch++;
  state.activeGenericSaveFn = null;
  state.tab = KNOWLEDGE_COLLECTIONS.includes(tab) ? 'knowledge' : tab;
  if (KNOWLEDGE_COLLECTIONS.includes(tab)) state.knowledgeCollection = tab;
  document.querySelectorAll('.nav-tab').forEach(b => b.classList.toggle('active', b.dataset.tab === state.tab));
  $('scriptureTreeBtns')?.classList.toggle('hidden', !['home', 'scriptures'].includes(state.tab));
  syncAiPaneVisibility();
}

async function openKnowledgeCollection(col) {
  if (!KNOWLEDGE_COLLECTIONS.includes(col)) col = 'dictionary';
  const epoch = state.navEpoch;
  state.knowledgeCollection = col;
  state.knowledgeOverview = { query: '', subfilter: 'all', status: 'all', view: 'auto' };
  await loadGenericList(col);
  if (epoch !== state.navEpoch || state.tab !== 'knowledge' || state.knowledgeCollection !== col) return;
  recordNav({ tab: 'knowledge', type: 'overview', collection: col });
  renderKnowledgeOverview(col);
}

function getDbStudioCtx() {
  return {
    api, $, openModal, closeModal, openScripture, openChapter, openVerse, openReadingBlock,
    openVidhiStep, openGenericEditor, openCategoryForm, loadGenericList, switchTab,
    loadAssetsManager, openAuditModal, openSyncModal, refreshTree, toast, state, updateAiContext,
    setAiPromptAndFocus(text) {
      if (state.tab === 'ai_agent') {
        openAiAgentTab({ mode: 'mission', prompt: text });
        return;
      }
      savePrefs({ aiPaneOpen: true });
      $('aiModePrompt')?.classList.remove('hidden');
      if ($('aiPromptInput')) { $('aiPromptInput').value = text; $('aiPromptInput').focus(); }
    },
  };
}

async function openDatabaseTab() {
  if (!state.prefs.devMode) savePrefs({ devMode: true });
  switchTab('database');
  if (window.AtmaDatabaseStudio) {
    await window.AtmaDatabaseStudio.renderDatabaseStudio(getDbStudioCtx());
  }
}

async function openWorkflowsTab() {
  if (!state.prefs.devMode) savePrefs({ devMode: true });
  switchTab('workflows');
  if (window.AtmaDatabaseStudio) {
    await window.AtmaDatabaseStudio.renderWorkflowsStudio(getDbStudioCtx());
  }
}

function getAiAgentCtx() {
  return {
    ...getDbStudioCtx(),
    esc,
    ico,
    openAiPromptsModal,
    openSettingsModal: () => openStudioSettingsModal('ai'),
    runDrawerPromptNow: () => handleAiPrompt(),
    attachJobToDrawer(jobId) {
      state.activeJobId = jobId;
      state.lastJobId = jobId;
      $('aiJobBox')?.classList.remove('hidden');
      pollJob(jobId);
    },
  };
}

async function openAiAgentTab(opts = {}) {
  await flushPendingSave();
  switchTab('ai_agent');
  recordNav({ tab: 'ai_agent', mode: opts.mode || window.AtmaAiAgentStudio?.state?.mode || 'mission' });
  if (window.AtmaAiAgentStudio) {
    await window.AtmaAiAgentStudio.renderAiAgentStudio(getAiAgentCtx(), opts);
  }
}

async function openVaaniTab(opts = {}) {
  await flushPendingSave();
  switchTab('vaani');
  recordNav({
    tab: 'vaani',
    mode: opts.mode || window.AtmaVaaniStudio?.state?.mode || 'generator',
    scriptureId: opts.scriptureId || window.AtmaVaaniStudio?.state?.selectedScriptureId || '',
  });
  if (window.AtmaVaaniStudio) {
    await window.AtmaVaaniStudio.renderVaaniStudio(getAiAgentCtx(), opts);
  }
}

// ---- Tree & Sidebar ----
async function refreshTree(opts = {}) {
  state.tree = await api('/api/tree', { silent: opts.silent ?? true });
  window.AtmaDatabaseStudio?.invalidateSchemaCache();
  const s = state.tree.summary;
  if (s?.history) updateHistoryButtons(s.history);
  if ($('statusCounts')) {
    $('statusCounts').textContent = `${s.categoriesCount} Categories · ${s.counts.scriptures} Scriptures · ${s.counts.chapters} Chapters · ${s.counts.verses} Verses`;
  }
  if (state.tab === 'scriptures' || state.tab === 'home') renderSidebar();
  scheduleAuditBadgeRefresh();
}

function scheduleAuditBadgeRefresh(delayMs = 1500) {
  clearTimeout(state.auditTimer);
  state.auditTimer = setTimeout(() => { refreshAuditBadge(); }, delayMs);
}

async function refreshAuditBadge() {
  try {
    const report = await api('/api/audit', { silent: true });
    const btn = $('btnAudit');
    if (!btn) return;
    if (report.errorCount > 0) {
      btn.style.color = 'var(--danger)';
      btn.title = `Health Check: ${report.errorCount} error(s), ${report.warningCount} warning(s)`;
    } else if (report.warningCount > 0) {
      btn.style.color = 'var(--warn)';
      btn.title = `Health Check: 0 errors, ${report.warningCount} optional note(s)`;
    } else {
      btn.style.color = 'var(--ok)';
      btn.title = 'Database Healthy (0 errors)';
    }
  } catch {}
}

function syncLocalTreeAfterSave(type, saved) {
  if (!state.tree || !saved) return;
  window.AtmaDatabaseStudio?.invalidateSchemaCache();
  if (type === 'scripture') {
    for (const cat of state.tree.categories) {
      const idx = cat.scriptures.findIndex(s => s.id === saved.id);
      if (idx >= 0) {
        cat.scriptures[idx] = { ...cat.scriptures[idx], ...saved, chapters: cat.scriptures[idx].chapters };
        break;
      }
    }
    if (state.tab === 'scriptures' || state.tab === 'home') renderSidebar();
  } else if (type === 'chapter') {
    for (const cat of state.tree.categories) {
      const sc = cat.scriptures.find(s => s.id === saved.scriptureId);
      if (sc) {
        const idx = sc.chapters.findIndex(c => c.id === saved.id);
        if (idx >= 0) sc.chapters[idx] = { ...sc.chapters[idx], ...saved };
        break;
      }
    }
    if (state.tab === 'scriptures' || state.tab === 'home') renderSidebar();
  } else if (type === 'verse' || type === 'reading_block' || type === 'vidhi_step') {
    const field = type === 'verse' ? 'verses' : type === 'reading_block' ? 'readingBlocks' : 'vidhiSteps';
    for (const cat of state.tree.categories) {
      const sc = cat.scriptures.find(s => s.id === saved.scriptureId);
      if (!sc) continue;
      const ch = sc.chapters.find(c => c.chapterNumber === (saved.chapterNumber || 1));
      if (!ch || !Array.isArray(ch[field])) break;
      const idx = ch[field].findIndex(u => u.id === saved.id);
      if (idx >= 0) {
        const preview = type === 'verse'
          ? (saved.sanskritVerse || '').split('\n')[0].slice(0, 48)
          : type === 'reading_block'
            ? String(saved.primaryText || saved.contentTranslations?.ne || '').split('\n')[0].slice(0, 48)
            : String(saved.titleTranslations?.en || saved.titleTranslations?.ne || '').slice(0, 48);
        ch[field][idx] = {
          ...ch[field][idx],
          preview,
          hasEn: Boolean(type === 'verse' ? (saved.asItIsMeaning || saved.translations?.en?.meaning) : type === 'reading_block' ? saved.contentTranslations?.en : saved.titleTranslations?.en),
          hasNe: Boolean(type === 'verse' ? saved.translations?.ne?.meaning : type === 'reading_block' ? saved.contentTranslations?.ne : saved.titleTranslations?.ne),
          hasHi: Boolean(type === 'verse' ? saved.translations?.hi?.meaning : type === 'reading_block' ? saved.contentTranslations?.hi : saved.titleTranslations?.hi),
        };
      }
      break;
    }
    if (state.tab === 'scriptures' || state.tab === 'home') renderSidebar();
  }
  scheduleAuditBadgeRefresh(1800);
}

function revealActiveInTree() {
  if (!state.tree || !state.selection) return;
  const sel = state.selection;
  if (sel.type === 'category' && sel.id) state.expanded.add(`cat:${sel.id}`);
  else if (sel.scriptureId || sel.type === 'scripture') {
    const scId = sel.scriptureId || sel.id;
    for (const cat of state.tree.categories) {
      const sc = cat.scriptures.find(s => s.id === scId);
      if (sc) {
        state.expanded.add(`cat:${cat.code}`);
        state.expanded.add(`sc:${sc.id}`);
        if (sel.chapterId) state.expanded.add(`ch:${sel.chapterId}`);
        else if (sel.chapterNumber) {
          const ch = sc.chapters.find(c => c.chapterNumber === Number(sel.chapterNumber));
          if (ch) state.expanded.add(`ch:${ch.id}`);
        }
        break;
      }
    }
  }
  renderSidebar();
  $('sidebarBody')?.querySelector('.tree-row.selected')?.scrollIntoView({ block: 'center', behavior: 'smooth' });
}

function findScriptureInTree(scriptureId) {
  for (const cat of state.tree?.categories || []) {
    const hit = cat.scriptures.find(s => s.id === scriptureId);
    if (hit) return hit;
  }
  return null;
}

function closeTocContextMenu() {
  document.querySelectorAll('.toc-context-menu').forEach(el => el.remove());
}
document.addEventListener('click', () => closeTocContextMenu());

function showTocContextMenu(e, items, headerTitle = '') {
  closeTocContextMenu();
  const menu = document.createElement('div');
  menu.className = 'toc-context-menu';
  menu.innerHTML = (headerTitle ? `<div class="toc-ctx-title">${esc(headerTitle)}</div>` : '')
    + items.map(it => it.sep ? '<div class="toc-ctx-sep"></div>' : `<button type="button" class="toc-ctx-item ${it.danger ? 'danger' : ''}" ${it.disabled ? 'disabled' : ''}>${esc(it.label)}</button>`).join('');
  document.body.appendChild(menu);
  const actionItems = items.filter(it => !it.sep);
  menu.querySelectorAll('.toc-ctx-item').forEach((btn, idx) => {
    btn.onclick = ev => {
      ev.stopPropagation();
      if (btn.disabled) return;
      closeTocContextMenu();
      actionItems[idx]?.onClick?.();
    };
  });
  const rect = menu.getBoundingClientRect();
  menu.style.left = `${Math.max(6, Math.min(e.clientX, window.innerWidth - rect.width - 8))}px`;
  menu.style.top = `${Math.max(6, Math.min(e.clientY, window.innerHeight - rect.height - 8))}px`;
}

async function moveTocItem(type, id, direction, label) {
  try {
    const collection = type === 'chapter' ? 'chapters' : 'verses';
    const result = await api(`/api/${collection}/${encodeURIComponent(id)}/move`, {
      method: 'POST',
      body: JSON.stringify({ direction }),
    });
    if (!result.moved) return toast(`${label} is already at the ${direction < 0 ? 'top' : 'bottom'}.`);
    await refreshTree();
    toast(`${label} moved ${direction < 0 ? 'up' : 'down'}.`, 'ok');
  } catch (err) {
    toast(`Could not move ${label.toLowerCase()}: ${err.message}`, 'err');
  }
}

function renderSidebar() {
  const body = $('sidebarBody');
  if (!state.tree || !body) return;
  if ($('sidebarTitle')) $('sidebarTitle').textContent = 'Library Explorer';
  if ($('treeFilter')) $('treeFilter').placeholder = 'Filter scriptures, chapters...';
  $('sidebarTools')?.classList.remove('hidden');
  $('scriptureTreeBtns')?.classList.remove('hidden');

  const filter = ($('treeFilter')?.value || '').trim().toLowerCase();
  const html = [];
  const realmGroups = [
    { code: 'CORE_VEDANTA', title: 'Core Vedanta' },
    { code: 'SACRED_HERITAGE', title: 'Sacred Heritage' },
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
        return sc.chapters.some(ch => `${ch.titleEnglish} ${ch.titleSanskrit} ${ch.titles?.ne || ''} ${ch.sectionType || ''} ch ${ch.chapterNumber}`.toLowerCase().includes(filter));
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
          <span class="tree-caret ${catOpen ? 'open' : ''}" data-toggle="${esc(catKey)}">${ico('chevron-right', 12)}</span>
          ${ico('folder', 13)}
          <span class="tree-label">${esc(catTitle)}</span>
          <span class="tree-badge">${cat.scriptures.length}</span>
          <button class="tree-inline-add" data-add-sc="${esc(cat.code)}" title="Add Scripture">+</button>
        </div>
      `);

      if (catOpen && matchingScriptures.length) {
        html.push('<div class="tree-children">');
        for (const sc of matchingScriptures) {
          const scKey = `sc:${sc.id}`;
          const scOpen = filter ? true : state.expanded.has(scKey);
          const scSel = state.selection?.type === 'scripture' && state.selection.id === sc.id;
          const engineTag = sc.contentEngine === 'DIRECT_READING'
            ? `<span class="engine-pill ${sc.authenticityTier === 'FOLK_CULTURAL' ? 'folk' : 'direct'}">${sc.authenticityTier === 'FOLK_CULTURAL' ? 'Folk' : 'Book'}</span>`
            : sc.contentEngine === 'RITUAL_VIDHI' ? '<span class="engine-pill vidhi">Vidhi</span>' : '';
          html.push(`
            <div class="tree-row tree-scripture ${scSel ? 'selected' : ''}" data-action="scripture" data-id="${esc(sc.id)}">
              <span class="tree-caret ${scOpen ? 'open' : ''}" data-toggle="${esc(scKey)}">${ico('chevron-right', 12)}</span>
              ${ico('book', 13)}
              <span class="tree-label">${esc(displayTitleForScripture(sc))}</span>
              ${engineTag}
              <span class="tree-badge">${sc.totalUnits ?? sc.totalVerses ?? 0}</span>
              <button class="tree-inline-add" data-add-ch="${esc(sc.id)}" title="Add Chapter">+Ch</button>
            </div>
          `);

          if (scOpen && sc.chapters.length) {
            html.push('<div class="tree-children">');
            for (const ch of sc.chapters) {
              const chKey = `ch:${ch.id}`;
              const chOpen = state.expanded.has(chKey);
              const chSel = state.selection?.type === 'chapter' && state.selection.id === ch.id;
              const isExtra = ch.is_chapter === false;
              const chEngine = sc.contentEngine || 'SHLOKA_STUDY';
              const addBtn = chEngine === 'DIRECT_READING'
                ? `<button class="tree-inline-add" data-add-b="${esc(sc.id)}" data-chnum="${ch.chapterNumber}">+B</button>`
                : chEngine === 'RITUAL_VIDHI'
                  ? `<button class="tree-inline-add" data-add-st="${esc(sc.id)}" data-chnum="${ch.chapterNumber}">+S</button>`
                  : `<button class="tree-inline-add" data-add-v="${esc(sc.id)}" data-chnum="${ch.chapterNumber}">+V</button>`;

              html.push(`
                <div class="tree-row tree-chapter ${isExtra ? 'tree-extra' : ''} ${chSel ? 'selected' : ''}" data-action="chapter" data-id="${esc(ch.id)}" data-sc="${esc(sc.id)}" data-chnum="${ch.chapterNumber}">
                  <span class="tree-caret ${chOpen ? 'open' : ''}" data-toggle="${esc(chKey)}">${ico('chevron-right', 12)}</span>
                  <span class="tree-num-tag ${isExtra ? 'extra' : ''}">${esc(sectionBadgeText(ch))}</span>
                  <span class="tree-label">${esc(displayTitleForChapter(ch))}</span>
                  <span class="tree-badge">${ch.unitCount ?? ch.verseCount ?? 0}</span>
                  ${addBtn}
                </div>
              `);

              if (chOpen) {
                const units = chEngine === 'DIRECT_READING' ? (ch.readingBlocks || []) : chEngine === 'RITUAL_VIDHI' ? (ch.vidhiSteps || []) : (ch.verses || []);
                if (units.length) {
                  html.push('<div class="tree-children">');
                  for (const u of units) {
                    const act = chEngine === 'DIRECT_READING' ? 'block' : chEngine === 'RITUAL_VIDHI' ? 'step' : 'verse';
                    const selType = act === 'block' ? 'reading_block' : act === 'step' ? 'vidhi_step' : 'verse';
                    const uSel = state.selection?.type === selType && state.selection.id === u.id;
                    const tag = act === 'block' ? `§${u.blockNumber}` : act === 'step' ? `#${u.stepNumber}` : (isExtra ? `§${u.verseNumber}` : `${ch.chapterNumber}.${u.verseNumber}`);
                    html.push(`
                      <div class="tree-row tree-verse ${uSel ? 'selected' : ''}" data-action="${act}" data-id="${esc(u.id)}" data-sc="${esc(sc.id)}" data-chnum="${ch.chapterNumber}">
                        <span class="tree-num-tag">${esc(tag)}</span>
                        <span class="tree-label">${esc(displayPreviewForUnit(u))}</span>
                        <span class="lang-dots">
                          <span class="lang-dot ${u.hasEn ? 'on' : ''}"></span>
                          <span class="lang-dot ${u.hasNe ? 'on' : ''}"></span>
                          <span class="lang-dot ${u.hasHi ? 'on' : ''}"></span>
                        </span>
                      </div>
                    `);
                  }
                  html.push('</div>');
                }
              }
            }
            html.push('</div>');
          }
        }
        html.push('</div>');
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
    if (act === 'cat') { state.expanded.add(`cat:${row.dataset.code}`); openCategoryForm(row.dataset.code); }
    else if (act === 'scripture') { state.expanded.add(`sc:${row.dataset.id}`); await openScripture(row.dataset.id); }
    else if (act === 'chapter') { state.expanded.add(`ch:${row.dataset.id}`); await openChapter(row.dataset.id); }
    else if (act === 'verse') await openVerse(row.dataset.id);
    else if (act === 'block') await openReadingBlock(row.dataset.id);
    else if (act === 'step') await openVidhiStep(row.dataset.id);
  };

  body.oncontextmenu = e => {
    const row = e.target.closest('.tree-row[data-action]');
    if (!row) return;
    const act = row.dataset.action;
    if (act === 'cat') {
      e.preventDefault();
      const catCode = row.dataset.code;
      showTocContextMenu(e, [
        { label: '+ Create Scripture in Category', onClick: () => openNewScriptureModal(catCode) },
        { label: 'Edit Category', onClick: () => openCategoryForm(catCode) },
      ], 'Category');
    } else if (act === 'scripture') {
      e.preventDefault();
      const scId = row.dataset.id;
      const sc = findScriptureInTree(scId);
      showTocContextMenu(e, [
        { label: '+ Preliminary / Invocation', onClick: () => openInsertSectionModal({ scriptureId: scId, position: 'start', is_chapter: false, sectionType: 'PURVANGA' }) },
        { label: '+ Main Chapter', onClick: () => openInsertSectionModal({ scriptureId: scId, position: 'end', is_chapter: true, sectionType: 'CHAPTER' }) },
        { label: '+ Concluding Phalashruti', onClick: () => openInsertSectionModal({ scriptureId: scId, position: 'end', is_chapter: false, sectionType: 'PHALASHRUTI' }) },
        { sep: true },
        { label: 'Open Scripture Settings', onClick: () => openScripture(scId) },
      ], sc ? sc.titleEnglish : 'Scripture');
    } else if (act === 'chapter') {
      e.preventDefault();
      const chId = row.dataset.id, scId = row.dataset.sc, chNum = Number(row.dataset.chnum);
      const sc = findScriptureInTree(scId);
      const chObj = sc?.chapters?.find(c => c.id === chId);
      const eng = sc?.contentEngine || 'SHLOKA_STUDY';
      const chapterIndex = sc?.chapters?.findIndex(c => c.id === chId) ?? -1;
      const chapterCount = sc?.chapters?.length || 0;
      showTocContextMenu(e, [
        { label: 'Move Up', disabled: chapterIndex <= 0, onClick: () => moveTocItem('chapter', chId, -1, 'Chapter') },
        { label: 'Move Down', disabled: chapterIndex < 0 || chapterIndex >= chapterCount - 1, onClick: () => moveTocItem('chapter', chId, 1, 'Chapter') },
        { sep: true },
        { label: 'Insert Preliminary Before', onClick: () => openInsertSectionModal({ scriptureId: scId, anchorChapterId: chId, position: 'before', is_chapter: false, sectionType: 'PURVANGA' }) },
        { label: 'Insert Chapter Before', onClick: () => openInsertSectionModal({ scriptureId: scId, anchorChapterId: chId, position: 'before', is_chapter: true, sectionType: 'CHAPTER' }) },
        { label: 'Insert Stuti After', onClick: () => openInsertSectionModal({ scriptureId: scId, anchorChapterId: chId, position: 'after', is_chapter: false, sectionType: 'STUTI' }) },
        { label: 'Insert Chapter After', onClick: () => openInsertSectionModal({ scriptureId: scId, anchorChapterId: chId, position: 'after', is_chapter: true, sectionType: 'CHAPTER' }) },
        { sep: true },
        {
          label: eng === 'DIRECT_READING' ? '+ Add Reading Block' : eng === 'RITUAL_VIDHI' ? '+ Add Vidhi Step' : '+ Add Verse',
          onClick: () => {
            if (eng === 'DIRECT_READING') quickAddReadingBlock(scId, chNum);
            else if (eng === 'RITUAL_VIDHI') quickAddVidhiStep(scId, chNum);
            else quickAddVerse(scId, chNum);
          },
        },
        { sep: true },
        {
          label: 'Delete Section',
          danger: true,
          onClick: async () => {
            if (!confirm(`Delete "${chObj?.titleEnglish || sectionBadgeText(chObj)}"?`)) return;
            cancelPendingAutoSave();
            await api(`/api/chapters/${encodeURIComponent(chId)}`, { method: 'DELETE' });
            await refreshTree();
            await openScripture(scId);
            toast('Section deleted');
          },
        },
      ], chObj ? `${sectionBadgeText(chObj)} · ${chObj.titleEnglish}` : 'Section');
    } else if (act === 'verse') {
      e.preventDefault();
      const verseId = row.dataset.id, scId = row.dataset.sc, chNum = Number(row.dataset.chnum);
      const sc = findScriptureInTree(scId);
      const chObj = sc?.chapters?.find(c => Number(c.chapterNumber) === chNum);
      const verses = chObj?.verses || [];
      const verseIndex = verses.findIndex(v => v.id === verseId);
      const verse = verses[verseIndex];
      const verseLabel = verse?.verseNumber ? `Verse ${chNum}.${verse.verseNumber}` : 'Verse';
      showTocContextMenu(e, [
        { label: 'Move Up', disabled: verseIndex <= 0, onClick: () => moveTocItem('verse', verseId, -1, verseLabel) },
        { label: 'Move Down', disabled: verseIndex < 0 || verseIndex >= verses.length - 1, onClick: () => moveTocItem('verse', verseId, 1, verseLabel) },
        { sep: true },
        { label: 'Open Verse', onClick: () => openVerse(verseId) },
      ], verseLabel);
    }
  };
}

// ---- Insert Section Modal ----
function openInsertSectionModal({ scriptureId, anchorChapterId = null, position = 'start', is_chapter = false, sectionType = null }) {
  const sc = findScriptureInTree(scriptureId);
  const initialIsCh = Boolean(is_chapter);
  const initialType = sectionType || (initialIsCh ? 'CHAPTER' : (position === 'end' ? 'PHALASHRUTI' : 'PURVANGA'));
  const def = SECTION_TYPES_UI[initialType] || SECTION_TYPES_UI.PURVANGA;

  openModal(`Insert Section — ${sc ? sc.titleEnglish : scriptureId}`, `
    <div class="role-choice-grid">
      <div class="role-choice-card ${!initialIsCh ? 'active' : ''}" id="insModeExtra">
        <div style="font-weight:700;font-size:12.5px">Preliminary / Extra Section</div>
        <div class="muted" style="font-size:11.5px;margin-top:2px">Shown in TOC, excluded from main chapter &amp; verse totals</div>
      </div>
      <div class="role-choice-card ${initialIsCh ? 'active' : ''}" id="insModeMain">
        <div style="font-weight:700;font-size:12.5px">Main Chapter (अध्यायः)</div>
        <div class="muted" style="font-size:11.5px;margin-top:2px">Numbered main chapter counted in totals</div>
      </div>
    </div>
    <div class="form-grid">
      <label class="col-span-2">Section Role
        <select id="insSectionType">
          ${Object.values(SECTION_TYPES_UI).map(t => `<option value="${esc(t.code)}" ${t.code === initialType ? 'selected' : ''}>${esc(t.label)}</option>`).join('')}
        </select>
      </label>
      <label>English Title<input type="text" id="insEnTitle" value="${esc(def.defaultEn)}" /></label>
      <label>Sanskrit Title<input type="text" id="insSaTitle" class="devanagari" value="${esc(def.sa)}" /></label>
      <label>Nepali Title<input type="text" id="insNeTitle" class="devanagari" value="${esc(def.ne || '')}" placeholder="नेपाली शीर्षक..." /></label>
      <label>Hindi Title<input type="text" id="insHiTitle" class="devanagari" value="${esc(def.hi || '')}" placeholder="हिन्दी शीर्षक..." /></label>
      <label class="col-span-2">Summary (optional)<textarea id="insSummary" rows="2"></textarea></label>
    </div>
    <div style="display:flex;justify-content:flex-end;gap:8px;margin-top:14px">
      <button class="btn" onclick="closeModal()">Cancel</button>
      <button class="btn btn-primary" id="btnConfirmInsertSection">Insert &amp; Open</button>
    </div>
  `);

  let chosenIsChapter = initialIsCh;
  let userEditedTitles = false;
  $('insEnTitle').oninput = () => { userEditedTitles = true; };
  $('insSaTitle').oninput = () => { userEditedTitles = true; };
  $('insNeTitle').oninput = () => { userEditedTitles = true; };
  $('insHiTitle').oninput = () => { userEditedTitles = true; };
  const syncRoleUi = (newIsCh, preferredType) => {
    chosenIsChapter = newIsCh;
    $('insModeExtra').classList.toggle('active', !chosenIsChapter);
    $('insModeMain').classList.toggle('active', chosenIsChapter);
    if (chosenIsChapter) $('insSectionType').value = 'CHAPTER';
    else if ($('insSectionType').value === 'CHAPTER') $('insSectionType').value = preferredType || 'PURVANGA';
    if (!userEditedTitles) {
      const m = SECTION_TYPES_UI[$('insSectionType').value] || SECTION_TYPES_UI.PURVANGA;
      $('insEnTitle').value = m.defaultEn;
      $('insSaTitle').value = m.sa;
      $('insNeTitle').value = m.ne || '';
      $('insHiTitle').value = m.hi || '';
    }
  };
  $('insModeExtra').onclick = () => syncRoleUi(false, position === 'end' ? 'PHALASHRUTI' : 'PURVANGA');
  $('insModeMain').onclick = () => syncRoleUi(true, 'CHAPTER');
  $('insSectionType').onchange = e => { const m = SECTION_TYPES_UI[e.target.value]; if (m) syncRoleUi(m.is_chapter, m.code); };

  $('btnConfirmInsertSection').onclick = async () => {
    try {
      const titles = {};
      if ($('insNeTitle').value.trim()) titles.ne = $('insNeTitle').value.trim();
      if ($('insHiTitle').value.trim()) titles.hi = $('insHiTitle').value.trim();
      const ch = await api('/api/chapters/insert', {
        method: 'POST',
        body: JSON.stringify({
          scriptureId, anchorChapterId, position,
          is_chapter: chosenIsChapter, sectionType: $('insSectionType').value,
          titleEnglish: $('insEnTitle').value.trim(), titleSanskrit: $('insSaTitle').value.trim(),
          titles, summary: $('insSummary').value.trim(),
        }),
      });
      closeModal();
      state.expanded.add(`sc:${scriptureId}`);
      state.expanded.add(`ch:${ch.id}`);
      await refreshTree();
      await openChapter(ch.id);
      toast(`Inserted ${ch.titleEnglish}`, 'ok');
    } catch (err) { toast(err.message, 'err'); }
  };
}

// ---- Category Editor ----
async function openCategoryForm(code) {
  await flushPendingSave();
  cancelPendingAutoSave();
  const cat = code ? state.tree.categories.find(c => c.code === code) : null;
  state.selection = { type: 'category', id: code || 'new' };
  recordNav({ tab: 'scriptures', type: 'category', id: code || 'new' });
  state.activeRecord = cat;
  renderSidebar();
  updateAiContext();

  const titles = cat?.titles || {}, streams = cat?.streams || {}, descs = cat?.descriptions || {};
  $('emptyState').classList.add('hidden');
  const el = $('editorContent');
  el.classList.remove('hidden');
  el.innerHTML = `
    <div class="card">
      <div class="editor-header">
        <div>
          <div class="editor-breadcrumb">Library › Category ${cat && state.prefs.devMode ? `› <code class="mono">${esc(cat.code)}</code>` : ''}</div>
          <h2 class="editor-title">${cat ? esc(cat.titleEnglish) : 'New Scripture Category'} <span class="devanagari muted">${esc(cat?.titleSanskrit || '')}</span></h2>
        </div>
        <div class="editor-actions">
          ${cat ? `<button class="btn btn-sm btn-primary" id="btnAddScHere">+ Add Scripture</button>` : ''}
          ${cat ? `<button class="btn btn-sm btn-danger" id="btnDelCat">Delete</button>` : ''}
          <button class="btn btn-sm btn-ok" id="btnSaveCat">${ico('save', 13)} Save</button>
        </div>
      </div>

      ${renderAiFormToolbar('category', 'Enter category name or idea (e.g. "Puranas & Mahatmyas")...')}

      <div class="form-grid" style="margin-bottom:12px">
        <label>Realm
          <select id="catRealm">
            <option value="CORE_VEDANTA" ${(cat?.realm || 'SACRED_HERITAGE') === 'CORE_VEDANTA' ? 'selected' : ''}>Core Vedanta</option>
            <option value="SACRED_HERITAGE" ${(cat?.realm || 'SACRED_HERITAGE') === 'SACRED_HERITAGE' ? 'selected' : ''}>Sacred Heritage</option>
          </select>
        </label>
        <label>Order &amp; Sanskrit Title
          <div class="form-row-2">
            <input type="number" id="catOrder" value="${cat?.sortOrder ?? (state.tree.categories.length + 1)}" min="1" />
            <input type="text" id="catTitleSa" class="devanagari" value="${esc(cat?.titleSanskrit || '')}" placeholder="पुराणानि" />
          </div>
        </label>
      </div>

      <div class="lang-card-grid">
        <div class="lang-col-card">
          <div class="lang-col-header"><span>English (EN)</span><span class="lang-badge ${cat?.titleEnglish ? 'ready' : ''}">EN</span></div>
          <label>Category Name *<input type="text" id="catTitleEn" value="${esc(cat?.titleEnglish || '')}" /></label>
          <label>Stream / Tradition<input type="text" id="catStream" value="${esc(cat?.stream || streams.en || '')}" /></label>
          <label>Description<textarea id="catDesc" rows="3">${esc(cat?.description || descs.en || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>नेपाली (Nepali)</span><span class="lang-badge ${titles.ne || descs.ne ? 'ready' : ''}">NE</span></div>
          <label>श्रेणीको नाम<input type="text" id="catTitleNe" class="devanagari" value="${esc(titles.ne || '')}" /></label>
          <label>परम्परा / धारा<input type="text" id="catStreamNe" class="devanagari" value="${esc(streams.ne || '')}" /></label>
          <label>विवरण<textarea id="catDescNe" class="devanagari" rows="3">${esc(descs.ne || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>हिन्दी (Hindi)</span><span class="lang-badge ${titles.hi || descs.hi ? 'ready' : ''}">HI</span></div>
          <label>श्रेणी का नाम<input type="text" id="catTitleHi" class="devanagari" value="${esc(titles.hi || '')}" /></label>
          <label>परंपरा / धारा<input type="text" id="catStreamHi" class="devanagari" value="${esc(streams.hi || '')}" /></label>
          <label>विवरण<textarea id="catDescHi" class="devanagari" rows="3">${esc(descs.hi || '')}</textarea></label>
        </div>
      </div>
    </div>
    ${cat ? `
      <div class="card">
        <div class="editor-header" style="margin-bottom:10px">
          <h3 style="margin:0;font-size:15px">Scriptures in ${esc(cat.titleEnglish)} (${cat.scriptures.length})</h3>
        </div>
        <div class="table-wrap">
          <table class="data-table">
            <thead><tr><th>English Title</th><th>Sanskrit</th><th>Nepali / Hindi</th><th>Ch</th><th>Units</th></tr></thead>
            <tbody>
              ${cat.scriptures.map(s => `
                <tr data-open-sc="${esc(s.id)}">
                  <td><strong>${esc(s.titleEnglish)}</strong></td>
                  <td class="devanagari">${esc(s.titleSanskrit)}</td>
                  <td class="devanagari">${esc(s.titles?.ne || s.translations?.ne?.title || s.titles?.hi || '—')}</td>
                  <td>${s.totalChapters}</td>
                  <td>${s.totalUnits ?? s.totalVerses}</td>
                </tr>
              `).join('') || '<tr><td colspan="5" class="muted">No scriptures yet.</td></tr>'}
            </tbody>
          </table>
        </div>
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
        cancelPendingAutoSave();
        await api(`/api/categories/${encodeURIComponent(cat.code)}`, { method: 'DELETE' });
        state.selection = null;
        await refreshTree();
        $('editorContent').classList.add('hidden');
        $('emptyState').classList.remove('hidden');
        toast('Category deleted');
      } catch (err) { toast(err.message, 'err'); }
    };
    el.querySelectorAll('[data-open-sc]').forEach(tr => { tr.onclick = () => openScripture(tr.dataset.openSc); });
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
        titles: { en: $('catTitleEn').value.trim(), sa: $('catTitleSa').value.trim(), ne: $('catTitleNe')?.value.trim() || '', hi: $('catTitleHi')?.value.trim() || '' },
        streams: { en: $('catStream').value.trim(), ne: $('catStreamNe')?.value.trim() || '', hi: $('catStreamHi')?.value.trim() || '' },
        descriptions: { en: $('catDesc').value.trim(), ne: $('catDescNe')?.value.trim() || '', hi: $('catDescHi')?.value.trim() || '' },
      }),
    });
    await refreshTree();
    openCategoryForm(saved.code);
    if (showToast) toast('Category saved!', 'ok');
  } catch (err) { toast(err.message, 'err'); }
}

// ---- New Scripture Modal ----
function openNewScriptureModal(defaultCatCode) {
  const catOpts = state.tree.categories.map(c =>
    `<option value="${esc(c.code)}" ${c.code === defaultCatCode ? 'selected' : ''}>${esc(c.titleEnglish)}</option>`
  ).join('');
  const defaultCat = state.tree.categories.find(c => c.code === defaultCatCode);
  const defaultRealm = defaultCat?.realm || 'SACRED_HERITAGE';

  openModal('New Scripture / Book', `
    <div class="ai-form-bar">
      <span class="ai-form-bar-title">${ico('sparkles', 14)} AI Assist</span>
      <input type="text" id="newScAiHint" placeholder='Enter scripture name or describe it for AI...' />
      <button type="button" class="btn btn-ai solid btn-sm" id="btnNewScAiFill">AI Fill</button>
    </div>
    <div class="form-grid">
      <label>English Title *<input type="text" id="newScEn" placeholder="English title" autofocus /></label>
      <label>Sanskrit / Native Title<input type="text" id="newScSa" class="devanagari" placeholder="संस्कृत / नेपाली शीर्षक" /></label>
      <label>Category<select id="newScCat">${catOpts}</select></label>
      <label>Book Format
        <select id="newScEngine">
          <option value="SHLOKA_STUDY">Sanskrit Scripture (Shlokas / Sutras)</option>
          <option value="DIRECT_READING">Book / Kathā (Narrative Chapters)</option>
          <option value="RITUAL_VIDHI">Ritual / Pūjā Guide (Steps)</option>
        </select>
      </label>
      <label class="col-span-2">Short Summary (English)<textarea id="newScSummary" rows="2"></textarea></label>
    </div>
    <details class="studio-advanced" style="margin-top:10px">
      <summary>More Options (Nepali/Hindi, Realm, Tier, Region, Flags)</summary>
      <div class="form-grid">
        <label>Nepali Title<input type="text" id="newScTitleNe" class="devanagari" /></label>
        <label>Hindi Title<input type="text" id="newScTitleHi" class="devanagari" /></label>
        <label>Realm
          <select id="newScRealm">
            <option value="CORE_VEDANTA" ${defaultRealm === 'CORE_VEDANTA' ? 'selected' : ''}>Core Vedanta</option>
            <option value="SACRED_HERITAGE" ${defaultRealm === 'SACRED_HERITAGE' ? 'selected' : ''}>Sacred Heritage</option>
          </select>
        </label>
        <label>Authenticity Tier
          <select id="newScTier">
            <option value="CANONICAL_SHASTRIC">Canonical Śāstric</option>
            <option value="TRADITIONAL_PARAMPARA">Traditional Paramparā</option>
            <option value="FOLK_CULTURAL">Folk &amp; Cultural Story</option>
            <option value="MORAL_WISDOM">Moral &amp; Wisdom Tale</option>
          </select>
        </label>
        <label>Region
          <select id="newScRegion">
            ${['UNIVERSAL', 'NEPAL', 'INDIA', 'HIMALAYAN', 'MITHILA', 'NEWAR'].map(r => `<option value="${r}">${r}</option>`).join('')}
          </select>
        </label>
        <label>Primary Language
          <select id="newScLang"><option value="sa">Sanskrit</option><option value="ne">Nepali</option><option value="hi">Hindi</option><option value="en">English</option></select>
        </label>
        <div class="col-span-2 check-grid">
          <label class="check-inline"><input type="checkbox" id="newScHasSanskrit" checked /> Has Sanskrit</label>
          <label class="check-inline"><input type="checkbox" id="newScHasShlokas" checked /> Contains Shlokas</label>
          <label class="check-inline"><input type="checkbox" id="newScHasChapters" checked /> Multi-Chapter</label>
          <label class="check-inline"><input type="checkbox" id="newScLocalized" /> Regional Text</label>
        </div>
        <label>Author / Rishi<input type="text" id="newScAuthor" /></label>
        <label>Central Theme<input type="text" id="newScTheme" /></label>
        <label>Nepali Summary<textarea id="newScSummaryNe" class="devanagari" rows="2"></textarea></label>
        <label>Hindi Summary<textarea id="newScSummaryHi" class="devanagari" rows="2"></textarea></label>
      </div>
    </details>
    <div style="display:flex;justify-content:flex-end;gap:8px;margin-top:14px">
      <button class="btn" onclick="closeModal()">Cancel</button>
      <button class="btn btn-primary" id="btnConfirmNewSc">Create &amp; Open</button>
    </div>
  `);

  $('newScCat').onchange = () => {
    const catObj = state.tree?.categories?.find(c => c.code === $('newScCat').value);
    if (catObj?.realm && $('newScRealm')) $('newScRealm').value = catObj.realm;
  };
  $('newScEngine').onchange = () => {
    const eng = $('newScEngine').value;
    if (eng === 'DIRECT_READING') { $('newScHasSanskrit').checked = false; $('newScHasShlokas').checked = false; $('newScLang').value = 'ne'; }
    else if (eng === 'RITUAL_VIDHI') { $('newScHasSanskrit').checked = true; $('newScHasShlokas').checked = true; $('newScHasChapters').checked = false; }
    else if (eng === 'SHLOKA_STUDY') { $('newScHasSanskrit').checked = true; $('newScHasShlokas').checked = true; $('newScHasChapters').checked = true; }
  };
  $('btnNewScAiFill').onclick = async () => {
    const hint = $('newScAiHint').value.trim() || $('newScEn').value.trim() || $('newScSa').value.trim();
    if (!hint) return toast('Enter a scripture name first.', 'err');
    const btn = $('btnNewScAiFill'); btn.disabled = true; btn.textContent = 'Filling...';
    try {
      const res = await api('/api/ai/autofill-form', {
        method: 'POST',
        body: JSON.stringify({ formType: 'scripture', currentFormValues: { titleEnglish: $('newScEn').value, titleSanskrit: $('newScSa').value, category: $('newScCat').value }, instruction: hint }),
      });
      const d = res.formData || {};
      setFieldVal('newScEn', d.titleEnglish, true); setFieldVal('newScSa', d.titleSanskrit, true);
      setFieldVal('newScTitleNe', d.titleNepali, true); setFieldVal('newScTitleHi', d.titleHindi, true);
      if (d.realm) $('newScRealm').value = d.realm;
      if (d.category && [...$('newScCat').options].some(o => o.value === d.category)) $('newScCat').value = d.category;
      if (d.contentEngine) $('newScEngine').value = d.contentEngine;
      if (d.authenticityTier) $('newScTier').value = d.authenticityTier;
      if (d.regionOrigin) $('newScRegion').value = d.regionOrigin;
      if (d.primaryLanguage) $('newScLang').value = d.primaryLanguage;
      setFieldVal('newScAuthor', d.authorEnglish, true); setFieldVal('newScTheme', d.centralThemeEnglish, true);
      setFieldVal('newScSummary', d.summaryEnglish, true); setFieldVal('newScSummaryNe', d.summaryNepali, true); setFieldVal('newScSummaryHi', d.summaryHindi, true);
      toast('Auto-filled across EN, NE & HI!', 'ok');
    } catch (err) { toast(err.message, 'err'); }
    finally { btn.disabled = false; btn.textContent = 'AI Fill'; }
  };
  $('btnConfirmNewSc').onclick = async () => {
    try {
      const titles = {};
      if ($('newScTitleNe').value.trim()) titles.ne = $('newScTitleNe').value.trim();
      if ($('newScTitleHi').value.trim()) titles.hi = $('newScTitleHi').value.trim();
      const sc = await api('/api/scriptures', {
        method: 'POST',
        body: JSON.stringify({
          titleEnglish: $('newScEn').value, titleSanskrit: $('newScSa').value || $('newScEn').value,
          titles,
          translations: {
            en: { title: $('newScEn').value.trim(), authorOrRishi: $('newScAuthor').value.trim(), centralTheme: $('newScTheme').value.trim(), summary: $('newScSummary').value.trim() },
            ne: { title: $('newScTitleNe').value.trim(), summary: $('newScSummaryNe').value.trim() },
            hi: { title: $('newScTitleHi').value.trim(), summary: $('newScSummaryHi').value.trim() },
          },
          realm: $('newScRealm').value, category: $('newScCat').value, contentEngine: $('newScEngine').value,
          authenticityTier: $('newScTier').value, regionOrigin: $('newScRegion').value, primaryLanguage: $('newScLang').value,
          hasSanskrit: $('newScHasSanskrit').checked, hasShlokas: $('newScHasShlokas').checked, hasChapters: $('newScHasChapters').checked, isLocalized: $('newScLocalized').checked,
          authorOrRishi: $('newScAuthor').value, centralTheme: $('newScTheme').value, summary: $('newScSummary').value, createFirstChapter: false,
        }),
      });
      closeModal();
      state.expanded.add(`cat:${sc.category}`); state.expanded.add(`sc:${sc.id}`);
      await refreshTree();
      await openScripture(sc.id);
      toast(`Created "${sc.titleEnglish}"`, 'ok');
    } catch (err) { toast(err.message, 'err'); }
  };
}

// Mount a scoped checkbox selection bar on a rendered list. Each row selector
// points at a stable record ID, and the existing bulk-delete API makes a backup.
function mountBulkDeleteList({ root, rowSelector, idAttribute, payload, refresh, noun }) {
  if (!root) return;
  root.querySelector('[data-bulk-delete-bar]')?.remove();
  root.querySelectorAll('[data-bulk-delete-check], [data-bulk-delete-head]').forEach(n => n.remove());
  const rows = [...root.querySelectorAll(rowSelector)].filter(row => row.dataset[idAttribute]);
  if (!rows.length) return;
  const tableHeaderRow = root.querySelector('table thead tr');
  const isTableList = Boolean(tableHeaderRow);
  const checks = [];
  rows.forEach(row => {
    const first = isTableList ? row.querySelector('td') : row.querySelector('.tree-label');
    if (!first) return;
    const check = document.createElement('input');
    check.type = 'checkbox'; check.dataset.bulkDeleteCheck = '1';
    check.setAttribute('aria-label', `Select ${noun}`);
    check.style.cssText = 'margin:0;vertical-align:middle;accent-color:#c6532e';
    check.addEventListener('click', e => e.stopPropagation());
    check.addEventListener('change', () => { row.dataset.bulkSelected = check.checked ? '1' : ''; sync(); });
    if (isTableList) {
      const cell = document.createElement('td');
      cell.style.cssText = 'width:38px;min-width:38px;text-align:center;padding-left:8px;padding-right:8px';
      cell.append(check);
      row.insertBefore(cell, first);
    } else {
      first.prepend(check);
      check.style.marginRight = '8px';
    }
    checks.push(check);
  });
  if (!checks.length) return;
  const bar = document.createElement('div');
  bar.dataset.bulkDeleteBar = '1';
  bar.style.cssText = 'display:flex;align-items:center;gap:10px;flex-wrap:wrap;padding:9px 12px;margin:0 0 8px;border:1px solid #ead8ce;border-radius:10px;background:#fffaf6';
  bar.innerHTML = `<button type="button" class="btn btn-sm" data-bulk-toggle-all>Select all</button><span data-bulk-count class="muted">0 selected</span><button type="button" class="btn btn-sm btn-danger" data-bulk-delete disabled>Delete selected</button>`;
  const anchor = root.querySelector('.table-wrap') || root.querySelector('[data-gen-id]') || root.firstElementChild;
  (anchor?.parentElement || root).insertBefore(bar, anchor || null);
  const headerCell = tableHeaderRow?.querySelector('th');
  let all = null;
  if (headerCell) {
    all = document.createElement('input');
    all.type = 'checkbox'; all.dataset.bulkDeleteHead = '1';
    all.setAttribute('aria-label', `Select all ${noun}s`);
    all.style.cssText = 'margin:0;vertical-align:middle;accent-color:#c6532e';
    all.addEventListener('click', e => e.stopPropagation());
    const selectionHead = document.createElement('th');
    selectionHead.dataset.bulkDeleteHead = '1';
    selectionHead.style.cssText = 'width:38px;min-width:38px;text-align:center;padding-left:8px;padding-right:8px';
    selectionHead.append(all);
    tableHeaderRow.insertBefore(selectionHead, headerCell);
  }
  const setAll = checked => {
    checks.forEach(c => { c.checked = checked; const row = c.closest(rowSelector); if (row) row.dataset.bulkSelected = checked ? '1' : ''; });
    sync();
  };
  const sync = () => {
    const n = checks.filter(c => c.checked).length;
    bar.querySelector('[data-bulk-count]').textContent = `${n} selected`;
    bar.querySelector('[data-bulk-delete]').disabled = n === 0;
    const allSelected = n === checks.length;
    bar.querySelector('[data-bulk-toggle-all]').textContent = allSelected ? 'Deselect all' : 'Select all';
    if (all) { all.checked = allSelected; all.indeterminate = n > 0 && !allSelected; }
  };
  if (all) all.onchange = () => setAll(all.checked);
  bar.querySelector('[data-bulk-toggle-all]').onclick = () => setAll(checks.some(c => !c.checked));
  bar.querySelector('[data-bulk-delete]').onclick = async () => {
    const ids = rows.filter(r => r.dataset.bulkSelected === '1').map(r => r.dataset[idAttribute]);
    if (!ids.length || !confirm(`Delete ${ids.length} selected ${noun}${ids.length === 1 ? '' : 's'}? A backup will be created.`)) return;
    try {
      const result = await api('/api/bulk-delete', { method: 'POST', body: JSON.stringify({ ...payload, ids }) });
      await refresh();
      toast(`Deleted ${result.deleted} ${noun}${result.deleted === 1 ? '' : 's'}`, 'ok');
    } catch (err) { toast(err.message, 'err'); }
  };
  sync();
}

// ---- Scripture Editor ----
async function openScripture(id) {
  await flushPendingSave();
  cancelPendingAutoSave();
  const sc = await api(`/api/scriptures/${encodeURIComponent(id)}`);
  state.selection = { type: 'scripture', id: sc.id, scriptureId: sc.id };
  recordNav({ tab: 'scriptures', type: 'scripture', id: sc.id });
  state.activeRecord = sc;
  state.expanded.add(`cat:${sc.category}`);
  state.expanded.add(`sc:${sc.id}`);
  renderSidebar();
  updateAiContext();

  $('emptyState').classList.add('hidden');
  const el = $('editorContent');
  el.classList.remove('hidden');

  const catOpts = state.tree.categories.map(c => `<option value="${esc(c.code)}" ${c.code === sc.category ? 'selected' : ''}>${esc(c.titleEnglish)}</option>`).join('');
  const localCover = `/covers/${encodeURIComponent(sc.id)}.webp`;
  const fallbackCover = `/cloud_data/Scriptures/${encodeURIComponent(sc.id)}.webp`;
  const avail = Array.isArray(sc.availableLanguages) ? sc.availableLanguages : ['en', 'hi', 'ne'];
  const layers = sc.enabledLayers || {};
  const titles = sc.titles || {};
  const trEn = sc.translations?.en || {}, trNe = sc.translations?.ne || {}, trHi = sc.translations?.hi || {};
  const isLayerOn = (key, def = true) => layers[key] !== undefined ? Boolean(layers[key]) : def;

  el.innerHTML = `
    <div class="card">
      <div class="editor-header">
        <div>
          <div class="editor-breadcrumb">
            <a href="#" id="scBcLib">Library</a> › <span>${esc(sc.realm === 'CORE_VEDANTA' ? 'Core Vedanta' : 'Sacred Heritage')}</span> › <span>${esc(sc.category)}</span>
            ${state.prefs.devMode ? `› <code class="mono">${esc(sc.id)}</code>` : ''}
          </div>
          <h2 class="editor-title">${esc(sc.titleEnglish)} <span class="devanagari muted">${esc(sc.titleSanskrit)}</span></h2>
        </div>
        <div class="editor-actions">
          <button class="btn btn-sm btn-ai" id="btnAiGenChapters">${ico('zap', 13)} Batch Generate</button>
          ${sc.contentEngine === 'SHLOKA_STUDY' ? `
            <button class="btn btn-sm dev-only" id="btnExportScCsv">${ico('download', 13)} CSV</button>
            <button class="btn btn-sm dev-only" id="btnImportScCsv">${ico('upload', 13)} CSV</button>
          ` : ''}
          <button class="btn btn-sm dev-only" id="btnInspectScJson">${ico('code', 13)} JSON</button>
          <button class="btn btn-sm btn-ok" id="btnSaveSc">${ico('save', 13)} Save</button>
          <button class="btn btn-sm btn-danger" title="Delete all verses/blocks (keep scripture &amp; chapters)" id="btnClearScContent">${ico('trash', 13)} Clear All</button>
          <button class="btn btn-sm btn-danger" id="btnDelSc">${ico('trash', 13)} Delete</button>
        </div>
      </div>

      ${renderAiFormToolbar('scripture', 'Optional instruction (e.g. "Fill Nepali & Hindi titles, themes, and summaries")...')}

      <div class="form-grid" style="margin-bottom:12px">
        <label>Category<select id="scCat">${catOpts}</select></label>
        <label>
          <span class="label-row"><span>Book Format</span><span class="lock-pill">${ico('lock', 10)} Locked</span></span>
          <select id="scEngine" disabled class="field-locked">
            <option value="SHLOKA_STUDY" ${sc.contentEngine === 'SHLOKA_STUDY' ? 'selected' : ''}>Sanskrit Scripture (Shlokas)</option>
            <option value="DIRECT_READING" ${sc.contentEngine === 'DIRECT_READING' ? 'selected' : ''}>Book / Kathā (Direct Reading)</option>
            <option value="RITUAL_VIDHI" ${sc.contentEngine === 'RITUAL_VIDHI' ? 'selected' : ''}>Ritual / Pūjā Guide</option>
          </select>
        </label>
        <label class="col-span-2">Sanskrit / Original Title
          <input type="text" id="scSa" class="devanagari" value="${esc(sc.titleSanskrit)}" />
        </label>
      </div>

      <div class="lang-card-grid" style="margin-bottom:12px">
        <div class="lang-col-card">
          <div class="lang-col-header"><span>English (EN)</span><span class="lang-badge ${sc.titleEnglish && sc.summary ? 'ready' : ''}">EN</span></div>
          <label>Title *<input type="text" id="scEn" value="${esc(sc.titleEnglish)}" /></label>
          <label>Author / Rishi<input type="text" id="scAuthor" value="${esc(sc.authorOrRishi || trEn.authorOrRishi || '')}" /></label>
          <label>Origin / Veda<input type="text" id="scOrigin" value="${esc(sc.vedaOrigin || trEn.vedaOrigin || '')}" /></label>
          <label>Central Theme<input type="text" id="scTheme" value="${esc(sc.centralTheme || trEn.centralTheme || '')}" /></label>
          <label>Summary<textarea id="scSummary" rows="3">${esc(sc.summary || trEn.summary || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>नेपाली (Nepali)</span><span class="lang-badge ${(titles.ne || trNe.title) && trNe.summary ? 'ready' : ''}">NE</span></div>
          <label>नेपाली शीर्षक<input type="text" id="scTitleNe" class="devanagari" value="${esc(titles.ne || trNe.title || '')}" /></label>
          <label>ऋषि / रचयिता<input type="text" id="scAuthorNe" class="devanagari" value="${esc(trNe.authorOrRishi || '')}" /></label>
          <label>वेद / स्रोत<input type="text" id="scOriginNe" class="devanagari" value="${esc(trNe.vedaOrigin || '')}" /></label>
          <label>केन्द्रीय विषय<input type="text" id="scThemeNe" class="devanagari" value="${esc(trNe.centralTheme || '')}" /></label>
          <label>सारांश / परिचय<textarea id="scSummaryNe" class="devanagari" rows="3">${esc(trNe.summary || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>हिन्दी (Hindi)</span><span class="lang-badge ${(titles.hi || trHi.title) && trHi.summary ? 'ready' : ''}">HI</span></div>
          <label>हिन्दी शीर्षक<input type="text" id="scTitleHi" class="devanagari" value="${esc(titles.hi || trHi.title || '')}" /></label>
          <label>ऋषि / रचयिता<input type="text" id="scAuthorHi" class="devanagari" value="${esc(trHi.authorOrRishi || '')}" /></label>
          <label>वेद / स्रोत<input type="text" id="scOriginHi" class="devanagari" value="${esc(trHi.vedaOrigin || '')}" /></label>
          <label>केन्द्रीय विषय<input type="text" id="scThemeHi" class="devanagari" value="${esc(trHi.centralTheme || '')}" /></label>
          <label>सारांश / परिचय<textarea id="scSummaryHi" class="devanagari" rows="3">${esc(trHi.summary || '')}</textarea></label>
        </div>
      </div>

      <div class="cover-box" style="margin-bottom:12px">
        <img class="cover-thumb" id="scCoverImg" src="${esc(sc.thumbnailUrl || localCover)}" onerror="if(!this.dataset.fb1){this.dataset.fb1=1;this.src='${esc(fallbackCover)}';}else if(!this.dataset.fb2){this.dataset.fb2=1;this.src='/covers/${encodeURIComponent(sc.id)}.jpg';}else{this.src='data:image/svg+xml,<svg xmlns=%22http://www.w3.org/2000/svg%22 width=%2264%22 height=%2288%22><rect width=%22100%25%22 height=%22100%25%22 fill=%22%23e5e7eb%22/><text x=%2250%25%22 y=%2255%25%22 text-anchor=%22middle%22 font-size=%2220%22>ॐ</text></svg>';}" />
        <div style="flex:1;min-width:0">
          <div style="font-weight:600;font-size:12px;margin-bottom:4px">Book Cover <span class="muted" style="font-weight:400">(auto-compressed)</span></div>
          <label class="btn btn-xs" style="display:inline-flex;flex-direction:row;width:auto;cursor:pointer">
            <span>Upload / Replace Cover</span>
            <input type="file" id="scCoverFile" accept="image/*" class="hidden" />
          </label>
          <div class="muted" style="margin-top:6px;display:flex;gap:8px;align-items:center;flex-wrap:wrap">
            <span>Symbol:</span><input type="text" id="scSymbol" value="${esc(sc.badgeSymbol || 'ॐ')}" style="width:48px;padding:3px 6px" />
            <span>Order:</span><input type="number" id="scOrder" value="${sc.sortOrder ?? 1}" style="width:62px;padding:3px 6px" />
          </div>
        </div>
      </div>

      <details class="studio-advanced">
        <summary>Advanced Settings (Realm, Tier, Region, Languages &amp; Study Layers)</summary>
        <div class="form-grid">
          <label>Realm
            <select id="scRealm">
              <option value="CORE_VEDANTA" ${sc.realm === 'CORE_VEDANTA' ? 'selected' : ''}>Core Vedanta</option>
              <option value="SACRED_HERITAGE" ${sc.realm === 'SACRED_HERITAGE' ? 'selected' : ''}>Sacred Heritage</option>
            </select>
          </label>
          <label>Authenticity Tier
            <select id="scTier">
              <option value="CANONICAL_SHASTRIC" ${sc.authenticityTier === 'CANONICAL_SHASTRIC' ? 'selected' : ''}>Canonical Śāstric</option>
              <option value="TRADITIONAL_PARAMPARA" ${sc.authenticityTier === 'TRADITIONAL_PARAMPARA' ? 'selected' : ''}>Traditional Paramparā</option>
              <option value="FOLK_CULTURAL" ${sc.authenticityTier === 'FOLK_CULTURAL' ? 'selected' : ''}>Folk &amp; Cultural</option>
              <option value="MORAL_WISDOM" ${sc.authenticityTier === 'MORAL_WISDOM' ? 'selected' : ''}>Moral &amp; Wisdom</option>
            </select>
          </label>
          <label>Region
            <select id="scRegion">${['UNIVERSAL', 'NEPAL', 'INDIA', 'HIMALAYAN', 'MITHILA', 'NEWAR'].map(r => `<option value="${r}" ${sc.regionOrigin === r ? 'selected' : ''}>${r}</option>`).join('')}</select>
          </label>
          <label>Primary Language
            <select id="scPrimaryLang">${['sa', 'ne', 'hi', 'en'].map(l => `<option value="${l}" ${sc.primaryLanguage === l ? 'selected' : ''}>${l.toUpperCase()}</option>`).join('')}</select>
          </label>
          <div class="col-span-2 check-grid">
            <label class="check-inline"><input type="checkbox" id="scHasSanskrit" ${sc.hasSanskrit !== false ? 'checked' : ''} /> Has Original Sanskrit</label>
            <label class="check-inline"><input type="checkbox" id="scHasShlokas" ${sc.hasShlokas !== false ? 'checked' : ''} /> Contains Shlokas</label>
            <label class="check-inline field-locked"><input type="checkbox" id="scHasChapters" ${sc.hasChapters !== false ? 'checked' : ''} disabled /> Multi-Chapter</label>
            <label class="check-inline"><input type="checkbox" id="scLocalized" ${sc.isLocalized ? 'checked' : ''} /> Localized Text</label>
            <label class="check-inline"><input type="checkbox" id="scLangEn" ${avail.includes('en') ? 'checked' : ''} /> English</label>
            <label class="check-inline"><input type="checkbox" id="scLangNe" ${avail.includes('ne') ? 'checked' : ''} /> Nepali</label>
            <label class="check-inline"><input type="checkbox" id="scLangHi" ${avail.includes('hi') ? 'checked' : ''} /> Hindi</label>
            <label class="check-inline"><input type="checkbox" id="scLayerMeaning" ${isLayerOn('meaning', true) ? 'checked' : ''} /> Layer: Meaning</label>
            <label class="check-inline"><input type="checkbox" id="scLayerWords" ${isLayerOn('word_breakdown', sc.contentEngine === 'SHLOKA_STUDY') ? 'checked' : ''} /> Layer: Words</label>
            <label class="check-inline"><input type="checkbox" id="scLayerAnvaya" ${isLayerOn('anvaya', sc.contentEngine === 'SHLOKA_STUDY') ? 'checked' : ''} /> Layer: Anvaya</label>
            <label class="check-inline"><input type="checkbox" id="scLayerContemplation" ${isLayerOn('contemplation', sc.contentEngine === 'SHLOKA_STUDY') ? 'checked' : ''} /> Layer: Contemplation</label>
            <label class="check-inline"><input type="checkbox" id="scLayerCommentary" ${isLayerOn('commentary', true) ? 'checked' : ''} /> Layer: Commentary</label>
          </div>
        </div>
      </details>
    </div>

    <div class="card">
      <div class="editor-header" style="margin-bottom:10px">
        <div>
          <h3 style="margin:0;font-size:15px">Chapters (${sc.chapters.filter(c => c.is_chapter !== false).length}) · ${sc.totalUnits ?? sc.totalVerses ?? 0} Main Units</h3>
          ${sc.extraSectionsCount > 0 ? `<div class="muted">+ ${sc.extraSectionsCount} preliminary/extra section(s)</div>` : ''}
        </div>
        <div class="editor-actions">
          <button class="btn btn-sm btn-ai" id="btnAiGenOutlines" title="Generate all chapter & section outlines with AI across SA, EN, NE & HI">${ico('sparkles', 13)} AI Generate Outlines</button>
          <button class="btn btn-sm" id="btnAddPrelimSection">+ Preliminary</button>
          <button class="btn btn-sm btn-primary" id="btnAddChapter">+ Chapter</button>
          <button class="btn btn-sm" id="btnAddConcludingSection">+ Concluding</button>
        </div>
      </div>
      <div class="table-wrap">
        <table class="data-table">
          <thead><tr><th style="width:90px">Section</th><th>English Title</th><th>Sanskrit / Native</th><th>Nepali / Hindi</th><th style="width:70px">Units</th></tr></thead>
          <tbody>
            ${sc.chapters.map(ch => {
              const isExtra = ch.is_chapter === false;
              const neHi = [ch.titles?.ne, ch.titles?.hi].filter(Boolean).join(' · ') || '—';
              return `
                <tr data-open-ch="${esc(ch.id)}" data-bulk-id="${esc(ch.id)}">
                  <td><span class="tree-num-tag ${isExtra ? 'extra' : ''}">${esc(sectionBadgeText(ch))}</span></td>
                  <td><strong>${esc(ch.titleEnglish)}</strong></td>
                  <td class="devanagari">${esc(ch.titleSanskrit)}</td>
                  <td class="devanagari muted">${esc(neHi)}</td>
                  <td>${ch.unitCount ?? ch.verseCount ?? 0}</td>
                </tr>
              `;
            }).join('') || `<tr><td colspan="5" style="text-align:center;padding:20px">
              <div class="muted" style="margin-bottom:8px">No chapters yet in this scripture.</div>
              <button type="button" class="btn btn-sm btn-ai solid" id="btnEmptyAiGenOutlines">${ico('sparkles', 13)} AI Generate All Chapter Outlines</button>
            </td></tr>`}
          </tbody>
        </table>
      </div>
    </div>
  `;

  bindAiFormToolbar('scripture');
  el.querySelectorAll('input:not([type=file]):not([id^=aiFormHint_]), select, textarea').forEach(inp => {
    inp.addEventListener('input', () => scheduleAutoSave());
    if (inp.type === 'checkbox' || inp.tagName === 'SELECT') inp.addEventListener('change', () => scheduleAutoSave());
  });

  $('scBcLib')?.addEventListener('click', async e => { e.preventDefault(); await flushPendingSave(); switchTab('scriptures'); await renderLibraryWorkspace(); });
  $('btnSaveSc').onclick = () => saveCurrentScripture(true);
  $('btnAddChapter').onclick = () => quickAddChapter(sc.id);
  $('btnAddPrelimSection').onclick = () => openInsertSectionModal({ scriptureId: sc.id, position: 'start', is_chapter: false, sectionType: 'PURVANGA' });
  $('btnAddConcludingSection').onclick = () => openInsertSectionModal({ scriptureId: sc.id, position: 'end', is_chapter: false, sectionType: 'PHALASHRUTI' });
  $('btnAiGenOutlines')?.addEventListener('click', () => openAiChapterOutlinesModal(sc));
  $('btnEmptyAiGenOutlines')?.addEventListener('click', () => openAiChapterOutlinesModal(sc));
  if ($('btnExportScCsv')) $('btnExportScCsv').onclick = () => { window.location.href = `/api/csv/export?scriptureId=${encodeURIComponent(sc.id)}`; };
  if ($('btnImportScCsv')) $('btnImportScCsv').onclick = () => openCsvImportModal(sc.id);
  if ($('btnAiGenChapters')) $('btnAiGenChapters').onclick = () => openAiBookJobModal(sc);
  if ($('btnInspectScJson')) $('btnInspectScJson').onclick = () => openModal(`Scripture JSON — ${sc.id}`, `<pre class="ai-script-code" style="max-height:68vh">${esc(JSON.stringify(sc, null, 2))}</pre>`);

  $('scCoverFile').onchange = async e => {
    const file = e.target.files?.[0];
    if (!file) return;
    try {
      const { dataUrl, origBytes, finalBytes, extLabel } = await compressCoverImage(file);
      const res = await api(`/api/scriptures/${encodeURIComponent(sc.id)}/cover`, {
        method: 'POST', body: JSON.stringify({ dataUrl, filename: `${sc.id}.${extLabel}` }),
      });
      $('scCoverImg').src = `/covers/${encodeURIComponent(res.filename)}?t=${Date.now()}`;
      toast(`Cover saved (${fmtBytes(origBytes)} → ${fmtBytes(finalBytes)})`, 'ok');
    } catch (err) { toast(err.message, 'err'); }
  };

  $('scBannerFile')?.addEventListener('change', async e => {
    const file = e.target.files?.[0];
    if (!file) return;
    await uploadAndCompressAsset({ file, folder: 'Scriptures', targetFilename: `${sc.id}.png` });
    $('scBannerImg').src = `/cloud_data/Scriptures/${encodeURIComponent(sc.id)}.png?t=${Date.now()}`;
    $('scBannerImg').style.opacity = '1';
  });

  $('btnDelSc').onclick = async () => {
    if (!confirm(`Delete "${sc.titleEnglish}" and ALL its chapters and content?`)) return;
    cancelPendingAutoSave();
    await api(`/api/scriptures/${encodeURIComponent(sc.id)}`, { method: 'DELETE' });
    state.selection = null;
    await refreshTree();
    $('editorContent').classList.add('hidden');
    $('emptyState').classList.remove('hidden');
    toast('Scripture deleted (Undo available)');
  };

  // Clear ALL content (verses/blocks/steps) across all chapters — keep scripture & chapter records
  if ($('btnClearScContent')) {
    $('btnClearScContent').onclick = async () => {
      const unitLabel = sc.contentEngine === 'DIRECT_READING' ? 'reading blocks'
        : sc.contentEngine === 'RITUAL_VIDHI' ? 'vidhi steps' : 'verses';
      const totalUnits = sc.chapters?.reduce((s, c) => s + (c.verses?.length || 0), 0) || 0;
      if (!confirm(`Delete ALL ${totalUnits} ${unitLabel} from every chapter of "${sc.titleEnglish}"?\n\nScripture and chapter records remain. A backup is created before deletion.`)) return;
      cancelPendingAutoSave();
      const result = await api('/api/bulk-delete', {
        method: 'POST',
        body: JSON.stringify({ scriptureId: sc.id, collection: 'all' }),
      });
      await refreshTree();
      await openScripture(sc.id);
      toast(`Deleted ${result.deleted ?? 'all'} ${unitLabel} from ${sc.titleEnglish}`, 'ok');
    };
  }
  mountBulkDeleteList({ root: el, rowSelector: '[data-open-ch]', idAttribute: 'openCh', payload: { scriptureId: sc.id, collection: 'chapters' }, refresh: async () => { await refreshTree(); await openScripture(sc.id); }, noun: 'chapter' });
  el.querySelectorAll('[data-open-ch]').forEach(tr => { tr.onclick = () => openChapter(tr.dataset.openCh); });
}

async function compressCoverImage(file) {
  const origBytes = file.size || 0;
  const rawDataUrl = await new Promise((resolve, reject) => {
    const r = new FileReader(); r.onload = () => resolve(r.result); r.onerror = () => reject(new Error('Failed to read image.')); r.readAsDataURL(file);
  });
  if (file.type === 'image/svg+xml') return { dataUrl: rawDataUrl, origBytes, finalBytes: origBytes, extLabel: 'svg' };
  try {
    const img = await new Promise((resolve, reject) => { const im = new Image(); im.onload = () => resolve(im); im.onerror = reject; im.src = rawDataUrl; });
    const scale = Math.min(1, 640 / (img.naturalWidth || 640), 960 / (img.naturalHeight || 960));
    const canvas = document.createElement('canvas');
    canvas.width = Math.max(1, Math.round((img.naturalWidth || 640) * scale));
    canvas.height = Math.max(1, Math.round((img.naturalHeight || 960) * scale));
    const ctx = canvas.getContext('2d');
    ctx.imageSmoothingEnabled = true; ctx.imageSmoothingQuality = 'high';
    ctx.drawImage(img, 0, 0, canvas.width, canvas.height);
    const webp = canvas.toDataURL('image/webp', 0.80);
    const jpeg = canvas.toDataURL('image/jpeg', 0.82);
    const candidates = [{ dataUrl: jpeg, extLabel: 'jpg' }, ...(webp.startsWith('data:image/webp') ? [{ dataUrl: webp, extLabel: 'webp' }] : [])];
    candidates.sort((a, b) => a.dataUrl.length - b.dataUrl.length);
    const best = candidates[0];
    const approxBytes = Math.round((best.dataUrl.split(',')[1]?.length || 0) * 0.75);
    if (origBytes > 0 && approxBytes >= origBytes) return { dataUrl: rawDataUrl, origBytes, finalBytes: origBytes, extLabel: (file.name.split('.').pop() || 'jpg').toLowerCase() };
    return { dataUrl: best.dataUrl, origBytes, finalBytes: approxBytes, extLabel: best.extLabel };
  } catch {
    return { dataUrl: rawDataUrl, origBytes, finalBytes: origBytes, extLabel: (file.name.split('.').pop() || 'img').toLowerCase() };
  }
}

async function saveCurrentScripture(showToast = false) {
  if (state.selection?.type !== 'scripture' || !$('scEn')) return;
  const targetId = state.selection.id;
  const epochAtStart = state.editEpoch;
  return enqueueSave(async () => {
    if (state.selection?.type !== 'scripture' || state.selection.id !== targetId || !$('scEn')) return;
    setSaveStatus('Saving...');
    try {
      const availableLanguages = [];
      if ($('scLangEn').checked) availableLanguages.push('en');
      if ($('scLangHi').checked) availableLanguages.push('hi');
      if ($('scLangNe').checked) availableLanguages.push('ne');
      if (!availableLanguages.length) availableLanguages.push($('scPrimaryLang').value || 'en');

      const saved = await api('/api/scriptures', {
        method: 'POST', silent: !showToast,
        body: JSON.stringify({
          id: targetId,
          titleEnglish: $('scEn').value, titleSanskrit: $('scSa').value,
          titles: { en: $('scEn').value.trim(), sa: $('scSa').value.trim(), ne: $('scTitleNe').value.trim(), hi: $('scTitleHi').value.trim() },
          translations: {
            en: { title: $('scEn').value.trim(), authorOrRishi: $('scAuthor').value.trim(), vedaOrigin: $('scOrigin').value.trim(), centralTheme: $('scTheme').value.trim(), summary: $('scSummary').value.trim() },
            ne: { title: $('scTitleNe').value.trim(), authorOrRishi: $('scAuthorNe')?.value.trim() || '', vedaOrigin: $('scOriginNe')?.value.trim() || '', centralTheme: $('scThemeNe')?.value.trim() || '', summary: $('scSummaryNe')?.value.trim() || '' },
            hi: { title: $('scTitleHi').value.trim(), authorOrRishi: $('scAuthorHi')?.value.trim() || '', vedaOrigin: $('scOriginHi')?.value.trim() || '', centralTheme: $('scThemeHi')?.value.trim() || '', summary: $('scSummaryHi')?.value.trim() || '' },
          },
          realm: $('scRealm').value, category: $('scCat').value, contentEngine: $('scEngine').value,
          authenticityTier: $('scTier').value, regionOrigin: $('scRegion').value, primaryLanguage: $('scPrimaryLang').value,
          hasSanskrit: $('scHasSanskrit').checked, hasShlokas: $('scHasShlokas').checked, hasChapters: $('scHasChapters').checked, isLocalized: $('scLocalized').checked,
          availableLanguages,
          enabledLayers: {
            meaning: $('scLayerMeaning').checked, word_breakdown: $('scLayerWords').checked, anvaya: $('scLayerAnvaya').checked,
            contemplation: $('scLayerContemplation').checked, commentary: $('scLayerCommentary').checked,
          },
          authorOrRishi: $('scAuthor').value, vedaOrigin: $('scOrigin').value, centralTheme: $('scTheme').value, summary: $('scSummary').value,
          badgeSymbol: $('scSymbol').value, sortOrder: Number($('scOrder').value) || 1,
        }),
      });
      if (state.selection?.type === 'scripture' && state.selection.id === targetId) {
        state.activeRecord = saved;
        if (state.editEpoch === epochAtStart) state.isDirty = false;
      }
      syncLocalTreeAfterSave('scripture', saved);
      setSaveStatus(state.isDirty ? 'Unsaved changes...' : 'Saved locally');
      if (showToast) toast('Scripture saved', 'ok');
    } catch (err) { setSaveStatus('Save error'); toast(err.message, 'err'); }
  });
}

async function quickAddChapter(scriptureId) {
  openInsertSectionModal({ scriptureId, position: 'end', is_chapter: true, sectionType: 'CHAPTER' });
}

// ---- Book Body Tag Formatter & Preview ----
const BOOK_FORMAT_TAGS = [
  { tag: 'heading', label: 'Heading', title: 'Wrap as Heading (<heading>...</heading>)', placeholder: 'Section Heading' },
  { tag: 'shloka', label: 'Shloka', title: 'Wrap as Shloka (<shloka>...</shloka>)', placeholder: 'ॐ ... ॥' },
  { tag: 'mantra', label: 'Mantra', title: 'Wrap as Mantra (<mantra>...</mantra>)', placeholder: 'ॐ नमः शिवाय' },
  { tag: 'dialogue', label: 'Dialogue', title: 'Wrap as Dialogue (<dialogue>...</dialogue>)', placeholder: 'Speaker: ...' },
  { tag: 'quote', label: 'Quote', title: 'Wrap as Quote (<quote>...</quote>)', placeholder: 'Quote...' },
  { tag: 'note', label: 'Note', title: 'Wrap as Note / Moral (<note>...</note>)', placeholder: 'Moral or Note...' },
];

function renderBookFormatToolbar(prefix) {
  return `
    <div class="book-fmt-toolbar">
      <div class="book-fmt-buttons">
        ${BOOK_FORMAT_TAGS.map(t => `<button type="button" class="btn btn-xs" data-fmt-prefix="${esc(prefix)}" data-fmt-tag="${t.tag}" title="${esc(t.title)}">${t.label}</button>`).join('')}
      </div>
      <div style="display:flex;gap:6px;align-items:center">
        <button type="button" class="btn btn-xs" id="${esc(prefix)}BtnClear">Clear</button>
        <button type="button" class="btn btn-xs" id="${esc(prefix)}BtnPreview">${ico('eye', 12)} Preview</button>
      </div>
    </div>
  `;
}

function applyFormatTagToTextarea(ta, tagName, placeholder = '') {
  if (!ta) return;
  const val = ta.value || '', start = ta.selectionStart ?? val.length, end = ta.selectionEnd ?? val.length;
  const openTag = `<${tagName}>`, closeTag = `</${tagName}>`, selected = val.slice(start, end);
  if (selected.trim()) {
    const trimmed = selected.trim();
    if (trimmed.startsWith(openTag) && trimmed.endsWith(closeTag)) {
      const inner = trimmed.slice(openTag.length, trimmed.length - closeTag.length).trim();
      ta.value = val.slice(0, start) + inner + val.slice(end);
      ta.focus(); ta.setSelectionRange(start, start + inner.length); return;
    }
    const multiline = trimmed.includes('\n') || tagName === 'shloka';
    const wrapped = multiline ? `${openTag}\n${trimmed}\n${closeTag}` : `${openTag}${trimmed}${closeTag}`;
    const needLead = start > 0 && val[start - 1] !== '\n' ? '\n\n' : '';
    const needTrail = end < val.length && val[end] !== '\n' ? '\n\n' : '';
    ta.value = val.slice(0, start) + needLead + wrapped + needTrail + val.slice(end);
    ta.focus(); const s = start + needLead.length; ta.setSelectionRange(s, s + wrapped.length);
  } else {
    const body = placeholder || '...';
    const multiline = tagName === 'shloka';
    const snippet = multiline ? `${openTag}\n${body}\n${closeTag}` : `${openTag}${body}${closeTag}`;
    const needLead = start > 0 && !val.slice(0, start).endsWith('\n\n') ? (val[start - 1] === '\n' ? '\n' : '\n\n') : '';
    const needTrail = end < val.length && !val.slice(end).startsWith('\n\n') ? '\n\n' : '';
    ta.value = val.slice(0, start) + needLead + snippet + needTrail + val.slice(end);
    ta.focus(); const s = start + needLead.length + openTag.length + (multiline ? 1 : 0); ta.setSelectionRange(s, s + body.length);
  }
}

function renderBookMarkupPreviewHtml(rawText) {
  const raw = String(rawText || '').trim();
  if (!raw) return '<div class="muted" style="padding:20px;text-align:center">Nothing to preview yet.</div>';
  const tagRegex = /<(heading|shloka|mantra|dialogue|quote|note|moral|phalashruti)>([\s\S]*?)<\/\1>|\[SHLOKA\]([\s\S]*?)\[\/SHLOKA\]/gi;
  const parts = [];
  let cursor = 0, m;
  const pushProse = chunk => {
    for (const p of chunk.split(/\n\s*\n/).map(s => s.trim()).filter(Boolean)) parts.push(`<p class="book-pv-p">${esc(p).replace(/\n/g, '<br/>')}</p>`);
  };
  while ((m = tagRegex.exec(raw)) !== null) {
    if (m.index > cursor) pushProse(raw.slice(cursor, m.index));
    const tag = m[1] ? m[1].toLowerCase() : 'shloka', inner = (m[2] ?? m[3] ?? '').trim();
    if (inner) {
      if (tag === 'heading') parts.push(`<h4 class="book-pv-heading">${esc(inner)}</h4>`);
      else if (tag === 'shloka' || tag === 'mantra') parts.push(`<div class="book-pv-shloka">${esc(inner).replace(/\n/g, '<br/>')}</div>`);
      else if (tag === 'dialogue') parts.push(`<blockquote class="book-pv-dialogue">${esc(inner).replace(/\n/g, '<br/>')}</blockquote>`);
      else if (tag === 'quote') parts.push(`<blockquote class="book-pv-quote">${esc(inner).replace(/\n/g, '<br/>')}</blockquote>`);
      else parts.push(`<div class="book-pv-note">${esc(inner).replace(/\n/g, '<br/>')}</div>`);
    }
    cursor = m.index + m[0].length;
  }
  if (cursor < raw.length) pushProse(raw.slice(cursor));
  return `<div class="book-pv-page">${parts.join('')}</div>`;
}

// ---- Chapter Editor ----
async function openChapter(id) {
  await flushPendingSave();
  cancelPendingAutoSave();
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

  const vr = ch.vedanticReflection || {}, chTitles = ch.titles || {}, chSummaries = ch.summaries || {}, chBody = ch.chapterBody || {};
  let headerActions = '', contentSection = '';

  if (engine === 'DIRECT_READING') {
    const blocks = ch.readingBlocks || [];
    const bodyLang = state.bookBodyLang || (sc.primaryLanguage === 'en' ? 'en' : sc.primaryLanguage === 'hi' ? 'hi' : 'ne');
    const paraCount = txt => String(txt || '').trim() ? String(txt).trim().split(/\n\s*\n/).filter(p => p.trim()).length : 0;
    const isPreview = Boolean(state.bookBodyPreview);
    headerActions = `<button class="btn btn-sm" id="btnAddBlock">+ Block</button>`;
    contentSection = `
      <div class="card">
        <div class="editor-header" style="margin-bottom:10px">
          <div>
            <h3 style="margin:0;font-size:15px">Chapter Body — Book Reading Editor</h3>
            <span class="muted">Edit one language at a time; highlight text to wrap headings, shlokas, dialogues, or notes.</span>
          </div>
        </div>
        <details class="ai-instruction" open style="margin:0 0 10px">
          <summary style="cursor:pointer;font-size:12px;font-weight:600">Optional instructions for AI</summary>
          <textarea id="chapterBodyAiInstruction" rows="2" style="width:100%;margin-top:8px" placeholder="Add guidance for generating or translating this chapter (tone, terminology, sources, etc.)">${esc(state.chapterBodyAiInstruction || '')}</textarea>
        </details>
        <div class="editor-actions" style="justify-content:flex-end;margin-bottom:10px">
          <button type="button" class="btn btn-ai btn-sm" id="btnGenBodyLang" title="Generate authentic Chapter Body in the currently selected language tab">${ico('sparkles', 13)} AI Generate (${bodyLang.toUpperCase()})</button>
          <button type="button" class="btn btn-ai solid btn-sm" id="btnTranslateBodyLangs" title="Translate from filled language tab into all empty tabs preserving exact format &amp; tags">${ico('sparkles', 13)} AI Translate Empty Tabs</button>
        </div>
        <div class="seg-bar" style="margin-bottom:10px">
          <button type="button" class="seg-btn ${bodyLang === 'ne' ? 'active' : ''}" data-body-lang="ne">नेपाली (NE) · ${paraCount(chBody.ne)} ¶</button>
          <button type="button" class="seg-btn ${bodyLang === 'hi' ? 'active' : ''}" data-body-lang="hi">हिन्दी (HI) · ${paraCount(chBody.hi)} ¶</button>
          <button type="button" class="seg-btn ${bodyLang === 'en' ? 'active' : ''}" data-body-lang="en">English (EN) · ${paraCount(chBody.en)} ¶</button>
        </div>
        ${renderBookFormatToolbar('chBody')}
        <div id="chBodyEditWrap" class="${isPreview ? 'hidden' : ''}">
          <div data-body-pane="ne" class="${bodyLang === 'ne' ? '' : 'hidden'}">
            <textarea id="chBodyNe" class="devanagari book-body-textarea" rows="16" placeholder="यहाँ अध्यायको पूरा पाठ अनुच्छेदहरूमा लेख्नुहोस्...">${esc(chBody.ne || '')}</textarea>
          </div>
          <div data-body-pane="hi" class="${bodyLang === 'hi' ? '' : 'hidden'}">
            <textarea id="chBodyHi" class="devanagari book-body-textarea" rows="16" placeholder="यहाँ अध्याय का पूरा पाठ अनुच्छेदों में लिखें...">${esc(chBody.hi || '')}</textarea>
          </div>
          <div data-body-pane="en" class="${bodyLang === 'en' ? '' : 'hidden'}">
            <textarea id="chBodyEn" class="book-body-textarea" rows="16" placeholder="Write or paste the full chapter text in paragraphs...">${esc(chBody.en || '')}</textarea>
          </div>
        </div>
        <div id="chBodyPreviewWrap" class="${isPreview ? '' : 'hidden'}">${isPreview ? renderBookMarkupPreviewHtml(chBody[bodyLang] || '') : ''}</div>
      </div>

      <details class="card">
        <summary style="cursor:pointer;font-weight:700;font-size:13px">Optional Structured Reading Blocks (${blocks.length})</summary>
        <div style="margin-top:12px">
          <div class="editor-header" style="margin-bottom:10px">
            <span class="muted">Individual paragraph blocks for granular editing or inline table view.</span>
            <div class="editor-actions">
              <button class="btn btn-sm btn-ai" id="btnAiGenChBlocks">${ico('sparkles', 13)} AI Generate Blocks</button>
              <button class="btn btn-sm" id="btnBulkStory">Bulk Paste</button>
              <button class="btn btn-sm ${state.inlineTableMode ? 'btn-primary' : ''}" id="btnToggleInlineTable">${state.inlineTableMode ? 'Exit Inline Table' : 'Inline Table'}</button>
              ${state.inlineTableMode ? `<button class="btn btn-sm btn-ok" id="btnSaveInlineTable">Save Table</button>` : ''}
            </div>
          </div>
          <div class="table-wrap">
            <table class="data-table">
              <thead><tr><th style="width:58px">Block</th><th style="width:100px">Type</th><th>Nepali / Primary</th>${state.inlineTableMode ? '<th>Hindi</th><th>English</th>' : '<th>English Preview</th>'}<th style="width:68px">Langs</th></tr></thead>
              <tbody>
                ${blocks.map(b => {
                  const neText = b.contentTranslations?.ne || b.primaryText || '';
                  const hiText = b.contentTranslations?.hi || '';
                  const enText = b.contentTranslations?.en || '';
                  if (state.inlineTableMode) {
                    return `<tr data-inline-b="${esc(b.id)}" data-bulk-id="${esc(b.id)}" data-bnum="${b.blockNumber}" data-btype="${esc(b.blockType)}">
                      <td><strong>§${b.blockNumber}</strong></td><td><span class="engine-pill">${esc(b.blockType)}</span></td>
                      <td><textarea class="devanagari inl-ne" rows="3" style="min-width:190px">${esc(neText)}</textarea></td>
                      <td><textarea class="devanagari inl-hi" rows="3" style="min-width:190px">${esc(hiText)}</textarea></td>
                      <td><textarea class="inl-en" rows="3" style="min-width:190px">${esc(enText)}</textarea></td>
                      <td><button class="btn btn-xs" data-open-b="${esc(b.id)}">Open</button></td>
                    </tr>`;
                  }
                  return `<tr data-open-b="${esc(b.id)}" data-bulk-id="${esc(b.id)}">
                    <td><strong>§${b.blockNumber}</strong></td>
                    <td><span class="engine-pill">${esc(b.blockType)}</span></td>
                    <td class="devanagari">${esc(String(neText).slice(0, 90) || '—')}</td>
                    <td>${esc(String(enText).slice(0, 90) || '—')}</td>
                    <td><span class="lang-dots"><span class="lang-dot ${enText.trim() ? 'on' : ''}"></span><span class="lang-dot ${neText.trim() ? 'on' : ''}"></span><span class="lang-dot ${hiText.trim() ? 'on' : ''}"></span></span></td>
                  </tr>`;
                }).join('') || '<tr><td colspan="5" class="muted">No blocks yet — Chapter Body above is used directly.</td></tr>'}
              </tbody>
            </table>
          </div>
        </div>
      </details>
    `;
  } else if (engine === 'RITUAL_VIDHI') {
    const steps = ch.vidhiSteps || [];
    headerActions = `<button class="btn btn-sm btn-primary" id="btnAddStep">+ Vidhi Step</button>`;
    contentSection = `
      <div class="card">
        <div class="editor-header" style="margin-bottom:10px">
          <div>
            <h3 style="margin:0;font-size:15px">Ritual Steps (${steps.length})</h3>
            <span class="muted">Click any step to edit instructions, mantras &amp; symbolism</span>
          </div>
          <div class="editor-actions">
            <button class="btn btn-sm btn-ai" id="btnAiGenChSteps">${ico('sparkles', 13)} AI Generate Steps</button>
            <button class="btn btn-sm btn-ai" id="btnAiTranslateChSteps">${ico('sparkles', 13)} AI Translate Steps</button>
          </div>
        </div>
        <div class="table-wrap">
          <table class="data-table">
            <thead><tr><th style="width:58px">Step</th><th style="width:110px">Type</th><th>English</th><th>Nepali / Hindi</th></tr></thead>
            <tbody>
              ${steps.map(st => `
                <tr data-open-st="${esc(st.id)}" data-bulk-id="${esc(st.id)}">
                  <td><strong>#${st.stepNumber}</strong></td>
                  <td><span class="engine-pill vidhi">${esc(st.stepType)}</span></td>
                  <td><strong>${esc(st.titleTranslations?.en || '—')}</strong><div class="muted">${esc((st.instructionTranslations?.en || '').slice(0, 80))}</div></td>
                  <td class="devanagari"><strong>${esc(st.titleTranslations?.ne || st.titleTranslations?.hi || '—')}</strong><div class="muted">${esc((st.instructionTranslations?.ne || st.instructionTranslations?.hi || '').slice(0, 80))}</div></td>
                </tr>
              `).join('') || '<tr><td colspan="4" class="muted">No ritual steps yet.</td></tr>'}
            </tbody>
          </table>
        </div>
      </div>
    `;
  } else {
    headerActions = `
      <button class="btn btn-sm" id="btnBulkPaste">Bulk Paste</button>
      <button class="btn btn-sm dev-only" id="btnExportChCsv">${ico('download', 13)} CSV</button>
      <button class="btn btn-sm btn-primary" id="btnAddVerse">+ New Verse</button>
    `;
    contentSection = `
      <div class="card">
        <div class="editor-header" style="margin-bottom:10px">
          <div>
            <h3 style="margin:0;font-size:15px">Verses (${ch.verses.length})</h3>
            <span class="muted">Click any verse to open the Writing Desk, or toggle Inline Table to edit meanings quickly.</span>
          </div>
          <div class="editor-actions">
            <button class="btn btn-sm btn-ai" id="btnAiGenChVerses">${ico('sparkles', 13)} AI Generate Verses</button>
            <button class="btn btn-sm btn-ai" id="btnAiTranslateCh">${ico('sparkles', 13)} AI Translate All</button>
            <button class="btn btn-sm ${state.inlineTableMode ? 'btn-primary' : ''}" id="btnToggleInlineTable">${state.inlineTableMode ? 'Exit Inline Table' : 'Inline Table'}</button>
            ${state.inlineTableMode ? `<button class="btn btn-sm btn-ok" id="btnSaveInlineTable">Save Table</button>` : ''}
          </div>
        </div>
        <div class="table-wrap">
          <table class="data-table">
            <thead>
              <tr>
                <th style="width:58px">#</th>
                <th>Sanskrit Shloka</th>
                ${state.inlineTableMode
                  ? '<th>English Meaning</th><th>Nepali Meaning</th><th>Hindi Meaning</th><th style="width:65px">Desk</th>'
                  : '<th>Meaning Preview</th><th style="width:92px">Coverage</th>'}
              </tr>
            </thead>
            <tbody>
              ${ch.verses.map(v => {
                const enM = v.asItIsMeaning || v.translations?.en?.meaning || '';
                const neM = v.translations?.ne?.meaning || '';
                const hiM = v.translations?.hi?.meaning || '';
                if (state.inlineTableMode) {
                  return `<tr data-inline-v="${esc(v.id)}" data-bulk-id="${esc(v.id)}" data-vnum="${v.verseNumber}">
                    <td><strong>${ch.chapterNumber}.${v.verseNumber}</strong></td>
                    <td><textarea class="devanagari inl-sa" rows="3" style="min-width:190px">${esc(v.sanskritVerse || '')}</textarea></td>
                    <td><textarea class="inl-en" rows="3" style="min-width:190px">${esc(enM)}</textarea></td>
                    <td><textarea class="devanagari inl-ne" rows="3" style="min-width:190px">${esc(neM)}</textarea></td>
                    <td><textarea class="devanagari inl-hi" rows="3" style="min-width:190px">${esc(hiM)}</textarea></td>
                    <td><button class="btn btn-xs" data-open-v="${esc(v.id)}">Desk</button></td>
                  </tr>`;
                }
                const previewMeaning = state.langView === 'ne' ? (neM || enM) : state.langView === 'hi' ? (hiM || enM) : (enM || neM);
                return `<tr data-open-v="${esc(v.id)}" data-bulk-id="${esc(v.id)}">
                  <td><strong>${ch.chapterNumber}.${v.verseNumber}</strong></td>
                  <td class="devanagari">${esc((v.sanskritVerse || '').split('\n')[0].slice(0, 72))}</td>
                  <td class="muted">${esc(previewMeaning.slice(0, 88) || '—')}</td>
                  <td>
                    <span class="lang-dots" title="EN / NE / HI">
                      <span class="lang-dot ${enM.trim() ? 'on' : ''}"></span>
                      <span class="lang-dot ${neM.trim() ? 'on' : ''}"></span>
                      <span class="lang-dot ${hiM.trim() ? 'on' : ''}"></span>
                    </span>
                  </td>
                </tr>`;
              }).join('') || '<tr><td colspan="4" class="muted">No verses yet. Click "+ New Verse", "Bulk Paste", or use AI Assistant.</td></tr>'}
            </tbody>
          </table>
        </div>
      </div>
    `;
  }

  const isCh = ch.is_chapter !== false;
  const chSecType = ch.sectionType || (isCh ? 'CHAPTER' : 'PURVANGA');
  const chBadge = sectionBadgeText(ch);

  el.innerHTML = `
    <div class="card">
      <div class="editor-header">
        <div>
          <div class="editor-breadcrumb">
            <a href="#" id="bcScripture">${esc(ch.scriptureId)}</a> › <span>${esc(sectionRoleTitle(ch))}</span>
            ${state.prefs.devMode ? `› <code class="mono">${esc(ch.id)}</code>` : ''}
          </div>
          <h2 class="editor-title">${esc(chBadge)}: ${esc(ch.titleEnglish)} <span class="devanagari muted">${esc(ch.titleSanskrit || '')}</span></h2>
        </div>
        <div class="editor-actions">
          <button class="btn btn-sm" id="btnInsertBefore" title="Insert section before">↑ Before</button>
          <button class="btn btn-sm" id="btnInsertAfter" title="Insert section after">↓ After</button>
          ${headerActions}
          <button class="btn btn-sm btn-ok" id="btnSaveCh">${ico('save', 13)} Save</button>
          <button class="btn btn-sm btn-danger" title="Delete all verses/blocks in this chapter (keep chapter)" id="btnClearChContent">${ico('trash', 13)} Clear</button>
          <button class="btn btn-sm btn-danger" id="btnDelCh">${ico('trash', 13)} Delete Ch</button>
        </div>
      </div>

      <div class="section-role-bar ${!isCh ? 'is-extra' : ''}" id="chRoleBar">
        <div class="section-role-controls">
          <label class="check-inline"><input type="checkbox" id="chIsChapter" ${isCh ? 'checked' : ''} /> Main Chapter</label>
          <select id="chSectionType" style="width:auto;min-width:185px;padding:4px 8px">
            ${Object.values(SECTION_TYPES_UI).map(t => `<option value="${esc(t.code)}" ${t.code === chSecType ? 'selected' : ''}>${esc(t.label)}</option>`).join('')}
          </select>
          <input type="number" id="chSortOrder" value="${ch.sortOrder ?? (ch.chapterNumber * 100)}" style="width:74px;padding:4px 8px" title="Sort Order" />
        </div>
        <div class="muted" id="chRoleHint">${esc((SECTION_TYPES_UI[chSecType] || SECTION_TYPES_UI.CHAPTER).meaning)}</div>
      </div>

      ${renderAiFormToolbar('chapter', 'Optional hint (e.g. "Fill chapter titles, summaries & reflections in EN, NE, HI")...')}

      <div class="form-grid" style="margin-bottom:12px">
        <label class="col-span-2">Sanskrit / Original Chapter Title
          <input type="text" id="chSa" class="devanagari" value="${esc(ch.titleSanskrit)}" />
        </label>
      </div>

      <div class="lang-card-grid">
        <div class="lang-col-card">
          <div class="lang-col-header"><span>English (EN)</span><span class="lang-badge ${ch.titleEnglish ? 'ready' : ''}">EN</span></div>
          <label>Title<input type="text" id="chEn" value="${esc(ch.titleEnglish)}" /></label>
          <label>Summary<textarea id="chSummary" rows="2">${esc(ch.summary || chSummaries.en || '')}</textarea></label>
          <label>Vedantic Reflection<textarea id="chVedEn" rows="2">${esc(vr.en || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>नेपाली (Nepali)</span><span class="lang-badge ${chTitles.ne || chSummaries.ne || vr.ne ? 'ready' : ''}">NE</span></div>
          <label>नेपाली शीर्षक<input type="text" id="chTitleNe" class="devanagari" value="${esc(chTitles.ne || '')}" /></label>
          <label>अध्याय सारांश<textarea id="chSummaryNe" class="devanagari" rows="2">${esc(chSummaries.ne || '')}</textarea></label>
          <label>वेदान्त चिन्तन<textarea id="chVedNe" class="devanagari" rows="2">${esc(vr.ne || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>हिन्दी (Hindi)</span><span class="lang-badge ${chTitles.hi || chSummaries.hi || vr.hi ? 'ready' : ''}">HI</span></div>
          <label>हिन्दी शीर्षक<input type="text" id="chTitleHi" class="devanagari" value="${esc(chTitles.hi || '')}" /></label>
          <label>अध्याय सारांश<textarea id="chSummaryHi" class="devanagari" rows="2">${esc(chSummaries.hi || '')}</textarea></label>
          <label>वेदान्त चिंतन<textarea id="chVedHi" class="devanagari" rows="2">${esc(vr.hi || '')}</textarea></label>
        </div>
      </div>
    </div>
    ${contentSection}
  `;

  bindAiFormToolbar('chapter');
  $('bcScripture').onclick = e => { e.preventDefault(); openScripture(ch.scriptureId); };
  $('btnInsertBefore').onclick = () => openInsertSectionModal({ scriptureId: ch.scriptureId, anchorChapterId: ch.id, position: 'before', is_chapter: ch.is_chapter !== false, sectionType: ch.is_chapter === false ? 'PURVANGA' : 'CHAPTER' });
  $('btnInsertAfter').onclick = () => openInsertSectionModal({ scriptureId: ch.scriptureId, anchorChapterId: ch.id, position: 'after', is_chapter: ch.is_chapter !== false, sectionType: ch.is_chapter === false ? 'STUTI' : 'CHAPTER' });

  let prevRoleCode = chSecType;
  const applySectionRoleChange = (nextCode) => {
    const meta = SECTION_TYPES_UI[nextCode] || SECTION_TYPES_UI.PURVANGA;
    const prevDefaults = defaultTitlesForSectionRole(prevRoleCode, ch.chapterNumber);
    const nextDefaults = defaultTitlesForSectionRole(meta.code, ch.chapterNumber);
    prevRoleCode = meta.code;

    $('chIsChapter').checked = meta.is_chapter;
    $('chSectionType').value = meta.code;
    $('chRoleBar').classList.toggle('is-extra', !meta.is_chapter);
    $('chRoleHint').textContent = meta.meaning;

    const applyIfDefaultOrEmpty = (id, prevDef, nextDef) => {
      const inp = $(id);
      if (!inp || !nextDef) return;
      const cur = inp.value.trim();
      if (!cur || cur === prevDef || isGenericSectionTitle(cur)) {
        inp.value = nextDef;
        flashInput(inp);
      }
    };
    applyIfDefaultOrEmpty('chSa', prevDefaults.sa, nextDefaults.sa);
    applyIfDefaultOrEmpty('chEn', prevDefaults.en, nextDefaults.en);
    applyIfDefaultOrEmpty('chTitleNe', prevDefaults.ne, nextDefaults.ne);
    applyIfDefaultOrEmpty('chTitleHi', prevDefaults.hi, nextDefaults.hi);

    const previewCh = { ...ch, is_chapter: meta.is_chapter, sectionType: meta.code };
    const badge = sectionBadgeText(previewCh);
    const titleEl = el.querySelector('.editor-title');
    if (titleEl) {
      titleEl.innerHTML = `${esc(badge)}: ${esc($('chEn').value.trim())} <span class="devanagari muted">${esc($('chSa').value.trim())}</span>`;
    }
    const bcEl = el.querySelector('.editor-breadcrumb');
    if (bcEl) {
      bcEl.innerHTML = `<a href="#" id="bcScripture">${esc(ch.scriptureId)}</a> › ${esc(sectionRoleTitle(previewCh))} (${esc(engine)})`;
      if ($('bcScripture')) $('bcScripture').onclick = ev => { ev.preventDefault(); openScripture(ch.scriptureId); };
    }
    const row = $('sidebarBody')?.querySelector(`.tree-chapter[data-id="${CSS.escape(ch.id)}"]`);
    if (row) {
      row.classList.toggle('tree-extra', !meta.is_chapter);
      const tag = row.querySelector('.tree-num-tag');
      if (tag) {
        tag.classList.toggle('extra', !meta.is_chapter);
        tag.textContent = badge;
      }
    }
    scheduleAutoSave();
  };

  $('chIsChapter').onchange = e => {
    const checked = e.target.checked;
    const nextCode = checked ? 'CHAPTER' : ($('chSectionType').value === 'CHAPTER' ? 'PURVANGA' : $('chSectionType').value);
    applySectionRoleChange(nextCode);
  };
  $('chSectionType').onchange = e => {
    applySectionRoleChange(e.target.value);
  };
  el.querySelectorAll('.card:first-child input:not([id^=aiFormHint_]), .card:first-child textarea').forEach(inp => inp.addEventListener('input', () => scheduleAutoSave()));
  $('btnSaveCh').onclick = () => saveCurrentChapter(true);
  $('btnDelCh').onclick = async () => {
    if (!confirm(`Delete Chapter ${ch.chapterNumber} and all its content?`)) return;
    cancelPendingAutoSave();
    await api(`/api/chapters/${encodeURIComponent(ch.id)}`, { method: 'DELETE' });
    await refreshTree();
    await openScripture(ch.scriptureId);
    toast('Chapter deleted');
  };

  // Delete All Content (verses/blocks/steps) for this chapter only — keep chapter record
  if ($('btnClearChContent')) {
    $('btnClearChContent').onclick = async () => {
      const unitLabel = ch.contentEngine === 'DIRECT_READING' ? 'reading blocks'
        : ch.contentEngine === 'RITUAL_VIDHI' ? 'vidhi steps' : 'verses';
      const count = ch.verses?.length || ch.reading_blocks?.length || ch.vidhi_steps?.length || 0;
      if (!confirm(`Delete ALL ${count} ${unitLabel} from Chapter ${ch.chapterNumber}?\n\nThe chapter record itself will remain. This cannot be undone (a backup is created).`)) return;
      cancelPendingAutoSave();
      await api('/api/bulk-delete', {
        method: 'POST',
        body: JSON.stringify({ scriptureId: ch.scriptureId, chapterNumber: ch.chapterNumber, collection: 'all' }),
      });
      await refreshTree();
      await openChapter(ch.id);
      toast(`Cleared all ${unitLabel} from Chapter ${ch.chapterNumber}`, 'ok');
    };
  }

  if ($('btnToggleInlineTable')) $('btnToggleInlineTable').onclick = () => { state.inlineTableMode = !state.inlineTableMode; openChapter(ch.id); };
  if ($('btnSaveInlineTable')) {
    $('btnSaveInlineTable').onclick = async () => {
      const btn = $('btnSaveInlineTable'); btn.disabled = true; btn.textContent = 'Saving...';
      try {
        const changeset = { verses: [], reading_blocks: [] };
        el.querySelectorAll('tr[data-inline-v]').forEach(tr => {
          const en = tr.querySelector('.inl-en').value.trim(), ne = tr.querySelector('.inl-ne').value.trim(), hi = tr.querySelector('.inl-hi').value.trim();
          changeset.verses.push({
            id: tr.dataset.inlineV, scriptureId: ch.scriptureId, chapterNumber: ch.chapterNumber, verseNumber: Number(tr.dataset.vnum),
            sanskritVerse: tr.querySelector('.inl-sa').value.trim(), asItIsMeaning: en,
            translations: { en: { meaning: en }, ne: { meaning: ne }, hi: { meaning: hi } },
          });
        });
        el.querySelectorAll('tr[data-inline-b]').forEach(tr => {
          const ne = tr.querySelector('.inl-ne').value.trim(), hi = tr.querySelector('.inl-hi').value.trim(), en = tr.querySelector('.inl-en').value.trim();
          changeset.reading_blocks.push({
            id: tr.dataset.inlineB, scriptureId: ch.scriptureId, chapterNumber: ch.chapterNumber, blockNumber: Number(tr.dataset.bnum),
            blockType: tr.dataset.btype || 'PROSE', primaryText: ne || en || hi, contentTranslations: { ne, hi, en },
          });
        });
        await api('/api/batch-update', { method: 'POST', body: JSON.stringify({ changeset, label: `inline_ch_${ch.id}` }) });
        await refreshTree(); await openChapter(ch.id);
        toast('Saved inline table edits!', 'ok');
      } catch (err) { toast(err.message, 'err'); }
      finally { btn.disabled = false; btn.textContent = 'Save Table'; }
    };
  }

  if (engine === 'DIRECT_READING') {
    const activeBodyTextarea = () => $(state.bookBodyLang === 'en' ? 'chBodyEn' : state.bookBodyLang === 'hi' ? 'chBodyHi' : 'chBodyNe');
    const refreshBodyPreview = () => { if ($('chBodyPreviewWrap')) $('chBodyPreviewWrap').innerHTML = renderBookMarkupPreviewHtml(activeBodyTextarea()?.value || ''); };
    const updateBodyTabCounts = () => {
      const countP = txt => String(txt || '').trim() ? String(txt).trim().split(/\n\s*\n/).filter(p => p.trim()).length : 0;
      [['ne', 'नेपाली (NE)', $('chBodyNe')?.value || ''], ['hi', 'हिन्दी (HI)', $('chBodyHi')?.value || ''], ['en', 'English (EN)', $('chBodyEn')?.value || '']].forEach(([code, lbl, val]) => {
        const b = el.querySelector(`[data-body-lang="${code}"]`);
        if (b) b.textContent = `${lbl} · ${countP(val)} ¶`;
      });
    };
    el.querySelectorAll('[data-body-lang]').forEach(btn => {
      btn.onclick = () => {
        const lang = btn.dataset.bodyLang; state.bookBodyLang = lang;
        el.querySelectorAll('[data-body-lang]').forEach(b => b.classList.toggle('active', b.dataset.bodyLang === lang));
        el.querySelectorAll('[data-body-pane]').forEach(p => p.classList.toggle('hidden', p.dataset.bodyPane !== lang));
        if ($('btnGenBodyLang')) {
          $('btnGenBodyLang').innerHTML = `${ico('sparkles', 13)} AI Generate (${lang.toUpperCase()})`;
        }
        if (state.bookBodyPreview) refreshBodyPreview();
      };
    });
    el.querySelectorAll('[data-fmt-prefix="chBody"]').forEach(btn => {
      btn.onclick = () => {
        if (state.bookBodyPreview) {
          state.bookBodyPreview = false;
          $('chBodyEditWrap')?.classList.remove('hidden'); $('chBodyPreviewWrap')?.classList.add('hidden');
        }
        const def = BOOK_FORMAT_TAGS.find(t => t.tag === btn.dataset.fmtTag);
        applyFormatTagToTextarea(activeBodyTextarea(), btn.dataset.fmtTag, def?.placeholder || '');
        updateBodyTabCounts(); scheduleAutoSave();
      };
    });
    if ($('chBodyBtnClear')) {
      $('chBodyBtnClear').onclick = async () => {
        const ta = activeBodyTextarea(); if (!ta) return;
        const val = ta.value.trim(); if (!val) return toast('Already empty.');
        if (val.length > 40 && !confirm('Clear chapter body text for this language?')) return;
        ta.value = ''; updateBodyTabCounts();
        if (state.bookBodyPreview) refreshBodyPreview();
        state.editEpoch++; state.isDirty = true;
        await saveCurrentChapter(true);
      };
    }
    if ($('chBodyBtnPreview')) {
      $('chBodyBtnPreview').onclick = () => {
        state.bookBodyPreview = !state.bookBodyPreview;
        $('chBodyEditWrap')?.classList.toggle('hidden', state.bookBodyPreview);
        $('chBodyPreviewWrap')?.classList.toggle('hidden', !state.bookBodyPreview);
        if (state.bookBodyPreview) refreshBodyPreview();
      };
    }
    el.querySelectorAll('.book-body-textarea').forEach(ta => ta.addEventListener('input', () => { updateBodyTabCounts(); scheduleAutoSave(); }));
    const taForLang = loc => $(loc === 'en' ? 'chBodyEn' : loc === 'hi' ? 'chBodyHi' : 'chBodyNe');
    $('chapterBodyAiInstruction')?.addEventListener('input', e => { state.chapterBodyAiInstruction = e.target.value; });
    const setBodyAiBusy = busy => {
      if ($('btnGenBodyLang')) $('btnGenBodyLang').disabled = busy;
      if ($('btnTranslateBodyLangs')) $('btnTranslateBodyLangs').disabled = busy;
    };

    if ($('btnGenBodyLang')) {
      $('btnGenBodyLang').onclick = async () => {
        const targetLang = state.bookBodyLang || 'ne';
        const ta = taForLang(targetLang);
        if (!ta) return;
        if (ta.value.trim() && !confirm(`Replace existing ${targetLang.toUpperCase()} Chapter Body with AI-generated content?`)) return;
        setBodyAiBusy(true);
        setSaveStatus(`AI generating ${targetLang.toUpperCase()} body...`);
        try {
          const res = await api('/api/ai/chapter-body', {
            method: 'POST',
            activityLabel: `Generating ${targetLang.toUpperCase()} Chapter Body...`,
            body: JSON.stringify({
              scriptureId: ch.scriptureId,
              chapterId: ch.id,
              mode: 'generate',
              targetLang,
              instruction: state.chapterBodyAiInstruction.trim(),
            }),
          });
          if (res.body) {
            ta.value = res.body;
            flashInput(ta);
            updateBodyTabCounts();
            if (state.bookBodyPreview) refreshBodyPreview();
            state.editEpoch++; state.isDirty = true;
            await saveCurrentChapter(false);
          }
          toast(res.reply || `Generated ${targetLang.toUpperCase()} Chapter Body!`, 'ok');
        } catch (err) {
          setSaveStatus('AI error');
          toast(err.message, 'err');
        } finally {
          setBodyAiBusy(false);
        }
      };
    }

    if ($('btnTranslateBodyLangs')) {
      $('btnTranslateBodyLangs').onclick = async () => {
        const vals = {
          ne: $('chBodyNe')?.value.trim() || '',
          hi: $('chBodyHi')?.value.trim() || '',
          en: $('chBodyEn')?.value.trim() || '',
        };
        const active = state.bookBodyLang || 'ne';
        const sourceLang = vals[active] ? active : (['ne', 'hi', 'en'].find(l => Boolean(vals[l])) || '');
        if (!sourceLang) {
          return toast('Write or generate Chapter Body in one language tab first.', 'err');
        }
        let targetLangs = ['ne', 'hi', 'en'].filter(l => !vals[l]);
        if (!targetLangs.length) {
          if (!confirm(`All 3 language tabs already have text. Re-translate the other 2 tabs from ${sourceLang.toUpperCase()}?`)) return;
          targetLangs = ['ne', 'hi', 'en'].filter(l => l !== sourceLang);
        }
        setBodyAiBusy(true);
        setSaveStatus(`AI translating to ${targetLangs.map(l => l.toUpperCase()).join(', ')}...`);
        try {
          const res = await api('/api/ai/chapter-body', {
            method: 'POST',
            activityLabel: `Translating Chapter Body to ${targetLangs.map(l => l.toUpperCase()).join(', ')}...`,
            body: JSON.stringify({
              scriptureId: ch.scriptureId,
              chapterId: ch.id,
              mode: 'translate',
              sourceLang,
              sourceText: vals[sourceLang],
              targetLangs,
              instruction: state.chapterBodyAiInstruction.trim(),
            }),
          });
          const tr = res.translations || {};
          let filled = 0;
          for (const loc of targetLangs) {
            const ta = taForLang(loc);
            if (ta && tr[loc]) {
              ta.value = tr[loc];
              flashInput(ta);
              filled++;
            }
          }
          if (filled > 0) {
            updateBodyTabCounts();
            if (state.bookBodyPreview) refreshBodyPreview();
            state.editEpoch++; state.isDirty = true;
            await saveCurrentChapter(false);
            toast(res.reply || `Translated into ${Object.keys(tr).map(l => l.toUpperCase()).join(' & ')}!`, 'ok');
          } else {
            toast('AI returned empty translations. Please try again.', 'err');
          }
        } catch (err) {
          setSaveStatus('AI error');
          toast(err.message, 'err');
        } finally {
          setBodyAiBusy(false);
        }
      };
    }
    $('btnAddBlock').onclick = () => quickAddReadingBlock(ch.scriptureId, ch.chapterNumber);
    $('btnAiGenChBlocks')?.addEventListener('click', async () => openAiBookJobModal(await api(`/api/scriptures/${encodeURIComponent(ch.scriptureId)}`), ch.chapterNumber));
    if ($('btnBulkStory')) $('btnBulkStory').onclick = () => openBulkStoryModal(ch, sc);
    el.querySelectorAll('[data-open-b]').forEach(n => { n.onclick = e => { e.stopPropagation(); openReadingBlock(n.dataset.openB); }; });
  } else if (engine === 'RITUAL_VIDHI') {
    $('btnAddStep').onclick = () => quickAddVidhiStep(ch.scriptureId, ch.chapterNumber);
    $('btnAiGenChSteps')?.addEventListener('click', async () => openAiBookJobModal(await api(`/api/scriptures/${encodeURIComponent(ch.scriptureId)}`), ch.chapterNumber));
    $('btnAiTranslateChSteps')?.addEventListener('click', async () => {
      if (!(ch.vidhiSteps || []).length) return toast('Add ritual steps first.', 'err');
      await startBackgroundJob({ type: 'translate_chapters', scriptureId: ch.scriptureId, chapterNumbers: [ch.chapterNumber] });
    });
    el.querySelectorAll('[data-open-st]').forEach(tr => { tr.onclick = () => openVidhiStep(tr.dataset.openSt); });
  } else {
    $('btnAddVerse').onclick = () => quickAddVerse(ch.scriptureId, ch.chapterNumber);
    $('btnBulkPaste').onclick = () => openBulkPasteModal(ch);
    if ($('btnExportChCsv')) $('btnExportChCsv').onclick = () => { window.location.href = `/api/csv/export?scriptureId=${encodeURIComponent(ch.scriptureId)}&chapterNumber=${ch.chapterNumber}`; };
    $('btnAiGenChVerses')?.addEventListener('click', async () => openAiBookJobModal(await api(`/api/scriptures/${encodeURIComponent(ch.scriptureId)}`), ch.chapterNumber));
    $('btnAiTranslateCh').onclick = async () => {
      if (!ch.verses.length) return toast('Add verses first.', 'err');
      await startBackgroundJob({ type: 'translate_chapters', scriptureId: ch.scriptureId, chapterNumbers: [ch.chapterNumber] });
    };
    el.querySelectorAll('[data-open-v]').forEach(n => { n.onclick = e => { e.stopPropagation(); openVerse(n.dataset.openV); }; });
  }
  const bulkCollection = engine === 'DIRECT_READING' ? 'reading_blocks' : engine === 'RITUAL_VIDHI' ? 'vidhi_steps' : 'verses';
  mountBulkDeleteList({ root: el, rowSelector: '[data-bulk-id]', idAttribute: 'bulkId', payload: { scriptureId: ch.scriptureId, chapterNumber: ch.chapterNumber, collection: bulkCollection }, refresh: async () => { await refreshTree(); await openChapter(ch.id); }, noun: engine === 'DIRECT_READING' ? 'reading block' : engine === 'RITUAL_VIDHI' ? 'ritual step' : 'verse' });
}

function buildChapterPayloadFromDom(selection = state.selection) {
  const hasBodyInputs = Boolean($('chBodyNe') || $('chBodyEn') || $('chBodyHi'));
  const chapterBody = hasBodyInputs ? { ne: $('chBodyNe')?.value.trim() || '', en: $('chBodyEn')?.value.trim() || '', hi: $('chBodyHi')?.value.trim() || '' } : undefined;
  const isCh = $('chIsChapter') ? $('chIsChapter').checked : true;
  const sortOrd = $('chSortOrder') ? Number($('chSortOrder').value) : undefined;
  return {
    id: selection.id, scriptureId: selection.scriptureId, chapterNumber: selection.chapterNumber,
    is_chapter: isCh, sectionType: $('chSectionType')?.value || (isCh ? 'CHAPTER' : 'PURVANGA'),
    ...(hasBodyInputs ? { chapterBody, replaceChapterBody: true } : {}),
    ...(Number.isFinite(sortOrd) ? { sortOrder: sortOrd } : {}),
    titleEnglish: $('chEn').value, titleSanskrit: $('chSa').value,
    titles: { en: $('chEn').value.trim(), sa: $('chSa').value.trim(), ne: $('chTitleNe')?.value.trim() || '', hi: $('chTitleHi')?.value.trim() || '' },
    summary: $('chSummary').value,
    summaries: { en: $('chSummary').value.trim(), ne: $('chSummaryNe')?.value.trim() || '', hi: $('chSummaryHi')?.value.trim() || '' },
    vedanticReflection: { en: $('chVedEn')?.value.trim() || '', ne: $('chVedNe')?.value.trim() || '', hi: $('chVedHi')?.value.trim() || '' },
  };
}

async function saveCurrentChapter(showToast = false) {
  if (state.selection?.type !== 'chapter' || !$('chEn')) return;
  const targetId = state.selection.id, targetSelection = { ...state.selection }, epochAtStart = state.editEpoch;
  return enqueueSave(async () => {
    if (state.selection?.type !== 'chapter' || state.selection.id !== targetId || !$('chEn')) return;
    setSaveStatus('Saving...');
    try {
      const saved = await api('/api/chapters', { method: 'POST', silent: !showToast, body: JSON.stringify(buildChapterPayloadFromDom(targetSelection)) });
      if (state.selection?.type === 'chapter' && state.selection.id === targetId) {
        state.activeRecord = saved;
        if (state.editEpoch === epochAtStart) state.isDirty = false;
        const titleEl = document.querySelector('#editorContent .editor-title');
        if (titleEl && saved) titleEl.innerHTML = `${esc(sectionBadgeText(saved))}: ${esc(saved.titleEnglish)} <span class="devanagari muted">${esc(saved.titleSanskrit || '')}</span>`;
      }
      syncLocalTreeAfterSave('chapter', saved);
      setSaveStatus(state.isDirty ? 'Unsaved changes...' : 'Saved locally');
      if (showToast) toast('Chapter saved!', 'ok');
    } catch (err) { setSaveStatus('Save error'); toast(err.message, 'err'); }
  });
}

// ---- Reading Block & Vidhi Step Editors ----
async function quickAddReadingBlock(scriptureId, chapterNumber) {
  try {
    const b = await api('/api/reading-blocks', { method: 'POST', body: JSON.stringify({ scriptureId, chapterNumber, blockType: 'PROSE', primaryText: '...', contentTranslations: { ne: '...' } }) });
    await refreshTree(); await openReadingBlock(b.id); toast(`Created Block §${b.blockNumber}`, 'ok');
  } catch (err) { toast(err.message, 'err'); }
}

async function openReadingBlock(id) {
  await flushPendingSave(); cancelPendingAutoSave();
  const b = await api(`/api/reading-blocks/${encodeURIComponent(id)}`);
  const sc = await api(`/api/scriptures/${encodeURIComponent(b.scriptureId)}`);
  state.selection = { type: 'reading_block', id: b.id, scriptureId: b.scriptureId, chapterNumber: b.chapterNumber || 1 };
  state.activeRecord = b;
  recordNav({ tab: 'scriptures', type: 'reading_block', id: b.id });
  const chId = findChapterId(b.scriptureId, b.chapterNumber || 1);
  if (chId) { state.expanded.add(`sc:${b.scriptureId}`); state.expanded.add(`ch:${chId}`); }
  renderSidebar(); updateAiContext();

  $('emptyState').classList.add('hidden');
  const el = $('editorContent'); el.classList.remove('hidden');
  const ct = b.contentTranslations || {}, ve = b.vedanticExplanation || {};
  const activeLang = state.rbLang || (sc.primaryLanguage === 'en' ? 'en' : sc.primaryLanguage === 'hi' ? 'hi' : 'ne');
  const isPreview = Boolean(state.rbPreview);

  el.innerHTML = `
    <div class="card">
      <div class="editor-header">
        <div>
          <div class="editor-breadcrumb"><a href="#" id="rbBcSc">${esc(b.scriptureId)}</a> › <a href="#" id="rbBcCh">Chapter ${b.chapterNumber || 1}</a> › Block §${b.blockNumber}</div>
          <h2 class="editor-title">Reading Block §${b.blockNumber} (${esc(sc.titleEnglish)})</h2>
        </div>
        <div class="editor-actions">
          <button class="btn btn-sm btn-ok" id="btnSaveRb">${ico('save', 13)} Save</button>
          <button class="btn btn-sm btn-danger" id="btnDelRb">${ico('trash', 13)}</button>
        </div>
      </div>
      ${renderAiFormToolbar('reading_block', 'Paste story text or instruction to translate across NE, HI & EN...')}
      <div class="seg-bar" style="margin-bottom:10px">
        <button type="button" class="seg-btn ${activeLang === 'ne' ? 'active' : ''}" data-rb-lang="ne">नेपाली ${ct.ne?.trim() ? '✓' : ''}</button>
        <button type="button" class="seg-btn ${activeLang === 'hi' ? 'active' : ''}" data-rb-lang="hi">हिन्दी ${ct.hi?.trim() ? '✓' : ''}</button>
        <button type="button" class="seg-btn ${activeLang === 'en' ? 'active' : ''}" data-rb-lang="en">English ${ct.en?.trim() ? '✓' : ''}</button>
      </div>
      ${renderBookFormatToolbar('rbBody')}
      <div id="rbBodyEditWrap" class="${isPreview ? 'hidden' : ''}">
        <div data-rb-pane="ne" class="${activeLang === 'ne' ? '' : 'hidden'}"><textarea id="rbNe" class="devanagari book-body-textarea" rows="12">${esc(ct.ne || b.primaryText || '')}</textarea></div>
        <div data-rb-pane="hi" class="${activeLang === 'hi' ? '' : 'hidden'}"><textarea id="rbHi" class="devanagari book-body-textarea" rows="12">${esc(ct.hi || '')}</textarea></div>
        <div data-rb-pane="en" class="${activeLang === 'en' ? '' : 'hidden'}"><textarea id="rbEn" class="book-body-textarea" rows="12">${esc(ct.en || '')}</textarea></div>
      </div>
      <div id="rbBodyPreviewWrap" class="${isPreview ? '' : 'hidden'}">${isPreview ? renderBookMarkupPreviewHtml(ct[activeLang] || b.primaryText || '') : ''}</div>
      <div style="margin-top:10px" data-rb-pane="ne" class="${activeLang === 'ne' ? '' : 'hidden'}"><label>नेपाली वेदान्त टिप्पणी<textarea id="rbVedNe" class="devanagari" rows="2">${esc(ve.ne || '')}</textarea></label></div>
      <div style="margin-top:10px" data-rb-pane="hi" class="${activeLang === 'hi' ? '' : 'hidden'}"><label>हिन्दी वेदान्त टिप्पणी<textarea id="rbVedHi" class="devanagari" rows="2">${esc(ve.hi || '')}</textarea></label></div>
      <div style="margin-top:10px" data-rb-pane="en" class="${activeLang === 'en' ? '' : 'hidden'}"><label>English Vedantic Note<textarea id="rbVedEn" rows="2">${esc(ve.en || '')}</textarea></label></div>
      <details class="studio-advanced" id="rbAdvancedDetails" style="margin-top:12px" ${b.blockType === 'EMBEDDED_SHLOKA' ? 'open' : ''}>
        <summary>Block Settings (Type, Embedded Shloka, Audio)</summary>
        <div class="form-grid">
          <label>Block Type
            <select id="rbType">${['PROSE', 'HEADING', 'DIALOGUE', 'EMBEDDED_SHLOKA', 'PHALASHRUTI', 'MORAL'].map(t => `<option value="${t}" ${b.blockType === t ? 'selected' : ''}>${t}</option>`).join('')}</select>
            <span class="muted" id="rbTypeHint" style="font-size:11px;display:block;margin-top:3px"></span>
          </label>
          <label>Audio URL<input type="text" id="rbAudio" value="${esc(b.audioAssetUrl || '')}" /></label>
          <label>Embedded Sanskrit<textarea id="rbSanskrit" class="devanagari" rows="2">${esc(b.sanskritText || '')}</textarea></label>
          <label>Transliteration<textarea id="rbTranslit" rows="2">${esc(b.transliteration || '')}</textarea></label>
          <label class="col-span-2">Primary Fallback<textarea id="rbPrimary" class="devanagari" rows="2">${esc(b.primaryText || '')}</textarea></label>
        </div>
      </details>
    </div>
  `;
  bindAiFormToolbar('reading_block');
  const activeRbTa = () => $((state.rbLang || activeLang) === 'en' ? 'rbEn' : (state.rbLang || activeLang) === 'hi' ? 'rbHi' : 'rbNe');
  el.querySelectorAll('[data-rb-lang]').forEach(btn => {
    btn.onclick = () => {
      state.rbLang = btn.dataset.rbLang;
      el.querySelectorAll('[data-rb-lang]').forEach(x => x.classList.toggle('active', x.dataset.rbLang === state.rbLang));
      el.querySelectorAll('[data-rb-pane]').forEach(p => p.classList.toggle('hidden', p.dataset.rbPane !== state.rbLang));
    };
  });
  el.querySelectorAll('[data-fmt-prefix="rbBody"]').forEach(btn => {
    btn.onclick = () => {
      applyFormatTagToTextarea(activeRbTa(), btn.dataset.fmtTag, ''); scheduleAutoSave();
    };
  });
  if ($('rbBodyBtnClear')) $('rbBodyBtnClear').onclick = async () => { const ta = activeRbTa(); if (ta) { ta.value = ''; await saveCurrentReadingBlock(true); } };
  if ($('rbBodyBtnPreview')) $('rbBodyBtnPreview').onclick = () => {
    state.rbPreview = !state.rbPreview;
    $('rbBodyEditWrap')?.classList.toggle('hidden', state.rbPreview);
    $('rbBodyPreviewWrap')?.classList.toggle('hidden', !state.rbPreview);
    if (state.rbPreview) $('rbBodyPreviewWrap').innerHTML = renderBookMarkupPreviewHtml(activeRbTa()?.value || '');
  };
  $('rbBcSc').onclick = e => { e.preventDefault(); openScripture(b.scriptureId); };
  $('rbBcCh').onclick = e => { e.preventDefault(); if (chId) openChapter(chId); };
  $('btnSaveRb').onclick = () => saveCurrentReadingBlock(true);
  $('btnDelRb').onclick = async () => {
    if (!confirm(`Delete Block §${b.blockNumber}?`)) return;
    cancelPendingAutoSave(); await api(`/api/reading-blocks/${encodeURIComponent(b.id)}`, { method: 'DELETE' });
    await refreshTree(); if (chId) openChapter(chId); toast('Block deleted');
  };
  const RB_TYPE_HINTS = {
    PROSE: 'Standard narrative paragraph.',
    HEADING: 'Section sub-heading inside the chapter.',
    DIALOGUE: 'Spoken conversation / Kathā dialogue card.',
    EMBEDDED_SHLOKA: 'Highlighted Sanskrit Shloka/Mantra box (use Embedded Sanskrit below).',
    PHALASHRUTI: 'Closing fruit / blessing callout box.',
    MORAL: 'Moral / key takeaway callout box.',
  };
  const syncRbTypeUi = () => {
    const t = $('rbType')?.value || 'PROSE';
    if ($('rbTypeHint')) $('rbTypeHint').textContent = RB_TYPE_HINTS[t] || '';
    if (t === 'EMBEDDED_SHLOKA' && $('rbAdvancedDetails')) $('rbAdvancedDetails').open = true;
  };
  syncRbTypeUi();
  if ($('rbType')) $('rbType').onchange = () => { syncRbTypeUi(); scheduleAutoSave(); };
  el.querySelectorAll('input:not([id^=aiFormHint_]), select, textarea').forEach(inp => inp.addEventListener('input', () => scheduleAutoSave()));
}

async function saveCurrentReadingBlock(showToast = false) {
  if (state.selection?.type !== 'reading_block' || !$('rbPrimary')) return;
  const targetId = state.selection.id, epochAtStart = state.editEpoch;
  return enqueueSave(async () => {
    if (state.selection?.type !== 'reading_block' || state.selection.id !== targetId || !$('rbPrimary')) return;
    const b = state.activeRecord;
    setSaveStatus('Saving...');
    try {
      const contentTranslations = { ne: $('rbNe').value.trim(), hi: $('rbHi').value.trim(), en: $('rbEn').value.trim() };
      const primaryText = $('rbPrimary').value.trim() || contentTranslations.ne || contentTranslations.en || contentTranslations.hi || '';
      const saved = await api('/api/reading-blocks', {
        method: 'POST', silent: !showToast,
        body: JSON.stringify({
          id: b.id, scriptureId: b.scriptureId, chapterNumber: b.chapterNumber || 1, blockNumber: b.blockNumber,
          blockType: $('rbType').value, primaryText, sanskritText: $('rbSanskrit')?.value || '', transliteration: $('rbTranslit')?.value || '',
          audioAssetUrl: $('rbAudio').value, contentTranslations,
          vedanticExplanation: { en: $('rbVedEn').value.trim(), ne: $('rbVedNe').value.trim(), hi: $('rbVedHi').value.trim() },
        }),
      });
      if (state.selection?.type === 'reading_block' && state.selection.id === targetId) {
        state.activeRecord = saved; if (state.editEpoch === epochAtStart) state.isDirty = false;
      }
      syncLocalTreeAfterSave('reading_block', saved);
      setSaveStatus('Saved locally');
      if (showToast) toast('Reading block saved', 'ok');
    } catch (err) { setSaveStatus('Save error'); toast(err.message, 'err'); }
  });
}

function openBulkStoryModal(ch, sc) {
  openModal(`Bulk Paste Story — ${ch.scriptureId} Ch ${ch.chapterNumber}`, `
    <div class="form-row-2" style="margin-bottom:8px">
      <label>Language<select id="bulkStoryLang"><option value="ne">Nepali</option><option value="hi">Hindi</option><option value="en">English</option></select></label>
      <label>Type<select id="bulkStoryType"><option value="PROSE">PROSE</option><option value="DIALOGUE">DIALOGUE</option><option value="MORAL">MORAL</option></select></label>
    </div>
    <textarea id="bulkStoryText" class="devanagari" rows="10" placeholder="Separate paragraphs with a blank line..."></textarea>
    <div style="display:flex;justify-content:flex-end;gap:8px;margin-top:12px">
      <button class="btn" onclick="closeModal()">Cancel</button>
      <button class="btn btn-primary" id="btnRunBulkStory">Create Blocks</button>
    </div>
  `);
  $('btnRunBulkStory').onclick = async () => {
    try {
      const res = await api('/api/reading-blocks/bulk-paste', {
        method: 'POST',
        body: JSON.stringify({ scriptureId: ch.scriptureId, chapterNumber: ch.chapterNumber, language: $('bulkStoryLang').value, blockType: $('bulkStoryType').value, rawText: $('bulkStoryText').value }),
      });
      closeModal(); await refreshTree(); await openChapter(ch.id); toast(`Created ${res.count} blocks`, 'ok');
    } catch (err) { toast(err.message, 'err'); }
  };
}

async function quickAddVidhiStep(scriptureId, chapterNumber) {
  try {
    const st = await api('/api/vidhi-steps', { method: 'POST', body: JSON.stringify({ scriptureId, chapterNumber, stepType: 'PUJA_STEP', titleTranslations: { en: 'New Step' }, instructionTranslations: { en: '...' } }) });
    await refreshTree(); await openVidhiStep(st.id); toast(`Created Step #${st.stepNumber}`, 'ok');
  } catch (err) { toast(err.message, 'err'); }
}

async function openVidhiStep(id) {
  await flushPendingSave(); cancelPendingAutoSave();
  const st = await api(`/api/vidhi-steps/${encodeURIComponent(id)}`);
  state.selection = { type: 'vidhi_step', id: st.id, scriptureId: st.scriptureId, chapterNumber: st.chapterNumber || 1 };
  state.activeRecord = st;
  recordNav({ tab: 'scriptures', type: 'vidhi_step', id: st.id });
  const chId = findChapterId(st.scriptureId, st.chapterNumber || 1);
  renderSidebar(); updateAiContext();

  $('emptyState').classList.add('hidden');
  const el = $('editorContent'); el.classList.remove('hidden');
  const tt = st.titleTranslations || {}, it = st.instructionTranslations || {}, mm = st.mantraMeaningTranslations || {}, vs = st.vedanticSymbolism || {};

  el.innerHTML = `
    <div class="card">
      <div class="editor-header">
        <div>
          <div class="editor-breadcrumb"><a href="#" id="stBcSc">${esc(st.scriptureId)}</a> › <a href="#" id="stBcCh">Chapter ${st.chapterNumber || 1}</a> › Step #${st.stepNumber}</div>
          <h2 class="editor-title">Vidhi Step #${st.stepNumber}</h2>
        </div>
        <div class="editor-actions">
          <button class="btn btn-sm btn-ok" id="btnSaveSt">${ico('save', 13)} Save</button>
          <button class="btn btn-sm btn-danger" id="btnDelSt">${ico('trash', 13)}</button>
        </div>
      </div>
      ${renderAiFormToolbar('vidhi_step', 'Enter ritual step or mantra (e.g. "Sankalpa") to auto-fill EN, NE, HI...')}
      <div class="form-grid" style="margin-bottom:12px">
        <label>Step Type
          <select id="stType">${['SAMAGRI', 'SANKALPA', 'PUJA_STEP', 'MANTRA', 'AARTI', 'VISARJANA'].map(t => `<option value="${t}" ${st.stepType === t ? 'selected' : ''}>${t}</option>`).join('')}</select>
          <span class="muted" id="stTypeHint" style="font-size:11px;display:block;margin-top:3px"></span>
        </label>
        <label>Audio URL<input type="text" id="stAudio" value="${esc(st.audioAssetUrl || '')}" /></label>
        <label>Mantra Sanskrit<textarea id="stMantra" class="devanagari" rows="2">${esc(st.mantraSanskrit || '')}</textarea></label>
        <label>Mantra Transliteration<textarea id="stMantraTranslit" rows="2">${esc(st.mantraTransliteration || '')}</textarea></label>
      </div>
      <div class="lang-card-grid">
        <div class="lang-col-card">
          <div class="lang-col-header"><span>English (EN)</span><span class="lang-badge ${tt.en ? 'ready' : ''}">EN</span></div>
          <label>Title<input type="text" id="stTitleEn" value="${esc(tt.en || '')}" /></label>
          <label>Instruction<textarea id="stInstEn" rows="3">${esc(it.en || '')}</textarea></label>
          <label>Mantra Meaning<textarea id="stMantraMeanEn" rows="2">${esc(mm.en || '')}</textarea></label>
          <label>Symbolism<textarea id="stSymEn" rows="2">${esc(vs.en || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>नेपाली (Nepali)</span><span class="lang-badge ${tt.ne ? 'ready' : ''}">NE</span></div>
          <label>शीर्षक<input type="text" id="stTitleNe" class="devanagari" value="${esc(tt.ne || '')}" /></label>
          <label>पूजा विधि निर्देश<textarea id="stInstNe" class="devanagari" rows="3">${esc(it.ne || '')}</textarea></label>
          <label>मन्त्र अर्थ<textarea id="stMantraMeanNe" class="devanagari" rows="2">${esc(mm.ne || '')}</textarea></label>
          <label>वेदान्त प्रतीक<textarea id="stSymNe" class="devanagari" rows="2">${esc(vs.ne || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>हिन्दी (Hindi)</span><span class="lang-badge ${tt.hi ? 'ready' : ''}">HI</span></div>
          <label>शीर्षक<input type="text" id="stTitleHi" class="devanagari" value="${esc(tt.hi || '')}" /></label>
          <label>पूजा विधि निर्देश<textarea id="stInstHi" class="devanagari" rows="3">${esc(it.hi || '')}</textarea></label>
          <label>मन्त्र अर्थ<textarea id="stMantraMeanHi" class="devanagari" rows="2">${esc(mm.hi || '')}</textarea></label>
          <label>वेदान्त प्रतीक<textarea id="stSymHi" class="devanagari" rows="2">${esc(vs.hi || '')}</textarea></label>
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
    cancelPendingAutoSave(); await api(`/api/vidhi-steps/${encodeURIComponent(st.id)}`, { method: 'DELETE' });
    await refreshTree(); if (chId) openChapter(chId); toast('Step deleted');
  };
  const ST_TYPE_META = {
    SAMAGRI: { hint: 'Preparation checklist of ritual items required.', en: 'Samagri (Preparation Items)', ne: 'पूजा सामग्री', hi: 'पूजा सामग्री' },
    SANKALPA: { hint: 'Sacred opening vow / intention before worship.', en: 'Sankalpa (Sacred Resolve)', ne: 'संकल्प', hi: 'संकल्प' },
    PUJA_STEP: { hint: 'Ordered worship action / offering step.', en: 'Puja Step', ne: 'पूजा विधि', hi: 'पूजा विधि' },
    MANTRA: { hint: 'Dedicated mantra recitation step.', en: 'Mantra Recitation', ne: 'मन्त्र जप', hi: 'मंत्र जप' },
    AARTI: { hint: 'Closing lamp offering & Aarti hymn.', en: 'Aarti', ne: 'आरती', hi: 'आरती' },
    VISARJANA: { hint: 'Concluding farewell, gratitude & Kshama Prarthana.', en: 'Visarjana (Closing)', ne: 'विसर्जन / क्षमा प्रार्थना', hi: 'विसर्जन / क्षमा प्रार्थना' },
  };
  let prevStType = st.stepType || 'PUJA_STEP';
  const syncStTypeUi = (updateTitles = false) => {
    const t = $('stType')?.value || 'PUJA_STEP';
    const meta = ST_TYPE_META[t] || ST_TYPE_META.PUJA_STEP;
    const prevMeta = ST_TYPE_META[prevStType] || {};
    if ($('stTypeHint')) $('stTypeHint').textContent = meta.hint;
    if (updateTitles) {
      const fillIfDefault = (id, prevVal, nextVal, genericRe) => {
        const inp = $(id);
        if (!inp || !nextVal) return;
        const cur = inp.value.trim();
        if (!cur || cur === prevVal || (genericRe && genericRe.test(cur)) || Object.values(ST_TYPE_META).some(m => cur === m.en || cur === m.ne || cur === m.hi)) {
          inp.value = nextVal;
          flashInput(inp);
        }
      };
      fillIfDefault('stTitleEn', prevMeta.en, meta.en, /^new step$/i);
      fillIfDefault('stTitleNe', prevMeta.ne, meta.ne);
      fillIfDefault('stTitleHi', prevMeta.hi, meta.hi);
    }
    prevStType = t;
  };
  syncStTypeUi(false);
  if ($('stType')) $('stType').onchange = () => { syncStTypeUi(true); scheduleAutoSave(); };
  el.querySelectorAll('input:not([id^=aiFormHint_]), select, textarea').forEach(inp => inp.addEventListener('input', () => scheduleAutoSave()));
}

async function saveCurrentVidhiStep(showToast = false) {
  if (state.selection?.type !== 'vidhi_step' || !$('stTitleEn')) return;
  const targetId = state.selection.id, epochAtStart = state.editEpoch;
  return enqueueSave(async () => {
    if (state.selection?.type !== 'vidhi_step' || state.selection.id !== targetId || !$('stTitleEn')) return;
    const st = state.activeRecord;
    setSaveStatus('Saving...');
    try {
      const saved = await api('/api/vidhi-steps', {
        method: 'POST', silent: !showToast,
        body: JSON.stringify({
          id: st.id, scriptureId: st.scriptureId, chapterNumber: st.chapterNumber || 1, stepNumber: st.stepNumber,
          stepType: $('stType').value, audioAssetUrl: $('stAudio').value,
          titleTranslations: { en: $('stTitleEn').value.trim(), ne: $('stTitleNe').value.trim(), hi: $('stTitleHi')?.value.trim() || '' },
          instructionTranslations: { en: $('stInstEn').value.trim(), ne: $('stInstNe').value.trim(), hi: $('stInstHi')?.value.trim() || '' },
          mantraSanskrit: $('stMantra').value, mantraTransliteration: $('stMantraTranslit')?.value || '',
          mantraMeaningTranslations: { en: $('stMantraMeanEn')?.value.trim() || '', ne: $('stMantraMeanNe')?.value.trim() || '', hi: $('stMantraMeanHi')?.value.trim() || '' },
          vedanticSymbolism: { en: $('stSymEn').value.trim(), ne: $('stSymNe')?.value.trim() || '', hi: $('stSymHi')?.value.trim() || '' },
        }),
      });
      if (state.selection?.type === 'vidhi_step' && state.selection.id === targetId) {
        state.activeRecord = saved; if (state.editEpoch === epochAtStart) state.isDirty = false;
      }
      syncLocalTreeAfterSave('vidhi_step', saved);
      setSaveStatus('Saved locally');
      if (showToast) toast('Vidhi step saved', 'ok');
    } catch (err) { setSaveStatus('Save error'); toast(err.message, 'err'); }
  });
}

// ---- Verse Writing Desk ----
async function quickAddVerse(scriptureId, chapterNumber) {
  try {
    const v = await api('/api/verses', { method: 'POST', body: JSON.stringify({ scriptureId, chapterNumber, sanskritVerse: 'ॐ ' }) });
    await refreshTree(); await openVerse(v.id); $('vSanskrit')?.focus(); toast(`Created Verse ${chapterNumber}.${v.verseNumber}`, 'ok');
  } catch (err) { toast(err.message, 'err'); }
}

function mergeWordsAcrossLangs(v) {
  const enWords = Array.isArray(v.wordBreakdown) ? v.wordBreakdown : (Array.isArray(v.translations?.en?.words) ? v.translations.en.words : []);
  const neWords = Array.isArray(v.translations?.ne?.words) ? v.translations.ne.words : [];
  const hiWords = Array.isArray(v.translations?.hi?.words) ? v.translations.hi.words : [];
  const maxLen = Math.max(enWords.length, neWords.length, hiWords.length);
  const merged = [];
  for (let i = 0; i < maxLen; i++) {
    const ew = enWords[i] || {}, nw = neWords[i] || {}, hw = hiWords[i] || {};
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
  const el = $('editorContent'); if (!el) return;
  el.querySelectorAll('[data-vtab]').forEach(x => x.classList.toggle('active', x.dataset.vtab === tab));
  const langGridWrap = $('vLangGridWrap'), langGrid = $('vLangGrid');
  const wordsPanel = el.querySelector('[data-vpanel="words"]'), extrasPanel = el.querySelector('[data-vpanel="extras"]');
  const topAi = el.querySelector('.ai-form-bar[data-aiform="verse"]');
  if (topAi) topAi.classList.toggle('hidden', tab !== 'all');
  if (['all', 'en', 'ne', 'hi'].includes(tab)) {
    langGridWrap?.classList.remove('hidden'); wordsPanel?.classList.add('hidden'); extrasPanel?.classList.add('hidden');
    if (langGrid) {
      langGrid.style.gridTemplateColumns = tab === 'all' ? '' : '1fr';
      langGrid.querySelectorAll('[data-lang-col]').forEach(col => col.classList.toggle('hidden', tab !== 'all' && col.dataset.langCol !== tab));
    }
  } else {
    langGridWrap?.classList.add('hidden');
    wordsPanel?.classList.toggle('hidden', tab !== 'words');
    extrasPanel?.classList.toggle('hidden', tab !== 'extras');
  }
  const tabAi = el.querySelector('[data-tab-ai]');
  if (tabAi) {
    tabAi.innerHTML = renderAiFormToolbar(
      `verse_${tab}`,
      tab === 'words'
        ? 'Optional hint for Sanskrit word-by-word padaccheda, grammar & EN/NE/HI meanings...'
        : `Instruction for ${tab === 'all' ? 'all verse fields' : tab === 'extras' ? 'verse extras' : `${tab.toUpperCase()} fields`}...`,
    );
    bindAiFormToolbar(`verse_${tab}`);
    const type = tab === 'words' ? 'verse_words' : `verse_${tab}`;
    const root = tabAi.querySelector('.ai-form-bar');
    root?.querySelectorAll('button').forEach(button => {
      if (button.id.includes('FromSource') || button.id.includes('OpenSource')) button.remove();
      else if (button.id.includes('Cancel')) return;
      else {
        const oldId = button.id;
        button.onclick = () => runFormAutoFillForActive({
          formType: type,
          overwrite: oldId.includes('FillAll') || oldId.includes('FillSave'),
          autoSave: oldId.includes('FillSave'),
          instruction: $(`aiFormHint_verse_${tab}`)?.value || '',
        });
      }
    });
    const input = tabAi.querySelector('input');
    input?.addEventListener('keydown', event => {
      if (event.key === 'Enter') {
        event.preventDefault();
        runFormAutoFillForActive({ formType: type, overwrite: false, instruction: input.value });
      }
    });
  }
}

async function openVerse(id) {
  await flushPendingSave(); cancelPendingAutoSave();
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
  renderSidebar(); updateAiContext();

  $('emptyState').classList.add('hidden');
  const el = $('editorContent'); el.classList.remove('hidden');
  const trEn = v.translations?.en || {}, trNe = v.translations?.ne || {}, trHi = v.translations?.hi || {};
  const mergedWords = mergeWordsAcrossLangs(v);
  const enReady = Boolean((v.asItIsMeaning || trEn.meaning || '').trim());
  const neReady = Boolean((trNe.meaning || '').trim());
  const hiReady = Boolean((trHi.meaning || '').trim());

  el.innerHTML = `
    <div class="card">
      <div class="editor-header">
        <div>
          <div class="editor-breadcrumb">
            <a href="#" id="vBcSc">${esc(v.scriptureId)}</a> › <a href="#" id="vBcCh">Chapter ${v.chapterNumber}</a> › Verse ${v.verseNumber}
            ${state.prefs.devMode ? `› <code class="mono">${esc(v.id)}</code>` : ''}
          </div>
          <h2 class="editor-title">${esc(v.reference || `${v.scriptureId} ${v.chapterNumber}.${v.verseNumber}`)}</h2>
        </div>
        <div class="editor-actions">
          <button class="btn btn-sm" id="btnPrevV" title="Alt+Left">${ico('arrow-left', 13)} Prev</button>
          <button class="btn btn-sm" id="btnNextV" title="Alt+Right">Next ${ico('arrow-right', 13)}</button>
          <button class="btn btn-sm dev-only" id="btnInspectVJson">${ico('code', 13)} JSON</button>
          <button class="btn btn-sm btn-ok" id="btnSaveV">${ico('save', 13)} Save</button>
          <button class="btn btn-sm btn-primary" id="btnSaveNextV">Save &amp; Next</button>
          <button class="btn btn-sm btn-danger" id="btnDelV">${ico('trash', 13)}</button>
        </div>
      </div>

      ${renderAiFormToolbar('verse', 'Optional instruction or paste raw shloka/meaning to auto-fill EN, NE, HI & Word-by-Word...')}

      <div class="form-grid">
        <label class="col-span-2">Sanskrit Shloka (Devanagari) *
          <textarea id="vSanskrit" class="devanagari" rows="3">${esc(v.sanskritVerse || '')}</textarea>
        </label>
        <label>Transliteration (IAST)<textarea id="vTranslit" rows="2">${esc(v.transliteration || '')}</textarea></label>
        <label>Anvaya (Prose Order)<textarea id="vAnvaya" class="devanagari" rows="2">${esc(v.anvaya || trEn.anvaya || '')}</textarea></label>
      </div>

      <div class="subtabs" id="verseSubtabs">
        <button class="subtab ${state.verseSubtab === 'all' ? 'active' : ''}" data-vtab="all">${ico('globe', 13)} Side-by-Side</button>
        <button class="subtab ${state.verseSubtab === 'en' ? 'active' : ''}" data-vtab="en">English ${enReady ? '✓' : ''}</button>
        <button class="subtab ${state.verseSubtab === 'ne' ? 'active' : ''}" data-vtab="ne">नेपाली ${neReady ? '✓' : ''}</button>
        <button class="subtab ${state.verseSubtab === 'hi' ? 'active' : ''}" data-vtab="hi">हिन्दी ${hiReady ? '✓' : ''}</button>
        <button class="subtab ${state.verseSubtab === 'words' ? 'active' : ''}" data-vtab="words">Words (${mergedWords.length})</button>
        <button class="subtab ${state.verseSubtab === 'extras' ? 'active' : ''}" data-vtab="extras">Extras</button>
      </div>

      <div id="vLangGridWrap">
        <div class="lang-card-grid" id="vLangGrid">
          <div class="lang-col-card" data-lang-col="en">
            <div class="lang-col-header"><span>English (EN)</span><span class="lang-badge ${enReady ? 'ready' : ''}">EN</span></div>
            <label>Direct Meaning<textarea id="vEnMeaning" rows="3">${esc(v.asItIsMeaning || trEn.meaning || '')}</textarea></label>
            <label>Vedantic Explanation<textarea id="vEnComm" rows="5">${esc(v.vedanticExplanation || trEn.commentary || '')}</textarea></label>
            <label>Contemplation<input type="text" id="vEnQ" value="${esc(v.contemplationQuestion || trEn.contemplation || '')}" /></label>
          </div>
          <div class="lang-col-card" data-lang-col="ne">
            <div class="lang-col-header"><span>नेपाली (Nepali)</span><span class="lang-badge ${neReady ? 'ready' : ''}">NE</span></div>
            <label>नेपाली अर्थ<textarea id="vNeMeaning" class="devanagari" rows="3">${esc(trNe.meaning || '')}</textarea></label>
            <label>वेदान्त व्याख्या<textarea id="vNeComm" class="devanagari" rows="5">${esc(trNe.commentary || '')}</textarea></label>
            <label>चिन्तन प्रश्न<input type="text" id="vNeQ" class="devanagari" value="${esc(trNe.contemplation || '')}" /></label>
            <label>नेपाली अन्वय<textarea id="vNeAnvaya" class="devanagari" rows="2">${esc(trNe.anvaya || v.anvaya || '')}</textarea></label>
          </div>
          <div class="lang-col-card" data-lang-col="hi">
            <div class="lang-col-header"><span>हिन्दी (Hindi)</span><span class="lang-badge ${hiReady ? 'ready' : ''}">HI</span></div>
            <label>हिन्दी अर्थ<textarea id="vHiMeaning" class="devanagari" rows="3">${esc(trHi.meaning || '')}</textarea></label>
            <label>वेदान्त व्याख्या<textarea id="vHiComm" class="devanagari" rows="5">${esc(trHi.commentary || '')}</textarea></label>
            <label>चिन्तन प्रश्न<input type="text" id="vHiQ" class="devanagari" value="${esc(trHi.contemplation || '')}" /></label>
            <label>हिन्दी अन्वय<textarea id="vHiAnvaya" class="devanagari" rows="2">${esc(trHi.anvaya || v.anvaya || '')}</textarea></label>
          </div>
        </div>
      </div>

      <div class="verse-tab-ai" data-tab-ai></div>

      <div class="vtab-panel hidden" data-vpanel="words">
        <div class="word-editor-intro">
          <div>
            <strong>Word-by-word breakdown</strong>
            <span>Match each Sanskrit token with its transliteration, grammar, and meanings.</span>
          </div>
          <div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap">
            <button type="button" class="btn btn-sm btn-ai solid" id="btnAiGenerateWords" title="Generate complete word-by-word padaccheda breakdown from the Sanskrit shloka">${ico('sparkles', 13)} AI Generate Words</button>
            <button type="button" class="btn btn-sm btn-primary" id="btnAddWordRow">${ico('plus', 13)} Add word</button>
          </div>
        </div>
        <div class="word-table-wrap">
          <table class="word-breakdown-table">
            <thead>
              <tr>
                <th class="word-col-index">#</th>
                <th>Sanskrit</th>
                <th>Transliteration · IAST</th>
                <th>Grammar Role</th>
                <th>English Meaning</th>
                <th>नेपाली अर्थ</th>
                <th>हिन्दी अर्थ</th>
                <th class="word-col-action" aria-label="Actions"></th>
              </tr>
            </thead>
            <tbody id="wordRowsList"></tbody>
          </table>
        </div>
      </div>

      <div class="vtab-panel hidden" data-vpanel="extras">
        <div class="form-grid">
          <label>Reference Label<input type="text" id="vRef" value="${esc(v.reference || '')}" /></label>
          <label>Key Concepts (comma-separated)<input type="text" id="vConcepts" value="${esc((v.keyConcepts || []).join(', '))}" /></label>
          <label>Audio URL<input type="text" id="vAudio" value="${esc(v.audioAssetUrl || '')}" /></label>
          <label class="check-inline" style="margin-top:20px"><input type="checkbox" id="vIsMaha" ${v.isMahavakya ? 'checked' : ''} /> Is Mahavakya</label>
          <label class="col-span-2">Mahavakya Text<input type="text" id="vMahaText" class="devanagari" value="${esc(v.mahavakyaText || '')}" /></label>
        </div>
      </div>
    </div>
  `;

  bindAiFormToolbar('verse');
  renderWordRows(mergedWords);
  switchVerseSubtab(state.verseSubtab);

  $('verseSubtabs').onclick = e => { const b = e.target.closest('[data-vtab]'); if (b) switchVerseSubtab(b.dataset.vtab); };
  $('btnAiGenerateWords').onclick = () => runFormAutoFillForActive({ formType: 'verse_words', overwrite: true, autoSave: false, instruction: $('aiFormHint_verse_words')?.value || '' });
  $('btnAddWordRow').onclick = () => appendWordRow({ sanskritWord: '', transliteration: '', grammaticalRole: '', directMeaning: '', directMeaningNe: '', directMeaningHi: '' });
  $('vBcSc').onclick = e => { e.preventDefault(); openScripture(v.scriptureId); };
  $('vBcCh').onclick = e => { e.preventDefault(); const chId = findChapterId(v.scriptureId, v.chapterNumber); if (chId) openChapter(chId); };
  $('btnPrevV').onclick = () => navigateAdjacentVerse(-1);
  $('btnNextV').onclick = () => navigateAdjacentVerse(1);
  $('btnSaveV').onclick = () => saveCurrentVerse(true);
  $('btnSaveNextV').onclick = () => saveAndNextVerse();
  if ($('btnInspectVJson')) $('btnInspectVJson').onclick = () => openModal(`Verse JSON — ${v.id}`, `<pre class="ai-script-code" style="max-height:68vh">${esc(JSON.stringify(v, null, 2))}</pre>`);
  $('btnDelV').onclick = async () => {
    if (!confirm(`Delete Verse ${v.chapterNumber}.${v.verseNumber}?`)) return;
    cancelPendingAutoSave();
    const chId = findChapterId(v.scriptureId, v.chapterNumber);
    await api(`/api/verses/${encodeURIComponent(v.id)}`, { method: 'DELETE' });
    await refreshTree(); if (chId) openChapter(chId); toast('Verse deleted');
  };
  el.querySelectorAll('input:not([id^=aiFormHint_]), textarea').forEach(inp => inp.addEventListener('input', () => scheduleAutoSave()));
}

function renderWordRows(words) {
  const list = $('wordRowsList'); if (!list) return;
  list.innerHTML = '';
  for (const w of words) appendWordRow(w);
}

function appendWordRow(w) {
  const row = document.createElement('tr');
  row.className = 'word-card word-row';
  row.dataset.grNe = w.grammaticalRoleNe || '';
  row.dataset.grHi = w.grammaticalRoleHi || '';
  row.innerHTML = `
    <td class="word-index-cell"><span class="word-index" aria-label="Word number"></span></td>
    <td><input type="text" class="devanagari w-sa" aria-label="Sanskrit" placeholder="संस्कृत शब्द" value="${esc(w.sanskritWord || '')}" /></td>
    <td><input type="text" class="w-tr" aria-label="Transliteration IAST" placeholder="e.g. pitāmahaḥ" value="${esc(w.transliteration || '')}" /></td>
    <td><input type="text" class="w-gr" aria-label="Grammar role" placeholder="e.g. noun, instrumental" value="${esc(w.grammaticalRole || '')}" /></td>
    <td><input type="text" class="w-mn" aria-label="English meaning" placeholder="Meaning in English" value="${esc(w.directMeaning || '')}" /></td>
    <td><input type="text" class="devanagari w-mn-ne" aria-label="Nepali meaning" placeholder="नेपालीमा अर्थ" value="${esc(w.directMeaningNe || '')}" /></td>
    <td><input type="text" class="devanagari w-mn-hi" aria-label="Hindi meaning" placeholder="हिन्दी में अर्थ" value="${esc(w.directMeaningHi || '')}" /></td>
    <td class="word-action-cell"><button type="button" class="btn btn-xs btn-ghost word-remove" title="Remove word" aria-label="Remove word">${ico('x', 13)}</button></td>
  `;
  row.querySelector('.word-remove').onclick = () => { row.remove(); updateWordIndexes(); scheduleAutoSave(); };
  row.querySelectorAll('input').forEach(i => i.addEventListener('input', () => scheduleAutoSave()));
  $('wordRowsList')?.appendChild(row);
  updateWordIndexes();
}

function updateWordIndexes() {
  const rows = document.querySelectorAll('#wordRowsList .word-row');
  rows.forEach((row, index) => {
    const marker = row.querySelector('.word-index');
    if (marker) marker.textContent = String(index + 1).padStart(2, '0');
  });
  const wc = document.querySelector('[data-vtab="words"]');
  if (wc) wc.textContent = `Words (${rows.length})`;
}

function readWordRowsMultilang() {
  const enRows = [], neRows = [], hiRows = [];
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
      if (directMeaningNe || sanskritWord) neRows.push({ sanskritWord, transliteration, grammaticalRole: grNe, directMeaning: directMeaningNe || directMeaning });
      if (directMeaningHi || sanskritWord) hiRows.push({ sanskritWord, transliteration, grammaticalRole: grHi, directMeaning: directMeaningHi || directMeaning });
    }
  });
  return { enRows, neRows, hiRows };
}

async function saveCurrentVerse(showToast = false) {
  if (state.selection?.type !== 'verse' || !$('vSanskrit')) return;
  const targetId = state.selection.id, epochAtStart = state.editEpoch;
  return enqueueSave(async () => {
    if (state.selection?.type !== 'verse' || state.selection.id !== targetId || !$('vSanskrit')) return;
    const v = state.activeRecord;
    setSaveStatus('Saving...');
    try {
      const enMeaning = $('vEnMeaning').value.trim(), enComm = $('vEnComm').value.trim(), enQ = $('vEnQ').value.trim(), enAnvaya = $('vAnvaya').value.trim();
      const neMeaning = $('vNeMeaning').value.trim(), neComm = $('vNeComm').value.trim(), neQ = $('vNeQ').value.trim(), neAnvaya = $('vNeAnvaya')?.value.trim() || '';
      const hiMeaning = $('vHiMeaning').value.trim(), hiComm = $('vHiComm').value.trim(), hiQ = $('vHiQ').value.trim(), hiAnvaya = $('vHiAnvaya')?.value.trim() || '';
      const { enRows, neRows, hiRows } = readWordRowsMultilang();

      const saved = await api('/api/verses', {
        method: 'POST', silent: !showToast,
        body: JSON.stringify({
          id: v.id, scriptureId: v.scriptureId, chapterNumber: v.chapterNumber, verseNumber: v.verseNumber,
          reference: $('vRef').value, sanskritVerse: $('vSanskrit').value, transliteration: $('vTranslit').value, anvaya: enAnvaya,
          wordBreakdown: enRows, asItIsMeaning: enMeaning, vedanticExplanation: enComm, contemplationQuestion: enQ,
          keyConcepts: $('vConcepts').value, audioAssetUrl: $('vAudio').value, isMahavakya: $('vIsMaha').checked, mahavakyaText: $('vMahaText').value,
          translations: {
            en: { ...(v.translations?.en || {}), meaning: enMeaning, commentary: enComm, contemplation: enQ, anvaya: enAnvaya, words: enRows, reviewStatus: 'reviewed' },
            ne: { ...(v.translations?.ne || {}), meaning: neMeaning, commentary: neComm, contemplation: neQ, anvaya: neAnvaya, words: neRows, reviewStatus: 'reviewed' },
            hi: { ...(v.translations?.hi || {}), meaning: hiMeaning, commentary: hiComm, contemplation: hiQ, anvaya: hiAnvaya, words: hiRows, reviewStatus: 'reviewed' },
          },
        }),
      });
      if (state.selection?.type === 'verse' && state.selection.id === targetId) {
        state.activeRecord = saved; if (state.editEpoch === epochAtStart) state.isDirty = false;
      }
      syncLocalTreeAfterSave('verse', saved);
      setSaveStatus(state.isDirty ? 'Unsaved changes...' : 'Saved locally');
      if (showToast) toast('Verse saved!', 'ok');
    } catch (err) { setSaveStatus('Save error'); toast(err.message, 'err'); }
  });
}

function getChapterVersesList(scriptureId, chapterNumber) {
  for (const cat of state.tree?.categories || []) {
    for (const sc of cat.scriptures) {
      if (sc.id === scriptureId) return sc.chapters.find(c => c.chapterNumber === chapterNumber)?.verses || [];
    }
  }
  return [];
}
function findChapterId(scriptureId, chapterNumber) {
  for (const cat of state.tree?.categories || []) {
    for (const sc of cat.scriptures) {
      if (sc.id === scriptureId) return sc.chapters.find(c => c.chapterNumber === chapterNumber)?.id || null;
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
  if (list[idx + 1]) await openVerse(list[idx + 1].id);
  else await quickAddVerse(state.selection.scriptureId, state.selection.chapterNumber);
}

// ---- Auto-Save Queue & Flush ----
function enqueueSave(fn) {
  const run = () => Promise.resolve().then(fn);
  state.saveQueue = (state.saveQueue || Promise.resolve()).then(run, run);
  return state.saveQueue;
}
function cancelPendingAutoSave() {
  clearTimeout(state.autoSaveTimer); state.autoSaveTimer = null; state.isDirty = false; state.editEpoch++;
}
async function flushPendingSave() {
  if (state.autoSaveTimer) {
    clearTimeout(state.autoSaveTimer); state.autoSaveTimer = null;
    if (state.isDirty && state.prefs.autoSave !== false) await triggerActiveSave(false);
  } else if (state.isDirty && state.prefs.autoSave !== false) {
    await triggerActiveSave(false);
  }
  if (state.saveQueue) await state.saveQueue.catch(() => {});
}
function flushPendingSaveKeepalive() {
  clearTimeout(state.autoSaveTimer); state.autoSaveTimer = null;
  if (!state.isDirty || state.prefs.autoSave === false) return;
  try {
    if (state.selection?.type === 'chapter' && $('chEn')) {
      fetch('/api/chapters', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(buildChapterPayloadFromDom(state.selection)), keepalive: true });
      state.isDirty = false;
    }
  } catch {}
}
function scheduleAutoSave() {
  state.isDirty = true; state.editEpoch++;
  if (state.prefs.autoSave === false) { setSaveStatus('Unsaved changes (Ctrl+S)'); return; }
  setSaveStatus('Unsaved changes...');
  clearTimeout(state.autoSaveTimer);
  state.autoSaveTimer = setTimeout(() => { state.autoSaveTimer = null; triggerActiveSave(false); }, Math.max(300, Number(state.prefs.autoSaveDelayMs) || 650));
}
async function triggerActiveSave(showToast = true) {
  clearTimeout(state.autoSaveTimer); state.autoSaveTimer = null;
  if (state.selection?.type === 'scripture') return saveCurrentScripture(showToast);
  if (state.selection?.type === 'chapter') return saveCurrentChapter(showToast);
  if (state.selection?.type === 'verse') return saveCurrentVerse(showToast);
  if (state.selection?.type === 'reading_block') return saveCurrentReadingBlock(showToast);
  if (state.selection?.type === 'vidhi_step') return saveCurrentVidhiStep(showToast);
  if (state.selection?.type === 'generic' && typeof state.activeGenericSaveFn === 'function') {
    return state.activeGenericSaveFn(showToast);
  }
}

// ---- AI Form Auto-Fill Pipeline ----
function collectActiveFormValues(formType) {
  if (formType === 'category') return { realm: $('catRealm')?.value, titleEnglish: $('catTitleEn')?.value, titleSanskrit: $('catTitleSa')?.value, titleNepali: $('catTitleNe')?.value, titleHindi: $('catTitleHi')?.value, streamEnglish: $('catStream')?.value, descriptionEnglish: $('catDesc')?.value };
  if (formType === 'scripture') return { id: state.selection?.id, titleEnglish: $('scEn')?.value, titleSanskrit: $('scSa')?.value, titleNepali: $('scTitleNe')?.value, titleHindi: $('scTitleHi')?.value, realm: $('scRealm')?.value, category: $('scCat')?.value, contentEngine: $('scEngine')?.value, authenticityTier: $('scTier')?.value, regionOrigin: $('scRegion')?.value, primaryLanguage: $('scPrimaryLang')?.value, authorEnglish: $('scAuthor')?.value, originEnglish: $('scOrigin')?.value, centralThemeEnglish: $('scTheme')?.value, summaryEnglish: $('scSummary')?.value, summaryNepali: $('scSummaryNe')?.value, summaryHindi: $('scSummaryHi')?.value };
  if (formType === 'chapter') return { scriptureId: state.selection?.scriptureId, chapterNumber: state.selection?.chapterNumber, titleEnglish: $('chEn')?.value, titleSanskrit: $('chSa')?.value, titleNepali: $('chTitleNe')?.value, titleHindi: $('chTitleHi')?.value, summaryEnglish: $('chSummary')?.value, summaryNepali: $('chSummaryNe')?.value, summaryHindi: $('chSummaryHi')?.value, vedanticReflectionEnglish: $('chVedEn')?.value, vedanticReflectionNepali: $('chVedNe')?.value, vedanticReflectionHindi: $('chVedHi')?.value };
  if (formType.startsWith('verse')) {
    const all = { scriptureId: state.selection?.scriptureId, chapterNumber: state.selection?.chapterNumber, verseNumber: state.activeRecord?.verseNumber, reference: $('vRef')?.value, sanskritVerse: $('vSanskrit')?.value, transliteration: $('vTranslit')?.value, anvayaEnglish: $('vAnvaya')?.value, englishMeaning: $('vEnMeaning')?.value, englishCommentary: $('vEnComm')?.value, englishContemplation: $('vEnQ')?.value, nepaliMeaning: $('vNeMeaning')?.value, nepaliCommentary: $('vNeComm')?.value, nepaliContemplation: $('vNeQ')?.value, anvayaNepali: $('vNeAnvaya')?.value, hindiMeaning: $('vHiMeaning')?.value, hindiCommentary: $('vHiComm')?.value, hindiContemplation: $('vHiQ')?.value, anvayaHindi: $('vHiAnvaya')?.value, keyConcepts: $('vConcepts')?.value, audioAssetUrl: $('vAudio')?.value, isMahavakya: $('vIsMaha')?.checked, mahavakyaText: $('vMahaText')?.value, wordBreakdown: collectWordBreakdownForAi() };
    if (formType === 'verse') return { ...all, targetTab: 'all' };
    if (formType === 'verse_words') return { ...all, targetTab: 'words' };
    const lang = formType.slice(6);
    if (lang === 'en') return { ...all, targetTab: 'en' };
    if (lang === 'ne') return { ...all, targetTab: 'ne' };
    if (lang === 'hi') return { ...all, targetTab: 'hi' };
    if (lang === 'extras') return { ...all, targetTab: 'extras' };
    return { ...all, targetTab: 'all' };
  }
  if (formType === 'reading_block') return { scriptureId: state.selection?.scriptureId, chapterNumber: state.selection?.chapterNumber, blockType: $('rbType')?.value, primaryText: $('rbPrimary')?.value, sanskritText: $('rbSanskrit')?.value, textNepali: $('rbNe')?.value, textHindi: $('rbHi')?.value, textEnglish: $('rbEn')?.value, vedanticEnglish: $('rbVedEn')?.value, vedanticNepali: $('rbVedNe')?.value, vedanticHindi: $('rbVedHi')?.value };
  if (formType === 'vidhi_step') return { stepType: $('stType')?.value, mantraSanskrit: $('stMantra')?.value, titleEnglish: $('stTitleEn')?.value, titleNepali: $('stTitleNe')?.value, titleHindi: $('stTitleHi')?.value, instructionEnglish: $('stInstEn')?.value, instructionNepali: $('stInstNe')?.value, instructionHindi: $('stInstHi')?.value };
  const out = {};
  document.querySelectorAll('[data-gkey]').forEach(el => { out[el.dataset.gkey] = el.value; });
  if (formType === 'calendar_events' && state.activeCalPicker) {
    Object.assign(out, state.activeCalPicker.read());
  }
  return out;
}

function collectWordBreakdownForAi() {
  return [...document.querySelectorAll('#wordRowsList .word-row')].map(row => ({
    sanskritWord: row.querySelector('.w-sa')?.value || '',
    transliteration: row.querySelector('.w-tr')?.value || '',
    grammaticalRole: row.querySelector('.w-gr')?.value || '',
    directMeaning: row.querySelector('.w-mn')?.value || '',
    grammaticalRoleNe: row.dataset.grNe || '',
    directMeaningNe: row.querySelector('.w-mn-ne')?.value || '',
    grammaticalRoleHi: row.dataset.grHi || '',
    directMeaningHi: row.querySelector('.w-mn-hi')?.value || '',
  }));
}

function applyWordBreakdownToRows(rawWords, overwrite = false) {
  const incoming = Array.isArray(rawWords)
    ? rawWords.filter(w => w && (String(w.sanskritWord || '').trim() || String(w.directMeaning || '').trim() || String(w.directMeaningNe || '').trim() || String(w.directMeaningHi || '').trim()))
    : [];
  if (!incoming.length) return;
  const existing = collectWordBreakdownForAi();
  const hasNonEmptyExisting = existing.some(w => (w.sanskritWord || '').trim() || (w.directMeaning || '').trim() || (w.directMeaningNe || '').trim() || (w.directMeaningHi || '').trim());
  if (overwrite || !hasNonEmptyExisting) {
    renderWordRows(incoming);
    return;
  }
  const merged = existing.map((cur, idx) => {
    const match = incoming.find(w => (w.sanskritWord || '').trim() && (w.sanskritWord || '').trim() === (cur.sanskritWord || '').trim()) || incoming[idx];
    if (!match) return cur;
    return {
      sanskritWord: (cur.sanskritWord || '').trim() || match.sanskritWord || '',
      transliteration: (cur.transliteration || '').trim() || match.transliteration || '',
      grammaticalRole: (cur.grammaticalRole || '').trim() || match.grammaticalRole || '',
      directMeaning: (cur.directMeaning || '').trim() || match.directMeaning || '',
      grammaticalRoleNe: (cur.grammaticalRoleNe || '').trim() || match.grammaticalRoleNe || '',
      directMeaningNe: (cur.directMeaningNe || '').trim() || match.directMeaningNe || '',
      grammaticalRoleHi: (cur.grammaticalRoleHi || '').trim() || match.grammaticalRoleHi || '',
      directMeaningHi: (cur.directMeaningHi || '').trim() || match.directMeaningHi || '',
    };
  });
  for (let i = existing.length; i < incoming.length; i++) merged.push(incoming[i]);
  renderWordRows(merged);
}

function applyVerseTabAiData(tab, data, overwrite = false) {
  if (!data) return;
  const fields = tab === 'words'
    ? []
    : tab === 'en'
      ? [['vEnMeaning', data.englishMeaning], ['vEnComm', data.englishCommentary], ['vEnQ', data.englishContemplation], ['vAnvaya', data.anvayaEnglish]]
      : tab === 'ne'
        ? [['vNeMeaning', data.nepaliMeaning], ['vNeComm', data.nepaliCommentary], ['vNeQ', data.nepaliContemplation], ['vNeAnvaya', data.anvayaNepali]]
        : tab === 'hi'
          ? [['vHiMeaning', data.hindiMeaning], ['vHiComm', data.hindiCommentary], ['vHiQ', data.hindiContemplation], ['vHiAnvaya', data.anvayaHindi]]
          : tab === 'extras'
            ? [['vRef', data.reference], ['vConcepts', Array.isArray(data.keyConcepts) ? data.keyConcepts.join(', ') : data.keyConcepts], ['vMahaText', data.mahavakyaText]]
            : [['vTranslit', data.transliteration], ['vAnvaya', data.anvayaEnglish], ['vEnMeaning', data.englishMeaning], ['vEnComm', data.englishCommentary], ['vEnQ', data.englishContemplation], ['vNeMeaning', data.nepaliMeaning], ['vNeComm', data.nepaliCommentary], ['vNeQ', data.nepaliContemplation], ['vNeAnvaya', data.anvayaNepali], ['vHiMeaning', data.hindiMeaning], ['vHiComm', data.hindiCommentary], ['vHiQ', data.hindiContemplation], ['vHiAnvaya', data.anvayaHindi]];
  for (const [id, value] of fields) setFieldVal(id, value, overwrite);
  const wordsData = Array.isArray(data.wordBreakdown) ? data.wordBreakdown : (Array.isArray(data.words) ? data.words : []);
  if ((tab === 'words' || tab === 'all') && wordsData.length) {
    applyWordBreakdownToRows(wordsData, overwrite);
  }
}

function applyAutoFillDataToForm(formType, d, overwrite = true) {
  if (!d) return;
  if (formType === 'category') {
    setFieldVal('catTitleEn', d.titleEnglish, overwrite); setFieldVal('catTitleSa', d.titleSanskrit, overwrite);
    setFieldVal('catTitleNe', d.titleNepali, overwrite); setFieldVal('catTitleHi', d.titleHindi, overwrite);
    setFieldVal('catStream', d.streamEnglish, overwrite); setFieldVal('catStreamNe', d.streamNepali, overwrite); setFieldVal('catStreamHi', d.streamHindi, overwrite);
    setFieldVal('catDesc', d.descriptionEnglish, overwrite); setFieldVal('catDescNe', d.descriptionNepali, overwrite); setFieldVal('catDescHi', d.descriptionHindi, overwrite);
  } else if (formType === 'scripture') {
    setFieldVal('scEn', d.titleEnglish, overwrite); setFieldVal('scSa', d.titleSanskrit, overwrite);
    setFieldVal('scTitleNe', d.titleNepali, overwrite); setFieldVal('scTitleHi', d.titleHindi, overwrite);
    setFieldVal('scAuthor', d.authorEnglish, overwrite); setFieldVal('scAuthorNe', d.authorNepali, overwrite); setFieldVal('scAuthorHi', d.authorHindi, overwrite);
    setFieldVal('scOrigin', d.originEnglish, overwrite); setFieldVal('scOriginNe', d.originNepali, overwrite); setFieldVal('scOriginHi', d.originHindi, overwrite);
    setFieldVal('scTheme', d.centralThemeEnglish, overwrite); setFieldVal('scThemeNe', d.centralThemeNepali, overwrite); setFieldVal('scThemeHi', d.centralThemeHindi, overwrite);
    setFieldVal('scSummary', d.summaryEnglish, overwrite); setFieldVal('scSummaryNe', d.summaryNepali, overwrite); setFieldVal('scSummaryHi', d.summaryHindi, overwrite);
  } else if (formType === 'chapter') {
    setFieldVal('chEn', d.titleEnglish, overwrite); setFieldVal('chSa', d.titleSanskrit, overwrite);
    setFieldVal('chTitleNe', d.titleNepali, overwrite); setFieldVal('chTitleHi', d.titleHindi, overwrite);
    setFieldVal('chSummary', d.summaryEnglish, overwrite); setFieldVal('chSummaryNe', d.summaryNepali, overwrite); setFieldVal('chSummaryHi', d.summaryHindi, overwrite);
    setFieldVal('chVedEn', d.vedanticReflectionEnglish, overwrite); setFieldVal('chVedNe', d.vedanticReflectionNepali, overwrite); setFieldVal('chVedHi', d.vedanticReflectionHindi, overwrite);
  } else if (formType.startsWith('verse')) {
    const targetTab = formType === 'verse' ? 'all' : formType.slice(6);
    const wants = (...tabs) => tabs.includes(targetTab);
    if (wants('all', 'extras')) setFieldVal('vRef', d.reference, overwrite);
    if (wants('all')) { setFieldVal('vSanskrit', d.sanskritVerse, overwrite); setFieldVal('vTranslit', d.transliteration, overwrite); }
    if (wants('all', 'en')) { setFieldVal('vAnvaya', d.anvayaEnglish, overwrite); setFieldVal('vEnMeaning', d.englishMeaning, overwrite); setFieldVal('vEnComm', d.englishCommentary, overwrite); setFieldVal('vEnQ', d.englishContemplation, overwrite); }
    if (wants('all', 'ne')) { setFieldVal('vNeMeaning', d.nepaliMeaning, overwrite); setFieldVal('vNeComm', d.nepaliCommentary, overwrite); setFieldVal('vNeQ', d.nepaliContemplation, overwrite); setFieldVal('vNeAnvaya', d.anvayaNepali, overwrite); }
    if (wants('all', 'hi')) { setFieldVal('vHiMeaning', d.hindiMeaning, overwrite); setFieldVal('vHiComm', d.hindiCommentary, overwrite); setFieldVal('vHiQ', d.hindiContemplation, overwrite); setFieldVal('vHiAnvaya', d.anvayaHindi, overwrite); }
    if (wants('all', 'extras')) {
      setFieldVal('vConcepts', Array.isArray(d.keyConcepts) ? d.keyConcepts.join(', ') : d.keyConcepts, overwrite);
      setFieldVal('vMahaText', d.mahavakyaText, overwrite);
      const maha = $('vIsMaha'); if (maha && d.isMahavakya !== undefined && (overwrite || !maha.checked)) maha.checked = Boolean(d.isMahavakya);
    }
    const wordsData = Array.isArray(d.wordBreakdown) ? d.wordBreakdown : (Array.isArray(d.words) ? d.words : []);
    if (wants('all', 'words') && wordsData.length) {
      applyWordBreakdownToRows(wordsData, overwrite);
    }
  } else if (formType === 'reading_block') {
    setFieldVal('rbPrimary', d.primaryText, overwrite); setFieldVal('rbSanskrit', d.sanskritText, overwrite); setFieldVal('rbTranslit', d.transliteration, overwrite);
    setFieldVal('rbNe', d.textNepali, overwrite); setFieldVal('rbHi', d.textHindi, overwrite); setFieldVal('rbEn', d.textEnglish, overwrite);
    setFieldVal('rbVedEn', d.vedanticEnglish, overwrite); setFieldVal('rbVedNe', d.vedanticNepali, overwrite); setFieldVal('rbVedHi', d.vedanticHindi, overwrite);
  } else if (formType === 'vidhi_step') {
    setFieldVal('stMantra', d.mantraSanskrit, overwrite); setFieldVal('stMantraTranslit', d.mantraTransliteration, overwrite);
    setFieldVal('stTitleEn', d.titleEnglish, overwrite); setFieldVal('stTitleNe', d.titleNepali, overwrite); setFieldVal('stTitleHi', d.titleHindi, overwrite);
    setFieldVal('stInstEn', d.instructionEnglish, overwrite); setFieldVal('stInstNe', d.instructionNepali, overwrite); setFieldVal('stInstHi', d.instructionHindi, overwrite);
    setFieldVal('stMantraMeanEn', d.mantraMeaningEnglish, overwrite); setFieldVal('stMantraMeanNe', d.mantraMeaningNepali, overwrite); setFieldVal('stMantraMeanHi', d.mantraMeaningHindi, overwrite);
    setFieldVal('stSymEn', d.symbolismEnglish, overwrite); setFieldVal('stSymNe', d.symbolismNepali, overwrite); setFieldVal('stSymHi', d.symbolismHindi, overwrite);
  } else {
    document.querySelectorAll('[data-gkey]').forEach(inp => {
      const k = inp.dataset.gkey;
      if (d[k] !== undefined && d[k] !== null) {
        const val = String(d[k]).trim();
        if (val && (overwrite || !String(inp.value || '').trim())) { inp.value = val; flashInput(inp); }
      }
    });
    if (formType === 'calendar_events') {
      if (Array.isArray(d.recommendedScriptureIds)) {
        const set = new Set(d.recommendedScriptureIds);
        document.querySelectorAll('.cal-sc-check').forEach(cb => { cb.checked = set.has(cb.value); });
      }
      if (d.isMajor !== undefined && $('calIsMajor')) {
        $('calIsMajor').checked = Boolean(d.isMajor);
      }
      if (state.activeCalPicker && typeof state.activeCalPicker.apply === 'function') {
        state.activeCalPicker.apply(d);
      }
    }
  }
}

async function runFormAutoFillForActive({ formType, overwrite = false, autoSave = false, instruction = '' } = {}) {
  const fType = formType || (state.selection?.type === 'generic' ? state.selection.collection : state.selection?.type);
  if (!fType || !['category', 'scripture', 'chapter', 'verse', 'verse_all', 'verse_en', 'verse_ne', 'verse_hi', 'verse_words', 'verse_extras', 'reading_block', 'vidhi_step', 'dictionary', 'concepts', 'faqs', 'canon', 'calendar_events'].includes(fType)) {
    return toast('Open an editing form first.', 'err');
  }
  if (fType === 'verse_words' && !$('vSanskrit')?.value.trim()) {
    return toast('Enter the Sanskrit Shloka first to generate word-by-word breakdown.', 'err');
  }
  const verseTab = fType.startsWith('verse_') ? fType.slice(6) : null;
  const btns = [$(`btnAiFillEmpty_${fType}`), $(`btnAiFillAll_${fType}`), $(`btnAiFillSave_${fType}`), $('btnAiAutoFillActive'), fType === 'verse_words' ? $('btnAiGenerateWords') : null].filter(Boolean);
  const cancelBtn = $(`btnAiCancel_${fType}`);
  const ctrl = beginAiAbort();
  btns.forEach(b => { b.disabled = true; });
  if (cancelBtn) {
    cancelBtn.classList.remove('hidden');
    cancelBtn.onclick = () => cancelActiveAiRequest();
  }
  setSaveStatus('AI auto-filling...');
  try {
    const res = await api('/api/ai/autofill-form', {
      method: 'POST',
      signal: ctrl.signal,
      activityLabel: `AI auto-filling ${fType}...`,
      body: JSON.stringify({
        formType: fType,
        currentFormValues: collectActiveFormValues(fType),
        selection: state.selection || {},
        useContext: state.aiUseContext,
        instruction: instruction || $(`aiFormHint_${fType}`)?.value.trim() || '',
      }),
    });
    if (verseTab) applyVerseTabAiData(verseTab, res.formData, overwrite);
    else applyAutoFillDataToForm(fType, res.formData, overwrite);
    if (autoSave) { await triggerActiveSave(true); }
    else { scheduleAutoSave(); toast(res.reply || `Auto-filled ${fType}!`, 'ok'); }
  } catch (err) {
    if (err?.isAbort) { setSaveStatus('Cancelled'); toast('AI processing cancelled.'); }
    else { setSaveStatus('AI error'); toast(err.message, 'err'); }
  } finally {
    endAiAbort(ctrl);
    cancelBtn?.classList.add('hidden');
    btns.forEach(b => { b.disabled = false; });
  }
}

// ---- Bulk Paste & CSV ----
function openBulkPasteModal(ch) {
  openModal(`Bulk Paste Shlokas — ${ch.scriptureId} Ch ${ch.chapterNumber}`, `
    <p class="muted" style="margin-top:0">Paste Sanskrit shlokas separated by a blank line or verse numbers (॥१॥).</p>
    <textarea id="bulkRawText" class="devanagari" rows="11" placeholder="ॐ ईशा वास्यमिदं सर्वम्..."></textarea>
    <div style="display:flex;justify-content:flex-end;gap:8px;margin-top:12px">
      <button class="btn" onclick="closeModal()">Cancel</button>
      <button class="btn btn-primary" id="btnRunBulkPaste">Import Shlokas</button>
    </div>
  `);
  $('btnRunBulkPaste').onclick = async () => {
    try {
      const res = await api('/api/verses/bulk-paste', { method: 'POST', body: JSON.stringify({ scriptureId: ch.scriptureId, chapterNumber: ch.chapterNumber, rawText: $('bulkRawText').value }) });
      closeModal(); await refreshTree(); await openChapter(ch.id); toast(`Imported ${res.count} shlokas`, 'ok');
    } catch (err) { toast(err.message, 'err'); }
  };
}

function openCsvImportModal(scriptureId) {
  openModal(`Import CSV into ${scriptureId}`, `
    <p class="muted" style="margin-top:0">Choose an exported CSV file to import or update verses.</p>
    <input type="file" id="csvFileInp" accept=".csv" />
    <div style="display:flex;justify-content:flex-end;gap:8px;margin-top:14px">
      <button class="btn" onclick="closeModal()">Cancel</button>
      <button class="btn btn-primary" id="btnRunCsvImport">Import CSV</button>
    </div>
  `);
  $('btnRunCsvImport').onclick = async () => {
    const file = $('csvFileInp').files?.[0];
    if (!file) return toast('Choose a CSV file first.', 'err');
    try {
      const res = await api('/api/csv/import', { method: 'POST', body: JSON.stringify({ scriptureId, csvText: await file.text() }) });
      closeModal(); await refreshTree(); await openScripture(scriptureId); toast(`Imported ${res.imported} verses`, 'ok');
    } catch (err) { toast(err.message, 'err'); }
  };
}

// ---- Knowledge Hub & Calendar ----
async function loadGenericList(collection) {
  const epoch = state.navEpoch;
  const reqs = [api(`/api/collection/${collection}`)];
  if (collection === 'concepts' && !state.conceptAssetFiles) {
    reqs.push(api('/api/assets?folder=concepts').catch(() => ({ files: [] })));
  }
  const [{ items }, conceptAssets] = await Promise.all(reqs);
  const assetList = conceptAssets?.assets || conceptAssets?.files;
  if (Array.isArray(assetList)) {
    state.conceptAssetFiles = new Set(assetList.map(f => String(f.filename || f.name || '').toLowerCase()));
  }
  const expectedTab = KNOWLEDGE_COLLECTIONS.includes(collection) ? 'knowledge' : collection;
  if (epoch !== state.navEpoch || state.tab !== expectedTab) return;
  if (expectedTab === 'knowledge' && state.knowledgeCollection !== collection) return;
  state.genericItems = items;
  renderGenericSidebar();
}

function renderGenericSidebar() {
  const col = state.tab === 'knowledge' ? state.knowledgeCollection : state.tab;
  const isKnowledge = KNOWLEDGE_COLLECTIONS.includes(col);
  if ($('sidebarTitle')) $('sidebarTitle').textContent = isKnowledge ? 'Knowledge Base' : 'Calendar';
  if ($('treeFilter')) $('treeFilter').placeholder = isKnowledge ? 'Filter terms, concepts, FAQs...' : 'Filter occasions...';
  $('sidebarTools')?.classList.add('hidden');
  $('scriptureTreeBtns')?.classList.add('hidden');

  const filter = ($('treeFilter')?.value || '').trim().toLowerCase();
  const rows = state.genericItems.filter(it => !filter || JSON.stringify(it).toLowerCase().includes(filter));
  const labelOf = it => {
    if (it.sanskritWord) return `${it.sanskritWord} (${it.transliteration || ''})`;
    if (col === 'concepts') return state.langView === 'ne' && it.translations?.ne?.title ? it.translations.ne.title : state.langView === 'hi' && it.translations?.hi?.title ? it.translations.hi.title : `${it.titleEnglish || ''}${it.titleSanskrit ? ` · ${it.titleSanskrit}` : ''}`;
    if (col === 'faqs') return state.langView === 'ne' && it.questionNepali ? it.questionNepali : state.langView === 'hi' && it.questionHindi ? it.questionHindi : it.questionEnglish || '';
    if (col === 'calendar_events') return state.langView === 'ne' && it.titleNe ? it.titleNe : state.langView === 'hi' && it.titleHi ? it.titleHi : it.titleEn || it.id || '';
    return `${it.number}. ${it.nameEnglish}${it.nameSanskrit ? ` (${it.nameSanskrit})` : ''}`;
  };

  $('sidebarBody').innerHTML = `
    <div style="padding:4px 2px 8px;display:flex;flex-direction:column;gap:6px">
      ${isKnowledge ? `
        <div class="seg-bar" style="width:100%">
          <button type="button" class="seg-btn ${col === 'dictionary' ? 'active' : ''}" data-kn-col="dictionary" style="flex:1;justify-content:center;padding:4px">Dict</button>
          <button type="button" class="seg-btn ${col === 'concepts' ? 'active' : ''}" data-kn-col="concepts" style="flex:1;justify-content:center;padding:4px">Concepts</button>
          <button type="button" class="seg-btn ${col === 'faqs' ? 'active' : ''}" data-kn-col="faqs" style="flex:1;justify-content:center;padding:4px">FAQs</button>
          <button type="button" class="seg-btn ${col === 'canon' ? 'active' : ''}" data-kn-col="canon" style="flex:1;justify-content:center;padding:4px">Canon</button>
        </div>
      ` : ''}
      <div style="display:flex;gap:5px">
        <button class="btn btn-sm btn-primary" style="flex:1" id="btnNewGeneric">+ New ${col === 'calendar_events' ? 'Event' : col === 'concepts' ? 'Concept' : col === 'faqs' ? 'FAQ' : col === 'dictionary' ? 'Word' : 'Canon'}</button>
        <span class="tree-badge" title="Total items in ${col}" style="align-self:center">${rows.length}</span>
      </div>
      <button class="btn btn-sm btn-ai btn-block" id="btnAiGenGeneric">${ico('sparkles', 13)} AI Bulk &amp; Batch ${col === 'calendar_events' ? 'Events' : col === 'concepts' ? 'Concepts' : col === 'faqs' ? 'FAQs' : col === 'dictionary' ? 'Words' : 'Canon'}</button>
      ${isKnowledge ? `<button class="btn btn-sm btn-block" id="btnKnowledgeOverview">All ${col === 'dictionary' ? 'Words' : col === 'concepts' ? 'Concepts' : col === 'faqs' ? 'FAQs' : '108 Canon'} Overview</button>` : ''}
      ${col === 'calendar_events' ? `<button class="btn btn-sm btn-block" id="btnCalendarTableView">All Events Table</button>` : ''}
    </div>
    ${rows.map(it => {
      const hasEn = Boolean(it.literalMeaning || it.translations?.en?.literalMeaning || it.coreDefinition || it.questionEnglish || it.briefTheme || it.titleEn);
      const hasNe = Boolean(it.translations?.ne?.literalMeaning || it.translations?.ne?.vedanticMeaning || it.translations?.ne?.coreDefinition || it.translations?.ne?.briefTheme || it.translations?.ne?.title || it.questionNepali || it.titleNe);
      const hasHi = Boolean(it.translations?.hi?.literalMeaning || it.translations?.hi?.vedanticMeaning || it.translations?.hi?.coreDefinition || it.translations?.hi?.briefTheme || it.translations?.hi?.title || it.questionHindi || it.titleHi);
      return `
        <div class="tree-row ${state.selection?.id === it.id ? 'selected' : ''}" data-gen-id="${esc(it.id)}">
          <span class="tree-label">${esc(labelOf(it))}</span>
          <span class="lang-dots"><span class="lang-dot ${hasEn ? 'on' : ''}"></span><span class="lang-dot ${hasNe ? 'on' : ''}"></span><span class="lang-dot ${hasHi ? 'on' : ''}"></span></span>
        </div>
      `;
    }).join('')}
  `;

  $('sidebarBody').querySelectorAll('[data-kn-col]').forEach(b => {
    b.onclick = () => openKnowledgeCollection(b.dataset.knCol);
  });
  $('btnNewGeneric').onclick = () => openGenericEditor(col, null);
  $('btnAiGenGeneric')?.addEventListener('click', () => openAiCollectionBatchModal(col));
  $('btnKnowledgeOverview')?.addEventListener('click', () => renderKnowledgeOverview(col));
  $('btnCalendarTableView')?.addEventListener('click', () => renderCalendarDataTable());
  $('sidebarBody').querySelectorAll('[data-gen-id]').forEach(row => {
    row.onclick = () => {
      const item = state.genericItems.find(x => x.id === row.dataset.genId);
      openGenericEditor(col, item);
    };
  });
  mountBulkDeleteList({ root: $('sidebarBody'), rowSelector: '[data-gen-id]', idAttribute: 'genId', payload: { collection: col }, refresh: async () => { await loadGenericList(col); }, noun: col === 'calendar_events' ? 'event' : col === 'faqs' ? 'FAQ' : col === 'concepts' ? 'concept' : col === 'canon' ? 'canon entry' : 'dictionary entry' });
}

function openAiCollectionBatchModal(col) {
  const titles = {
    dictionary: 'Sanskrit Vocabulary / Dictionary',
    concepts: 'Vedanta Concepts',
    faqs: 'Acharya FAQs',
    canon: '108 Upanishad Canon',
    calendar_events: 'Sacred Calendar Events',
  };
  const label = titles[col] || col;
  openModal(`AI Bulk Studio — ${label}`, `
    <p class="muted" style="margin-top:0">Generate individual or bulk multilingual entries (EN, NE, HI, SA) or translate missing languages across existing items.</p>
    <div class="form-grid">
      <label>Operation
        <select id="colBatchAction">
          <option value="bulk_generate_collection">Generate New Entries</option>
          <option value="bulk_translate_collection">Translate Missing Entries (EN/NE/HI)</option>
          <option value="bulk_update_collection">Bulk Update / Enrich Existing</option>
        </select>
      </label>
      <label id="colBatchCountWrap">How Many New Entries
        <input type="number" id="colBatchCount" value="10" min="1" max="150" />
      </label>
      <label id="colBatchMissingWrap" class="hidden">Missing Language Target
        <select id="colBatchMissing">
          <option value="ne">Missing Nepali (NE)</option>
          <option value="hi">Missing Hindi (HI)</option>
          <option value="all">All Existing Items</option>
        </select>
      </label>
      <label class="col-span-2">Topic, Scripture Source, or Specific Instructions
        <textarea id="colBatchInst" rows="3" placeholder="${col === 'dictionary' ? 'e.g. "Key Advaita meditation & mind Sanskrit words (Manas, Buddhi, Chittavritti, Sakshi...)" or "Words from Atmabodha"' : `Optional topic or refinement instructions for ${label}...`}"></textarea>
      </label>
    </div>
    <div style="display:flex;justify-content:flex-end;gap:8px;margin-top:14px">
      <button class="btn" onclick="closeModal()">Cancel</button>
      <button class="btn btn-ai solid" id="btnRunColBatch">${ico('sparkles', 13)} Run AI Now</button>
    </div>
  `);

  const syncMode = () => {
    const act = $('colBatchAction')?.value;
    const isGen = act === 'bulk_generate_collection';
    $('colBatchCountWrap')?.classList.toggle('hidden', !isGen);
    $('colBatchMissingWrap')?.classList.toggle('hidden', act !== 'bulk_translate_collection');
  };
  $('colBatchAction')?.addEventListener('change', syncMode);
  syncMode();

  $('btnRunColBatch').onclick = async () => {
    const action = $('colBatchAction').value;
    const count = Math.max(1, Math.min(150, Number($('colBatchCount').value) || 10));
    const missingLang = $('colBatchMissing')?.value || 'ne';
    const inst = $('colBatchInst').value.trim();
    closeModal();
    savePrefs({ aiPaneOpen: true });
    if (action === 'bulk_generate_collection' && count <= 12) {
      // Fast single-step preview + Apply in AI pane
      const promptText = `Add ${count} distinct ${col} entries with complete English, Nepali Devanagari, Hindi Devanagari, and Sanskrit.${inst ? ` Topic/Focus: ${inst}` : ''}`;
      if ($('aiPromptInput')) $('aiPromptInput').value = promptText;
      await handleAiPrompt();
    } else {
      await startBackgroundJob({
        action,
        collection: col,
        count,
        missingLang,
        instruction: inst,
        autoApplyPerBatch: true,
      });
    }
  };
}

function openGenericEditor(collection, item) {
  state.selection = { type: 'generic', collection, id: item?.id || 'new' };
  state.activeRecord = item;
  recordNav({ tab: KNOWLEDGE_COLLECTIONS.includes(collection) ? 'knowledge' : collection, type: 'generic', collection, id: item?.id || 'new' });
  renderGenericSidebar();
  updateAiContext();
  $('emptyState').classList.add('hidden');
  const el = $('editorContent'); el.classList.remove('hidden');

  const trEn = item?.translations?.en || {}, trNe = item?.translations?.ne || {}, trHi = item?.translations?.hi || {};
  let formBodyHtml = '';

  if (collection === 'dictionary') {
    formBodyHtml = `
      <div class="form-grid" style="margin-bottom:12px">
        <label>Sanskrit Word *<input type="text" class="devanagari" data-gkey="sanskritWord" value="${esc(item?.sanskritWord || '')}" /></label>
        <label>Transliteration *<input type="text" data-gkey="transliteration" value="${esc(item?.transliteration || '')}" /></label>
        <label>Root &amp; Breakdown<input type="text" class="devanagari" data-gkey="rootAndBreakdown" value="${esc(item?.rootAndBreakdown || '')}" /></label>
        <label>Topic Category<select data-gkey="category">${DICTIONARY_CATEGORIES.map(c => `<option value="${esc(c)}" ${(item?.category || DICTIONARY_CATEGORIES[0]) === c ? 'selected' : ''}>${esc(c)}</option>`).join('')}</select></label>
      </div>
      <div class="lang-card-grid">
        <div class="lang-col-card">
          <div class="lang-col-header"><span>English (EN)</span><span class="lang-badge ${item?.literalMeaning ? 'ready' : ''}">EN</span></div>
          <label>Grammar<input type="text" data-gkey="grammaticalCategoryEnglish" value="${esc(item?.grammaticalCategory || trEn.grammaticalCategory || '')}" /></label>
          <label>Literal Meaning<textarea rows="3" data-gkey="literalMeaningEnglish">${esc(item?.literalMeaning || trEn.literalMeaning || '')}</textarea></label>
          <label>Vedantic Meaning<textarea rows="3" data-gkey="vedanticMeaningEnglish">${esc(item?.vedanticMeaning || trEn.vedanticMeaning || '')}</textarea></label>
          <label>Analogy<textarea rows="2" data-gkey="classicalAnalogyEnglish">${esc(item?.classicalAnalogy || trEn.classicalAnalogy || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>नेपाली (Nepali)</span><span class="lang-badge ${trNe.literalMeaning ? 'ready' : ''}">NE</span></div>
          <label>व्याकरण<input type="text" class="devanagari" data-gkey="grammaticalCategoryNepali" value="${esc(trNe.grammaticalCategory || '')}" /></label>
          <label>शाब्दिक अर्थ<textarea class="devanagari" rows="3" data-gkey="literalMeaningNepali">${esc(trNe.literalMeaning || '')}</textarea></label>
          <label>वेदान्त अर्थ<textarea class="devanagari" rows="3" data-gkey="vedanticMeaningNepali">${esc(trNe.vedanticMeaning || '')}</textarea></label>
          <label>दृष्टान्त<textarea class="devanagari" rows="2" data-gkey="classicalAnalogyNepali">${esc(trNe.classicalAnalogy || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>हिन्दी (Hindi)</span><span class="lang-badge ${trHi.literalMeaning ? 'ready' : ''}">HI</span></div>
          <label>व्याकरण<input type="text" class="devanagari" data-gkey="grammaticalCategoryHindi" value="${esc(trHi.grammaticalCategory || '')}" /></label>
          <label>शाब्दिक अर्थ<textarea class="devanagari" rows="3" data-gkey="literalMeaningHindi">${esc(trHi.literalMeaning || '')}</textarea></label>
          <label>वेदान्त अर्थ<textarea class="devanagari" rows="3" data-gkey="vedanticMeaningHindi">${esc(trHi.vedanticMeaning || '')}</textarea></label>
          <label>दृष्टान्त<textarea class="devanagari" rows="2" data-gkey="classicalAnalogyHindi">${esc(trHi.classicalAnalogy || '')}</textarea></label>
        </div>
      </div>
    `;
  } else if (collection === 'concepts') {
    const artStem = item?.id ? (item.id.startsWith('concept_') ? item.id : `concept_${item.id}`) : '';
    const artFile = artStem ? `${artStem}.jpg` : '';
    const hasArt = Boolean(artFile && state.conceptAssetFiles?.has(artFile.toLowerCase()));
    const artUrl = hasArt ? `/cloud_data/concepts/${encodeURIComponent(artFile)}` : '';
    formBodyHtml = `
      <div class="form-grid" style="margin-bottom:12px">
        <label>Sanskrit Concept Title *<input type="text" class="devanagari" data-gkey="titleSanskrit" value="${esc(item?.titleSanskrit || '')}" /></label>
        <div class="cover-box">
          <img class="banner-thumb ${artUrl ? '' : 'hidden'}" id="conceptArtPreview" src="${esc(artUrl)}" onerror="this.classList.add('hidden');document.getElementById('conceptArtEmpty')?.classList.remove('hidden')" />
          <div class="banner-thumb empty-thumb ${artUrl ? 'hidden' : ''}" id="conceptArtEmpty">No Art</div>
          <div>
            <div style="font-weight:600;font-size:12px;margin-bottom:4px">Concept Illustration</div>
            <div class="muted truncate-path" style="margin-bottom:6px" title="${artFile ? `cloud_data/concepts/${esc(artFile)}` : ''}">${artFile ? `cloud_data/concepts/${esc(artFile)}` : 'Save concept first to link art'}</div>
            ${item?.id ? `<label class="btn btn-xs" style="display:inline-flex;flex-direction:row;width:auto;cursor:pointer"><span>Upload Illustration</span><input type="file" id="conceptArtFile" accept="image/*" class="hidden" /></label>` : ''}
          </div>
        </div>
      </div>
      <div class="lang-card-grid">
        <div class="lang-col-card">
          <div class="lang-col-header"><span>English (EN)</span><span class="lang-badge ${item?.titleEnglish ? 'ready' : ''}">EN</span></div>
          <label>Title *<input type="text" data-gkey="titleEnglish" value="${esc(item?.titleEnglish || trEn.title || '')}" /></label>
          <label>Subtitle<input type="text" data-gkey="subtitleEnglish" value="${esc(item?.subtitle || trEn.subtitle || '')}" /></label>
          <label>Core Definition *<textarea rows="3" data-gkey="coreDefinitionEnglish">${esc(item?.coreDefinition || trEn.coreDefinition || '')}</textarea></label>
          <label>Analogy<textarea rows="3" data-gkey="analogyEnglish">${esc(item?.analogy || trEn.analogy || '')}</textarea></label>
          <label>Deep Explanation<textarea rows="3" data-gkey="deepExplanationEnglish">${esc(item?.deepExplanation || trEn.deepExplanation || '')}</textarea></label>
          <label>Practical Insight<textarea rows="2" data-gkey="practicalInsightEnglish">${esc(item?.practicalInsight || trEn.practicalInsight || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>नेपाली (Nepali)</span><span class="lang-badge ${trNe.coreDefinition ? 'ready' : ''}">NE</span></div>
          <label>शीर्षक<input type="text" class="devanagari" data-gkey="titleNepali" value="${esc(trNe.title || '')}" /></label>
          <label>उपशीर्षक<input type="text" class="devanagari" data-gkey="subtitleNepali" value="${esc(trNe.subtitle || '')}" /></label>
          <label>मूल परिभाषा<textarea class="devanagari" rows="3" data-gkey="coreDefinitionNepali">${esc(trNe.coreDefinition || '')}</textarea></label>
          <label>दृष्टान्त<textarea class="devanagari" rows="3" data-gkey="analogyNepali">${esc(trNe.analogy || '')}</textarea></label>
          <label>गहिरो व्याख्या<textarea class="devanagari" rows="3" data-gkey="deepExplanationNepali">${esc(trNe.deepExplanation || '')}</textarea></label>
          <label>व्यावहारिक बोध<textarea class="devanagari" rows="2" data-gkey="practicalInsightNepali">${esc(trNe.practicalInsight || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>हिन्दी (Hindi)</span><span class="lang-badge ${trHi.coreDefinition ? 'ready' : ''}">HI</span></div>
          <label>शीर्षक<input type="text" class="devanagari" data-gkey="titleHindi" value="${esc(trHi.title || '')}" /></label>
          <label>उपशीर्षक<input type="text" class="devanagari" data-gkey="subtitleHindi" value="${esc(trHi.subtitle || '')}" /></label>
          <label>मूल परिभाषा<textarea class="devanagari" rows="3" data-gkey="coreDefinitionHindi">${esc(trHi.coreDefinition || '')}</textarea></label>
          <label>दृष्टान्त<textarea class="devanagari" rows="3" data-gkey="analogyHindi">${esc(trHi.analogy || '')}</textarea></label>
          <label>गहन व्याख्या<textarea class="devanagari" rows="3" data-gkey="deepExplanationHindi">${esc(trHi.deepExplanation || '')}</textarea></label>
          <label>व्यावहारिक बोध<textarea class="devanagari" rows="2" data-gkey="practicalInsightHindi">${esc(trHi.practicalInsight || '')}</textarea></label>
        </div>
      </div>
    `;
  } else if (collection === 'faqs') {
    formBodyHtml = `
      <div class="form-grid" style="margin-bottom:12px">
        <label>Category<input type="text" data-gkey="category" value="${esc(item?.category || '')}" /></label>
        <label>Scripture Reference<input type="text" data-gkey="scriptureReference" value="${esc(item?.scriptureReference || '')}" /></label>
      </div>
      <div class="lang-card-grid">
        <div class="lang-col-card">
          <div class="lang-col-header"><span>English (EN)</span><span class="lang-badge ${item?.questionEnglish ? 'ready' : ''}">EN</span></div>
          <label>Question *<textarea rows="3" data-gkey="questionEnglish">${esc(item?.questionEnglish || '')}</textarea></label>
          <label>Answer *<textarea rows="5" data-gkey="quickAnswerEnglish">${esc(item?.quickAnswerEnglish || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>नेपाली (Nepali)</span><span class="lang-badge ${item?.questionNepali ? 'ready' : ''}">NE</span></div>
          <label>प्रश्न<textarea class="devanagari" rows="3" data-gkey="questionNepali">${esc(item?.questionNepali || '')}</textarea></label>
          <label>उत्तर<textarea class="devanagari" rows="5" data-gkey="quickAnswerNepali">${esc(item?.quickAnswerNepali || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>हिन्दी (Hindi)</span><span class="lang-badge ${item?.questionHindi ? 'ready' : ''}">HI</span></div>
          <label>प्रश्न<textarea class="devanagari" rows="3" data-gkey="questionHindi">${esc(item?.questionHindi || '')}</textarea></label>
          <label>उत्तर<textarea class="devanagari" rows="5" data-gkey="quickAnswerHindi">${esc(item?.quickAnswerHindi || '')}</textarea></label>
        </div>
      </div>
    `;
  } else if (collection === 'calendar_events') {
    const allScriptures = (state.tree?.categories || []).flatMap(c => c.scriptures || []);
    const selectedSc = new Set(Array.isArray(item?.recommendedScriptureIds) ? item.recommendedScriptureIds : []);
    const initDateType = ['LUNAR_TITHI', 'FIXED_BS', 'FIXED_AD', 'EXACT_AD'].includes(item?.dateType) ? item.dateType : 'LUNAR_TITHI';
    const initIsMultiDay = Boolean((item?.durationDays && Number(item.durationDays) > 1) || (item?.exactEndDate && item.exactEndDate !== item.exactStartDate));
    const initDuration = Math.max(1, Number(item?.durationDays) || 1);
    const initReminder = item?.earlyReminderDays ?? (initDateType === 'LUNAR_TITHI' && (item?.lunarMonth === 0 || item?.lunarMonth === null) ? 1 : 7);
    const reminderPresetVal = [7, 3, 1, 0].includes(Number(initReminder)) ? Number(initReminder) : 7;
    formBodyHtml = `
      <div class="form-grid" style="margin-bottom:12px">
        <label>Category<select data-gkey="category">${['FESTIVAL', 'VRATA', 'JAYANTI', 'EKADASHI', 'PURNIMA', 'SANKRANTI', 'SEASONAL', 'CULTURAL'].map(c => `<option value="${c}" ${(item?.category || 'FESTIVAL') === c ? 'selected' : ''}>${c}</option>`).join('')}</select></label>
        <label>Cultural Region<select data-gkey="region"><option value="BOTH" ${(item?.region || 'BOTH') === 'BOTH' ? 'selected' : ''}>India &amp; Nepal</option><option value="NEPAL" ${item?.region === 'NEPAL' ? 'selected' : ''}>Nepal</option><option value="INDIA" ${item?.region === 'INDIA' ? 'selected' : ''}>India</option><option value="UNIVERSAL" ${item?.region === 'UNIVERSAL' ? 'selected' : ''}>Universal (All Regions)</option></select></label>
        <label>Reminder Cadence<select data-gkey="earlyReminderDays">
          <option value="7" ${reminderPresetVal === 7 ? 'selected' : ''}>7d, 3d &amp; 1d before + Today</option>
          <option value="3" ${reminderPresetVal === 3 ? 'selected' : ''}>3d &amp; 1d before + Today</option>
          <option value="1" ${reminderPresetVal === 1 ? 'selected' : ''}>1d before + Today (Monthly)</option>
          <option value="0" ${reminderPresetVal === 0 ? 'selected' : ''}>On the day only</option>
        </select></label>
        <label>Sanskrit Name<input type="text" class="devanagari" data-gkey="titleSanskrit" value="${esc(item?.titleSanskrit || '')}" /></label>
      </div>
      <div class="card" style="background:var(--surface-2);margin-bottom:12px;padding:12px" id="calSimplePickerCard">
        <div style="display:flex;align-items:center;justify-content:space-between;flex-wrap:wrap;gap:8px;margin-bottom:10px">
          <div style="display:flex;align-items:center;gap:12px;flex-wrap:wrap">
            <strong>Governing Calendar</strong>
            <label class="check-inline" style="font-size:12px"><input type="checkbox" id="calMultiDayToggle" ${initIsMultiDay ? 'checked' : ''} /> Multi-day Range (&gt;1 day)</label>
          </div>
          <div class="seg-bar" id="calGovSegBar">
            <button type="button" class="seg-btn ${initDateType === 'LUNAR_TITHI' ? 'active' : ''}" data-cal-gov="LUNAR_TITHI">☾ Lunar (Tithi)</button>
            <button type="button" class="seg-btn ${initDateType === 'FIXED_BS' ? 'active' : ''}" data-cal-gov="FIXED_BS">☀ Solar (BS)</button>
            <button type="button" class="seg-btn ${initDateType === 'FIXED_AD' ? 'active' : ''}" data-cal-gov="FIXED_AD">☀ Solar (AD)</button>
            <button type="button" class="seg-btn ${initDateType === 'EXACT_AD' ? 'active' : ''}" data-cal-gov="EXACT_AD">One-Time</button>
          </div>
        </div>
        <div id="calPanelLunar" class="${initDateType === 'LUNAR_TITHI' ? '' : 'hidden'}">
          <div class="form-grid" style="grid-template-columns:repeat(auto-fit,minmax(150px,1fr))">
            <label>Lunar Month<select id="calLunarMonth"></select></label>
            <label>Paksha (Fortnight)<select id="calLunarPaksha">
              <option value="SHUKLA" ${(item?.lunarPaksha || 'SHUKLA') === 'SHUKLA' ? 'selected' : ''}>Shukla (Waxing · शुक्ल)</option>
              <option value="KRISHNA" ${item?.lunarPaksha === 'KRISHNA' ? 'selected' : ''}>Krishna (Waning · कृष्ण)</option>
              <option value="ANY" ${item?.lunarPaksha === 'ANY' ? 'selected' : ''}>Both Pakshas (Shukla &amp; Krishna)</option>
            </select></label>
            <label>Tithi (Lunar Day)<select id="calLunarTithi"></select></label>
            <label class="cal-duration-wrap ${initIsMultiDay ? '' : 'hidden'}">Duration (Days)<input type="number" min="2" max="45" id="calDurationLunar" value="${esc(Math.max(2, initDuration))}" /></label>
          </div>
        </div>
        <div id="calPanelBs" class="${initDateType === 'FIXED_BS' ? '' : 'hidden'}">
          <div class="form-grid" style="grid-template-columns:repeat(auto-fit,minmax(160px,1fr))">
            <label>Bikram Sambat Month<select id="calFixedBsMonth"></select></label>
            <label>BS Day (1–32)<input type="number" min="1" max="32" id="calFixedBsDay" value="${esc(item?.bsDay ?? 1)}" /></label>
            <label class="cal-duration-wrap ${initIsMultiDay ? '' : 'hidden'}">Duration (Days)<input type="number" min="2" max="45" id="calDurationBs" value="${esc(Math.max(2, initDuration))}" /></label>
          </div>
        </div>
        <div id="calPanelAd" class="${initDateType === 'FIXED_AD' ? '' : 'hidden'}">
          <div class="form-grid" style="grid-template-columns:repeat(auto-fit,minmax(160px,1fr))">
            <label>Gregorian Month<select id="calFixedAdMonth"></select></label>
            <label>Day (1–31)<input type="number" min="1" max="31" id="calFixedAdDay" value="${esc(item?.adDay ?? 1)}" /></label>
            <label class="cal-duration-wrap ${initIsMultiDay ? '' : 'hidden'}">Duration (Days)<input type="number" min="2" max="45" id="calDurationAd" value="${esc(Math.max(2, initDuration))}" /></label>
          </div>
        </div>
        <div id="calPanelExact" class="${initDateType === 'EXACT_AD' ? '' : 'hidden'}">
          <div class="form-grid" style="grid-template-columns:repeat(auto-fit,minmax(170px,1fr))">
            <label><span id="calExactStartLabel">${initIsMultiDay ? 'Start Date (AD)' : 'Date (AD)'}</span><input type="date" id="calAdStart" value="${esc(item?.exactStartDate || new Date().toISOString().slice(0, 10))}" /></label>
            <label id="calExactEndWrap" class="${initIsMultiDay ? '' : 'hidden'}">End Date (AD)<input type="date" id="calAdEnd" value="${esc(item?.exactEndDate || item?.exactStartDate || new Date().toISOString().slice(0, 10))}" /></label>
          </div>
        </div>
        <div id="calDatePreview" style="margin-top:10px;padding:8px 10px;border-radius:8px;background:var(--surface);border:1px solid var(--border);font-size:12px"></div>
        <div class="check-grid" style="margin-top:10px;border:none;padding:6px 0 0;background:transparent">
          <label class="check-inline"><input type="checkbox" id="calShowOnHome" ${item?.showOnHome !== false ? 'checked' : ''} /> Home Highlight</label>
          <label class="check-inline"><input type="checkbox" id="calNotifyPhone" ${item?.notifyPhone !== false ? 'checked' : ''} /> Phone Reminder</label>
          <label class="check-inline"><input type="checkbox" id="calNotifyInApp" ${item?.notifyInApp !== false ? 'checked' : ''} /> In-App Bell</label>
          <label class="check-inline"><input type="checkbox" id="calIsMajor" ${item?.isMajor ? 'checked' : ''} /> Major Festival</label>
          <label class="check-inline"><input type="checkbox" id="calIsActive" ${item?.isActive !== false ? 'checked' : ''} /> Active</label>
        </div>
      </div>
      <div class="card" style="margin-bottom:12px;padding:12px">
        <strong style="display:block;margin-bottom:8px;font-size:12.5px">Recommended Scriptures</strong>
        <div style="display:flex;flex-wrap:wrap;gap:6px" id="calScripturesBox">
          ${allScriptures.map(sc => `<label class="check-inline" style="padding:3px 8px;border:1px solid var(--border);border-radius:99px;font-size:11.5px;background:var(--surface-2)"><input type="checkbox" class="cal-sc-check" value="${esc(sc.id)}" ${selectedSc.has(sc.id) ? 'checked' : ''} /> ${esc(sc.titleEnglish)}</label>`).join('')}
        </div>
      </div>
      <div class="lang-card-grid">
        <div class="lang-col-card">
          <div class="lang-col-header"><span>English (EN)</span><span class="lang-badge ${item?.titleEn ? 'ready' : ''}">EN</span></div>
          <label>Event Name *<input type="text" data-gkey="titleEn" placeholder="e.g. Maghe Sankranti, Buddha Purnima" value="${esc(item?.titleEn || '')}" /></label>
          <label>Short Subtitle<input type="text" data-gkey="subtitleEn" value="${esc(item?.subtitleEn || '')}" /></label>
          <label>Early Reminder Note<textarea rows="2" data-gkey="earlyReminderEn">${esc(item?.earlyReminderEn || '')}</textarea></label>
          <label>Description<textarea rows="3" data-gkey="descriptionEn">${esc(item?.descriptionEn || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>नेपाली (Nepali)</span><span class="lang-badge ${item?.titleNe ? 'ready' : ''}">NE</span></div>
          <label>पर्वको नाम<input type="text" class="devanagari" data-gkey="titleNe" value="${esc(item?.titleNe || '')}" /></label>
          <label>संक्षिप्त उपशीर्षक<input type="text" class="devanagari" data-gkey="subtitleNe" value="${esc(item?.subtitleNe || '')}" /></label>
          <label>पूर्व सूचना सन्देश<textarea class="devanagari" rows="2" data-gkey="earlyReminderNe">${esc(item?.earlyReminderNe || '')}</textarea></label>
          <label>विवरण<textarea class="devanagari" rows="3" data-gkey="descriptionNe">${esc(item?.descriptionNe || '')}</textarea></label>
        </div>
        <div class="lang-col-card">
          <div class="lang-col-header"><span>हिन्दी (Hindi)</span><span class="lang-badge ${item?.titleHi ? 'ready' : ''}">HI</span></div>
          <label>पर्व का नाम<input type="text" class="devanagari" data-gkey="titleHi" value="${esc(item?.titleHi || '')}" /></label>
          <label>संक्षिप्त उपशीर्षक<input type="text" class="devanagari" data-gkey="subtitleHi" value="${esc(item?.subtitleHi || '')}" /></label>
          <label>पूर्व सूचना संदेश<textarea class="devanagari" rows="2" data-gkey="earlyReminderHi">${esc(item?.earlyReminderHi || '')}</textarea></label>
          <label>विवरण<textarea class="devanagari" rows="3" data-gkey="descriptionHi">${esc(item?.descriptionHi || '')}</textarea></label>
        </div>
      </div>
    `;
  } else {
    formBodyHtml = `
      <div class="form-grid" style="margin-bottom:12px">
        <label>Canon Number *<input type="number" data-gkey="number" value="${esc(item?.number ?? '')}" /></label>
        <label>Sanskrit Name *<input type="text" class="devanagari" data-gkey="nameSanskrit" value="${esc(item?.nameSanskrit || '')}" /></label>
        <label>Veda *<input type="text" data-gkey="veda" value="${esc(item?.veda || '')}" /></label>
        <label>Linked Scripture ID<input type="text" data-gkey="availableScriptureId" value="${esc(item?.availableScriptureId || '')}" /></label>
      </div>
      <div class="lang-card-grid">
        <div class="lang-col-card"><div class="lang-col-header"><span>English (EN)</span></div><label>Name *<input type="text" data-gkey="nameEnglish" value="${esc(item?.nameEnglish || '')}" /></label><label>Brief Theme<textarea rows="3" data-gkey="briefThemeEnglish">${esc(item?.briefTheme || trEn.briefTheme || '')}</textarea></label></div>
        <div class="lang-col-card"><div class="lang-col-header"><span>नेपाली (Nepali)</span></div><label>नेपाली नाम<input type="text" class="devanagari" data-gkey="nameNepali" value="${esc(trNe.name || '')}" /></label><label>मुख्य विषय<textarea class="devanagari" rows="3" data-gkey="briefThemeNepali">${esc(trNe.briefTheme || '')}</textarea></label></div>
        <div class="lang-col-card"><div class="lang-col-header"><span>हिन्दी (Hindi)</span></div><label>हिन्दी नाम<input type="text" class="devanagari" data-gkey="nameHindi" value="${esc(trHi.name || '')}" /></label><label>मुख्य विषय<textarea class="devanagari" rows="3" data-gkey="briefThemeHindi">${esc(trHi.briefTheme || '')}</textarea></label></div>
      </div>
    `;
  }

  el.innerHTML = `
    <div class="card">
      <div class="editor-header">
        <div>
          <div class="editor-breadcrumb">${esc(collection)} ${item?.id && state.prefs.devMode ? `› <code class="mono">${esc(item.id)}</code>` : ''}</div>
          <h2 class="editor-title">${item ? 'Edit' : 'New'} ${esc(collection.replace(/_/g, ' '))}</h2>
        </div>
        <div class="editor-actions">
          ${collection === 'calendar_events' ? `<button class="btn btn-sm" id="btnBackCalTable">← All Events</button>` : `<button class="btn btn-sm" id="btnBackKnowledgeOverview">← All ${esc(collection === 'canon' ? '108 Canon' : collection)}</button>`}
          ${item && state.prefs.devMode ? `<button class="btn btn-sm" id="btnInspectGenJson">${ico('code', 13)} JSON</button>` : ''}
          ${item ? `<button class="btn btn-sm btn-danger" id="btnDelGen">${ico('trash', 13)}</button>` : ''}
          <button class="btn btn-sm btn-ok" id="btnSaveGen">${ico('save', 13)} Save</button>
        </div>
      </div>
      ${renderAiFormToolbar(collection, `Ask AI to auto-fill or refine this ${collection.replace(/_/g, ' ')} across EN, NE & HI...`)}
      ${formBodyHtml}
    </div>
  `;

  bindAiFormToolbar(collection);
  if ($('btnBackCalTable')) $('btnBackCalTable').onclick = () => renderCalendarDataTable();
  if ($('btnBackKnowledgeOverview')) $('btnBackKnowledgeOverview').onclick = () => renderKnowledgeOverview(collection);
  if ($('btnInspectGenJson')) $('btnInspectGenJson').onclick = () => openModal(`${collection} JSON`, `<pre class="ai-script-code" style="max-height:68vh">${esc(JSON.stringify(item, null, 2))}</pre>`);

  if ($('conceptArtFile') && item?.id) {
    $('conceptArtFile').onchange = async e => {
      const f = e.target.files?.[0]; if (!f) return;
      const artFilename = item.id.startsWith('concept_') ? `${item.id}.jpg` : `concept_${item.id}.jpg`;
      await uploadAndCompressAsset({ file: f, folder: 'concepts', targetFilename: artFilename });
      if (!state.conceptAssetFiles) state.conceptAssetFiles = new Set();
      state.conceptAssetFiles.add(artFilename.toLowerCase());
      if ($('conceptArtPreview')) {
        $('conceptArtPreview').src = `/cloud_data/concepts/${encodeURIComponent(artFilename)}?t=${Date.now()}`;
        $('conceptArtPreview').classList.remove('hidden');
        $('conceptArtPreview').style.opacity = '1';
      }
      $('conceptArtEmpty')?.classList.add('hidden');
    };
  }

  const calPickerState = collection === 'calendar_events' ? initSimpleCalendarPicker(item) : null;
  state.activeCalPicker = calPickerState;

  const saveGenericItem = async (showToast = true) => {
    const saveEpoch = state.navEpoch;
    const raw = {};
    el.querySelectorAll('[data-gkey]').forEach(inp => { raw[inp.dataset.gkey] = inp.type === 'number' ? Number(inp.value) : inp.value.trim(); });
    const payload = item ? { ...item, id: item.id } : {};
    if (collection === 'dictionary') {
      Object.assign(payload, {
        sanskritWord: raw.sanskritWord, transliteration: raw.transliteration, rootAndBreakdown: raw.rootAndBreakdown, category: raw.category,
        grammaticalCategory: raw.grammaticalCategoryEnglish, literalMeaning: raw.literalMeaningEnglish, vedanticMeaning: raw.vedanticMeaningEnglish, classicalAnalogy: raw.classicalAnalogyEnglish,
        translations: {
          en: { grammaticalCategory: raw.grammaticalCategoryEnglish, literalMeaning: raw.literalMeaningEnglish, vedanticMeaning: raw.vedanticMeaningEnglish, classicalAnalogy: raw.classicalAnalogyEnglish },
          ne: { grammaticalCategory: raw.grammaticalCategoryNepali, literalMeaning: raw.literalMeaningNepali, vedanticMeaning: raw.vedanticMeaningNepali, classicalAnalogy: raw.classicalAnalogyNepali },
          hi: { grammaticalCategory: raw.grammaticalCategoryHindi, literalMeaning: raw.literalMeaningHindi, vedanticMeaning: raw.vedanticMeaningHindi, classicalAnalogy: raw.classicalAnalogyHindi },
        },
      });
    } else if (collection === 'concepts') {
      Object.assign(payload, {
        titleSanskrit: raw.titleSanskrit, titleEnglish: raw.titleEnglish, subtitle: raw.subtitleEnglish, coreDefinition: raw.coreDefinitionEnglish, analogy: raw.analogyEnglish, deepExplanation: raw.deepExplanationEnglish, practicalInsight: raw.practicalInsightEnglish,
        translations: {
          en: { title: raw.titleEnglish, subtitle: raw.subtitleEnglish, coreDefinition: raw.coreDefinitionEnglish, analogy: raw.analogyEnglish, deepExplanation: raw.deepExplanationEnglish, practicalInsight: raw.practicalInsightEnglish },
          ne: { title: raw.titleNepali, subtitle: raw.subtitleNepali, coreDefinition: raw.coreDefinitionNepali, analogy: raw.analogyNepali, deepExplanation: raw.deepExplanationNepali, practicalInsight: raw.practicalInsightNepali },
          hi: { title: raw.titleHindi, subtitle: raw.subtitleHindi, coreDefinition: raw.coreDefinitionHindi, analogy: raw.analogyHindi, deepExplanation: raw.deepExplanationHindi, practicalInsight: raw.practicalInsightHindi },
        },
      });
    } else if (collection === 'faqs') {
      Object.assign(payload, raw, {
        translations: { en: { question: raw.questionEnglish, answer: raw.quickAnswerEnglish }, ne: { question: raw.questionNepali, answer: raw.quickAnswerNepali }, hi: { question: raw.questionHindi, answer: raw.quickAnswerHindi } },
      });
    } else if (collection === 'canon') {
      Object.assign(payload, {
        number: raw.number, nameEnglish: raw.nameEnglish, nameSanskrit: raw.nameSanskrit, veda: raw.veda, availableScriptureId: raw.availableScriptureId, briefTheme: raw.briefThemeEnglish,
        translations: { en: { name: raw.nameEnglish, briefTheme: raw.briefThemeEnglish }, ne: { name: raw.nameNepali, briefTheme: raw.briefThemeNepali }, hi: { name: raw.nameHindi, briefTheme: raw.briefThemeHindi } },
      });
    } else if (collection === 'calendar_events') {
      const checkedScriptures = Array.from(el.querySelectorAll('.cal-sc-check:checked')).map(cb => cb.value);
      const picked = calPickerState ? calPickerState.read() : {};
      Object.assign(payload, raw, picked, {
        isMajor: Boolean($('calIsMajor')?.checked), isActive: $('calIsActive')?.checked !== false,
        showOnHome: $('calShowOnHome')?.checked !== false, notifyPhone: $('calNotifyPhone')?.checked !== false, notifyInApp: $('calNotifyInApp')?.checked !== false,
        recommendedScriptureIds: checkedScriptures,
      });
      if (!payload.id) delete payload.id;
    }

    try {
      const saved = await api(`/api/collection/${collection}`, { method: 'POST', body: JSON.stringify(payload) });
      state.isDirty = false;
      await refreshTree();
      if (saveEpoch === state.navEpoch) {
        await loadGenericList(collection);
        openGenericEditor(collection, saved);
      }
      setSaveStatus('Saved locally');
      if (showToast) toast('Saved!', 'ok');
    } catch (err) { toast(err.message, 'err'); }
  };

  state.isDirty = false;
  el.querySelectorAll('[data-gkey]').forEach(inp => {
    const onEdit = () => { state.isDirty = true; setSaveStatus('Unsaved changes (Ctrl+S)'); };
    inp.addEventListener('input', onEdit);
    if (inp.tagName === 'SELECT') inp.addEventListener('change', onEdit);
  });
  state.activeGenericSaveFn = saveGenericItem;
  $('btnSaveGen').onclick = () => saveGenericItem(true);

  if (item && $('btnDelGen')) {
    $('btnDelGen').onclick = async () => {
      if (!confirm('Delete this item?')) return;
      await api(`/api/collection/${collection}/${encodeURIComponent(item.id)}`, { method: 'DELETE' });
      await loadGenericList(collection); await refreshTree();
      $('editorContent').classList.add('hidden'); $('emptyState').classList.remove('hidden');
      toast('Deleted');
    };
  }
}

// ---- Solar (BS/AD) & Lunar (Tithi) Calendar Engine & Governance Picker ----
const STUDIO_BS_MONTHS = ['Baisakh (वैशाख)', 'Jestha (जेठ)', 'Ashadh (असार)', 'Shrawan (साउन)', 'Bhadra (भदौ)', 'Ashwin (असोज)', 'Kartik (कात्तिक)', 'Mangsir (मङ्सिर)', 'Poush (पुस)', 'Magh (माघ)', 'Falgun (फागुन)', 'Chaitra (चैत)'];
const STUDIO_AD_MONTHS = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const STUDIO_LUNAR_MONTHS = ['Every Month', 'Chaitra (चैत्र)', 'Vaishakha (वैशाख)', 'Jyeshtha (ज्येष्ठ)', 'Ashadha (आषाढ)', 'Shravana (श्रावण)', 'Bhadrapada (भाद्रपद)', 'Ashwin (आश्विन)', 'Kartika (कार्तिक)', 'Margashirsha (मार्गशीर्ष)', 'Pausha (पौष)', 'Magha (माघ)', 'Phalguna (फाल्गुन)'];
const STUDIO_TITHI_NAMES = ['', 'Pratipada (प्रतिपदा)', 'Dwitiya (द्वितीया)', 'Tritiya (तृतीया)', 'Chaturthi (चतुर्थी)', 'Panchami (पञ्चमी)', 'Shashthi (षष्ठी)', 'Saptami (सप्तमी)', 'Ashtami (अष्टमी)', 'Navami (नवमी)', 'Dashami (दशमी)', 'Ekadashi (एकादशी)', 'Dwadashi (द्वादशी)', 'Trayodashi (त्रयोदशी)', 'Chaturdashi (चतुर्दशी)', 'Purnima / Amavasya'];
const STUDIO_BS_TABLE = {
  2080: { start: '2023-04-14', days: [31, 32, 31, 32, 31, 30, 30, 30, 29, 29, 30, 30] },
  2081: { start: '2024-04-13', days: [31, 32, 31, 32, 31, 30, 30, 30, 29, 30, 29, 31] },
  2082: { start: '2025-04-14', days: [31, 31, 32, 31, 31, 31, 30, 29, 30, 29, 30, 30] },
  2083: { start: '2026-04-14', days: [31, 31, 32, 31, 31, 30, 30, 30, 29, 30, 30, 30] },
  2084: { start: '2027-04-14', days: [31, 32, 31, 32, 31, 30, 30, 30, 29, 29, 30, 31] },
  2085: { start: '2028-04-13', days: [30, 32, 31, 32, 31, 30, 30, 30, 29, 30, 29, 31] },
  2086: { start: '2029-04-13', days: [31, 31, 32, 31, 31, 31, 30, 29, 30, 29, 30, 30] },
  2087: { start: '2030-04-14', days: [31, 31, 32, 31, 31, 31, 30, 29, 30, 29, 30, 30] },
  2088: { start: '2031-04-14', days: [31, 32, 31, 32, 31, 30, 30, 30, 29, 29, 30, 31] },
  2089: { start: '2032-04-13', days: [30, 32, 31, 32, 31, 30, 30, 30, 29, 30, 29, 31] },
};
function studioBsToAdIso(bsYear, bsMonth, bsDay) {
  const row = STUDIO_BS_TABLE[bsYear] || STUDIO_BS_TABLE[2083];
  const base = new Date(`${row.start}T00:00:00Z`);
  let offset = 0; for (let m = 0; m < bsMonth - 1; m++) offset += row.days[m];
  base.setUTCDate(base.getUTCDate() + offset + bsDay - 1);
  return base.toISOString().slice(0, 10);
}
function studioAdIsoToBs(iso) {
  if (!iso) return { year: 2083, month: 8, day: 13 };
  const target = new Date(`${iso}T00:00:00Z`).getTime();
  for (const [yStr, row] of Object.entries(STUDIO_BS_TABLE)) {
    const startMs = new Date(`${row.start}T00:00:00Z`).getTime();
    let diff = Math.round((target - startMs) / 86400000);
    if (diff >= 0 && diff < row.days.reduce((a, b) => a + b, 0)) {
      for (let m = 0; m < 12; m++) { if (diff < row.days[m]) return { year: Number(yStr), month: m + 1, day: diff + 1 }; diff -= row.days[m]; }
    }
  }
  return { year: 2083, month: 8, day: 13 };
}

// Compact Surya Siddhanta Panchang resolver (mirrors AtmaCalendarService in Flutter)
const _studioLunarCache = new Map();
function studioComputeLunar(iso) {
  if (_studioLunarCache.has(iso)) return _studioLunarCache.get(iso);
  const [y0, m0, d0] = iso.split('-').map(Number);
  let y = y0, m = m0;
  if (m <= 2) { y -= 1; m += 12; }
  const a = Math.floor(y / 100), b = 2 - a + Math.floor(a / 4);
  const jd0 = Math.floor(365.25 * (y + 4716)) + Math.floor(30.6001 * (m + 1)) + d0 + b - 1524.5;
  // Approximate Kathmandu sunrise (~06:05 NPT = 00:20 UTC)
  const jd = jd0 + (20 / 1440);
  const norm = v => ((v % 360) + 360) % 360;
  const d2r = Math.PI / 180;
  const kali = 588465.5 - (75.768 / 360);
  const maha = 1577917828.0;
  const sunLon = j => {
    const ah = j - kali;
    const mean = norm((ah * 4320000 / maha) * 360);
    const an = norm(mean - 77.283333) * d2r;
    const epi = 14 - (1 / 3) * Math.abs(Math.sin(an));
    return norm(mean - Math.asin(Math.max(-1, Math.min(1, Math.sin(an) * epi / 360))) / d2r);
  };
  const moonLon = j => {
    const ah = j - kali;
    const mean = norm((ah * 57753336 / maha) * 360);
    const ap = norm(90 + (ah * 488203 / maha) * 360);
    const an = norm(mean - ap) * d2r;
    const epi = 32 - (1 / 3) * Math.abs(Math.sin(an));
    return norm(mean - Math.asin(Math.max(-1, Math.min(1, Math.sin(an) * epi / 360))) / d2r);
  };
  const signedEl = j => { let d = norm(moonLon(j) - sunLon(j)); if (d > 180) d -= 360; return d; };
  const syn = 29.530588853;
  const el = norm(moonLon(jd) - sunLon(jd));
  const tIdx = Math.min(29, Math.max(0, Math.floor(el / 12)));
  const paksha = tIdx < 15 ? 'SHUKLA' : 'KRISHNA';
  const tithi = (tIdx % 15) + 1;
  let prevNm = jd - (el / 360) * syn;
  for (let i = 0; i < 5; i++) { const e = signedEl(prevNm); if (Math.abs(e) < 1e-4) break; prevNm -= (e / 360) * syn; }
  let nextNm = prevNm + syn;
  for (let i = 0; i < 5; i++) { const e = signedEl(nextNm); if (Math.abs(e) < 1e-4) break; nextNm -= (e / 360) * syn; }
  const prevR = Math.floor(sunLon(prevNm) / 30) % 12;
  const nextR = Math.floor(sunLon(nextNm) / 30) % 12;
  const amantaMonth = ((prevR + 1) % 12) + 1;
  const isAdhika = prevR === nextR;
  const res = { amantaMonth, paksha, tithi, isAdhika };
  if (_studioLunarCache.size > 1200) _studioLunarCache.clear();
  _studioLunarCache.set(iso, res);
  return res;
}

function studioNextOccurrenceIso(ev) {
  const today = new Date();
  const base = new Date(Date.UTC(today.getFullYear(), today.getMonth(), today.getDate()));
  const fmtIso = dt => dt.toISOString().slice(0, 10);
  if (ev.dateType === 'EXACT_AD') return ev.exactStartDate || null;
  for (let i = 0; i <= 380; i++) {
    const cur = new Date(base.getTime() + i * 86400000);
    const iso = fmtIso(cur);
    if (ev.dateType === 'FIXED_AD') {
      if ((cur.getUTCMonth() + 1) === Number(ev.adMonth) && cur.getUTCDate() === Number(ev.adDay)) return iso;
    } else if (ev.dateType === 'FIXED_BS') {
      const bs = studioAdIsoToBs(iso);
      if (bs.month === Number(ev.bsMonth) && bs.day === Number(ev.bsDay)) return iso;
    } else if (ev.dateType === 'LUNAR_TITHI') {
      const l = studioComputeLunar(iso);
      if (l.isAdhika) continue;
      if (l.tithi !== Number(ev.lunarTithi)) continue;
      if (ev.lunarPaksha && ev.lunarPaksha !== 'ANY' && l.paksha !== ev.lunarPaksha) continue;
      if (Number(ev.lunarMonth) > 0 && l.amantaMonth !== Number(ev.lunarMonth)) continue;
      return iso;
    }
  }
  return null;
}

function studioFormatDatePair(iso) {
  if (!iso) return '—';
  const bs = studioAdIsoToBs(iso);
  const dt = new Date(`${iso}T00:00:00Z`);
  const adStr = `${STUDIO_AD_MONTHS[dt.getUTCMonth()].slice(0, 3)} ${dt.getUTCDate()}, ${dt.getUTCFullYear()}`;
  const bsStr = `${STUDIO_BS_MONTHS[bs.month - 1].split(' ')[0]} ${bs.day}, ${bs.year} BS`;
  return `${adStr} (${bsStr})`;
}

function initSimpleCalendarPicker(item) {
  const card = $('calSimplePickerCard'); if (!card) return null;
  let gov = ['LUNAR_TITHI', 'FIXED_BS', 'FIXED_AD', 'EXACT_AD'].includes(item?.dateType) ? item.dateType : 'LUNAR_TITHI';

  const lunarMonthSel = $('calLunarMonth');
  const lunarPakshaSel = $('calLunarPaksha');
  const lunarTithiSel = $('calLunarTithi');
  const bsMonthSel = $('calFixedBsMonth');
  const adMonthSel = $('calFixedAdMonth');

  const populateLunarMonths = () => {
    if (!lunarMonthSel) return;
    const prev = lunarMonthSel.value !== '' ? Number(lunarMonthSel.value) : (item?.lunarMonth ?? 2);
    const isKrishna = (lunarPakshaSel?.value || 'SHUKLA') === 'KRISHNA';
    lunarMonthSel.innerHTML = STUDIO_LUNAR_MONTHS.map((m, idx) => {
      if (idx === 0) return `<option value="0">0 · Every Lunar Month (Monthly)</option>`;
      if (isKrishna) {
        const purnIdx = (idx % 12) + 1;
        const purnName = STUDIO_LUNAR_MONTHS[purnIdx].split(' ')[0];
        return `<option value="${idx}">${idx} · ${purnName} (Nepal/India) / ${m.split(' ')[0]} Amanta</option>`;
      }
      return `<option value="${idx}">${idx} · ${m}</option>`;
    }).join('');
    lunarMonthSel.value = String(prev);
  };

  if (lunarTithiSel) {
    const initT = item?.lunarTithi ?? 15;
    lunarTithiSel.innerHTML = Array.from({ length: 15 }, (_, i) => `<option value="${i + 1}">${i + 1} · ${STUDIO_TITHI_NAMES[i + 1]}</option>`).join('');
    lunarTithiSel.value = String(initT);
  }
  if (bsMonthSel) {
    bsMonthSel.innerHTML = STUDIO_BS_MONTHS.map((m, i) => `<option value="${i + 1}">${i + 1} · ${m}</option>`).join('');
    bsMonthSel.value = String(item?.bsMonth ?? 10);
  }
  if (adMonthSel) {
    adMonthSel.innerHTML = STUDIO_AD_MONTHS.map((m, i) => `<option value="${i + 1}">${i + 1} · ${m}</option>`).join('');
    adMonthSel.value = String(item?.adMonth ?? 6);
  }
  populateLunarMonths();

  const isMultiDay = () => Boolean($('calMultiDayToggle')?.checked);
  const syncMultiDayUi = () => {
    const multi = isMultiDay();
    card.querySelectorAll('.cal-duration-wrap').forEach(w => w.classList.toggle('hidden', !multi));
    $('calExactEndWrap')?.classList.toggle('hidden', !multi);
    if ($('calExactStartLabel')) $('calExactStartLabel').textContent = multi ? 'Start Date (AD)' : 'Date (AD)';
  };

  const readState = () => {
    const multi = isMultiDay();
    if (gov === 'LUNAR_TITHI') {
      return {
        calendarSystem: 'LUNAR',
        dateType: 'LUNAR_TITHI',
        lunarMonth: Number(lunarMonthSel?.value ?? 0),
        lunarPaksha: lunarPakshaSel?.value || 'SHUKLA',
        lunarTithi: Number(lunarTithiSel?.value || 15),
        durationDays: multi ? Math.max(2, Number($('calDurationLunar')?.value) || 2) : 1,
        bsMonth: null, bsDay: null, adMonth: null, adDay: null, exactStartDate: null, exactEndDate: null,
      };
    }
    if (gov === 'FIXED_BS') {
      return {
        calendarSystem: 'SOLAR',
        dateType: 'FIXED_BS',
        bsMonth: Number(bsMonthSel?.value || 1),
        bsDay: Math.min(32, Math.max(1, Number($('calFixedBsDay')?.value) || 1)),
        durationDays: multi ? Math.max(2, Number($('calDurationBs')?.value) || 2) : 1,
        lunarMonth: null, lunarPaksha: null, lunarTithi: null, adMonth: null, adDay: null, exactStartDate: null, exactEndDate: null,
      };
    }
    if (gov === 'FIXED_AD') {
      return {
        calendarSystem: 'SOLAR',
        dateType: 'FIXED_AD',
        adMonth: Number(adMonthSel?.value || 1),
        adDay: Math.min(31, Math.max(1, Number($('calFixedAdDay')?.value) || 1)),
        durationDays: multi ? Math.max(2, Number($('calDurationAd')?.value) || 2) : 1,
        lunarMonth: null, lunarPaksha: null, lunarTithi: null, bsMonth: null, bsDay: null, exactStartDate: null, exactEndDate: null,
      };
    }
    const s = $('calAdStart')?.value || new Date().toISOString().slice(0, 10);
    const e = multi && $('calAdEnd')?.value && $('calAdEnd').value >= s ? $('calAdEnd').value : null;
    const bsS = studioAdIsoToBs(s);
    const dur = e ? Math.max(1, Math.round((new Date(`${e}T00:00:00Z`) - new Date(`${s}T00:00:00Z`)) / 86400000) + 1) : 1;
    return {
      calendarSystem: 'SOLAR',
      dateType: 'EXACT_AD',
      exactStartDate: s,
      exactEndDate: e,
      durationDays: dur,
      bsMonth: bsS.month, bsDay: bsS.day,
      adMonth: Number(s.slice(5, 7)), adDay: Number(s.slice(8, 10)),
      lunarMonth: null, lunarPaksha: null, lunarTithi: null,
    };
  };

  const updatePreview = () => {
    const preview = $('calDatePreview');
    if (!preview) return;
    const cur = readState();
    const nextIso = studioNextOccurrenceIso(cur);
    let rangeStr = studioFormatDatePair(nextIso);
    if (nextIso && cur.durationDays > 1) {
      const endDt = new Date(new Date(`${nextIso}T00:00:00Z`).getTime() + (cur.durationDays - 1) * 86400000);
      const endIso = endDt.toISOString().slice(0, 10);
      rangeStr = `${studioFormatDatePair(nextIso)} → ${studioFormatDatePair(endIso)} (${cur.durationDays} days)`;
    }
    const remEl = document.querySelector('[data-gkey="earlyReminderDays"]');
    const remDays = Number(remEl?.value ?? 7);
    const remLabel = remDays >= 7 ? '7d, 3d, 1d before & Today' : remDays >= 3 ? '3d, 1d before & Today' : remDays >= 1 ? '1d before & Today' : 'Day of event only';
    const govTag = cur.calendarSystem === 'LUNAR'
      ? '☾ Lunar Calendar (Tithi)'
      : cur.dateType === 'FIXED_BS' ? '☀ Solar Calendar (Bikram Sambat)' : cur.dateType === 'FIXED_AD' ? '☀ Solar Calendar (Gregorian AD)' : '☀ One-Time Date';
    preview.innerHTML = `<strong>${govTag}</strong> · Next occurrence: <strong>${esc(rangeStr)}</strong> · Reminders: <span class="muted">${remLabel}</span>`;
  };

  const applyGov = nextGov => {
    gov = ['LUNAR_TITHI', 'FIXED_BS', 'FIXED_AD', 'EXACT_AD'].includes(nextGov) ? nextGov : 'LUNAR_TITHI';
    card.querySelectorAll('[data-cal-gov]').forEach(b => b.classList.toggle('active', b.dataset.calGov === gov));
    $('calPanelLunar')?.classList.toggle('hidden', gov !== 'LUNAR_TITHI');
    $('calPanelBs')?.classList.toggle('hidden', gov !== 'FIXED_BS');
    $('calPanelAd')?.classList.toggle('hidden', gov !== 'FIXED_AD');
    $('calPanelExact')?.classList.toggle('hidden', gov !== 'EXACT_AD');
    syncMultiDayUi();
    updatePreview();
  };

  $('calMultiDayToggle')?.addEventListener('change', () => {
    syncMultiDayUi();
    updatePreview();
    state.isDirty = true;
    setSaveStatus('Unsaved changes (Ctrl+S)');
  });
  card.querySelectorAll('[data-cal-gov]').forEach(b => {
    b.onclick = () => { applyGov(b.dataset.calGov); state.isDirty = true; setSaveStatus('Unsaved changes (Ctrl+S)'); };
  });
  lunarPakshaSel?.addEventListener('change', () => { populateLunarMonths(); updatePreview(); state.isDirty = true; });
  [lunarMonthSel, lunarTithiSel, $('calDurationLunar'), bsMonthSel, $('calFixedBsDay'), $('calDurationBs'), adMonthSel, $('calFixedAdDay'), $('calDurationAd'), $('calAdStart'), $('calAdEnd')].forEach(el => {
    el?.addEventListener('change', () => { updatePreview(); state.isDirty = true; setSaveStatus('Unsaved changes (Ctrl+S)'); });
    el?.addEventListener('input', updatePreview);
  });
  document.querySelector('[data-gkey="earlyReminderDays"]')?.addEventListener('change', updatePreview);

  applyGov(gov);
  return {
    read: readState,
    apply(d) {
      if (!d) return;
      const nextGov = ['LUNAR_TITHI', 'FIXED_BS', 'FIXED_AD', 'EXACT_AD'].includes(d.dateType)
        ? d.dateType
        : (d.calendarSystem === 'SOLAR' ? (d.bsMonth ? 'FIXED_BS' : 'FIXED_AD') : 'LUNAR_TITHI');
      if (d.lunarPaksha && lunarPakshaSel) lunarPakshaSel.value = String(d.lunarPaksha).toUpperCase();
      populateLunarMonths();
      if (d.lunarMonth !== undefined && d.lunarMonth !== null && lunarMonthSel) lunarMonthSel.value = String(d.lunarMonth);
      if (d.lunarTithi !== undefined && d.lunarTithi !== null && lunarTithiSel) lunarTithiSel.value = String(d.lunarTithi);
      if (d.bsMonth && bsMonthSel) bsMonthSel.value = String(d.bsMonth);
      if (d.bsDay && $('calFixedBsDay')) $('calFixedBsDay').value = String(d.bsDay);
      if (d.adMonth && adMonthSel) adMonthSel.value = String(d.adMonth);
      if (d.adDay && $('calFixedAdDay')) $('calFixedAdDay').value = String(d.adDay);
      if (d.exactStartDate && $('calAdStart')) $('calAdStart').value = d.exactStartDate;
      if (d.exactEndDate && $('calAdEnd')) $('calAdEnd').value = d.exactEndDate;
      const multi = Boolean((d.durationDays && Number(d.durationDays) > 1) || (d.exactEndDate && d.exactEndDate !== d.exactStartDate));
      if ($('calMultiDayToggle')) $('calMultiDayToggle').checked = multi;
      if (d.durationDays && Number(d.durationDays) > 1) {
        if ($('calDurationLunar')) $('calDurationLunar').value = String(d.durationDays);
        if ($('calDurationBs')) $('calDurationBs').value = String(d.durationDays);
        if ($('calDurationAd')) $('calDurationAd').value = String(d.durationDays);
      }
      applyGov(nextGov);
    },
  };
}

function itemLangFlags(col, it) {
  if (col === 'dictionary') {
    const trNe = it.translations?.ne || {}, trHi = it.translations?.hi || {};
    return {
      en: Boolean(it.literalMeaning || it.translations?.en?.literalMeaning || it.vedanticMeaning),
      ne: Boolean(trNe.literalMeaning || trNe.vedanticMeaning),
      hi: Boolean(trHi.literalMeaning || trHi.vedanticMeaning),
    };
  }
  if (col === 'concepts') {
    const trNe = it.translations?.ne || {}, trHi = it.translations?.hi || {};
    return {
      en: Boolean(it.coreDefinition || it.translations?.en?.coreDefinition),
      ne: Boolean(trNe.coreDefinition || trNe.title),
      hi: Boolean(trHi.coreDefinition || trHi.title),
    };
  }
  if (col === 'faqs') {
    return {
      en: Boolean(it.questionEnglish && it.quickAnswerEnglish),
      ne: Boolean(it.questionNepali && it.quickAnswerNepali),
      hi: Boolean(it.questionHindi && it.quickAnswerHindi),
    };
  }
  if (col === 'canon') {
    const trNe = it.translations?.ne || {}, trHi = it.translations?.hi || {};
    return {
      en: Boolean(it.nameEnglish && it.briefTheme),
      ne: Boolean(trNe.name && trNe.briefTheme),
      hi: Boolean(trHi.name && trHi.briefTheme),
    };
  }
  return {
    en: Boolean(it.titleEn),
    ne: Boolean(it.titleNe),
    hi: Boolean(it.titleHi),
  };
}

function renderLangDotsCell(flags) {
  return `
    <span style="display:inline-flex;gap:4px">
      <span class="book-lang-tag ${flags.en ? 'ok' : 'miss'}">EN</span>
      <span class="book-lang-tag ${flags.ne ? 'ok' : 'miss'}">NE</span>
      <span class="book-lang-tag ${flags.hi ? 'ok' : 'miss'}">HI</span>
    </span>
  `;
}

function renderKnowledgeOverview(col = state.knowledgeCollection) {
  if (!KNOWLEDGE_COLLECTIONS.includes(col)) col = 'dictionary';
  state.knowledgeCollection = col;
  state.selection = { type: 'knowledge_overview', collection: col, id: null };
  state.activeRecord = null;
  state.activeGenericSaveFn = null;
  renderGenericSidebar();
  updateAiContext();
  $('emptyState').classList.add('hidden');
  const el = $('editorContent'); el.classList.remove('hidden');

  const meta = {
    dictionary: { title: 'Sanskrit Dictionary', noun: 'Word', sub: 'Padaccheda vocabulary, grammatical roots, analogies & EN/NE/HI meanings' },
    concepts: { title: 'Vedanta Concepts', noun: 'Concept', sub: 'Core philosophical concepts, visual art illustrations & guided insights' },
    faqs: { title: 'Acharya FAQs', noun: 'FAQ', sub: 'Scripture-grounded seeker Q&A across English, Nepali & Hindi' },
    canon: { title: '108 Upanishad Canon', noun: 'Upanishad', sub: 'Muktika 108 Upanishads mapped by Veda & in-app availability' },
  }[col];

  const items = Array.isArray(state.genericItems) ? state.genericItems : [];
  const ko = state.knowledgeOverview;
  const q = ko.query.trim().toLowerCase();

  let completeCount = 0;
  let missingLangCount = 0;
  let missingArtCount = 0;
  const subValues = new Set();

  for (const it of items) {
    const f = itemLangFlags(col, it);
    if (f.en && f.ne && f.hi) completeCount++;
    else missingLangCount++;
    if (col === 'concepts') {
      const artFile = it.id ? (it.id.startsWith('concept_') ? `${it.id}.jpg` : `concept_${it.id}.jpg`) : '';
      if (!artFile || !state.conceptAssetFiles?.has(artFile.toLowerCase())) missingArtCount++;
    }
    if (col === 'dictionary' && it.category) subValues.add(it.category);
    if (col === 'faqs' && it.category) subValues.add(it.category);
    if (col === 'canon' && it.veda) subValues.add(it.veda);
  }

  const filtered = items.filter(it => {
    const f = itemLangFlags(col, it);
    const isComp = f.en && f.ne && f.hi;
    if (ko.status === 'complete' && !isComp) return false;
    if (ko.status === 'missing_lang' && isComp) return false;
    if (ko.status === 'missing_art' && col === 'concepts') {
      const artFile = it.id ? (it.id.startsWith('concept_') ? `${it.id}.jpg` : `concept_${it.id}.jpg`) : '';
      if (artFile && state.conceptAssetFiles?.has(artFile.toLowerCase())) return false;
    }
    if (ko.subfilter !== 'all') {
      if (col === 'dictionary' && it.category !== ko.subfilter) return false;
      if (col === 'faqs' && it.category !== ko.subfilter) return false;
      if (col === 'canon' && it.veda !== ko.subfilter) return false;
    }
    if (q && !JSON.stringify(it).toLowerCase().includes(q)) return false;
    return true;
  });

  if (col === 'canon') filtered.sort((a, b) => (Number(a.number) || 999) - (Number(b.number) || 999));

  const useCards = col === 'concepts' && ko.view !== 'table';
  const subFilterOpts = [...subValues].sort();

  const renderConceptsCards = () => {
    if (!filtered.length) return '<div class="muted" style="padding:20px;text-align:center">No concepts match these filters.</div>';
    return `
      <div class="concept-art-grid">
        ${filtered.map(it => {
          const artFile = it.id ? (it.id.startsWith('concept_') ? `${it.id}.jpg` : `concept_${it.id}.jpg`) : '';
          const hasArt = Boolean(artFile && state.conceptAssetFiles?.has(artFile.toLowerCase()));
          const artUrl = hasArt ? `/cloud_data/concepts/${encodeURIComponent(artFile)}` : '';
          const flags = itemLangFlags('concepts', it);
          return `
            <div class="concept-art-card">
              <div class="concept-art-thumb">
                ${artUrl
                  ? `<img src="${esc(artUrl)}" loading="lazy" alt="${esc(it.titleEnglish || it.id)}" />`
                  : `<span class="muted" style="font-size:12px;font-weight:600">No Illustration</span>`
                }
                <div class="book-tile-badges">
                  <span class="book-badge-pill ${hasArt ? '' : 'empty'}">${hasArt ? 'Art Ready' : 'Missing Art'}</span>
                </div>
              </div>
              <div class="concept-art-body">
                <div class="concept-art-title">${esc(it.titleEnglish || it.id)} ${it.titleSanskrit ? `<span class="devanagari muted">· ${esc(it.titleSanskrit)}</span>` : ''}</div>
                <div class="concept-art-sub">${esc(it.subtitle || it.coreDefinition || '')}</div>
                <div class="concept-art-foot">
                  ${renderLangDotsCell(flags)}
                  <div style="display:flex;gap:4px">
                    <button type="button" class="btn btn-xs" data-kn-upload-art="${esc(it.id)}">${hasArt ? 'Replace Art' : 'Upload Art'}</button>
                    <button type="button" class="btn btn-xs btn-primary" data-kn-edit="${esc(it.id)}">Edit</button>
                  </div>
                </div>
              </div>
            </div>
          `;
        }).join('')}
      </div>
    `;
  };

  const renderTable = () => {
    if (!filtered.length) return '<div class="muted" style="padding:24px;text-align:center">No matching entries found.</div>';
    if (col === 'dictionary') {
      return `
        <div class="table-wrap"><table class="data-table">
          <thead><tr><th>Sanskrit &amp; IAST</th><th>Category</th><th>Meaning (EN)</th><th>Languages</th><th style="width:120px">Actions</th></tr></thead>
          <tbody>
            ${filtered.map(it => `
              <tr data-bulk-id="${esc(it.id)}">
                <td><strong class="devanagari">${esc(it.sanskritWord || it.id)}</strong> <span class="muted">${esc(it.transliteration || '')}</span></td>
                <td><span class="pill">${esc(it.category || 'General')}</span></td>
                <td class="muted">${esc((it.literalMeaning || it.vedanticMeaning || '').slice(0, 85))}</td>
                <td>${renderLangDotsCell(itemLangFlags(col, it))}</td>
                <td style="white-space:nowrap"><button class="btn btn-xs btn-primary" data-kn-edit="${esc(it.id)}">Edit</button> <button class="btn btn-xs btn-danger" data-kn-del="${esc(it.id)}">${ico('x', 11)}</button></td>
              </tr>
            `).join('')}
          </tbody>
        </table></div>
      `;
    }
    if (col === 'concepts') {
      return `
        <div class="table-wrap"><table class="data-table">
          <thead><tr><th>Concept</th><th>Subtitle</th><th>Art</th><th>Languages</th><th style="width:140px">Actions</th></tr></thead>
          <tbody>
            ${filtered.map(it => {
              const artFile = it.id ? (it.id.startsWith('concept_') ? `${it.id}.jpg` : `concept_${it.id}.jpg`) : '';
              const hasArt = Boolean(artFile && state.conceptAssetFiles?.has(artFile.toLowerCase()));
              return `
                <tr data-bulk-id="${esc(it.id)}">
                  <td><strong>${esc(it.titleEnglish || it.id)}</strong> <span class="devanagari muted">${esc(it.titleSanskrit || '')}</span></td>
                  <td class="muted">${esc((it.subtitle || '').slice(0, 80))}</td>
                  <td><span class="book-lang-tag ${hasArt ? 'ok' : 'miss'}">${hasArt ? 'Art Ready' : 'No Art'}</span></td>
                  <td>${renderLangDotsCell(itemLangFlags(col, it))}</td>
                  <td style="white-space:nowrap"><button class="btn btn-xs btn-primary" data-kn-edit="${esc(it.id)}">Edit</button> <button class="btn btn-xs btn-danger" data-kn-del="${esc(it.id)}">${ico('x', 11)}</button></td>
                </tr>
              `;
            }).join('')}
          </tbody>
        </table></div>
      `;
    }
    if (col === 'faqs') {
      return `
        <div class="table-wrap"><table class="data-table">
          <thead><tr><th>Question</th><th>Category / Ref</th><th>Languages</th><th style="width:120px">Actions</th></tr></thead>
          <tbody>
            ${filtered.map(it => `
              <tr data-bulk-id="${esc(it.id)}">
                <td><strong>${esc(it.questionEnglish || it.id)}</strong>${it.questionNepali ? `<div class="muted devanagari" style="font-size:11.5px">${esc(it.questionNepali)}</div>` : ''}</td>
                <td><span class="pill">${esc(it.category || 'General')}</span> ${it.scriptureReference ? `<span class="muted" style="font-size:11px">${esc(it.scriptureReference)}</span>` : ''}</td>
                <td>${renderLangDotsCell(itemLangFlags(col, it))}</td>
                <td style="white-space:nowrap"><button class="btn btn-xs btn-primary" data-kn-edit="${esc(it.id)}">Edit</button> <button class="btn btn-xs btn-danger" data-kn-del="${esc(it.id)}">${ico('x', 11)}</button></td>
              </tr>
            `).join('')}
          </tbody>
        </table></div>
      `;
    }
    return `
      <div class="table-wrap"><table class="data-table">
        <thead><tr><th style="width:55px">#</th><th>Upanishad</th><th>Veda</th><th>Brief Theme</th><th>Status</th><th>Languages</th><th style="width:110px">Actions</th></tr></thead>
        <tbody>
          ${filtered.map(it => `
            <tr data-bulk-id="${esc(it.id)}">
              <td><strong>${esc(it.number || '')}</strong></td>
              <td><strong>${esc(it.nameEnglish || it.id)}</strong> <span class="devanagari muted">${esc(it.nameSanskrit || '')}</span></td>
              <td><span class="pill">${esc(it.veda || '—')}</span></td>
              <td class="muted">${esc((it.briefTheme || '').slice(0, 75))}</td>
              <td>${it.isInApp ? '<span class="pill pill-ok">In App</span>' : '<span class="pill">Planned</span>'}</td>
              <td>${renderLangDotsCell(itemLangFlags(col, it))}</td>
              <td style="white-space:nowrap"><button class="btn btn-xs btn-primary" data-kn-edit="${esc(it.id)}">Edit</button> <button class="btn btn-xs btn-danger" data-kn-del="${esc(it.id)}">${ico('x', 11)}</button></td>
            </tr>
          `).join('')}
        </tbody>
      </table></div>
    `;
  };

  el.innerHTML = `
    <div class="dash-wrap">
      <div class="dash-hero">
        <div>
          <div class="editor-breadcrumb">Knowledge Base · Multilingual Study Collections</div>
          <h1 class="dash-hero-title">${esc(meta.title)} (${items.length})</h1>
          <p class="dash-hero-sub">${esc(meta.sub)}</p>
        </div>
        <div style="display:flex;gap:7px;flex-wrap:wrap">
          <button class="btn btn-sm btn-primary" id="btnKnNewTop">+ New ${esc(meta.noun)}</button>
          <button class="btn btn-sm btn-ai" id="btnKnAiBatchTop">${ico('sparkles', 13)} AI Bulk &amp; Translate</button>
        </div>
      </div>

      <div class="dash-stats">
        <div class="stat-card">
          <div class="stat-label">Total Entries</div>
          <div class="stat-val">${items.length}</div>
          <div class="stat-sub">${filtered.length} matching filters</div>
        </div>
        <div class="stat-card">
          <div class="stat-label">EN · NE · HI Complete</div>
          <div class="stat-val" style="color:var(--ok)">${completeCount}</div>
          <div class="stat-sub">${items.length ? Math.round((completeCount / items.length) * 100) : 0}% fully translated</div>
        </div>
        <div class="stat-card">
          <div class="stat-label">Missing Translations</div>
          <div class="stat-val" style="color:${missingLangCount ? 'var(--warn)' : 'var(--ok)'}">${missingLangCount}</div>
          <div class="stat-sub">Missing EN, NE, or HI fields</div>
        </div>
        <div class="stat-card">
          <div class="stat-label">${col === 'concepts' ? 'Concept Illustrations' : col === 'canon' ? 'Available In-App' : col === 'dictionary' ? 'Topic Categories' : 'With Scripture Ref'}</div>
          <div class="stat-val">${col === 'concepts' ? `${items.length - missingArtCount}/${items.length}` : col === 'canon' ? items.filter(x => x.isInApp).length : col === 'dictionary' ? subValues.size : items.filter(x => (x.scriptureReference || '').trim()).length}</div>
          <div class="stat-sub">${col === 'concepts' ? `${missingArtCount} concept(s) need illustration` : col === 'canon' ? 'Linked to Upanishad books' : col === 'dictionary' ? 'Distinct topic buckets' : 'Grounded in shloka/chapter'}</div>
        </div>
      </div>

      <div class="card" style="margin:0">
        <div class="shelf-controls-head">
          <div class="kn-subtabs">
            <button type="button" class="shelf-chip ${col === 'dictionary' ? 'active' : ''}" data-kn-switch="dictionary">Dictionary</button>
            <button type="button" class="shelf-chip ${col === 'concepts' ? 'active' : ''}" data-kn-switch="concepts">Concepts</button>
            <button type="button" class="shelf-chip ${col === 'faqs' ? 'active' : ''}" data-kn-switch="faqs">FAQs</button>
            <button type="button" class="shelf-chip ${col === 'canon' ? 'active' : ''}" data-kn-switch="canon">108 Canon</button>
          </div>
          <div class="shelf-toolbar">
            <input type="search" id="knSearchInput" class="shelf-search" placeholder="Search ${esc(meta.noun.toLowerCase())}s..." value="${esc(ko.query)}" />
            ${subFilterOpts.length ? `
              <select id="knSubFilter" class="shelf-select">
                <option value="all">All (${items.length})</option>
                ${subFilterOpts.map(sv => `<option value="${esc(sv)}" ${ko.subfilter === sv ? 'selected' : ''}>${esc(sv)}</option>`).join('')}
              </select>
            ` : ''}
            ${col === 'concepts' ? `
              <div class="seg">
                <button type="button" data-kn-view="cards" class="${useCards ? 'active' : ''}">Cards</button>
                <button type="button" data-kn-view="table" class="${!useCards ? 'active' : ''}">Table</button>
              </div>
            ` : ''}
          </div>
        </div>

        <div class="shelf-filter-row" style="margin-bottom:12px">
          <button type="button" class="shelf-chip ${ko.status === 'all' ? 'active' : ''}" data-kn-status="all">All <span class="chip-count">${items.length}</span></button>
          <button type="button" class="shelf-chip ${ko.status === 'missing_lang' ? 'active' : ''}" data-kn-status="missing_lang">Missing EN/NE/HI <span class="chip-count">${missingLangCount}</span></button>
          <button type="button" class="shelf-chip ${ko.status === 'complete' ? 'active' : ''}" data-kn-status="complete">Complete <span class="chip-count">${completeCount}</span></button>
          ${col === 'concepts' ? `<button type="button" class="shelf-chip ${ko.status === 'missing_art' ? 'active' : ''}" data-kn-status="missing_art">Missing Art <span class="chip-count">${missingArtCount}</span></button>` : ''}
        </div>

        ${useCards ? renderConceptsCards() : renderTable()}
      </div>
    </div>
  `;

  $('btnKnNewTop').onclick = () => openGenericEditor(col, null);
  $('btnKnAiBatchTop').onclick = () => openAiCollectionBatchModal(col);
  el.querySelectorAll('[data-kn-switch]').forEach(btn => {
    btn.onclick = () => openKnowledgeCollection(btn.dataset.knSwitch);
  });
  const knSearch = $('knSearchInput');
  if (knSearch) {
    knSearch.oninput = e => {
      const pos = e.target.selectionStart;
      state.knowledgeOverview.query = e.target.value;
      renderKnowledgeOverview(col);
      const next = $('knSearchInput');
      if (next) { next.focus(); try { next.setSelectionRange(pos, pos); } catch {} }
    };
  }
  $('knSubFilter')?.addEventListener('change', e => {
    state.knowledgeOverview.subfilter = e.target.value;
    renderKnowledgeOverview(col);
  });
  el.querySelectorAll('[data-kn-view]').forEach(btn => {
    btn.onclick = () => { state.knowledgeOverview.view = btn.dataset.knView; renderKnowledgeOverview(col); };
  });
  el.querySelectorAll('[data-kn-status]').forEach(btn => {
    btn.onclick = () => { state.knowledgeOverview.status = btn.dataset.knStatus; renderKnowledgeOverview(col); };
  });
  el.querySelectorAll('[data-kn-edit]').forEach(btn => {
    btn.onclick = () => {
      const it = items.find(x => x.id === btn.dataset.knEdit);
      if (it) openGenericEditor(col, it);
    };
  });
  el.querySelectorAll('[data-kn-del]').forEach(btn => {
    btn.onclick = async () => {
      const id = btn.dataset.knDel;
      if (!confirm(`Delete "${id}"?`)) return;
      await api(`/api/collection/${col}/${encodeURIComponent(id)}`, { method: 'DELETE' });
      await loadGenericList(col);
      renderKnowledgeOverview(col);
      toast('Deleted', 'ok');
    };
  });
  el.querySelectorAll('[data-kn-upload-art]').forEach(btn => {
    btn.onclick = () => {
      const id = btn.dataset.knUploadArt;
      const artFilename = id.startsWith('concept_') ? `${id}.jpg` : `concept_${id}.jpg`;
      const inp = document.createElement('input');
      inp.type = 'file'; inp.accept = 'image/*';
      inp.onchange = async () => {
        const f = inp.files?.[0]; if (!f) return;
        await uploadAndCompressAsset({ file: f, folder: 'concepts', targetFilename: artFilename });
        if (!state.conceptAssetFiles) state.conceptAssetFiles = new Set();
        state.conceptAssetFiles.add(artFilename.toLowerCase());
        renderKnowledgeOverview(col);
      };
      inp.click();
    };
  });
  mountBulkDeleteList({ root: el, rowSelector: 'tr[data-bulk-id]', idAttribute: 'bulkId', payload: { collection: col }, refresh: async () => { await loadGenericList(col); renderKnowledgeOverview(col); }, noun: meta.noun.toLowerCase() });
}

function renderCalendarDataTable() {
  state.selection = { type: 'calendar_table', collection: 'calendar_events', id: null };
  state.activeRecord = null;
  state.activeCalPicker = null;
  renderGenericSidebar();
  updateAiContext();
  $('emptyState').classList.add('hidden');
  const el = $('editorContent'); el.classList.remove('hidden');

  const LUNAR_MONTHS_SHORT = ['Every Month', 'Chaitra', 'Vaishakha', 'Jyeshtha', 'Ashadha', 'Shravana', 'Bhadrapada', 'Ashwin', 'Kartika', 'Margashirsha', 'Pausha', 'Magha', 'Phalguna'];
  const BS_MONTHS = ['', 'Baisakh', 'Jestha', 'Ashadh', 'Shrawan', 'Bhadra', 'Ashwin', 'Kartik', 'Mangsir', 'Poush', 'Magh', 'Falgun', 'Chaitra'];
  const TITHI_SHORT = ['', 'Pratipada', 'Dwitiya', 'Tritiya', 'Chaturthi', 'Panchami', 'Shashthi', 'Saptami', 'Ashtami', 'Navami', 'Dashami', 'Ekadashi', 'Dwadashi', 'Trayodashi', 'Chaturdashi', 'Purnima'];
  const govBadge = ev => {
    if (ev.dateType === 'LUNAR_TITHI') return '<span class="pill" style="background:rgba(139,92,246,0.12);color:#7c3aed">☾ Lunar</span>';
    if (ev.dateType === 'FIXED_BS') return '<span class="pill" style="background:rgba(217,119,6,0.12);color:#b45309">☀ Solar BS</span>';
    if (ev.dateType === 'FIXED_AD') return '<span class="pill" style="background:rgba(2,132,199,0.12);color:#0369a1">☀ Solar AD</span>';
    return '<span class="pill">☀ Date</span>';
  };
  const describeDate = ev => {
    if (ev.dateType === 'EXACT_AD') return `${ev.exactStartDate || '?'}${ev.exactEndDate ? ` → ${ev.exactEndDate}` : ''}`;
    if (ev.dateType === 'FIXED_BS') return `${BS_MONTHS[ev.bsMonth] || `BS M${ev.bsMonth}`} ${ev.bsDay || '?'} (BS)`;
    if (ev.dateType === 'FIXED_AD') return `${STUDIO_AD_MONTHS[(ev.adMonth || 1) - 1]?.slice(0, 3) || ev.adMonth} ${ev.adDay || '?'} (AD)`;
    const pak = ev.lunarPaksha || 'ANY';
    const tName = Number(ev.lunarTithi) === 15 && pak === 'KRISHNA' ? 'Amavasya' : (TITHI_SHORT[ev.lunarTithi] || `T${ev.lunarTithi}`);
    const mIdx = Number(ev.lunarMonth ?? 0);
    const mLabel = mIdx === 0
      ? 'Every Month'
      : pak === 'KRISHNA'
        ? LUNAR_MONTHS_SHORT[(mIdx % 12) + 1]
        : LUNAR_MONTHS_SHORT[mIdx];
    return `${mLabel} · ${pak === 'ANY' ? 'Both' : pak === 'SHUKLA' ? 'Shukla' : 'Krishna'} ${tName}${ev.durationDays > 1 ? ` (${ev.durationDays}d)` : ''}`;
  };
  const reminderBadge = ev => {
    const d = Number(ev.earlyReminderDays ?? 0);
    if (d >= 7) return '7d·3d·1d';
    if (d >= 3) return '3d·1d';
    if (d >= 1) return '1d';
    return 'Day';
  };

  let regionFilter = 'ALL', calFilter = 'ALL', searchQ = '';
  const renderRows = () => {
    const items = (state.genericItems || [])
      .filter(ev => regionFilter === 'ALL' || ev.region === regionFilter)
      .filter(ev => {
        if (calFilter === 'ALL') return true;
        if (calFilter === 'LUNAR') return ev.dateType === 'LUNAR_TITHI';
        if (calFilter === 'SOLAR_BS') return ev.dateType === 'FIXED_BS';
        if (calFilter === 'SOLAR_AD') return ev.dateType === 'FIXED_AD' || ev.dateType === 'EXACT_AD';
        return true;
      })
      .filter(ev => !searchQ || JSON.stringify(ev).toLowerCase().includes(searchQ))
      .sort((a, b) => (a.sortOrder || 0) - (b.sortOrder || 0));
    const tbody = $('calTableBody'); if (!tbody) return;
    tbody.innerHTML = items.length ? items.map(ev => {
      const nextIso = studioNextOccurrenceIso(ev);
      return `
      <tr data-bulk-id="${esc(ev.id)}">
        <td><strong>${esc(ev.titleEn || ev.id)}</strong>${ev.titleNe ? `<div class="muted devanagari" style="font-size:11.5px">${esc(ev.titleNe)}</div>` : ''}</td>
        <td>${govBadge(ev)}</td>
        <td>${esc(describeDate(ev))}<div class="muted" style="font-size:11px">Next: ${esc(studioFormatDatePair(nextIso))}</div></td>
        <td>${esc(ev.region || 'BOTH')}</td>
        <td><span class="pill">${reminderBadge(ev)}</span></td>
        <td>${(ev.recommendedScriptureIds || []).slice(0, 2).map(id => `<code class="mono" style="font-size:11px">${esc(id)}</code>`).join(' ') || '<span class="muted">—</span>'}</td>
        <td>${renderLangDotsCell(itemLangFlags('calendar_events', ev))} ${ev.isActive !== false ? '<span class="pill pill-ok">Active</span>' : '<span class="pill">Off</span>'}</td>
        <td style="white-space:nowrap"><button class="btn btn-xs" data-cal-edit="${esc(ev.id)}">Edit</button> <button class="btn btn-xs btn-danger" data-cal-del="${esc(ev.id)}">${ico('x', 11)}</button></td>
      </tr>
    `;
    }).join('') : '<tr><td colspan="8" class="muted" style="text-align:center;padding:24px">No calendar events match.</td></tr>';
    tbody.querySelectorAll('[data-cal-edit]').forEach(b => { b.onclick = () => { const t = state.genericItems.find(x => x.id === b.dataset.calEdit); if (t) openGenericEditor('calendar_events', t); }; });
    tbody.querySelectorAll('[data-cal-del]').forEach(b => {
      b.onclick = async () => {
        if (!confirm(`Delete event "${b.dataset.calDel}"?`)) return;
        await api(`/api/collection/calendar_events/${encodeURIComponent(b.dataset.calDel)}`, { method: 'DELETE' });
        await loadGenericList('calendar_events'); renderCalendarDataTable(); toast('Event deleted');
      };
    });
    mountBulkDeleteList({ root: el, rowSelector: 'tr[data-bulk-id]', idAttribute: 'bulkId', payload: { collection: 'calendar_events' }, refresh: async () => { await loadGenericList('calendar_events'); renderCalendarDataTable(); }, noun: 'event' });
  };

  const allEv = state.genericItems || [];
  const lunarCount = allEv.filter(e => e.dateType === 'LUNAR_TITHI').length;
  const solarCount = allEv.filter(e => ['FIXED_BS', 'FIXED_AD', 'EXACT_AD'].includes(e.dateType)).length;
  const missCalLang = allEv.filter(e => { const f = itemLangFlags('calendar_events', e); return !(f.en && f.ne && f.hi); }).length;

  el.innerHTML = `
    <div class="dash-wrap">
      <div class="dash-hero">
        <div>
          <div class="editor-breadcrumb">Sacred Calendar · Solar (BS/AD) &amp; Lunar (Tithi)</div>
          <h1 class="dash-hero-title">Calendar Occasions (${allEv.length})</h1>
          <p class="dash-hero-sub">Festivals, Vratas, Ekadashis, Jayantis &amp; multilingual reminders</p>
        </div>
        <div style="display:flex;gap:7px;flex-wrap:wrap">
          <button class="btn btn-sm btn-primary" id="btnCalAddNew">+ Add Event</button>
          <button class="btn btn-sm btn-ai" id="btnCalAiBulkTop">${ico('sparkles', 13)} AI Bulk &amp; Translate</button>
        </div>
      </div>

      <div class="dash-stats">
        <div class="stat-card"><div class="stat-label">Total Events</div><div class="stat-val">${allEv.length}</div><div class="stat-sub">${allEv.filter(e => e.isActive !== false).length} Active</div></div>
        <div class="stat-card"><div class="stat-label">Lunar (Tithi)</div><div class="stat-val">${lunarCount}</div><div class="stat-sub">Shukla / Krishna paksha rules</div></div>
        <div class="stat-card"><div class="stat-label">Solar (BS &amp; AD)</div><div class="stat-val">${solarCount}</div><div class="stat-sub">Bikram Sambat &amp; Gregorian</div></div>
        <div class="stat-card"><div class="stat-label">Missing Translations</div><div class="stat-val" style="color:${missCalLang ? 'var(--warn)' : 'var(--ok)'}">${missCalLang}</div><div class="stat-sub">Missing EN, NE, or HI title</div></div>
      </div>

      <div class="card" style="margin:0">
        <div style="display:flex;gap:8px;align-items:center;margin-bottom:12px;padding:10px 12px;border-radius:10px;background:var(--surface-2);border:1px solid var(--border);flex-wrap:wrap">
          <input type="text" id="calAiQuickName" placeholder="Quick AI Add: enter event name (e.g. Buddha Purnima, Vijaya Dashami, Maghe Sankranti)..." style="flex:1;min-width:220px" />
          <button class="btn btn-sm btn-ai" id="btnCalAiQuickCreate">${ico('sparkles', 13)} AI Fill New Event</button>
        </div>
        <div style="display:flex;gap:8px;margin-bottom:12px;flex-wrap:wrap">
          <input type="text" id="calTableSearch" placeholder="Filter occasions, tithis, or scriptures..." style="flex:1;min-width:190px" />
          <select id="calSystemFilter" style="width:165px"><option value="ALL">All Calendars</option><option value="LUNAR">☾ Lunar (Tithi)</option><option value="SOLAR_BS">☀ Solar (BS)</option><option value="SOLAR_AD">☀ Solar (AD)</option></select>
          <select id="calRegionFilter" style="width:165px"><option value="ALL">All Regions</option><option value="BOTH">India &amp; Nepal</option><option value="NEPAL">Nepal</option><option value="INDIA">India</option><option value="UNIVERSAL">Universal</option></select>
        </div>
        <div class="table-wrap">
          <table class="data-table">
            <thead><tr><th>Occasion</th><th>Calendar</th><th>Rule &amp; Next Date</th><th>Region</th><th>Remind</th><th>Scriptures</th><th>Status</th><th>Actions</th></tr></thead>
            <tbody id="calTableBody"></tbody>
          </table>
        </div>
      </div>
    </div>
  `;
  $('btnCalAddNew').onclick = () => openGenericEditor('calendar_events', null);
  $('btnCalAiBulkTop')?.addEventListener('click', () => openAiCollectionBatchModal('calendar_events'));
  const runQuickAiAdd = async () => {
    const name = $('calAiQuickName')?.value.trim();
    if (!name) return toast('Enter an event name first (e.g. Buddha Purnima).', 'err');
    openGenericEditor('calendar_events', null);
    const titleInp = document.querySelector('[data-gkey="titleEn"]');
    if (titleInp) titleInp.value = name;
    await runFormAutoFillForActive({
      formType: 'calendar_events',
      overwrite: true,
      autoSave: false,
      instruction: `Create complete calendar event details for "${name}". Determine accurately whether it is governed by the Lunar Calendar (LUNAR_TITHI) or Solar Calendar (FIXED_BS or FIXED_AD), set the right cultural region (NEPAL, INDIA, BOTH, or UNIVERSAL), set earlyReminderDays (7 for annual events, 1 for monthly tithis), link 1-2 relevant scriptures, and write clean concise EN, NE, and HI titles, subtitles, early reminders, and descriptions.`,
    });
  };
  $('btnCalAiQuickCreate').onclick = runQuickAiAdd;
  $('calAiQuickName')?.addEventListener('keydown', e => { if (e.key === 'Enter') { e.preventDefault(); runQuickAiAdd(); } });
  $('calTableSearch').oninput = e => { searchQ = e.target.value.trim().toLowerCase(); renderRows(); };
  $('calSystemFilter').onchange = e => { calFilter = e.target.value; renderRows(); };
  $('calRegionFilter').onchange = e => { regionFilter = e.target.value; renderRows(); };
  renderRows();
}

// ---- Global Search ----
function renderSearchResults(results) {
  const box = $('searchDropdown'); if (!box) return;
  if (!results.length) { box.innerHTML = '<div class="search-item muted">No matching items found.</div>'; box.classList.remove('hidden'); return; }
  const inputRect = $('globalSearch')?.getBoundingClientRect();
  if (inputRect) box.style.left = `${Math.max(8, Math.min(inputRect.left, window.innerWidth - 410))}px`;
  box.innerHTML = results.map(r => `
    <div class="search-item" data-stype="${esc(r.type)}" data-sid="${esc(r.id)}">
      <div class="search-item-title"><span>${esc(r.title)}</span><span class="tree-badge">${esc(r.type)}</span></div>
      <div class="search-item-sub">${esc(r.subtitle)}</div>
    </div>
  `).join('');
  box.classList.remove('hidden');
  box.onclick = async e => {
    const item = e.target.closest('.search-item[data-stype]'); if (!item) return;
    box.classList.add('hidden');
    const t = item.dataset.stype, id = item.dataset.sid;
    if (t === 'scripture') { switchTab('scriptures'); await openScripture(id); }
    else if (t === 'chapter') { switchTab('scriptures'); await openChapter(id); }
    else if (t === 'verse') { switchTab('scriptures'); await openVerse(id); }
    else if (t === 'reading_block') { switchTab('scriptures'); await openReadingBlock(id); }
    else if (t === 'vidhi_step') { switchTab('scriptures'); await openVidhiStep(id); }
    else {
      switchTab(KNOWLEDGE_COLLECTIONS.includes(t) ? 'knowledge' : t);
      if (KNOWLEDGE_COLLECTIONS.includes(t)) state.knowledgeCollection = t;
      await loadGenericList(t);
      const found = state.genericItems.find(x => x.id === id);
      if (found) openGenericEditor(t, found);
    }
  };
}

// ---- AI Assistant Controller ----
async function refreshAiStatus() {
  try {
    state.aiStatus = await api('/api/ai/status');
    const dot = $('aiStatusDot');
    if (dot) {
      dot.className = `ai-status-dot ${state.aiStatus.configured ? 'ok' : 'err'}`;
      dot.title = state.aiStatus.configured ? `Connected (${state.aiStatus.model})` : 'API key required — click Settings';
    }
  } catch {}
}

function updateAiContext() {
  const chip = $('aiContextChip');
  const autoFillBtn = $('btnAiAutoFillActive');
  const hasActiveForm = Boolean(
    state.aiUseContext && state.selection && (
      ['category', 'scripture', 'chapter', 'verse', 'reading_block', 'vidhi_step', 'generic'].includes(state.selection.type)
    )
  );
  if (autoFillBtn) autoFillBtn.classList.toggle('hidden', !hasActiveForm);

  if (!chip) return;
  if (!state.aiUseContext) {
    chip.textContent = 'No Context: Global Database';
    updateQuickChips();
    return;
  }

  const sel = state.selection;
  if (!sel) chip.textContent = 'Context: Home / Whole Library';
  else if (sel.type === 'verse') chip.textContent = `Context: Verse ${sel.scriptureId} ${sel.chapterNumber}.${state.activeRecord?.verseNumber || ''}`;
  else if (sel.type === 'reading_block') chip.textContent = `Context: Block ${sel.scriptureId} ${sel.chapterNumber}.${state.activeRecord?.blockNumber || ''}`;
  else if (sel.type === 'vidhi_step') chip.textContent = `Context: Vidhi ${sel.scriptureId} #${state.activeRecord?.stepNumber || ''}`;
  else if (sel.type === 'chapter') chip.textContent = `Context: ${sel.scriptureId} Ch ${sel.chapterNumber}`;
  else if (sel.type === 'scripture') chip.textContent = `Context: ${state.activeRecord?.titleEnglish || sel.id}`;
  else if (sel.type === 'generic') chip.textContent = `Context: ${sel.collection}${sel.id && sel.id !== 'new' ? ` (${sel.id})` : ' (New)'}`;
  else if (sel.type === 'calendar_table') chip.textContent = 'Context: Calendar Events Table';
  else if (sel.type === 'assets') chip.textContent = `Context: Media (${sel.folder || 'all'})`;
  else if (sel.type === 'database_table') chip.textContent = `Context: Table "${sel.table}"`;
  else if (sel.type === 'workflows') chip.textContent = 'Context: Studio Workflows';
  else chip.textContent = `Context: ${sel.type}`;
  updateQuickChips();
}

function updateQuickChips() {
  const chips = [];
  if (!state.aiUseContext) {
    chips.push(['Audit Missing Translations', 'Audit the database and list scriptures or dictionary entries missing Nepali or Hindi translations.']);
    chips.push(['+ 10 Vedanta Words', 'Add 10 Advaita Vedanta Sanskrit dictionary terms in English, Nepali Devanagari, and Hindi Devanagari.']);
    chips.push(['Suggest Calendar Events', 'Suggest 2 upcoming Nepal/India sacred calendar events with recommended scriptures.']);
  } else {
    const sel = state.selection;
    if (sel?.type === 'verse') {
      chips.push(['Refine Commentary (3 Langs)', 'Refine the English, Nepali, and Hindi Vedantic commentary of the current verse clearly.']);
    } else if (sel?.type === 'chapter') {
      chips.push(['Fill Missing Verses in Ch', `Fill all missing verses in ${sel.scriptureId} Chapter ${sel.chapterNumber} with Sanskrit, IAST, words, and EN/NE/HI translations.`]);
    } else if (sel?.type === 'scripture') {
      chips.push(['Generate 5 FAQs', `Generate 5 helpful FAQs in English, Nepali, and Hindi for ${state.activeRecord?.titleEnglish || sel.id}.`]);
      chips.push(['Generate 3 Concepts', `Generate 3 core Vedantic concepts taught in ${state.activeRecord?.titleEnglish || sel.id}.`]);
      chips.push(['+ 8 Words From Book', `Extract 8 key Sanskrit vocabulary words from ${state.activeRecord?.titleEnglish || sel.id} and add them to dictionary in EN, NE, HI.`]);
    } else if (sel?.type === 'calendar_table' || sel?.collection === 'calendar_events') {
      chips.push(['Add Festival Event', 'Create a Nepali & Indian sacred calendar event with early reminders and linked scriptures.']);
    } else if (sel?.type === 'database_table') {
      chips.push([`Audit ${sel.table}`, `Inspect the "${sel.table}" table and list any missing fields or inconsistencies.`]);
    } else if (sel?.type === 'generic' && sel?.collection === 'dictionary') {
      chips.push(['+ 5 Sanskrit Words', 'Add 5 core Advaita Vedanta Sanskrit dictionary words in EN, NE, and HI.']);
      chips.push(['+ 20 Words (Bulk)', 'Generate 20 Advaita Vedanta dictionary vocabulary entries in EN, NE, and HI.']);
      chips.push(['Translate Missing NE/HI', 'Translate all dictionary words missing Nepali or Hindi meanings cleanly.']);
    } else if (sel?.type === 'generic' && sel?.collection === 'concepts') {
      chips.push(['+ 3 Concepts', 'Add 3 core Vedanta concepts with EN, NE, and HI definitions and analogies.']);
      chips.push(['Translate Concepts', 'Translate all concepts missing Nepali or Hindi layers.']);
    } else if (sel?.type === 'generic' && sel?.collection === 'faqs') {
      chips.push(['+ 5 Seeker FAQs', 'Add 5 insightful Vedanta seeker FAQs in EN, NE, and HI.']);
      chips.push(['Translate Missing FAQs', 'Translate all FAQs missing Nepali or Hindi translations.']);
    } else if (sel?.type === 'generic') {
      chips.push([`Expand ${sel.collection}`, `Enrich or add 3 high-quality ${sel.collection} entries in EN, NE, and HI.`]);
    } else {
      chips.push(['Database Health Summary', 'Summarize the current AtmaDeepa database coverage across scriptures, dictionary, knowledge, and calendar.']);
      chips.push(['+ 10 Dictionary Words', 'Add 10 foundational Vedanta Sanskrit dictionary words across EN, NE, and HI.']);
    }
  }

  const box = $('aiQuickChips');
  if (!box) return;
  box.innerHTML = chips.map(([lbl, p]) => `<button type="button" class="chip" data-chip-prompt="${esc(p)}">${esc(lbl)}</button>`).join('');
  box.querySelectorAll('[data-chip-prompt]').forEach(btn => {
    btn.onclick = () => { $('aiPromptInput').value = btn.dataset.chipPrompt; $('aiPromptInput').focus(); };
  });
}

async function handleAiPrompt() {
  const prompt = $('aiPromptInput')?.value.trim();
  if (!prompt) return toast('Enter an instruction or question first.', 'err');
  const btn = $('btnAiSend');
  const ctrl = beginAiAbort();
  let wasAborted = false;
  btn.disabled = true; btn.textContent = 'Running...';
  $('aiOutput').innerHTML = renderProgressBoxHtml('Running AI Agent command...', null, { cancelId: 'btnCancelAiRun' });
  $('btnCancelAiRun')?.addEventListener('click', () => cancelActiveAiRequest());
  try {
    const res = await api('/api/ai/prompt', {
      method: 'POST',
      signal: ctrl.signal,
      activityLabel: 'AI Agent processing command...',
      body: JSON.stringify({ prompt, selection: state.aiUseContext ? (state.selection || {}) : {}, useContext: state.aiUseContext }),
    });
    state.aiPending = res;
    renderAiPreview(res);
  } catch (err) {
    if (err?.isAbort) {
      wasAborted = true;
      $('aiOutput').innerHTML = `
        <div class="ai-stopped-box">
          <div style="display:flex;align-items:center;justify-content:space-between;gap:8px">
            <strong style="color:var(--warn)">⏹ AI Agent Stopped</strong>
            <button type="button" class="btn btn-xs btn-ai solid" id="btnAiRetryStopped">↻ Retry</button>
          </div>
          <div class="muted" style="font-size:12px">Request was stopped before completing. No database changes were applied.</div>
        </div>
      `;
      $('btnAiRetryStopped')?.addEventListener('click', () => {
        if ($('aiPromptInput')) $('aiPromptInput').value = prompt;
        handleAiPrompt();
      });
      toast('AI processing stopped.');
    } else {
      $('aiOutput').innerHTML = `<div class="ai-accuracy-note" style="background:var(--danger-soft);color:var(--danger);border-color:rgba(185,28,28,0.3)">${esc(err.message)}</div>`;
    }
  } finally {
    endAiAbort(ctrl);
    btn.disabled = false;
    btn.textContent = wasAborted ? '↻ Retry AI' : 'Run AI';
  }
}

function formatPlanActionLabel(action) {
  return ({
    fill_missing_verses: 'Fill Missing Only',
    generate_verses: 'Generate Verses',
    generate_reading_blocks: 'Generate Blocks',
    generate_vidhi_steps: 'Generate Steps',
    translate_existing: 'Translate Existing',
    bulk_update_existing: 'Bulk Update',
    bulk_generate_collection: 'Bulk Generate',
    bulk_translate_collection: 'Translate Collection',
    bulk_update_collection: 'Update Collection',
  })[action] || action || 'Batch Plan';
}

function renderAiPreview(res, opts = {}) {
  const cs = res.changeset || {};
  const pills = [];
  for (const [k, arr] of Object.entries(cs)) {
    if (!Array.isArray(arr) || !arr.length) continue;
    if (k === 'deletions') {
      pills.push(`<span class="pill pill-danger">-${arr.length} delete</span>`);
    } else if (k === 'bulkDeletes') {
      const est = arr.reduce((sum, bd) => sum + (Number(bd.estimatedCount) || 0), 0);
      pills.push(`<span class="pill pill-danger">-${est > 0 ? est : arr.length} bulk delete</span>`);
    } else {
      pills.push(`<span class="pill pill-ok">+${arr.length} ${k}</span>`);
    }
  }
  const hasChanges = pills.length > 0 && !opts.alreadyApplied;
  const rows = [];
  for (const cat of cs.categories || []) rows.push(`<div class="ai-preview-item"><strong>Category:</strong> ${esc(cat.titleEnglish)}</div>`);
  for (const s of cs.scriptures || []) rows.push(`<div class="ai-preview-item"><strong>Scripture:</strong> ${esc(s.titleEnglish)}</div>`);
  for (const ch of (cs.chapters || []).slice(0, 12)) rows.push(`<div class="ai-preview-item"><strong>Ch ${ch.chapterNumber}:</strong> ${esc(ch.titleEnglish)}</div>`);
  for (const v of (cs.verses || []).slice(0, 12)) {
    const previewTxt = v.sanskritVerse || v.meaning?.en || v.englishMeaning || v.meaning?.ne || v.meaning?.hi || '(updated fields)';
    rows.push(`<div class="ai-preview-item"><strong>Verse ${v.chapterNumber}.${v.verseNumber}:</strong> <span class="devanagari">${esc(String(previewTxt).slice(0, 65))}</span></div>`);
  }
  for (const b of (cs.reading_blocks || []).slice(0, 12)) rows.push(`<div class="ai-preview-item"><strong>Block ${b.chapterNumber}.${b.blockNumber}:</strong> <span class="devanagari">${esc((b.primaryText || b.contentTranslations?.ne || '').slice(0, 75))}</span></div>`);
  for (const st of (cs.vidhi_steps || []).slice(0, 12)) rows.push(`<div class="ai-preview-item"><strong>Step #${st.stepNumber}:</strong> ${esc(st.titleTranslations?.en || st.titleTranslations?.ne || '')}</div>`);
  for (const f of cs.faqs || []) rows.push(`<div class="ai-preview-item"><strong>FAQ:</strong> ${esc(f.questionEnglish)}</div>`);
  for (const c of cs.concepts || []) rows.push(`<div class="ai-preview-item"><strong>Concept:</strong> ${esc(c.titleEnglish)}</div>`);
  for (const d of cs.dictionary || []) {
    const langTag = [d.literalMeaning ? 'EN' : '', d.translations?.ne?.literalMeaning ? 'NE' : '', d.translations?.hi?.literalMeaning ? 'HI' : ''].filter(Boolean).join('·');
    rows.push(`<div class="ai-preview-item"><strong>Word:</strong> <span class="devanagari">${esc(d.sanskritWord || d.id)}</span> (${esc(d.transliteration || '')})${langTag ? ` <span class="muted">· ${langTag}</span>` : ''}</div>`);
  }
  for (const c of cs.canon || []) rows.push(`<div class="ai-preview-item"><strong>Canon:</strong> ${esc(c.nameEnglish)}</div>`);
  for (const ev of cs.calendar_events || []) rows.push(`<div class="ai-preview-item"><strong>Event:</strong> ${esc(ev.titleEn)} (${esc(ev.region)})</div>`);
  for (const del of cs.deletions || []) rows.push(`<div class="ai-preview-item" style="color:var(--danger)"><strong>Delete [${esc(del.collection)}]:</strong> <code>${esc(del.id)}</code></div>`);
  for (const bd of cs.bulkDeletes || []) {
    const scope = bd.scriptureId
      ? `${bd.scriptureId} · ${bd.chapterNumber ? `Ch ${bd.chapterNumber}` : 'ALL chapters'}`
      : [bd.category, bd.filterQuery, bd.deleteAll ? 'ALL records' : ''].filter(Boolean).join(' · ') || 'matching';
    const col = bd.collection && bd.collection !== 'all' ? bd.collection : 'verses/blocks/steps';
    const cnt = bd.estimatedCount != null ? ` (${bd.estimatedCount} record${bd.estimatedCount === 1 ? '' : 's'})` : '';
    rows.push(`<div class="ai-preview-item" style="color:var(--danger)"><strong>Bulk Delete ${esc(col)} [${esc(scope)}]${cnt}</strong>${bd.reason ? ` — ${esc(bd.reason)}` : ''}</div>`);
  }

  const plan = res.executionPlan || null;
  let planHtml = '';
  if (plan && plan.kind === 'collection' && plan.collection) {
    const isGen = plan.action === 'bulk_generate_collection';
    planHtml = `
      <div class="ai-plan-box">
        <div class="ai-plan-head"><strong>Collection Batch Plan</strong><span class="pill">${esc(formatPlanActionLabel(plan.action))}</span></div>
        <div class="muted" style="margin-bottom:6px">${esc(plan.collection.replace(/_/g, ' '))} · ${plan.totalPlannedUnits} item(s) across ~${plan.estimatedBatches} batch(es)</div>
        <div class="ai-plan-controls">
          <label>Mode<select id="planActionSel"><option value="bulk_generate_collection" ${plan.action === 'bulk_generate_collection' ? 'selected' : ''}>Generate New</option><option value="bulk_translate_collection" ${plan.action === 'bulk_translate_collection' ? 'selected' : ''}>Translate Missing</option><option value="bulk_update_collection" ${plan.action === 'bulk_update_collection' ? 'selected' : ''}>Bulk Update Existing</option></select></label>
          <label>${isGen ? 'Count' : 'Batch size'}<input type="number" id="planOverrideVpc" value="${isGen ? (plan.count || plan.totalPlannedUnits || 15) : (plan.batchSize || 8)}" min="1" max="200" /></label>
        </div>
        <label class="check-inline" style="margin:4px 0 8px;font-size:11.5px"><input type="checkbox" id="planAutoSave" checked /> Auto-save batches (Undo safe)</label>
        <button class="btn btn-ai solid btn-sm btn-block" id="btnRunExecutionPlan">${hasChanges ? 'Apply & Execute Plan' : 'Execute Batch Plan'}</button>
      </div>
    `;
  } else if (plan && Array.isArray(plan.chapters) && plan.chapters.length) {
    const unitLabel = plan.unitType === 'reading_blocks' ? 'blocks' : plan.unitType === 'vidhi_steps' ? 'steps' : 'verses';
    planHtml = `
      <div class="ai-plan-box">
        <div class="ai-plan-head"><strong>Batch Plan</strong><span class="pill">${esc(formatPlanActionLabel(plan.action))}</span></div>
        <div class="muted" style="margin-bottom:6px">${esc(plan.scriptureTitle || plan.scriptureId)} · ${plan.totalPlannedUnits} ${unitLabel} across ${plan.chapters.length} ch</div>
        <div class="ai-plan-controls">
          <label>Mode<select id="planActionSel"><option value="fill_missing_verses" ${plan.action === 'fill_missing_verses' ? 'selected' : ''}>Fill Missing</option><option value="${esc(plan.unitType === 'reading_blocks' ? 'generate_reading_blocks' : plan.unitType === 'vidhi_steps' ? 'generate_vidhi_steps' : 'generate_verses')}">Generate Full</option><option value="translate_existing">Translate Existing</option></select></label>
          <label>Units/ch override<input type="number" id="planOverrideVpc" placeholder="Auto" min="1" max="300" /></label>
        </div>
        <label class="check-inline" style="margin:4px 0 8px;font-size:11.5px"><input type="checkbox" id="planAutoSave" checked /> Auto-save batches (Undo safe)</label>
        <button class="btn btn-ai solid btn-sm btn-block" id="btnRunExecutionPlan">${hasChanges ? 'Apply & Execute Plan' : 'Execute Plan'}</button>
      </div>
    `;
  }

  const scriptJson = JSON.stringify({ ...(res.commandSummary ? { commandSummary: res.commandSummary } : {}), ...(Object.fromEntries(Object.entries(cs).filter(([, a]) => Array.isArray(a) && a.length))), ...(plan ? { executionPlan: plan } : {}) }, null, 2);

  $('aiOutput').innerHTML = `
    <div class="ai-preview-card">
      <div style="font-weight:600;margin-bottom:4px">${esc(res.reply)}</div>
      ${res.queryAnswer ? `<div class="ai-query-answer">${esc(res.queryAnswer)}</div>` : ''}
      ${res.commandSummary && state.prefs.devMode ? `<div class="ai-cmd-banner">${esc(res.commandSummary)}</div>` : ''}
      ${res.accuracyNote ? `<div class="ai-accuracy-note">${esc(res.accuracyNote)}</div>` : ''}
      ${pills.length ? `<div class="ai-counts">${pills.join('')}</div>` : ''}
      ${rows.length ? `<div class="ai-preview-list">${rows.join('')}</div>` : ''}
      ${state.prefs.devMode ? `<details class="ai-script-details"><summary>{ } View DB Script (JSON)</summary><pre class="ai-script-code">${esc(scriptJson.slice(0, 10000))}</pre></details>` : ''}
      ${hasChanges ? `<div style="display:flex;gap:6px;margin-top:8px"><button class="btn btn-ok btn-sm" style="flex:1" id="btnApplyAi">Apply to Studio</button><button class="btn btn-sm" id="btnDiscardAi">Discard</button></div>` : ''}
      ${planHtml}
    </div>
  `;

  if (hasChanges) {
    $('btnApplyAi').onclick = () => applyPendingChangeset();
    $('btnDiscardAi').onclick = () => { state.aiPending = null; $('aiOutput').innerHTML = '<div class="muted">Discarded.</div>'; };
  }
  if (plan && $('btnRunExecutionPlan')) {
    $('btnRunExecutionPlan').onclick = async () => {
      const selectedAction = $('planActionSel').value;
      const overrideVal = Number($('planOverrideVpc').value);
      if (hasChanges) { const ok = await applyPendingChangeset(true); if (!ok) return; }
      if (plan.kind === 'collection') {
        await startBackgroundJob({
          action: selectedAction,
          type: selectedAction,
          collection: plan.collection,
          count: selectedAction === 'bulk_generate_collection' ? (Number.isFinite(overrideVal) && overrideVal >= 1 ? overrideVal : (plan.count || 15)) : undefined,
          batchSize: selectedAction !== 'bulk_generate_collection' && Number.isFinite(overrideVal) ? overrideVal : (plan.batchSize || 8),
          missingLang: plan.missingLang || 'ne',
          filterQuery: plan.filterQuery,
          instruction: plan.instruction || $('aiPromptInput').value.trim(),
          autoApplyPerBatch: $('planAutoSave').checked,
        });
      } else {
        const chaptersPayload = Number.isFinite(overrideVal) && overrideVal >= 1 ? plan.chapters.map(c => ({ ...c, startUnit: 1, endUnit: Math.min(300, overrideVal) })) : plan.chapters;
        await startBackgroundJob({ action: selectedAction, type: selectedAction, scriptureId: plan.scriptureId, unitType: plan.unitType, chapters: chaptersPayload, batchSize: plan.batchSize || 5, instruction: plan.instruction || $('aiPromptInput').value.trim(), autoApplyPerBatch: $('planAutoSave').checked });
      }
    };
  }
}

async function applyPendingChangeset(keepOutput = false) {
  if (!state.aiPending?.changeset) return false;
  try {
    const cs = state.aiPending.changeset;
    const res = await api('/api/ai/apply', { method: 'POST', body: JSON.stringify({ changeset: cs, label: 'ai_assistant' }) });
    await refreshTree();

    const knowledgeColsChanged = ['dictionary', 'concepts', 'faqs', 'canon'].filter(k => cs[k]?.length);
    if (cs.scriptures?.length) { switchTab('scriptures'); await openScripture(cs.scriptures[0].id); }
    else if (cs.verses?.length) { switchTab('scriptures'); await openVerse(state.selection?.type === 'verse' ? state.selection.id : cs.verses[0].id); }
    else if (cs.reading_blocks?.length) { switchTab('scriptures'); await openReadingBlock(cs.reading_blocks[0].id); }
    else if (cs.vidhi_steps?.length) { switchTab('scriptures'); await openVidhiStep(cs.vidhi_steps[0].id); }
    else if (cs.chapters?.length && state.selection?.type === 'chapter') await openChapter(state.selection.id);
    else if (cs.calendar_events?.length) {
      await loadGenericList('calendar_events');
      if (state.tab === 'calendar_events') {
        if (state.selection?.type === 'generic' && state.selection.collection === 'calendar_events') {
          const updated = state.genericItems.find(x => x.id === state.selection.id) || state.genericItems.find(x => x.id === cs.calendar_events[0].id);
          if (updated) openGenericEditor('calendar_events', updated);
        } else renderCalendarDataTable();
      }
    } else if (knowledgeColsChanged.length) {
      const col = knowledgeColsChanged[0];
      if (state.tab === 'knowledge') {
        state.knowledgeCollection = col;
        await loadGenericList(col);
        const matchWord = cs[col][0]?.sanskritWord;
        const matchTitle = cs[col][0]?.titleEnglish || cs[col][0]?.questionEnglish || cs[col][0]?.nameEnglish;
        const reopened = state.genericItems.find(x =>
          (state.selection?.id && state.selection.id !== 'new' && x.id === state.selection.id) ||
          (cs[col][0]?.id && x.id === cs[col][0].id) ||
          (matchWord && x.sanskritWord === matchWord) ||
          (matchTitle && (x.titleEnglish === matchTitle || x.questionEnglish === matchTitle || x.nameEnglish === matchTitle))
        );
        if (reopened && (cs[col].length === 1 || state.selection?.collection === col)) {
          openGenericEditor(col, reopened);
        }
      }
    } else if ((cs.deletions?.length || cs.bulkDeletes?.length)) {
      if (state.selection?.type === 'chapter' && state.selection.id) {
        await openChapter(state.selection.id).catch(() => { $('editorContent').classList.add('hidden'); $('emptyState').classList.remove('hidden'); });
      } else if (state.selection?.type === 'scripture' && state.selection.id) {
        await openScripture(state.selection.id).catch(() => { $('editorContent').classList.add('hidden'); $('emptyState').classList.remove('hidden'); });
      } else if (state.tab === 'knowledge') {
        await loadGenericList(state.knowledgeCollection);
      } else if (state.tab === 'calendar_events') {
        await loadGenericList('calendar_events'); renderCalendarDataTable();
      } else if (state.tab === 'database') {
        await openDatabaseTab();
      }
    }
    if (state.tab === 'home') renderHomeDashboard();
    else if (state.tab === 'database' && !(cs.deletions?.length || cs.bulkDeletes?.length)) await openDatabaseTab();

    const total = Object.values(res.applied).reduce((a, b) => a + b, 0);
    toast(`Applied ${total} change(s)!`, 'ok');
    if (!keepOutput) { state.aiPending = null; $('aiOutput').innerHTML = `<div class="muted" style="color:var(--ok)">Applied ${total} change(s) safely.</div>`; }
    return true;
  } catch (err) { toast(err.message, 'err'); return false; }
}

function openAiChapterOutlinesModal(sc) {
  let generatedChapters = [];
  openModal(`AI Generate Chapter Outlines — ${sc.titleEnglish}`, `
    <p class="muted" style="margin-top:0">Generate all chapter &amp; section outlines across Sanskrit, English, Nepali &amp; Hindi, preview them, and add them to this scripture.</p>
    <div class="form-grid">
      <label class="col-span-2">How should generated chapters be applied?
        <select id="olApplyMode">
          <option value="missing" selected>Add missing chapters only — preserve every existing chapter</option>
          <option value="append">Append as new chapters after the existing chapters</option>
          <option value="replace">Update matching existing chapters (keeps their content)</option>
          <option value="preview">Preview only — do not change the database</option>
        </select>
      </label>
      <label>Main Chapters Count <span class="muted">(blank = auto)</span>
        <input type="number" id="olTargetCount" placeholder="Auto (traditional count)" min="1" max="150" value="${sc.totalChapters > 0 ? sc.totalChapters : ''}" />
      </label>
      <label>Extra Instruction
        <input type="text" id="olInstruction" placeholder="Optional (e.g. traditional chapter names)..." />
      </label>
      <label class="check-inline"><input type="checkbox" id="olIncludePrelim" ${sc.chapters?.length ? '' : 'checked'} /> Include Preliminary (Māṅgalācaraṇam / Pūrvāṅgam)</label>
      <label class="check-inline"><input type="checkbox" id="olIncludeConcl" ${sc.chapters?.length ? '' : 'checked'} /> Include Concluding (Phalaśruti / Uttarāṅgam)</label>
    </div>
    <div style="display:flex;justify-content:flex-end;gap:8px;margin-top:12px">
      <button class="btn" onclick="closeModal()">Cancel</button>
      <button class="btn btn-ai solid" id="btnGenOutlinesRun">${ico('sparkles', 13)} Generate Outline Preview</button>
    </div>
    <div id="olPreviewArea" style="margin-top:14px"></div>
  `);

  $('btnGenOutlinesRun').onclick = async () => {
    const btn = $('btnGenOutlinesRun');
    const previewEl = $('olPreviewArea');
    const ctrl = beginAiAbort();
    btn.disabled = true;
    previewEl.innerHTML = renderProgressBoxHtml('Generating chapter outlines across SA, EN, NE & HI...', null, { cancelId: 'btnCancelOutlinesRun' });
    $('btnCancelOutlinesRun')?.addEventListener('click', () => cancelActiveAiRequest());
    try {
      const res = await api('/api/ai/generate-chapter-outlines', {
        method: 'POST',
        signal: ctrl.signal,
        silent: true,
        activityLabel: `Generating outlines for ${sc.titleEnglish}...`,
        body: JSON.stringify({
          scriptureId: sc.id,
          targetChapters: Number($('olTargetCount').value) || 0,
          includePreliminary: $('olIncludePrelim').checked,
          includeConcluding: $('olIncludeConcl').checked,
          outlineMode: $('olApplyMode').value,
          instruction: $('olInstruction').value.trim(),
        }),
      });
      generatedChapters = res.chapters || [];
      if (!generatedChapters.length) {
        previewEl.innerHTML = '<div class="muted">No chapters returned. Try adding an instruction.</div>';
        return;
      }
      previewEl.innerHTML = `
        <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px;gap:8px;flex-wrap:wrap">
          <div style="font-size:12.5px;font-weight:600;color:var(--ok)">${esc(res.summary || `Generated ${generatedChapters.length} section(s)`)}</div>
          <label class="check-inline" style="font-size:12px"><input type="checkbox" id="olSelectAll" checked /> Select All (${generatedChapters.length})</label>
        </div>
        <div class="table-wrap" style="max-height:42vh;overflow:auto;border:1px solid var(--line);border-radius:8px">
          <table class="data-table">
            <thead><tr><th style="width:34px"></th><th style="width:82px">Section</th><th>English &amp; Summary</th><th>Sanskrit / NE / HI</th></tr></thead>
            <tbody>
              ${generatedChapters.map((c, idx) => `
                <tr>
                  <td><input type="checkbox" class="ol-chk" data-ol-idx="${idx}" checked /></td>
                  <td><span class="tree-num-tag ${c.is_chapter ? '' : 'extra'}">${esc(sectionBadgeText(c))}</span>${c.isGenericPlaceholder ? '<div class="muted" style="font-size:10px;color:var(--ok)">Fill Title</div>' : (c.existsAlready ? '<div class="muted" style="font-size:10px">Exists</div>' : '')}</td>
                  <td><strong>${esc(c.titleEnglish)}</strong><div class="muted" style="font-size:11.5px">${esc((c.summary || '').slice(0, 120))}</div></td>
                  <td class="devanagari" style="font-size:12px"><div>${esc(c.titleSanskrit)}</div><div class="muted">${esc([c.titles?.ne, c.titles?.hi].filter(Boolean).join(' · '))}</div></td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
        <div style="display:flex;justify-content:flex-end;gap:8px;margin-top:12px">
          <button class="btn btn-ok" id="btnApplyOutlines">${ico('check', 13)} Apply Selected Chapters</button>
        </div>
      `;
      $('olSelectAll').onchange = e => {
        previewEl.querySelectorAll('.ol-chk').forEach(cb => { cb.checked = e.target.checked; });
      };
      $('btnApplyOutlines').onclick = async () => {
        const mode = $('olApplyMode')?.value || 'missing';
        const checked = generatedChapters.filter((_, idx) => previewEl.querySelector(`.ol-chk[data-ol-idx="${idx}"]`)?.checked);
        if (mode === 'preview') return toast('Preview only selected. No chapters were changed.', 'ok');
        const selected = mode === 'missing'
          ? checked.filter(ch => !ch.existsAlready)
          : checked;
        if (!selected.length) return toast('Select at least one chapter.', 'err');
        const applyBtn = $('btnApplyOutlines');
        applyBtn.disabled = true;
        try {
          const existing = sc.chapters || [];
          const maxChapter = existing.filter(ch => ch.is_chapter !== false).reduce((max, ch) => Math.max(max, Number(ch.chapterNumber) || 0), 0);
          let appendNum = maxChapter;
          let appendSectionNum = existing.reduce((max, ch) => Math.max(max, Number(ch.chapterNumber) || 0), 0);
          let appendSortOrder = existing.reduce((max, ch) => Math.max(max, Number(ch.sortOrder) || 0), 0);
          const payloadChapters = selected.map(({ existsAlready, isGenericPlaceholder, ...rest }) => {
            // Preserve-only mode must never send an existing record to the
            // upsert endpoint. That protects its titles, summaries and body.
            if (mode === 'missing' && existsAlready) return null;
            if (mode === 'append' && rest.is_chapter !== false) {
              appendNum += 1;
              appendSortOrder += 100;
              const { id, ...newChapter } = rest;
              return { ...newChapter, chapterNumber: appendNum, sortOrder: appendSortOrder };
            }
            if (mode === 'append' && rest.is_chapter === false) {
              appendSectionNum += 1;
              appendSortOrder += 100;
              const { id, ...newSection } = rest;
              return { ...newSection, chapterNumber: appendSectionNum, sortOrder: appendSortOrder };
            }
            return rest;
          }).filter(Boolean);
          if (!payloadChapters.length) return toast('No missing chapters were selected. Existing chapters remain unchanged.', 'ok');
          const isAddOnly = mode === 'missing';
          const applyResult = await api(isAddOnly ? '/api/ai/apply-chapter-outlines' : '/api/ai/apply', {
            method: 'POST',
            body: JSON.stringify({
              ...(isAddOnly
                ? { scriptureId: sc.id, chapters: payloadChapters }
                : { label: `ai_chapter_outlines_${sc.id}`, changeset: { chapters: payloadChapters } }),
            }),
          });
          closeModal();
          await refreshTree();
          await openScripture(sc.id);
          const appliedCount = isAddOnly
            ? (Number(applyResult?.addedCount) || Number(applyResult?.inserted) || 0)
            : payloadChapters.length;
          toast(`${mode === 'replace' ? 'Updated' : 'Added'} ${appliedCount} chapter outline(s) in ${sc.titleEnglish}.`, 'ok');
        } catch (err) {
          toast(err.message, 'err');
          applyBtn.disabled = false;
        }
      };
    } catch (err) {
      previewEl.innerHTML = err?.isAbort
        ? '<div class="muted" style="font-size:12.5px">Outline generation cancelled.</div>'
        : `<div style="color:var(--danger);font-size:12.5px">${esc(err.message)}</div>`;
    } finally {
      endAiAbort(ctrl);
      btn.disabled = false;
    }
  };
}

function openAiBookJobModal(sc, presetChapterNumber = null) {
  const unitLabel = sc.contentEngine === 'DIRECT_READING' ? 'Blocks' : sc.contentEngine === 'RITUAL_VIDHI' ? 'Steps' : 'Verses';
  const hasChapters = Array.isArray(sc.chapters) && sc.chapters.length > 0;
  const chapterOptions = (sc.chapters || []).map(c =>
    `<option value="${c.chapterNumber}" ${Number(presetChapterNumber) === Number(c.chapterNumber) ? 'selected' : ''}>${esc(sectionBadgeText(c))} — ${esc(c.titleEnglish)}</option>`
  ).join('');
  openModal(`AI Agent Batch Generator — ${sc.titleEnglish}`, `
    ${!hasChapters ? `
      <div class="op-progress-box" style="border-color:var(--warn,#d97706);margin-bottom:12px">
        <div style="font-weight:600;margin-bottom:6px">This scripture has 0 chapters yet.</div>
        <div class="muted" style="margin-bottom:8px">Generate chapter outlines first, or use the Full AI Agent Pipeline to run Outlines → Verses → Padaccheda automatically.</div>
        <button type="button" class="btn btn-sm btn-ai solid" id="btnBatchNeedOutlines">${ico('sparkles', 13)} AI Generate Chapter Outlines First</button>
      </div>
    ` : ''}
    <p class="muted" style="margin-top:0">Automatically processes chapters in parallel or sequential batches across EN, NE &amp; HI.</p>
    <div class="form-grid">
      <label>Action<select id="jobTypeSel"><option value="fill_missing_verses">Fill Missing ${esc(unitLabel)}</option><option value="generate_verses">Generate / Overwrite All</option><option value="translate_existing">Translate Existing</option><option value="bulk_update_existing">Bulk Update Existing</option></select></label>
      <label>${esc(unitLabel)} Sizing
        <select id="jobUnitsModeSel">
          <option value="auto" selected>Auto — Authentic Per-Chapter Counts</option>
          <option value="fixed">Custom Fixed Count per Chapter</option>
        </select>
      </label>
      <label id="jobVpcWrap" class="hidden">Fixed ${esc(unitLabel)} Per Chapter<input type="number" id="jobVpc" value="${sc.contentEngine === 'DIRECT_READING' ? 8 : 12}" min="1" max="250" /></label>
      ${hasChapters ? `
        <label>Chapter Scope
          <select id="jobScopeSel">
            <option value="all" ${!presetChapterNumber ? 'selected' : ''}>All Chapters (${sc.chapters.length})</option>
            ${chapterOptions}
          </select>
        </label>
      ` : ''}
      <label>Parallel Workers
        <select id="jobConcSel">
          <option value="1">1x (Safe Sequential)</option>
          <option value="2" selected>2x (Fast Parallel)</option>
          <option value="3">3x (Turbo Parallel)</option>
          <option value="4">4x (Max Parallel)</option>
        </select>
      </label>
      <label class="col-span-2">Extra Instruction<input type="text" id="jobInst" placeholder="Optional instruction..." /></label>
      <label class="check-inline col-span-2"><input type="checkbox" id="jobAutoSave" checked /> Auto-save each batch (Undo safe)</label>
    </div>
    <div style="display:flex;justify-content:space-between;align-items:center;gap:8px;margin-top:14px;flex-wrap:wrap">
      <button type="button" class="btn btn-xs btn-ai" id="btnOpenFullAgentForSc">${ico('sparkles', 12)} Full Multi-Stage Pipeline in AI Agent →</button>
      <div style="display:flex;gap:8px">
        <button class="btn" onclick="closeModal()">Cancel</button>
        <button class="btn btn-ai solid" id="btnLaunchBookJob" ${!hasChapters ? 'disabled' : ''}>Start Batch Job</button>
      </div>
    </div>
  `);
  $('jobUnitsModeSel')?.addEventListener('change', () => {
    $('jobVpcWrap')?.classList.toggle('hidden', $('jobUnitsModeSel').value !== 'fixed');
  });
  $('btnBatchNeedOutlines')?.addEventListener('click', () => openAiChapterOutlinesModal(sc));
  $('btnOpenFullAgentForSc')?.addEventListener('click', () => {
    closeModal();
    openAiAgentTab({ mode: 'existing_scripture', scriptureId: sc.id });
  });
  $('btnLaunchBookJob').onclick = async () => {
    const scopeVal = $('jobScopeSel')?.value || 'all';
    const chapterNumbers = scopeVal !== 'all' ? [Number(scopeVal)] : undefined;
    const unitsMode = $('jobUnitsModeSel')?.value || 'auto';
    const versesPerChapter = unitsMode === 'fixed' ? (Number($('jobVpc').value) || 10) : 'auto';
    closeModal(); savePrefs({ aiPaneOpen: true });
    await startBackgroundJob({
      action: $('jobTypeSel').value,
      type: $('jobTypeSel').value,
      scriptureId: sc.id,
      ...(chapterNumbers ? { chapterNumbers } : {}),
      unitsMode,
      versesPerChapter,
      concurrency: Number($('jobConcSel')?.value) || 2,
      instruction: $('jobInst').value.trim(),
      autoApplyPerBatch: $('jobAutoSave').checked,
    });
  };
}

async function startBackgroundJob(payload) {
  try {
    const job = await api('/api/ai/jobs', { method: 'POST', body: JSON.stringify(payload) });
    state.activeJobId = job.id;
    state.lastJobId = job.id;
    $('aiJobBox')?.classList.remove('hidden');
    pollJob(job.id);
  } catch (err) { toast(err.message, 'err'); }
}

function pollJob(jobId) {
  clearInterval(state.jobTimer);
  state.activeJobId = jobId;
  state.lastJobId = jobId;
  const jobTaskId = beginActivity('Running AI Agent batch job...', 0);
  let lastAppliedCount = 0;

  const syncDrawerControls = job => {
    const isRunning = job.status === 'running';
    const isPaused = job.status === 'paused';
    const isStoppedOrFailed = ['stopped', 'cancelled', 'failed', 'completed_with_errors'].includes(job.status);
    const pauseBtn = $('btnPauseResumeJob');
    const cancelBtn = $('btnCancelJob');
    const retryBtn = $('btnRetryJob');
    if (pauseBtn) {
      pauseBtn.classList.toggle('hidden', !(isRunning || isPaused));
      pauseBtn.textContent = isPaused ? '▶ Resume' : 'Pause';
    }
    if (cancelBtn) {
      cancelBtn.classList.toggle('hidden', !(isRunning || isPaused));
      cancelBtn.disabled = false;
      cancelBtn.textContent = 'Stop';
    }
    if (retryBtn) {
      retryBtn.classList.toggle('hidden', !isStoppedOrFailed);
    }
  };

  const update = async () => {
    try {
      const job = await api(`/api/ai/jobs/${jobId}`, { silent: true });
      state.activeJobPaused = job.status === 'paused';
      syncDrawerControls(job);
      const pct = job.totalSteps ? Math.min(100, Math.round((job.completedSteps / job.totalSteps) * 100)) : (job.status === 'completed' ? 100 : 0);
      const statusTag = job.status === 'paused' ? '⏸ Paused'
        : (job.status === 'stopped' || job.status === 'cancelled') ? '⏹ Stopped'
        : job.status === 'failed' ? '✗ Failed'
        : job.status === 'completed_with_errors' ? '⚠ Partial'
        : job.status === 'completed' ? '✓ Done'
        : `${pct}%`;
      $('aiJobTitle').textContent = `${job.scriptureTitle} (${job.completedSteps}/${job.totalSteps} · ${statusTag})`;
      $('aiJobBar').style.width = `${pct}%`;
      $('aiJobStatus').textContent = `${job.currentLabel || statusTag} · ${job.appliedCount || job.versesGenerated || 0} saved`;
      $('aiJobLogs').innerHTML = (job.logs || []).slice(-6).map(l => `<div>${esc(l)}</div>`).join('');
      updateActivity(jobTaskId, `AI Agent: ${job.scriptureTitle} (${statusTag})`, pct);
      if (job.autoApplyPerBatch && (job.appliedCount || 0) > lastAppliedCount) { lastAppliedCount = job.appliedCount || 0; refreshTree().catch(() => {}); }
      if (!['running', 'paused'].includes(job.status)) {
        clearInterval(state.jobTimer); endActivity(jobTaskId); state.activeJobId = null;
        if (job.autoApplyPerBatch && (job.appliedCount || 0) > 0) {
          await refreshTree();
          if (job.collection) {
            if (state.tab === 'knowledge' && state.knowledgeCollection === job.collection) { await loadGenericList(job.collection); renderKnowledgeOverview(job.collection); }
            else if (state.tab === 'calendar_events' && job.collection === 'calendar_events') { await loadGenericList('calendar_events'); renderCalendarDataTable(); }
            else if (state.tab === 'database') await openDatabaseTab();
          } else if (state.selection?.scriptureId === job.scriptureId) {
            if (state.selection.type === 'chapter' && state.selection.id) await openChapter(state.selection.id);
            else if (state.selection.type === 'scripture') await openScripture(job.scriptureId);
          }
        }
        if (job.status === 'stopped' || job.status === 'cancelled') {
          $('aiOutput').innerHTML = `
            <div class="ai-stopped-box">
              <div style="display:flex;align-items:center;justify-content:space-between;gap:8px">
                <strong style="color:var(--warn)">⏹ Batch Job Stopped</strong>
                <button type="button" class="btn btn-xs btn-ai solid" id="btnDrawerRetryStoppedJob">↻ Retry Remaining</button>
              </div>
              <div class="muted" style="font-size:12px">${esc(job.result?.reply || `Stopped after ${job.completedSteps}/${job.totalSteps} batches. Saved items are preserved.`)}</div>
            </div>
          `;
          $('btnDrawerRetryStoppedJob')?.addEventListener('click', handleRetryJob);
          toast(`AI Agent job stopped (${job.appliedCount || 0} saved).`);
        } else if (job.status === 'completed' || job.status === 'completed_with_errors' || job.versesGenerated > 0) {
          state.aiPending = job.autoApplyPerBatch ? null : job.result;
          renderAiPreview(job.result, { alreadyApplied: Boolean(job.autoApplyPerBatch && job.appliedCount > 0) });
          if (job.status === 'completed') {
            toast(`AI Agent completed (${job.appliedCount || job.versesGenerated} saved)`, 'ok');
          } else if (job.error) {
            toast(`AI Agent stopped after ${job.appliedCount || job.versesGenerated} saved: ${job.error}`, 'err');
          }
        } else if (job.error) toast(job.error, 'err');
      }
    } catch { clearInterval(state.jobTimer); endActivity(jobTaskId); }
  };
  update(); state.jobTimer = setInterval(update, 1400);
}

async function handleCancelJob() {
  if (!state.activeJobId) return;
  const btn = $('btnCancelJob');
  if (btn) { btn.disabled = true; btn.textContent = 'Stopping...'; }
  await api(`/api/ai/jobs/${state.activeJobId}/cancel`, { method: 'POST' });
  toast('Stopping AI Agent job...');
}

async function handlePauseResumeJob() {
  if (!state.activeJobId) return;
  const endpoint = state.activeJobPaused ? 'resume' : 'pause';
  await api(`/api/ai/jobs/${state.activeJobId}/${endpoint}`, { method: 'POST' });
  state.activeJobPaused = !state.activeJobPaused;
  if ($('btnPauseResumeJob')) $('btnPauseResumeJob').textContent = state.activeJobPaused ? '▶ Resume' : 'Pause';
  toast(state.activeJobPaused ? 'AI Agent job paused.' : 'AI Agent job resumed.', 'ok');
}

async function handleRetryJob() {
  const id = state.lastJobId;
  if (!id) return toast('No stopped/failed job to retry.', 'err');
  try {
    const newJob = await api(`/api/ai/jobs/${encodeURIComponent(id)}/retry`, { method: 'POST' });
    state.activeJobId = newJob.id;
    state.lastJobId = newJob.id;
    $('aiJobBox')?.classList.remove('hidden');
    pollJob(newJob.id);
    toast('Retrying remaining batches...', 'ok');
  } catch (err) { toast(err.message, 'err'); }
}

function openAiPromptsModal() {
  if (!window.AtmaPromptLibrary) return toast('Prompt Library failed to load.', 'err');
  window.AtmaPromptLibrary.renderPromptLibraryModal({
    openModal,
    closeModal,
    toast,
    esc,
    async sendToAgent(promptText, { autoPlan = false } = {}) {
      await openAiAgentTab({ mode: 'mission', prompt: promptText, autoPlan });
      toast(autoPlan ? 'Planning staged batch mission in AI Agent...' : 'Prompt loaded in AI Agent tab!', 'ok');
    },
    setAiMode(mode, opts = {}) {
      if (mode === 'source') {
        openAiAgentTab({
          mode: 'source_import',
          sourcePatch: {
            targetType: opts.target || 'auto',
            updateMode: opts.updateMode || 'preserve_upsert',
            ...(opts.text !== undefined ? { sourceText: opts.text } : {}),
          },
        });
        return;
      }
      savePrefs({ aiPaneOpen: true });
      $('aiModePrompt')?.classList.remove('hidden');
    },
    applyPromptToAi(promptText) {
      if (state.tab === 'ai_agent') {
        openAiAgentTab({ mode: 'mission', prompt: promptText });
        return;
      }
      savePrefs({ aiPaneOpen: true });
      $('aiModePrompt')?.classList.remove('hidden');
      if ($('aiPromptInput')) {
        $('aiPromptInput').value = promptText;
        $('aiPromptInput').focus();
      }
    },
    async runPromptNow() {
      await handleAiPrompt();
    },
  });
}

// ---- Settings, Audit, Undo & Sync ----
const TIER_LABEL = { free: 'Free', paid: 'Paid', 'free+paid': 'Free + Paid', local: 'Local', custom: 'Custom' };

function openStudioSettingsModal(focusSection = 'general') {
  const p = state.prefs;
  const st = state.aiStatus || { provider: 'gemini', model: 'gemini-3.8-flash-lite', models: [], providers: [] };
  openModal('Studio Settings', `
    <div style="display:flex;flex-direction:column;gap:14px">
      <div class="card" style="margin:0">
        <div class="stat-label" style="margin-bottom:10px">Appearance &amp; Display</div>
        <div class="form-grid">
          <label>Color Theme
            <select id="setTheme">
              <option value="light" ${p.theme === 'light' ? 'selected' : ''}>Light</option>
              <option value="dark" ${p.theme === 'dark' ? 'selected' : ''}>Dark</option>
              <option value="system" ${p.theme === 'system' ? 'selected' : ''}>System Default</option>
            </select>
          </label>
          <label>UI Density
            <select id="setDensity">
              <option value="comfortable" ${p.density === 'comfortable' ? 'selected' : ''}>Comfortable</option>
              <option value="compact" ${p.density === 'compact' ? 'selected' : ''}>Compact</option>
            </select>
          </label>
          <label>
            <span class="label-row"><span>Devanagari Font Size</span><span class="pill" id="setFontVal">${Number(p.devFontSize) || 15}px</span></span>
            <input type="range" id="setDevFont" min="13" max="22" step="1" value="${Number(p.devFontSize) || 15}" style="padding:0" />
          </label>
          <label>Default Language View
            <select id="setDefLang">
              <option value="all" ${p.defaultLang === 'all' ? 'selected' : ''}>All (EN·NE·HI)</option>
              <option value="en" ${p.defaultLang === 'en' ? 'selected' : ''}>English</option>
              <option value="ne" ${p.defaultLang === 'ne' ? 'selected' : ''}>Nepali</option>
              <option value="hi" ${p.defaultLang === 'hi' ? 'selected' : ''}>Hindi</option>
              <option value="sa" ${p.defaultLang === 'sa' ? 'selected' : ''}>Sanskrit</option>
            </select>
          </label>
        </div>
      </div>

      <div class="card" style="margin:0">
        <div class="stat-label" style="margin-bottom:10px">Workspace &amp; Mode</div>
        <div class="check-grid">
          <label class="check-inline"><input type="checkbox" id="setDevMode" ${p.devMode ? 'checked' : ''} /> Developer Mode (Schema, ER, JSON, Workflows)</label>
          <label class="check-inline"><input type="checkbox" id="setAutoSave" ${p.autoSave !== false ? 'checked' : ''} /> Auto-Save while typing</label>
          <label class="check-inline"><input type="checkbox" id="setRememberNav" ${p.rememberLastView !== false ? 'checked' : ''} /> Reopen last page on startup</label>
          <label class="check-inline"><input type="checkbox" id="setSideCollapsed" ${p.sidebarCollapsed ? 'checked' : ''} /> Collapse Explorer Panel</label>
          <label class="check-inline"><input type="checkbox" id="setAiOpen" ${p.aiPaneOpen !== false ? 'checked' : ''} /> Show AI Assistant Panel</label>
        </div>
        <div class="form-grid" style="margin-top:10px">
          <label>Auto-Save Delay
            <select id="setAutoDelay"><option value="650" ${Number(p.autoSaveDelayMs) === 650 ? 'selected' : ''}>Fast (0.65s)</option><option value="1500" ${Number(p.autoSaveDelayMs) === 1500 ? 'selected' : ''}>Relaxed (1.5s)</option><option value="3000" ${Number(p.autoSaveDelayMs) === 3000 ? 'selected' : ''}>Calm (3s)</option></select>
          </label>
          <div style="display:flex;align-items:flex-end;gap:6px">
            <button type="button" class="btn btn-sm" id="btnManualBackup">Create Bundle</button>
            <button type="button" class="btn btn-sm" id="btnResetPrefs">Reset UI</button>
          </div>
        </div>
      </div>

      <div class="card" style="margin:0;${focusSection === 'ai' ? 'border-color:var(--ai)' : ''}">
        <div class="stat-label" style="color:var(--ai);margin-bottom:10px">AI Assistant Provider</div>
        <div class="form-grid">
          <label class="col-span-2">Provider
            <select id="setAiProvider">${(st.providers || []).map(pr => `<option value="${esc(pr.id)}" ${pr.id === st.provider ? 'selected' : ''}>${esc(pr.label)} — ${esc(TIER_LABEL[pr.tier] || pr.tier)}${pr.hasKey ? ' ✓' : ''}</option>`).join('')}</select>
          </label>
          <label class="col-span-2 hidden" id="setGeminiModeWrap">Gemini API Mode
            <select id="setGeminiMode">
              <option value="auto">Auto Pool — AtmaDeepa APIs</option>
              <option value="manual">Manual API — use my key</option>
            </select>
            <span class="muted" id="setGeminiModeHint">Auto rotates through the configured AtmaDeepa Gemini API pool and skips quota-limited APIs.</span>
          </label>
          <label class="col-span-2">Model<select id="setAiModel"></select></label>
          <label class="col-span-2 hidden" id="setAiCustomModelWrap">Custom Model ID<input type="text" id="setAiCustomModel" /></label>
          <label class="col-span-2 hidden" id="setAiBaseWrap">Base URL<input type="text" id="setAiBase" /></label>
          <label class="col-span-2" id="setAiKeyWrap"><span id="setAiKeyLabel">API Key</span><input type="password" id="setAiKey" /></label>
          <div class="col-span-2" style="display:flex;gap:8px;flex-wrap:wrap;align-items:center">
            <a class="btn btn-sm" id="btnOpenKeyPage" href="#" target="_blank" rel="noopener noreferrer">Get API Key ↗</a>
            <a class="btn btn-sm" id="btnOpenModelDocs" href="#" target="_blank" rel="noopener noreferrer">Model Docs ↗</a>
            <span class="muted" id="setAiKeyState"></span>
          </div>
        </div>
      </div>
    </div>
    <div style="display:flex;justify-content:flex-end;gap:8px;margin-top:14px">
      <button class="btn" onclick="closeModal()">Cancel</button>
      <button class="btn btn-primary" id="btnSaveStudioSet">Save Settings</button>
    </div>
  `);

  $('setTheme').onchange = e => savePrefs({ theme: e.target.value });
  $('setDensity').onchange = e => savePrefs({ density: e.target.value });
  $('setDevFont').oninput = e => { $('setFontVal').textContent = `${e.target.value}px`; savePrefs({ devFontSize: Number(e.target.value) }); };

  const refreshProviderUi = () => {
    const pr = (st.providers || []).find(x => x.id === $('setAiProvider').value) || {};
    const isGemini = pr.id === 'gemini';
    $('setGeminiModeWrap').classList.toggle('hidden', !isGemini);
    $('setGeminiMode').value = st.geminiMode === 'manual' ? 'manual' : 'auto';
    $('setGeminiModeHint').textContent = isGemini && $('setGeminiMode').value === 'auto'
      ? `Auto rotates through ${st.firebasePoolSize || 0} configured AtmaDeepa Gemini API(s) and skips quota-limited APIs.`
      : 'Manual mode uses only the API key entered below.';
    const saved = (st.savedModels || {})[pr.id] || (pr.id === st.provider ? st.model : '') || (pr.models?.[0]?.id || '');
    const inList = (pr.models || []).some(m => m.id === saved);
    $('setAiModel').innerHTML = (pr.models || []).map(m => `<option value="${esc(m.id)}" ${m.id === saved ? 'selected' : ''}>${esc(m.label)}</option>`).join('')
      + `<option value="__custom__" ${!inList && saved ? 'selected' : ''}>Custom model ID…</option>`;
    $('setAiCustomModelWrap').classList.toggle('hidden', $('setAiModel').value !== '__custom__');
    $('setAiCustomModel').value = !inList ? saved : '';
    $('setAiBaseWrap').classList.toggle('hidden', !(pr.customBase || pr.id === 'ollama'));
    $('setAiBase').value = (st.baseUrls || {})[pr.id] || '';
    $('setAiKeyWrap').classList.toggle('hidden', Boolean(pr.noKey));
    $('setAiKey').placeholder = pr.hasKey ? 'Saved ✓ — leave blank to keep' : (pr.keyHint || 'API key');
    $('setAiKeyLabel').textContent = `${pr.label || 'Provider'} API Key` + (pr.id === 'gemini' && st.firebasePoolSize ? ` (connected to ${st.firebasePoolSize}-key pool ✓)` : '');
    $('setAiKeyState').textContent = pr.noKey ? 'Local Ollama' : (pr.hasKey ? 'Key saved ✓' : 'No key saved');
    const keyBtn = $('btnOpenKeyPage'); keyBtn.href = pr.keyUrl || '#'; keyBtn.classList.toggle('hidden', !pr.keyUrl);
    const docBtn = $('btnOpenModelDocs'); docBtn.href = pr.docsUrl || '#'; docBtn.classList.toggle('hidden', !pr.docsUrl);
  };
  $('setAiProvider').onchange = refreshProviderUi;
  $('setGeminiMode').onchange = () => {
    $('setGeminiModeHint').textContent = $('setGeminiMode').value === 'auto'
      ? `Auto rotates through ${st.firebasePoolSize || 0} configured AtmaDeepa Gemini API(s) and skips quota-limited APIs.`
      : 'Manual mode uses only the API key entered below.';
  };
  $('setAiModel').onchange = () => $('setAiCustomModelWrap').classList.toggle('hidden', $('setAiModel').value !== '__custom__');
  refreshProviderUi();

  $('btnManualBackup').onclick = async () => { try { await api('/api/cloud/export-bundle', { method: 'POST' }); toast('Bundle updated', 'ok'); } catch (err) { toast(err.message, 'err'); } };
  $('btnResetPrefs').onclick = () => { savePrefs({ ...DEFAULT_PREFS, lastNav: state.prefs.lastNav }); closeModal(); openStudioSettingsModal(focusSection); toast('UI reset'); };
  $('btnSaveStudioSet').onclick = async () => {
    try {
      const nextDev = $('setDevMode').checked;
      savePrefs({
        theme: $('setTheme').value, density: $('setDensity').value, devFontSize: Number($('setDevFont').value) || 15,
        defaultLang: $('setDefLang').value, devMode: nextDev, autoSave: $('setAutoSave').checked,
        autoSaveDelayMs: Number($('setAutoDelay').value) || 650, sidebarCollapsed: $('setSideCollapsed').checked,
        aiPaneOpen: $('setAiOpen').checked, rememberLastView: $('setRememberNav').checked,
      });
      const modelVal = $('setAiModel').value === '__custom__' ? $('setAiCustomModel').value.trim() : $('setAiModel').value;
      const payload = { provider: $('setAiProvider').value, model: modelVal, geminiMode: $('setGeminiMode').value };
      if ($('setAiKey').value.trim()) payload.apiKey = $('setAiKey').value.trim();
      if (!$('setAiBaseWrap').classList.contains('hidden')) payload.baseUrl = $('setAiBase').value.trim();
      state.aiStatus = await api('/api/ai/config', { method: 'POST', body: JSON.stringify(payload) });
      await refreshAiStatus();
      closeModal();
      toast('Settings saved!', 'ok');
    } catch (err) { toast(err.message, 'err'); }
  };
}

async function refreshViewAfterHistoryOp() {
  await refreshTree();
  const sel = state.selection;
  try {
    if (state.tab === 'home') {
      renderHomeDashboard();
      return;
    }
    if (state.tab === 'database') {
      await openDatabaseTab();
      return;
    }
    if (state.tab === 'workflows') {
      await openWorkflowsTab();
      return;
    }
    if (state.tab === 'calendar_events') {
      await loadGenericList('calendar_events');
      if (sel?.type === 'generic' && sel.collection === 'calendar_events' && sel.id && sel.id !== 'new') {
        const item = state.genericItems.find(x => x.id === sel.id);
        if (item) { openGenericEditor('calendar_events', item); return; }
      }
      renderCalendarDataTable();
      return;
    }
    if (state.tab === 'knowledge') {
      const col = sel?.collection || state.knowledgeCollection;
      state.knowledgeCollection = col;
      await loadGenericList(col);
      if (sel?.type === 'generic' && sel.id && sel.id !== 'new') {
        const item = state.genericItems.find(x => x.id === sel.id);
        if (item) { openGenericEditor(col, item); return; }
      }
      $('editorContent').classList.add('hidden');
      $('emptyState').classList.remove('hidden');
      state.selection = { type: 'generic', collection: col, id: 'new' };
      updateAiContext();
      return;
    }
    if (sel?.type === 'verse' && sel.id) {
      await openVerse(sel.id).catch(async () => {
        const chId = findChapterId(sel.scriptureId, sel.chapterNumber);
        if (chId) await openChapter(chId);
        else { $('editorContent').classList.add('hidden'); $('emptyState').classList.remove('hidden'); state.selection = null; }
      });
      return;
    }
    if (sel?.type === 'reading_block' && sel.id) {
      await openReadingBlock(sel.id).catch(async () => {
        const chId = findChapterId(sel.scriptureId, sel.chapterNumber);
        if (chId) await openChapter(chId);
        else { $('editorContent').classList.add('hidden'); $('emptyState').classList.remove('hidden'); state.selection = null; }
      });
      return;
    }
    if (sel?.type === 'vidhi_step' && sel.id) {
      await openVidhiStep(sel.id).catch(async () => {
        const chId = findChapterId(sel.scriptureId, sel.chapterNumber);
        if (chId) await openChapter(chId);
        else { $('editorContent').classList.add('hidden'); $('emptyState').classList.remove('hidden'); state.selection = null; }
      });
      return;
    }
    if (sel?.type === 'chapter' && sel.id) {
      await openChapter(sel.id).catch(async () => {
        if (sel.scriptureId) await openScripture(sel.scriptureId).catch(() => {});
        else { $('editorContent').classList.add('hidden'); $('emptyState').classList.remove('hidden'); state.selection = null; }
      });
      return;
    }
    if (sel?.type === 'scripture' && sel.id) {
      await openScripture(sel.id).catch(() => {
        $('editorContent').classList.add('hidden'); $('emptyState').classList.remove('hidden'); state.selection = null;
      });
      return;
    }
    if (sel?.type === 'category' && sel.id) {
      const cat = state.tree?.categories?.find(c => c.code === sel.id);
      if (cat) openCategoryForm(cat);
      else { $('editorContent').classList.add('hidden'); $('emptyState').classList.remove('hidden'); state.selection = null; }
      return;
    }
  } catch {
    $('editorContent').classList.add('hidden');
    $('emptyState').classList.remove('hidden');
  }
}

let _historyOpInFlight = false;
async function handleUndo() {
  if (_historyOpInFlight) return;
  _historyOpInFlight = true;
  try {
    cancelPendingAutoSave();
    const res = await api('/api/undo', { method: 'POST', activityLabel: 'Undoing change...' });
    await refreshViewAfterHistoryOp(res);
    setSaveStatus('Undone (Ctrl+Shift+Z to redo)');
    toast(`Undone: ${res.label || 'last change'}`, 'ok');
  } catch (err) {
    toast(err.message || 'Nothing to undo', err.message === 'Nothing to undo.' ? '' : 'err');
  } finally {
    _historyOpInFlight = false;
  }
}

async function handleRedo() {
  if (_historyOpInFlight) return;
  _historyOpInFlight = true;
  try {
    cancelPendingAutoSave();
    const res = await api('/api/redo', { method: 'POST', activityLabel: 'Redoing change...' });
    await refreshViewAfterHistoryOp(res);
    setSaveStatus('Redone');
    toast(`Redone: ${res.label || 'change'}`, 'ok');
  } catch (err) {
    toast(err.message || 'Nothing to redo', err.message === 'Nothing to redo.' ? '' : 'err');
  } finally {
    _historyOpInFlight = false;
  }
}

async function openAuditModal() {
  const report = await api('/api/audit');
  openModal('Database Health Check', `
    <div style="display:flex;gap:8px;margin-bottom:12px">
      <span class="pill ${report.errorCount ? 'pill-danger' : 'pill-ok'}">Errors: ${report.errorCount}</span>
      <span class="pill pill-warn">Warnings: ${report.warningCount}</span>
    </div>
    ${report.errors.length ? `<h4>Blocking Errors</h4><div class="ai-preview-list">${report.errors.map(e => `<div class="ai-preview-item" style="display:flex;justify-content:space-between;align-items:center"><span>${esc(e.message)}</span><button class="btn btn-xs" data-jump-type="${esc(e.type)}" data-jump-id="${esc(e.id)}">Open</button></div>`).join('')}</div>` : '<p style="color:var(--ok);font-weight:600">Zero blocking errors! Database is structurally clean.</p>'}
    ${report.warnings.length ? `<h4>Optional Refinements (${report.warnings.length})</h4><div class="ai-preview-list">${report.warnings.slice(0, 50).map(w => `<div class="ai-preview-item" style="display:flex;justify-content:space-between;align-items:center"><span>${esc(w.message)}</span><button class="btn btn-xs" data-jump-type="${esc(w.type)}" data-jump-id="${esc(w.id)}">Open</button></div>`).join('')}</div>` : ''}
  `);
  $('modalBody').querySelectorAll('[data-jump-id]').forEach(btn => {
    btn.onclick = async () => {
      closeModal(); switchTab('scriptures');
      const t = btn.dataset.jumpType, id = btn.dataset.jumpId;
      if (t === 'scripture') await openScripture(id);
      else if (t === 'chapter') await openChapter(id);
      else if (t === 'verse') await openVerse(id);
      else if (t === 'reading_block') await openReadingBlock(id);
      else if (t === 'vidhi_step') await openVidhiStep(id);
    };
  });
}

function getNextFirestoreQuotaReset(now = new Date()) {
  const fmtParts = new Intl.DateTimeFormat('en-US', { timeZone: 'America/Los_Angeles', year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit', second: '2-digit', hour12: false });
  const toMap = d => Object.fromEntries(fmtParts.formatToParts(d).map(p => [p.type, Number(p.value)]));
  const ptNow = toMap(now);
  const nextUtcGuess = new Date(Date.UTC(ptNow.year, ptNow.month - 1, ptNow.day + 1, 8, 0, 0));
  const ptGuess = toMap(nextUtcGuess);
  let resetAt = new Date(nextUtcGuess.getTime() - ((ptGuess.hour === 24 ? 0 : ptGuess.hour) * 3600 + ptGuess.minute * 60 + ptGuess.second) * 1000);
  return { resetAt, localTimeStr: resetAt.toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' }), localDayLabel: resetAt.toDateString() === now.toDateString() ? 'Today' : 'Tomorrow' };
}
function formatCountdownHms(ms) {
  const sTot = Math.max(0, Math.floor(ms / 1000)), pad = n => String(n).padStart(2, '0');
  return `${pad(Math.floor(sTot / 3600))}h ${pad(Math.floor((sTot % 3600) / 60))}m ${pad(sTot % 60)}s`;
}

async function openSyncModal(opts = {}) {
  stopSyncQuotaTimer();
  if (!opts.preserveBanner) openModal('Cloud Sync & Publish', '<div class="muted">Connecting to Firebase...</div>');
  try {
    const st = await api('/api/cloud/status');
    const cols = ['scriptures', 'chapters', 'verses', 'reading_blocks', 'vidhi_steps', 'dictionary', 'concepts', 'faqs', 'canon', 'calendar_events'];
    const rd = st.releaseDelta || {};
    const changedCols = Object.entries(st.delta?.byCollection || {}).filter(([, c]) => (c.write || 0) + (c.delete || 0) > 0).map(([col, c]) => `${col}: ${c.write ? `+${c.write}` : ''}${c.delete ? ` -${c.delete}` : ''}`.trim());
    const deltaBreakdown = changedCols.length ? changedCols.join(' · ') : 'Everything synced';
    const isQuotaExceeded = !st.connected && /RESOURCE_EXHAUSTED|Quota exceeded/i.test(String(st.error || ''));
    const resetInfo = isQuotaExceeded ? getNextFirestoreQuotaReset() : null;
    const totalPendingOps = (st.delta?.toWrite || 0) + (st.delta?.toDelete || 0);
    const hasCloudMismatch = Boolean(st.cloudCounts && cols.some(c => st.cloudCounts[c] !== (st.localCounts?.[c] ?? 0)));

    $('modalBody').innerHTML = `
      <div style="display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:6px;margin-bottom:10px">
        <div><strong>Project:</strong> <code class="mono">${esc(st.projectId)}</code> · ${st.connected ? '<span style="color:var(--ok);font-weight:700">Connected</span>' : `<span style="color:var(--danger)">Offline (${esc(st.error)})</span>`}</div>
        <div class="muted">Live Release: <strong>${esc(st.latestRelease?.version || 'None')}</strong></div>
      </div>

      ${isQuotaExceeded ? `
        <div style="display:flex;align-items:center;justify-content:space-between;flex-wrap:wrap;gap:8px;padding:8px 12px;margin-bottom:10px;border-radius:8px;background:var(--warn-soft);color:var(--warn);font-size:12px">
          <span><strong>Daily Firebase Free Quota Reached</strong> — Resets ${esc(resetInfo.localDayLabel)} at ${esc(resetInfo.localTimeStr)}</span>
          <span><strong id="syncQuotaCountdown" class="mono">${esc(formatCountdownHms(resetInfo.resetAt.getTime() - Date.now()))}</strong> <button type="button" class="btn btn-xs" id="btnQuotaRetry">Retry</button></span>
        </div>
      ` : ''}

      <div class="sync-card" style="margin-bottom:12px;border-color:var(--accent-border)">
        <div style="display:flex;justify-content:space-between;align-items:center;gap:12px;flex-wrap:wrap">
          <div style="flex:1;min-width:220px">
            <h4 style="margin:0 0 4px">1-Click Delta Sync &amp; Publish</h4>
            <p>${totalPendingOps > 0 ? `Syncs ${totalPendingOps} changed doc(s) (${esc(deltaBreakdown)}) and publishes v${esc(st.suggestedNextVersion)}.` : (hasCloudMismatch || (rd.changedCount || 0) > 0 ? `Publishes ${rd.changedCount || 0} delta change(s) in v${esc(st.suggestedNextVersion)}.` : 'All changes are already live!')}</p>
          </div>
          <button class="btn btn-primary" id="btnOneClickPublish" ${st.connected && (totalPendingOps > 0 || hasCloudMismatch || (rd.changedCount || 0) > 0) ? '' : 'disabled'}>
            ${(totalPendingOps > 0 || hasCloudMismatch || (rd.changedCount || 0) > 0) ? 'Sync Delta & Publish' : 'Everything Synced'}
          </button>
        </div>
      </div>

      <div class="table-wrap" style="margin-bottom:12px">
        <table class="data-table">
          <thead><tr><th>Table</th><th>Local Studio</th><th>Pending</th><th>Live Cloud</th><th>Release</th></tr></thead>
          <tbody>
            ${cols.map(c => {
              const dc = st.delta?.byCollection?.[c] || { write: 0, delete: 0 };
              const dText = (dc.write || dc.delete) ? `<span style="color:var(--accent);font-weight:700">${dc.write ? `+${dc.write} ` : ''}${dc.delete ? `-${dc.delete}` : ''}</span>` : '<span class="muted">0</span>';
              return `<tr><td><code class="mono">${c}</code></td><td>${st.localCounts?.[c] ?? 0}</td><td>${dText}</td><td>${st.cloudCounts ? st.cloudCounts[c] : '—'}</td><td>${st.latestRelease?.counts?.[c] ?? '—'}</td></tr>`;
            }).join('')}
          </tbody>
        </table>
      </div>

      <details class="studio-advanced">
        <summary>Advanced Sync, Bundle &amp; Release Options</summary>
        <div class="sync-grid">
          <div class="sync-card">
            <h4>Offline Bundle &amp; GitHub Media</h4>
            <p>Pack compressed bundles${st.bundle ? ` (${st.bundle.sizeMB} MB)` : ''} and push <code>cloud_data/</code> to GitHub.</p>
            <div style="display:flex;gap:6px"><button class="btn btn-sm" id="btnBuildBundle" style="flex:1">Build Bundle</button><button class="btn btn-sm btn-primary" id="btnPushGithub" style="flex:1">Push GitHub</button></div>
          </div>
          <div class="sync-card">
            <h4>Push Delta to Firestore</h4>
            <p>Pending: ${st.delta.toWrite} writes, ${st.delta.toDelete} deletes.</p>
            <label class="check-inline" style="font-size:11.5px"><input type="checkbox" id="chkPushGitDelta" ${st.mediaStatus?.mediaChanged ? 'checked' : ''} /> Push media (${st.mediaStatus?.mediaChanged || 0})</label>
            <button class="btn btn-sm btn-primary" id="btnPushDelta" ${st.connected && (totalPendingOps > 0 || hasCloudMismatch) ? '' : 'disabled'}>Push Changes</button>
          </div>
          <div class="sync-card">
            <h4>Custom Release Publish</h4>
            <div class="form-row-2"><input type="text" id="pubVersion" value="${esc(st.suggestedNextVersion)}" /><input type="text" id="pubNotes" placeholder="Release notes..." /></div>
            <div style="display:flex;gap:10px;flex-wrap:wrap"><label class="check-inline" style="font-size:11.5px"><input type="checkbox" id="chkFullSnapshot" ${rd.recommendedMode === 'full' ? 'checked' : ''} /> Full Snapshot</label><label class="check-inline" style="font-size:11.5px"><input type="checkbox" id="chkPushGitRelease" /> Push GitHub</label></div>
            <button class="btn btn-sm btn-primary" id="btnPublishRel" ${st.connected ? '' : 'disabled'}>Publish Release</button>
          </div>
          <div class="sync-card">
            <h4>Pull from Firebase</h4>
            <p>Download cloud collections into this Studio.</p>
            <div style="display:flex;gap:6px"><button class="btn btn-sm" id="btnPullMerge" style="flex:1" ${st.connected ? '' : 'disabled'}>Smart Merge</button><button class="btn btn-sm" id="btnPullReplace" style="flex:1" ${st.connected ? '' : 'disabled'}>Replace Local</button></div>
          </div>
        </div>
      </details>
      <div id="syncOpLog" style="margin-top:10px">${opts.statusBannerHtml || ''}</div>
    `;

    if (isQuotaExceeded && resetInfo) {
      $('btnQuotaRetry')?.addEventListener('click', () => openSyncModal());
      _syncQuotaTimer = setInterval(() => {
        const left = resetInfo.resetAt.getTime() - Date.now();
        if (!$('syncQuotaCountdown') || $('modalBackdrop').classList.contains('hidden')) { stopSyncQuotaTimer(); return; }
        $('syncQuotaCountdown').textContent = left <= 0 ? '00h 00m 00s' : formatCountdownHms(left);
      }, 1000);
    }

    const logEl = $('syncOpLog');
    const runOp = async (label, fn) => {
      logEl.innerHTML = renderProgressBoxHtml(label);
      try {
        const msg = await withActivity(label, fn);
        toast(msg, 'ok');
        await openSyncModal({ preserveBanner: true, statusBannerHtml: `<div class="op-progress-box" style="border-color:var(--ok)"><span style="color:var(--ok);font-weight:600">✓ ${esc(msg)}</span></div>` });
      } catch (err) {
        logEl.innerHTML = `<div class="op-progress-box" style="border-color:var(--danger)"><span style="color:var(--danger);font-weight:600">✕ ${esc(err.message)}</span></div>`;
        toast(err.message, 'err');
      }
    };

    $('btnBuildBundle').onclick = () => runOp('Building compressed bundles...', async () => { const r = await api('/api/cloud/export-bundle', { method: 'POST', silent: true }); return `Built bundle (${r.gzipMB} MB)`; });
    $('btnOneClickPublish').onclick = () => runOp('Syncing delta & publishing...', async () => {
      if (totalPendingOps > 0 || hasCloudMismatch) await api('/api/cloud/push-delta', { method: 'POST', silent: true, body: JSON.stringify({ pushAssets: Boolean(st.mediaStatus?.mediaChanged) }) });
      const r = await api('/api/cloud/publish-release', { method: 'POST', silent: true, body: JSON.stringify({ version: $('pubVersion').value.trim(), releaseNotes: $('pubNotes').value.trim(), releaseMode: 'delta', strictDelta: true, pushGitHub: false }) });
      return `Published v${r.version} (${r.writtenDocs} docs)`;
    });
    $('btnPushGithub').onclick = () => runOp('Pushing assets to GitHub...', async () => (await api('/api/cloud/push-github', { method: 'POST', silent: true })).message);
    $('btnPushDelta').onclick = () => runOp('Syncing to Firestore...', async () => { const r = await api('/api/cloud/push-delta', { method: 'POST', silent: true, body: JSON.stringify({ pushAssets: Boolean($('chkPushGitDelta')?.checked) }) }); return `Synced: ${r.written} written, ${r.deleted} deleted`; });
    $('btnPublishRel').onclick = () => runOp('Publishing release...', async () => {
      const version = $('pubVersion').value.trim(), releaseMode = $('chkFullSnapshot')?.checked ? 'full' : 'delta';
      if (!confirm(`Publish v${version} (${releaseMode})?`)) throw new Error('Cancelled.');
      const r = await api('/api/cloud/publish-release', { method: 'POST', silent: true, body: JSON.stringify({ version, releaseNotes: $('pubNotes').value.trim(), releaseMode, pushGitHub: Boolean($('chkPushGitRelease')?.checked) }) });
      return `Published v${r.version} (${r.writtenDocs} docs)`;
    });
    $('btnPullMerge').onclick = () => runOp('Merging from Firebase...', async () => { const r = await api('/api/cloud/pull', { method: 'POST', silent: true, body: JSON.stringify({ mode: 'merge' }) }); await refreshTree(); return `Merged ${r.pulledCounts.verses} verses`; });
    $('btnPullReplace').onclick = () => runOp('Replacing from Firebase...', async () => {
      if (!confirm('Replace local Studio with live Firebase?')) throw new Error('Cancelled.');
      const r = await api('/api/cloud/pull', { method: 'POST', silent: true, body: JSON.stringify({ mode: 'replace' }) }); await refreshTree(); return `Replaced (${r.pulledCounts.verses} verses)`;
    });
  } catch (err) { $('modalBody').innerHTML = `<div style="color:var(--danger)">${esc(err.message)}</div>`; }
}

// ---- Media & Assets Manager (Paginated, Clean) ----
const ASSET_FOLDERS = [
  ['all', 'All Cloud Assets', 'folder'],
  ['covers', 'Book Covers', 'book'],
  ['missing', 'Missing Covers', 'alert'],
  ['concepts', 'Concept Illustrations', 'sparkles'],
  ['inner_states', 'Inner State Cards', 'compass'],
  ['Scriptures', 'Scripture Banners', 'image'],
  ['audio', 'Audio & Chants', 'volume'],
  ['content', 'App Data Bundles', 'package'],
];

function fmtBytes(b) { return b >= 1048576 ? `${(b / 1048576).toFixed(2)} MB` : `${Math.max(1, Math.round(b / 1024))} KB`; }

async function compressImageBlobOrUrl(src, maxW = 640, maxH = 960) {
  const img = await new Promise((res, rej) => { const im = new Image(); im.crossOrigin = 'anonymous'; im.onload = () => res(im); im.onerror = () => rej(new Error('Image decode failed')); im.src = src; });
  const scale = Math.min(1, maxW / (img.naturalWidth || maxW), maxH / (img.naturalHeight || maxH));
  const canvas = document.createElement('canvas');
  canvas.width = Math.max(1, Math.round((img.naturalWidth || maxW) * scale));
  canvas.height = Math.max(1, Math.round((img.naturalHeight || maxH) * scale));
  const ctx = canvas.getContext('2d'); ctx.imageSmoothingEnabled = true; ctx.imageSmoothingQuality = 'high';
  ctx.drawImage(img, 0, 0, canvas.width, canvas.height);
  const webp = canvas.toDataURL('image/webp', 0.80), jpeg = canvas.toDataURL('image/jpeg', 0.82);
  return [{ dataUrl: jpeg, ext: 'jpg' }, ...(webp.startsWith('data:image/webp') ? [{ dataUrl: webp, ext: 'webp' }] : [])].sort((a, b) => a.dataUrl.length - b.dataUrl.length)[0];
}

async function loadAssetsManager() {
  state.selection = { type: 'assets', folder: state.assetFolder, id: state.assetFolder };
  updateAiContext();
  const q = $('treeFilter')?.value.trim() || '';
  state.assetData = await api(`/api/assets?folder=${encodeURIComponent(state.assetFolder)}&q=${encodeURIComponent(q)}`);
  recordNav({ tab: 'assets', folder: state.assetFolder });
  renderAssetsSidebar();
  renderAssetsWorkspace();
}

function renderAssetsSidebar() {
  const data = state.assetData; if (!data) return;
  if ($('sidebarTitle')) $('sidebarTitle').textContent = 'Media & Assets';
  if ($('treeFilter')) $('treeFilter').placeholder = 'Filter covers, audio...';
  $('sidebarTools')?.classList.add('hidden');
  $('scriptureTreeBtns')?.classList.add('hidden');
  const fc = data.foldersCount || {};
  $('sidebarBody').innerHTML = `
    <div style="padding:4px 2px 8px">
      <button class="btn btn-sm btn-primary btn-block" id="btnSideUploadAsset">+ Upload Asset</button>
    </div>
    ${ASSET_FOLDERS.map(([key, label, iconName]) => {
      const count = key === 'missing' ? (data.missingCovers?.length || 0) : (fc[key] ?? 0);
      return `<div class="tree-row ${state.assetFolder === key ? 'selected' : ''}" data-afolder="${esc(key)}">${ico(iconName, 13)}<span class="tree-label">${esc(label)}</span><span class="tree-badge">${count}</span></div>`;
    }).join('')}
  `;
  $('btnSideUploadAsset').onclick = () => openUploadAssetModal();
  $('sidebarBody').querySelectorAll('[data-afolder]').forEach(row => {
    row.onclick = () => { state.assetFolder = row.dataset.afolder; state.assetLimit = 48; loadAssetsManager(); };
  });
}

function renderAssetsWorkspace() {
  const data = state.assetData; if (!data) return;
  $('emptyState').classList.add('hidden');
  const el = $('editorContent'); el.classList.remove('hidden');
  const pending = data.pendingPushCount || 0;
  const fc = data.foldersCount || {};
  const largeCount = (data.assets || []).filter(a => a.isLargeImage).length;
  const folderLabel = ASSET_FOLDERS.find(x => x[0] === state.assetFolder)?.[1] || 'Assets';
  const curSearch = $('treeFilter')?.value || '';

  let bodyHtml = '';
  if (state.assetFolder === 'missing') {
    bodyHtml = `
      <div class="card" style="margin:0">
        <h3 style="margin:0 0 10px;font-size:15px">Scriptures Without a Cover (${data.missingCovers.length})</h3>
        <div class="table-wrap">
          <table class="data-table">
            <thead><tr><th>Scripture</th><th>Category</th><th style="width:150px">Action</th></tr></thead>
            <tbody>
              ${data.missingCovers.map(s => `<tr><td><strong>${esc(s.titleEnglish)}</strong> <span class="devanagari muted">${esc(s.titleSanskrit)}</span></td><td>${esc(s.category)}</td><td><button class="btn btn-xs btn-primary" data-upload-missing="${esc(s.id)}">Upload Cover</button></td></tr>`).join('') || '<tr><td colspan="3" style="color:var(--ok);font-weight:600">Every scripture has a cover image!</td></tr>'}
            </tbody>
          </table>
        </div>
      </div>
    `;
  } else {
    const visibleAssets = data.assets.slice(0, state.assetLimit);
    const hasMore = data.assets.length > visibleAssets.length;
    bodyHtml = `
      <div class="asset-grid">
        ${visibleAssets.map(a => `
          <div class="asset-card">
            <div class="asset-preview ${a.isAudio ? 'audio-preview' : ''}">
              ${a.isImage ? `<img src="${esc(a.url)}" loading="lazy" alt="${esc(a.filename)}" />` : a.isAudio ? `<audio controls preload="none" src="${esc(a.url)}"></audio>` : `<div class="muted" style="font-weight:700">${esc(a.ext.toUpperCase())}</div>`}
              <span class="asset-badge-corner ${a.gitStatus ? '' : 'ok'}">${a.gitStatus ? (a.gitStatus === '??' ? 'New' : 'Updated') : 'Synced'}</span>
            </div>
            <div class="asset-body">
              <div class="asset-name">${esc(a.filename)}</div>
              <div class="asset-meta">${esc(a.folder)} · ${fmtBytes(a.bytes)}${a.isLargeImage ? ' <span style="color:var(--warn);font-weight:700">(Large)</span>' : ''}</div>
              ${a.linkedTo ? `<div class="asset-meta" style="color:var(--accent)">Linked: ${esc(a.linkedTo.title)}</div>` : ''}
              <div class="asset-actions">
                <button class="btn btn-xs" data-areplace="${esc(a.relPath)}" data-afolder="${esc(a.folder)}" data-alink="${esc(a.linkedTo?.id || '')}">Replace</button>
                ${a.isImage && a.isLargeImage ? `<button class="btn btn-xs btn-ai" data-ashrink="${esc(a.relPath)}" data-aurl="${esc(a.url)}" data-afolder="${esc(a.folder)}" data-alink="${esc(a.linkedTo?.id || '')}">Shrink</button>` : ''}
                <button class="btn btn-xs btn-danger" data-adel="${esc(a.relPath)}">${ico('trash', 11)}</button>
              </div>
            </div>
          </div>
        `).join('') || '<div class="card muted">No matching assets in this folder.</div>'}
      </div>
      ${hasMore ? `<div style="text-align:center;margin-top:14px"><button class="btn btn-sm" id="btnAssetsLoadMore">Show More (${data.assets.length - visibleAssets.length} remaining)</button></div>` : ''}
    `;
  }

  el.innerHTML = `
    <div class="dash-wrap">
      <div class="dash-hero">
        <div>
          <div class="editor-breadcrumb">Cloud Media &amp; Illustrations (<code>cloud_data/</code>)</div>
          <h1 class="dash-hero-title">${esc(folderLabel)} (${state.assetFolder === 'missing' ? data.missingCovers.length : data.assets.length})</h1>
          <p class="dash-hero-sub">Manage book covers, reader banners, concept illustrations, audio chants &amp; GitHub media push</p>
        </div>
        <div style="display:flex;gap:7px;flex-wrap:wrap">
          <button class="btn btn-sm btn-primary" id="btnAssetUploadTop">+ Upload Asset</button>
          <button class="btn btn-sm" id="btnAssetRebuild">${ico('package', 13)} Rebuild Bundle</button>
          <button class="btn btn-sm ${pending ? 'btn-accent' : ''}" id="btnAssetPushAll">${ico('cloud', 13)} Push GitHub ${pending ? `(${pending})` : ''}</button>
        </div>
      </div>

      <div class="dash-stats">
        <div class="stat-card"><div class="stat-label">All Cloud Assets</div><div class="stat-val">${fc.all || 0}</div><div class="stat-sub">${fc.covers || 0} Covers · ${fc.concepts || 0} Concepts · ${fc.audio || 0} Audio</div></div>
        <div class="stat-card"><div class="stat-label">Pending GitHub Push</div><div class="stat-val" style="color:${pending ? 'var(--warn)' : 'var(--ok)'}">${pending}</div><div class="stat-sub">${pending ? 'Ready to push to main' : 'All assets synced'}</div></div>
        <div class="stat-card"><div class="stat-label">Missing Covers</div><div class="stat-val" style="color:${data.missingCovers?.length ? 'var(--warn)' : 'var(--ok)'}">${data.missingCovers?.length || 0}</div><div class="stat-sub">Scriptures without cover art</div></div>
        <div class="stat-card"><div class="stat-label">Large Images (&gt;350 KB)</div><div class="stat-val">${largeCount}</div><div class="stat-sub">Use Shrink for fast mobile load</div></div>
      </div>

      <div class="card" style="margin:0;padding:12px 14px">
        <div style="display:flex;align-items:center;justify-content:space-between;gap:10px;flex-wrap:wrap">
          <div class="shelf-filter-row">
            ${ASSET_FOLDERS.map(([key, label]) => {
              const count = key === 'missing' ? (data.missingCovers?.length || 0) : (fc[key] ?? 0);
              return `<button type="button" class="shelf-chip ${state.assetFolder === key ? 'active' : ''}" data-media-folder="${esc(key)}">${esc(label)} <span class="chip-count">${count}</span></button>`;
            }).join('')}
          </div>
          <input type="search" id="mediaInlineSearch" class="shelf-search" placeholder="Search assets..." value="${esc(curSearch)}" />
        </div>
        <div id="assetOpProgress"></div>
      </div>

      ${bodyHtml}
    </div>
  `;

  el.querySelectorAll('[data-media-folder]').forEach(btn => {
    btn.onclick = () => { state.assetFolder = btn.dataset.mediaFolder; state.assetLimit = 48; loadAssetsManager(); };
  });
  const mediaSearch = $('mediaInlineSearch');
  if (mediaSearch) {
    mediaSearch.oninput = async e => {
      const pos = e.target.selectionStart;
      if ($('treeFilter')) $('treeFilter').value = e.target.value;
      $('btnClearTreeFilter')?.classList.toggle('hidden', !e.target.value.trim());
      await loadAssetsManager();
      const next = $('mediaInlineSearch');
      if (next) { next.focus(); try { next.setSelectionRange(pos, pos); } catch {} }
    };
  }

  const runAssetOp = async (label, fn) => {
    if ($('assetOpProgress')) $('assetOpProgress').innerHTML = renderProgressBoxHtml(label);
    try { return await withActivity(label, fn); } finally { if ($('assetOpProgress')) $('assetOpProgress').innerHTML = ''; }
  };

  $('btnAssetUploadTop').onclick = () => openUploadAssetModal();
  $('btnAssetRebuild').onclick = async () => { try { const r = await runAssetOp('Building bundles...', () => api('/api/cloud/export-bundle', { method: 'POST', silent: true })); await loadAssetsManager(); toast(`Rebuilt (${r.gzipMB} MB)`, 'ok'); } catch (e) { toast(e.message, 'err'); } };
  $('btnAssetPushAll').onclick = async () => { try { const r = await runAssetOp('Pushing to GitHub...', () => api('/api/cloud/push-github', { method: 'POST', silent: true })); await loadAssetsManager(); toast(r.message, 'ok'); } catch (e) { toast(e.message, 'err'); } };
  $('btnAssetsLoadMore')?.addEventListener('click', () => { state.assetLimit += 48; renderAssetsWorkspace(); });
  el.querySelectorAll('[data-upload-missing]').forEach(btn => { btn.onclick = () => openUploadAssetModal({ defaultFolder: 'covers', defaultScriptureId: btn.dataset.uploadMissing }); });
  el.querySelectorAll('[data-areplace]').forEach(btn => {
    btn.onclick = () => {
      const rel = btn.dataset.areplace, folder = btn.dataset.afolder, linkId = btn.dataset.alink, parts = rel.split('/'), filename = parts.pop(), subfolder = parts.slice(1).join('/');
      const inp = document.createElement('input'); inp.type = 'file'; inp.accept = folder === 'audio' ? 'audio/*' : 'image/*';
      inp.onchange = async () => { if (inp.files?.[0]) await uploadAndCompressAsset({ file: inp.files[0], folder, subfolder, targetFilename: filename, linkScriptureId: linkId }); };
      inp.click();
    };
  });
  el.querySelectorAll('[data-ashrink]').forEach(btn => {
    btn.onclick = async () => {
      const rel = btn.dataset.ashrink, folder = btn.dataset.afolder, linkId = btn.dataset.alink, parts = rel.split('/'), origName = parts.pop(), stem = origName.replace(/\.[^.]+$/, ''), subfolder = parts.slice(1).join('/');
      try {
        const best = await compressImageBlobOrUrl(btn.dataset.aurl, folder === 'covers' ? 640 : 1080, folder === 'covers' ? 960 : 1080);
        const newName = `${stem}.${best.ext}`;
        await api('/api/assets/upload', { method: 'POST', body: JSON.stringify({ folder, subfolder, filename: newName, dataUrl: best.dataUrl, linkScriptureId: linkId || undefined }) });
        if (newName !== origName && !linkId) await api('/api/assets/delete', { method: 'POST', body: JSON.stringify({ relPath: rel }) });
        await loadAssetsManager(); toast(`Compressed ${origName}`, 'ok');
      } catch (e) { toast(e.message, 'err'); }
    };
  });
  el.querySelectorAll('[data-adel]').forEach(btn => {
    btn.onclick = async () => {
      if (!confirm(`Delete "${btn.dataset.adel}"?`)) return;
      try { await api('/api/assets/delete', { method: 'POST', body: JSON.stringify({ relPath: btn.dataset.adel }) }); await loadAssetsManager(); toast('Deleted asset'); } catch (e) { toast(e.message, 'err'); }
    };
  });
}

function openUploadAssetModal({ defaultFolder, defaultScriptureId } = {}) {
  const folder = defaultFolder || (['covers', 'concepts', 'inner_states', 'Scriptures', 'audio', 'content'].includes(state.assetFolder) ? state.assetFolder : 'covers');
  const scriptures = (state.tree?.categories || []).flatMap(c => c.scriptures || []);
  openModal('Upload App Asset', `
    <div class="form-grid">
      <label>Destination Folder
        <select id="upAssetFolder">
          <option value="covers" ${folder === 'covers' ? 'selected' : ''}>Book Covers (covers/)</option>
          <option value="concepts" ${folder === 'concepts' ? 'selected' : ''}>Concept Illustrations (concepts/)</option>
          <option value="inner_states" ${folder === 'inner_states' ? 'selected' : ''}>Inner States (inner_states/)</option>
          <option value="Scriptures" ${folder === 'Scriptures' ? 'selected' : ''}>Scripture Banners (Scriptures/)</option>
          <option value="audio" ${folder === 'audio' ? 'selected' : ''}>Audio &amp; Chants (audio/)</option>
          <option value="content" ${folder === 'content' ? 'selected' : ''}>App Bundles (content/)</option>
        </select>
      </label>
      <label id="upLinkWrap">Link to Scripture Cover
        <select id="upAssetLink"><option value="">-- Use filename --</option>${scriptures.map(s => `<option value="${esc(s.id)}" ${s.id === defaultScriptureId ? 'selected' : ''}>${esc(s.titleEnglish)}</option>`).join('')}</select>
      </label>
      <label class="col-span-2">Choose File<input type="file" id="upAssetFile" /></label>
    </div>
    <div style="display:flex;justify-content:flex-end;gap:8px;margin-top:14px">
      <button class="btn" onclick="closeModal()">Cancel</button>
      <button class="btn btn-primary" id="btnRunAssetUpload">Upload &amp; Optimize</button>
    </div>
  `);
  const toggleLink = () => { $('upLinkWrap').style.display = $('upAssetFolder').value === 'covers' ? '' : 'none'; };
  toggleLink(); $('upAssetFolder').onchange = toggleLink;
  $('btnRunAssetUpload').onclick = async () => {
    const file = $('upAssetFile').files?.[0]; if (!file) return toast('Choose a file first.', 'err');
    const targetFolder = $('upAssetFolder').value, linkScriptureId = targetFolder === 'covers' ? $('upAssetLink').value : '';
    closeModal();
    await uploadAndCompressAsset({ file, folder: targetFolder, linkScriptureId });
  };
}

async function uploadAndCompressAsset({ file, folder, subfolder = '', targetFilename = '', linkScriptureId = '' }) {
  try {
    let dataUrl, finalName = targetFilename || file.name;
    if (file.type.startsWith('image/') && file.type !== 'image/svg+xml') {
      if (folder === 'covers') {
        const c = await compressCoverImage(file);
        dataUrl = c.dataUrl;
        finalName = `${linkScriptureId || finalName.replace(/\.[^.]+$/, '')}.${c.extLabel}`;
      } else {
        const rawUrl = await new Promise((res, rej) => { const r = new FileReader(); r.onload = () => res(r.result); r.onerror = rej; r.readAsDataURL(file); });
        const forceJpeg = targetFilename && /\.jpe?g$/i.test(targetFilename);
        const best = await compressImageBlobOrUrl(rawUrl, 1080, 1080);
        if (forceJpeg && best.ext !== 'jpg') {
          const im = await new Promise((res, rej) => { const img = new Image(); img.onload = () => res(img); img.onerror = rej; img.src = rawUrl; });
          const sc = Math.min(1, 1080 / (im.naturalWidth || 1080), 1080 / (im.naturalHeight || 1080));
          const cv = document.createElement('canvas'); cv.width = Math.max(1, Math.round((im.naturalWidth || 1080) * sc)); cv.height = Math.max(1, Math.round((im.naturalHeight || 1080) * sc));
          cv.getContext('2d').drawImage(im, 0, 0, cv.width, cv.height);
          dataUrl = cv.toDataURL('image/jpeg', 0.84);
          finalName = `${finalName.replace(/\.[^.]+$/, '')}.jpg`;
        } else {
          dataUrl = best.dataUrl;
          finalName = `${finalName.replace(/\.[^.]+$/, '')}.${best.ext}`;
        }
      }
    } else {
      dataUrl = await new Promise((res, rej) => { const r = new FileReader(); r.onload = () => res(r.result); r.onerror = rej; r.readAsDataURL(file); });
    }
    await api('/api/assets/upload', { method: 'POST', body: JSON.stringify({ folder, subfolder, filename: finalName, dataUrl, linkScriptureId }) });
    await refreshTree();
    if (state.tab === 'assets') await loadAssetsManager();
    toast(`Saved ${folder}/${finalName}`, 'ok');
  } catch (err) { toast(err.message, 'err'); }
}

function displayTitleForCategory(cat) {
  const lv = state.langView;
  if (lv === 'ne' && cat.titles?.ne) return cat.titles.ne;
  if (lv === 'hi' && cat.titles?.hi) return cat.titles.hi;
  if (lv === 'sa' && cat.titleSanskrit) return cat.titleSanskrit;
  return cat.titleEnglish || cat.code;
}

function isShelfBookNeedingWork(b) {
  return !b.coverUrl
    || b.totalChapters === 0
    || b.totalUnits === 0
    || !b.hasNeMeta
    || !b.hasHiMeta
    || (b.langCoverage?.total > 0 && b.langCoverage.avgPct < 100);
}

function shelfEngineBadgeHtml(b) {
  if (b.totalUnits === 0) return '<span class="book-badge-pill empty">Empty</span>';
  if (b.contentEngine === 'DIRECT_READING') {
    return `<span class="book-badge-pill ${b.authenticityTier === 'FOLK_CULTURAL' ? 'folk' : ''}">${b.authenticityTier === 'FOLK_CULTURAL' ? 'Folk' : 'Book'}</span>`;
  }
  if (b.contentEngine === 'RITUAL_VIDHI') return '<span class="book-badge-pill vidhi">Vidhi</span>';
  return '<span class="book-badge-pill">Shloka</span>';
}

function shelfLangTagClass(pct, hasMeta = true) {
  if (!hasMeta || pct === 0) return 'miss';
  if (pct < 100) return 'warn';
  return 'ok';
}

function renderBookTileHtml(b, { showCategory = false } = {}) {
  const unitLabel = b.contentEngine === 'DIRECT_READING' ? 'Blocks' : b.contentEngine === 'RITUAL_VIDHI' ? 'Steps' : 'Units';
  const lc = b.langCoverage || { total: 0, enPct: 0, nePct: 0, hiPct: 0 };
  const rightBadge = !b.coverUrl
    ? '<span class="book-badge-pill empty">No Cover</span>'
    : (!b.hasNeMeta || !b.hasHiMeta)
      ? '<span class="book-badge-pill" style="background:rgba(217,119,6,0.88)">Meta Gap</span>'
      : '';
  return `
    <div class="book-tile" data-dash-sc="${esc(b.id)}">
      <div class="book-tile-cover">
        ${b.coverUrl ? `<img src="${esc(b.coverUrl)}" loading="lazy" alt="${esc(b.titleEnglish)}" />` : `<span class="devanagari" style="font-size:24px;color:var(--accent)">${esc(b.badgeSymbol || 'ॐ')}</span>`}
        <div class="book-tile-badges">${shelfEngineBadgeHtml(b)}${rightBadge}</div>
      </div>
      ${showCategory ? `<div class="book-tile-cat" title="${esc(b.categoryTitle || b.category)}">${esc(b.categoryTitle || b.category)}</div>` : ''}
      <div class="book-tile-title">${esc(displayTitleForScripture(b))}</div>
      <div class="book-tile-meta">${b.totalChapters} Ch · ${b.totalUnits} ${unitLabel}</div>
      <div class="book-tile-langs">
        <span class="book-lang-tag ${lc.total ? shelfLangTagClass(lc.enPct) : ''}" title="English coverage">EN ${lc.enPct}%</span>
        <span class="book-lang-tag ${lc.total ? shelfLangTagClass(lc.nePct, b.hasNeMeta) : (b.hasNeMeta ? '' : 'miss')}" title="Nepali coverage">NE ${lc.nePct}%</span>
        <span class="book-lang-tag ${lc.total ? shelfLangTagClass(lc.hiPct, b.hasHiMeta) : (b.hasHiMeta ? '' : 'miss')}" title="Hindi coverage">HI ${lc.hiPct}%</span>
      </div>
    </div>
  `;
}

function enrichDashboardWithTree(d) {
  if (!d || typeof d !== 'object') return d;
  const treeCats = Array.isArray(state.tree?.categories) ? state.tree.categories : [];
  const treeScById = new Map();
  const treeCatByCode = new Map();
  for (const tc of treeCats) {
    treeCatByCode.set(tc.code, tc);
    for (const sc of tc.scriptures || []) treeScById.set(sc.id, { sc, tc });
  }

  const rawBooks = Array.isArray(d.bookshelf) ? d.bookshelf : [];
  const catCounts = new Map();

  const bookshelf = rawBooks.map(b => {
    const found = treeScById.get(b.id);
    const tc = found?.tc || treeCatByCode.get(b.category);
    const scTree = found?.sc;
    const catCode = scTree?.category || tc?.code || b.category || 'UNCATEGORIZED';
    const realm = b.realm || scTree?.realm || tc?.realm || 'SACRED_HERITAGE';
    const categoryTitle = b.categoryTitle || tc?.titleEnglish || catCode;
    const categoryTitles = b.categoryTitles || tc?.titles || {};
    const categorySortOrder = b.categorySortOrder ?? tc?.sortOrder ?? 999;

    let langCoverage = b.langCoverage;
    if (!langCoverage && scTree) {
      const chs = scTree.chapters || [];
      let total = 0, en = 0, ne = 0, hi = 0;
      for (const ch of chs) {
        const units = scTree.contentEngine === 'DIRECT_READING'
          ? (ch.readingBlocks || [])
          : scTree.contentEngine === 'RITUAL_VIDHI'
            ? (ch.vidhiSteps || [])
            : (ch.verses || []);
        for (const u of units) {
          total++;
          if (u.hasEn) en++;
          if (u.hasNe) ne++;
          if (u.hasHi) hi++;
        }
      }
      const pct = n => (total > 0 ? Math.round((n / total) * 100) : 0);
      const enPct = pct(en), nePct = pct(ne), hiPct = pct(hi);
      langCoverage = { total, enPct, nePct, hiPct, avgPct: total > 0 ? Math.round((enPct + nePct + hiPct) / 3) : 0 };
    }

    const totalChapters = b.totalChapters ?? scTree?.totalChapters ?? 0;
    const totalUnits = b.totalUnits ?? scTree?.totalUnits ?? 0;
    const prev = catCounts.get(catCode) || { count: 0, units: 0 };
    catCounts.set(catCode, { count: prev.count + 1, units: prev.units + totalUnits });

    return {
      ...b,
      category: catCode,
      categoryTitle,
      categoryTitles,
      categorySortOrder,
      realm,
      totalChapters,
      totalUnits,
      langCoverage: langCoverage || { total: 0, enPct: 0, nePct: 0, hiPct: 0, avgPct: 0 },
    };
  });

  let categories = Array.isArray(d.categories) && d.categories.length ? d.categories : null;
  if (!categories) {
    categories = treeCats.map((cat, idx) => ({
      code: cat.code,
      realm: cat.realm || 'SACRED_HERITAGE',
      titleEnglish: cat.titleEnglish || cat.code,
      titleSanskrit: cat.titleSanskrit || '',
      titles: cat.titles || {},
      sortOrder: cat.sortOrder ?? idx + 1,
      scriptureCount: catCounts.get(cat.code)?.count ?? (cat.scriptures?.length || 0),
      unitCount: catCounts.get(cat.code)?.units || 0,
    }));
  }

  // Ensure every book's category exists in categories list
  const knownCodes = new Set(categories.map(c => c.code));
  for (const b of bookshelf) {
    if (!knownCodes.has(b.category)) {
      knownCodes.add(b.category);
      categories.push({
        code: b.category,
        realm: b.realm || 'SACRED_HERITAGE',
        titleEnglish: b.categoryTitle || b.category,
        titleSanskrit: '',
        titles: b.categoryTitles || {},
        sortOrder: b.categorySortOrder ?? 999,
        scriptureCount: catCounts.get(b.category)?.count || 0,
        unitCount: catCounts.get(b.category)?.units || 0,
      });
    }
  }

  const emptyScriptures = Array.isArray(d.emptyScriptures)
    ? d.emptyScriptures
    : bookshelf.filter(b => b.totalChapters === 0 || b.totalUnits === 0).slice(0, 8);

  return {
    ...d,
    bookshelf,
    categories,
    emptyScriptures,
    emptyScripturesCount: d.emptyScripturesCount ?? bookshelf.filter(b => b.totalChapters === 0 || b.totalUnits === 0).length,
    incompleteUnitsCount: d.incompleteUnitsCount ?? bookshelf.filter(b => b.totalUnits > 0 && b.langCoverage.avgPct < 100).length,
  };
}

function renderHomeBookshelf(rawDashboard, rootId = 'libraryBookshelfRoot') {
  const root = $(rootId);
  if (!root || !rawDashboard) return;
  const d = enrichDashboardWithTree(rawDashboard);
  const hs = state.homeShelf;
  const allBooks = d.bookshelf || [];
  const categories = d.categories || [];
  const q = hs.query.trim().toLowerCase();

  const matchesBook = b => {
    if (hs.realm !== 'all' && b.realm !== hs.realm) return false;
    if (hs.category !== 'all' && b.category !== hs.category) return false;
    if (hs.status === 'needs_work') {
      if (!isShelfBookNeedingWork(b)) return false;
    } else if (hs.status === 'missing_cover') {
      if (b.coverUrl) return false;
    } else if (hs.status !== 'all' && b.contentEngine !== hs.status) {
      return false;
    }
    if (q) {
      const hay = `${b.id} ${b.titleEnglish} ${b.titleSanskrit || ''} ${b.titles?.ne || ''} ${b.titles?.hi || ''} ${b.categoryTitle || ''} ${b.regionOrigin || ''}`.toLowerCase();
      if (!hay.includes(q)) return false;
    }
    return true;
  };

  const filtered = allBooks.filter(matchesBook);
  const sortFn = (a, b) => {
    if (hs.sort === 'title') return (a.titleEnglish || '').localeCompare(b.titleEnglish || '');
    if (hs.sort === 'units_desc') return (b.totalUnits - a.totalUnits) || (a.titleEnglish || '').localeCompare(b.titleEnglish || '');
    if (hs.sort === 'needs_work') {
      const aScore = (a.totalUnits === 0 ? -100 : a.langCoverage?.avgPct ?? 0) - (a.coverUrl ? 0 : 25);
      const bScore = (b.totalUnits === 0 ? -100 : b.langCoverage?.avgPct ?? 0) - (b.coverUrl ? 0 : 25);
      return aScore - bScore;
    }
    return (a.categorySortOrder - b.categorySortOrder) || (a.sortOrder - b.sortOrder) || (a.titleEnglish || '').localeCompare(b.titleEnglish || '');
  };
  filtered.sort(sortFn);

  const realmCategories = categories.filter(cat => hs.realm === 'all' || cat.realm === hs.realm);
  const emptyCatCount = realmCategories.filter(cat => cat.scriptureCount === 0).length;
  const visibleCatsInFilter = realmCategories.filter(cat => hs.showEmptyCats || cat.scriptureCount > 0 || hs.category === cat.code);

  const booksByCat = new Map();
  for (const b of filtered) {
    if (!booksByCat.has(b.category)) booksByCat.set(b.category, []);
    booksByCat.get(b.category).push(b);
  }

  let bodyHtml = '';
  if (hs.view === 'grouped') {
    const groupsToShow = realmCategories.filter(cat => {
      if (hs.category !== 'all' && cat.code !== hs.category) return false;
      const count = (booksByCat.get(cat.code) || []).length;
      if (count > 0) return true;
      return hs.showEmptyCats && !q && hs.status === 'all';
    });
    if (!groupsToShow.length) {
      bodyHtml = `
        <div class="muted" style="padding:18px;text-align:center;border:1px dashed var(--border);border-radius:var(--radius-md)">
          No scriptures match these filters.
          <button class="btn btn-xs" id="btnShelfResetFilters" style="margin-left:8px">Reset Filters</button>
        </div>
      `;
    } else {
      bodyHtml = groupsToShow.map(cat => {
        const list = booksByCat.get(cat.code) || [];
        const realmLabel = cat.realm === 'CORE_VEDANTA' ? 'Core Vedanta' : 'Sacred Heritage';
        const realmCls = cat.realm === 'CORE_VEDANTA' ? 'vedanta' : 'heritage';
        return `
          <div class="shelf-cat-group">
            <div class="shelf-cat-head">
              <div class="shelf-cat-title-wrap">
                <span class="shelf-realm-tag ${realmCls}">${realmLabel}</span>
                <span class="shelf-cat-title">${esc(displayTitleForCategory(cat))}</span>
                ${cat.titleSanskrit ? `<span class="muted devanagari" style="font-size:12px">${esc(cat.titleSanskrit)}</span>` : ''}
                <span class="tree-badge">${list.length} book${list.length === 1 ? '' : 's'}</span>
              </div>
              <div style="display:flex;gap:6px;align-items:center">
                <button type="button" class="btn btn-xs" data-shelf-edit-cat="${esc(cat.code)}">Edit Category</button>
                <button type="button" class="btn btn-xs btn-primary" data-shelf-add-cat="${esc(cat.code)}">+ Add Scripture</button>
              </div>
            </div>
            ${list.length
              ? `<div class="dash-books">${list.map(b => renderBookTileHtml(b, { showCategory: false })).join('')}</div>`
              : `<div class="muted" style="font-size:12px;padding:10px 12px;border:1px dashed var(--border);border-radius:var(--radius-md)">No scriptures in ${esc(cat.titleEnglish)} yet. Click <strong>+ Add Scripture</strong> to create one.</div>`
            }
          </div>
        `;
      }).join('');
    }
  } else {
    bodyHtml = filtered.length
      ? `<div class="dash-books">${filtered.map(b => renderBookTileHtml(b, { showCategory: true })).join('')}</div>`
      : `<div class="muted" style="padding:18px;text-align:center;border:1px dashed var(--border);border-radius:var(--radius-md)">No scriptures match these filters. <button class="btn btn-xs" id="btnShelfResetFilters" style="margin-left:8px">Reset Filters</button></div>`;
  }

  root.innerHTML = `
    <div class="shelf-controls-head">
      <div style="display:flex;align-items:center;gap:8px;flex-wrap:wrap">
        <h3 style="margin:0;font-size:14px">Scripture Bookshelf (${filtered.length}${filtered.length !== allBooks.length ? ` / ${allBooks.length}` : ''})</h3>
        <span class="muted" style="font-size:12px">${visibleCatsInFilter.length} category group(s)</span>
      </div>
      <div class="shelf-toolbar">
        <input type="search" id="shelfSearchInput" class="shelf-search" placeholder="Search books, Sanskrit, category..." value="${esc(hs.query)}" />
        <select id="shelfSortSelect" class="shelf-select" title="Sort books">
          <option value="category" ${hs.sort === 'category' ? 'selected' : ''}>Sort: Category Order</option>
          <option value="title" ${hs.sort === 'title' ? 'selected' : ''}>Sort: Title (A–Z)</option>
          <option value="needs_work" ${hs.sort === 'needs_work' ? 'selected' : ''}>Sort: Needs Work First</option>
          <option value="units_desc" ${hs.sort === 'units_desc' ? 'selected' : ''}>Sort: Most Content</option>
        </select>
        <div class="seg" role="group" aria-label="Bookshelf view">
          <button type="button" data-shelf-view="grouped" class="${hs.view === 'grouped' ? 'active' : ''}">By Category</button>
          <button type="button" data-shelf-view="grid" class="${hs.view === 'grid' ? 'active' : ''}">All Grid</button>
        </div>
      </div>
    </div>

    <div class="shelf-filter-bar">
      <div class="shelf-filter-row">
        <span class="muted" style="font-size:11px;font-weight:700;text-transform:uppercase;margin-right:2px">Realm:</span>
        <button type="button" class="shelf-chip ${hs.realm === 'all' ? 'active' : ''}" data-shelf-realm="all">All Realms <span class="chip-count">${allBooks.length}</span></button>
        <button type="button" class="shelf-chip ${hs.realm === 'CORE_VEDANTA' ? 'active' : ''}" data-shelf-realm="CORE_VEDANTA">Core Vedanta <span class="chip-count">${allBooks.filter(b => b.realm === 'CORE_VEDANTA').length}</span></button>
        <button type="button" class="shelf-chip ${hs.realm === 'SACRED_HERITAGE' ? 'active' : ''}" data-shelf-realm="SACRED_HERITAGE">Sacred Heritage <span class="chip-count">${allBooks.filter(b => b.realm === 'SACRED_HERITAGE').length}</span></button>
        <span class="muted" style="font-size:11px;font-weight:700;text-transform:uppercase;margin-left:8px;margin-right:2px">Filter:</span>
        <button type="button" class="shelf-chip ${hs.status === 'all' ? 'active' : ''}" data-shelf-status="all">All</button>
        <button type="button" class="shelf-chip ${hs.status === 'SHLOKA_STUDY' ? 'active' : ''}" data-shelf-status="SHLOKA_STUDY">Shloka</button>
        <button type="button" class="shelf-chip ${hs.status === 'DIRECT_READING' ? 'active' : ''}" data-shelf-status="DIRECT_READING">Direct Reading</button>
        <button type="button" class="shelf-chip ${hs.status === 'RITUAL_VIDHI' ? 'active' : ''}" data-shelf-status="RITUAL_VIDHI">Ritual Vidhi</button>
        <button type="button" class="shelf-chip ${hs.status === 'needs_work' ? 'active' : ''}" data-shelf-status="needs_work">Needs Work <span class="chip-count">${allBooks.filter(isShelfBookNeedingWork).length}</span></button>
        <button type="button" class="shelf-chip ${hs.status === 'missing_cover' ? 'active' : ''}" data-shelf-status="missing_cover">Missing Cover <span class="chip-count">${allBooks.filter(b => !b.coverUrl).length}</span></button>
      </div>
      <div class="shelf-filter-row">
        <span class="muted" style="font-size:11px;font-weight:700;text-transform:uppercase;margin-right:2px">Category:</span>
        <button type="button" class="shelf-chip ${hs.category === 'all' ? 'active' : ''}" data-shelf-cat="all">All Categories <span class="chip-count">${allBooks.filter(b => hs.realm === 'all' || b.realm === hs.realm).length}</span></button>
        ${visibleCatsInFilter.map(cat => `
          <button type="button" class="shelf-chip ${hs.category === cat.code ? 'active' : ''}" data-shelf-cat="${esc(cat.code)}">
            ${esc(displayTitleForCategory(cat))}
            <span class="chip-count">${cat.scriptureCount}</span>
          </button>
        `).join('')}
        ${emptyCatCount > 0 ? `<button type="button" class="shelf-chip ${hs.showEmptyCats ? 'active' : ''}" id="btnToggleEmptyCats" title="Show or hide categories that currently have 0 books">${hs.showEmptyCats ? 'Hide' : '+'} ${emptyCatCount} Empty</button>` : ''}
      </div>
    </div>

    ${bodyHtml}
  `;

  const searchInp = $('shelfSearchInput');
  if (searchInp) {
    searchInp.oninput = e => {
      const pos = e.target.selectionStart;
      state.homeShelf.query = e.target.value;
      renderHomeBookshelf(d, rootId);
      const nextInp = $('shelfSearchInput');
      if (nextInp) {
        nextInp.focus();
        try { nextInp.setSelectionRange(pos, pos); } catch {}
      }
    };
  }
  $('shelfSortSelect')?.addEventListener('change', e => {
    state.homeShelf.sort = e.target.value;
    renderHomeBookshelf(d, rootId);
  });
  root.querySelectorAll('[data-shelf-view]').forEach(btn => {
    btn.onclick = () => { state.homeShelf.view = btn.dataset.shelfView; renderHomeBookshelf(d, rootId); };
  });
  root.querySelectorAll('[data-shelf-realm]').forEach(btn => {
    btn.onclick = () => {
      state.homeShelf.realm = btn.dataset.shelfRealm;
      if (state.homeShelf.category !== 'all') {
        const catObj = categories.find(c => c.code === state.homeShelf.category);
        if (catObj && state.homeShelf.realm !== 'all' && catObj.realm !== state.homeShelf.realm) {
          state.homeShelf.category = 'all';
        }
      }
      renderHomeBookshelf(d, rootId);
    };
  });
  root.querySelectorAll('[data-shelf-status]').forEach(btn => {
    btn.onclick = () => { state.homeShelf.status = btn.dataset.shelfStatus; renderHomeBookshelf(d, rootId); };
  });
  root.querySelectorAll('[data-shelf-cat]').forEach(btn => {
    btn.onclick = () => { state.homeShelf.category = btn.dataset.shelfCat; renderHomeBookshelf(d, rootId); };
  });
  $('btnToggleEmptyCats')?.addEventListener('click', () => {
    state.homeShelf.showEmptyCats = !state.homeShelf.showEmptyCats;
    renderHomeBookshelf(d, rootId);
  });
  $('btnShelfResetFilters')?.addEventListener('click', () => {
    state.homeShelf = { ...state.homeShelf, realm: 'all', category: 'all', status: 'all', query: '' };
    renderHomeBookshelf(d, rootId);
  });
  root.querySelectorAll('[data-shelf-add-cat]').forEach(btn => {
    btn.onclick = () => openNewScriptureModal(btn.dataset.shelfAddCat);
  });
  root.querySelectorAll('[data-shelf-edit-cat]').forEach(btn => {
    btn.onclick = () => { switchTab('scriptures'); openCategoryForm(btn.dataset.shelfEditCat); };
  });
  root.querySelectorAll('[data-dash-sc]').forEach(n => {
    n.onclick = async () => { switchTab('scriptures'); await openScripture(n.dataset.dashSc); };
  });
}

// ---- Library Workspace (Categorized Scripture Bookshelf) ----
async function renderLibraryWorkspace() {
  state.selection = { type: 'library', id: 'bookshelf' };
  state.activeRecord = null;
  recordNav({ tab: 'scriptures', type: 'home' });
  updateAiContext();
  $('emptyState').classList.add('hidden');
  const el = $('editorContent'); el.classList.remove('hidden');

  try {
    const rawD = await api('/api/dashboard');
    if (!state.tree) state.tree = await api('/api/tree').catch(() => state.tree);
    const d = enrichDashboardWithTree(rawD);
    const c = d.summary?.counts || {};
    const books = d.bookshelf || [];
    const vedantaCount = books.filter(b => b.realm === 'CORE_VEDANTA').length;
    const heritageCount = books.filter(b => b.realm === 'SACRED_HERITAGE').length;
    const needsWorkCount = books.filter(isShelfBookNeedingWork).length;
    const missingCoverCount = books.filter(b => !b.coverUrl).length;
    const emptyCount = d.emptyScripturesCount || 0;
    const totalUnits = (c.verses || 0) + (c.reading_blocks || 0) + (c.vidhi_steps || 0);

    el.innerHTML = `
      <div class="dash-wrap">
        <div class="dash-hero">
          <div>
            <div class="editor-breadcrumb">Library · Core Vedanta &amp; Sacred Heritage</div>
            <h1 class="dash-hero-title">Scripture Library (${books.length})</h1>
            <p class="dash-hero-sub">${d.categories.length} Categories · ${c.chapters || 0} Chapters · ${totalUnits.toLocaleString()} Content Units (Verses, Blocks &amp; Vidhi Steps)</p>
          </div>
          <div style="display:flex;gap:7px;flex-wrap:wrap">
            <button class="btn btn-sm btn-primary" id="libNewSc">+ New Scripture</button>
            <button class="btn btn-sm btn-ai solid" id="libAiFullBook">${ico('sparkles', 13)} AI Agent: Full Book</button>
            <button class="btn btn-sm" id="libNewCat">+ New Category</button>
            <button class="btn btn-sm btn-ai" id="libAiOutlines">${ico('sparkles', 13)} AI Outlines</button>
            <button class="btn btn-sm" id="libOpenCovers">${ico('image', 13)} Covers (${missingCoverCount} Missing)</button>
            <button class="btn btn-sm" id="libOpenHealth">${ico('check-circle', 13)} Audit</button>
          </div>
        </div>

        <div class="dash-stats">
          <div class="stat-card">
            <div class="stat-label">Core Vedanta</div>
            <div class="stat-val">${vedantaCount} <span class="muted" style="font-size:13px">Books</span></div>
            <div class="stat-sub">Upanishads, Gita, Brahma Sutras, Prakarana</div>
          </div>
          <div class="stat-card">
            <div class="stat-label">Sacred Heritage</div>
            <div class="stat-val">${heritageCount} <span class="muted" style="font-size:13px">Books</span></div>
            <div class="stat-sub">Puranas, Kathā, Stotras, Vedas &amp; Vidhi</div>
          </div>
          <div class="stat-card">
            <div class="stat-label">Empty / Needs Chapters</div>
            <div class="stat-val" style="color:${emptyCount ? 'var(--warn)' : 'var(--ok)'}">${emptyCount}</div>
            <div class="stat-sub">${c.chapters || 0} chapters authored total</div>
          </div>
          <div class="stat-card">
            <div class="stat-label">Readiness Gaps</div>
            <div class="stat-val" style="color:${needsWorkCount ? 'var(--warn)' : 'var(--ok)'}">${needsWorkCount}</div>
            <div class="stat-sub">${missingCoverCount} missing cover · incomplete EN/NE/HI</div>
          </div>
        </div>

        <div class="card" style="margin:0" id="libraryBookshelfRoot"></div>
      </div>
    `;

    renderHomeBookshelf(d, 'libraryBookshelfRoot');

    $('libNewSc').onclick = () => openNewScriptureModal();
    $('libAiFullBook').onclick = () => openAiAgentTab({ mode: 'new_scripture' });
    $('libNewCat').onclick = () => openCategoryForm(null);
    $('libAiOutlines').onclick = async () => {
      const targetId = d.emptyScriptures?.[0]?.id || books[0]?.id;
      if (!targetId) return toast('Create a scripture first.', 'err');
      await openScripture(targetId);
      openAiChapterOutlinesModal(state.activeRecord || { id: targetId });
    };
    $('libOpenCovers').onclick = async () => {
      state.assetFolder = missingCoverCount ? 'missing' : 'covers';
      switchTab('assets');
      await loadAssetsManager();
    };
    $('libOpenHealth').onclick = () => openAuditModal();
  } catch (err) {
    el.innerHTML = `<div class="card" style="color:var(--danger)">Failed to load Library: ${esc(err.message)}</div>`;
  }
}

// ---- Home Dashboard ----
async function renderHomeDashboard() {
  state.selection = null;
  recordNav({ tab: 'home' });
  updateAiContext();
  $('emptyState').classList.add('hidden');
  const el = $('editorContent'); el.classList.remove('hidden');

  try {
    const rawD = await api('/api/dashboard');
    if (!state.tree) state.tree = await api('/api/tree').catch(() => state.tree);
    const d = enrichDashboardWithTree(rawD);
    const c = d.summary?.counts || {}, cov = d.coverage || {};
    const totalUnits = (c.verses || 0) + (c.reading_blocks || 0) + (c.vidhi_steps || 0);
    const missingCovers = d.assets?.missingCovers || [], pendingPush = d.assets?.pendingPushCount || 0;
    const recentWork = getRecentWorkList();
    const emptyScs = d.emptyScriptures || [];
    const lastPub = d.summary?.meta?.lastPublishedVersion;

    const todos = [];
    for (const m of missingCovers) todos.push({ label: `<strong>${esc(m.titleEnglish)}</strong> is missing a book cover`, btnText: 'Upload Cover', action: `data-dash-cover="${esc(m.id)}"` });
    if (pendingPush > 0) todos.push({ label: `<strong>${pendingPush}</strong> media asset(s) waiting to push to GitHub`, btnText: 'Push Assets', action: 'data-dash-push="1"' });
    for (const es of emptyScs.slice(0, 3)) {
      const msg = es.totalChapters === 0 ? 'has 0 chapters' : `has ${es.totalChapters} ch, 0 content units`;
      todos.push({ label: `<strong>${esc(es.titleEnglish)}</strong> ${msg}`, btnText: 'Open', action: `data-dash-sc="${esc(es.id)}"` });
    }
    for (const m of (d.missingMetadata || []).slice(0, 4)) todos.push({ label: `<strong>${esc(m.titleEnglish)}</strong> missing ${[!m.hasNeMeta ? 'Nepali' : '', !m.hasHiMeta ? 'Hindi' : ''].filter(Boolean).join(' & ')} metadata`, btnText: 'Open', action: `data-dash-sc="${esc(m.id)}"` });
    if (d.audit?.errorCount > 0) todos.push({ label: `<span style="color:var(--danger)"><strong>${d.audit.errorCount}</strong> structural error(s) in Health Check</span>`, btnText: 'Inspect', action: 'data-dash-audit="1"' });

    el.innerHTML = `
      <div class="dash-wrap">
        <div class="dash-hero">
          <div>
            <h1 class="dash-hero-title">AtmaDeepa Studio</h1>
            <p class="dash-hero-sub">
              ${d.summary?.categoriesCount || 0} Categories · ${c.scriptures || 0} Scriptures · ${totalUnits.toLocaleString()} Content Units ·
              ${d.audit?.errorCount === 0 ? '<span style="color:var(--ok);font-weight:600">Database Healthy</span>' : `<span style="color:var(--danger);font-weight:600">${d.audit.errorCount} Error(s)</span>`}
              ${lastPub ? ` · <span>Live <strong>v${esc(lastPub)}</strong></span>` : ''}
            </p>
          </div>
          <div style="display:flex;gap:7px;flex-wrap:wrap">
            <button class="btn btn-sm btn-primary" id="dashOpenLibrary">${ico('book-open', 13)} Browse Library (${c.scriptures || 0})</button>
            <button class="btn btn-sm" id="dashNewSc">+ New Scripture</button>
            <button class="btn btn-sm" id="dashNewCat">+ Category</button>
            <button class="btn btn-sm dev-only" id="dashSchema">${ico('database', 13)} Schema &amp; Tables</button>
            <button class="btn btn-sm btn-ai solid" id="dashAi">${ico('sparkles', 13)} AI Agent</button>
            <button class="btn btn-sm" id="dashPrompts">${ico('code', 13)} Prompts Guide</button>
            <button class="btn btn-sm btn-ok" id="dashSync">${ico('cloud', 13)} Sync &amp; Publish</button>
          </div>
        </div>

        <div class="dash-stats">
          <div class="stat-card">
            <div class="stat-label">Library</div>
            <div class="stat-val">${c.scriptures || 0} <span class="muted" style="font-size:13px">Scriptures</span></div>
            <div class="stat-sub">${d.summary?.categoriesCount || 0} Categories · ${c.chapters || 0} Chapters${d.emptyScripturesCount ? ` · <span style="color:var(--warn)">${d.emptyScripturesCount} Empty</span>` : ''}</div>
          </div>
          <div class="stat-card">
            <div class="stat-label">Content Units</div>
            <div class="stat-val">${totalUnits.toLocaleString()}</div>
            <div class="stat-sub">${c.verses || 0} Verses · ${c.reading_blocks || 0} Blocks · ${c.vidhi_steps || 0} Vidhi</div>
          </div>
          <div class="stat-card">
            <div class="stat-label">Verse &amp; Word Coverage</div>
            <div class="lang-meter">
              <div class="lang-meter-row"><span style="width:28px">EN</span><div class="lang-meter-track"><div class="lang-meter-fill" style="width:${cov.en?.pct || 0}%"></div></div><span>${cov.en?.pct || 0}%</span></div>
              <div class="lang-meter-row"><span style="width:28px">NE</span><div class="lang-meter-track"><div class="lang-meter-fill" style="width:${cov.ne?.pct || 0}%"></div></div><span>${cov.ne?.pct || 0}%</span></div>
              <div class="lang-meter-row"><span style="width:28px">HI</span><div class="lang-meter-track"><div class="lang-meter-fill" style="width:${cov.hi?.pct || 0}%"></div></div><span>${cov.hi?.pct || 0}%</span></div>
              <div class="lang-meter-row"><span style="width:28px" title="Padaccheda Word-by-Word">Word</span><div class="lang-meter-track"><div class="lang-meter-fill" style="width:${cov.words?.pct || 0}%;background:var(--ai)"></div></div><span>${cov.words?.pct || 0}%</span></div>
            </div>
          </div>
          <div class="stat-card">
            <div class="stat-label">Media &amp; Backups</div>
            <div class="stat-val">${d.assets?.total || 0} <span class="muted" style="font-size:13px">Assets</span></div>
            <div class="stat-sub">${d.assets?.covers || 0} Covers · ${d.assets?.audio || 0} Audio · ${pendingPush} Pending · ${d.summary?.backupsCount || 0} Backups</div>
          </div>
        </div>

        <div class="dash-two-col">
          <div class="card" style="margin:0">
            <div class="editor-header" style="margin-bottom:10px;padding-bottom:8px">
              <h3 style="margin:0;font-size:14px">Needs Attention</h3>
              <div style="display:flex;align-items:center;gap:6px">
                ${(d.missingMetadata || []).length ? `<button class="btn btn-xs btn-ai" id="btnDashAiFixMeta">${ico('sparkles', 11)} AI Fix Metadata</button>` : ''}
                <span class="muted">${todos.length ? `${todos.length} item(s)` : 'All caught up'}</span>
              </div>
            </div>
            ${todos.length ? todos.map(t => `<div class="todo-row"><span>${t.label}</span><button class="btn btn-xs btn-primary" ${t.action}>${esc(t.btnText)}</button></div>`).join('') : '<div style="color:var(--ok);font-weight:600;font-size:13px">All covers, metadata, and health checks are clean!</div>'}
          </div>

          <div class="card" style="margin:0">
            <div class="editor-header" style="margin-bottom:10px;padding-bottom:8px">
              <h3 style="margin:0;font-size:14px">Workspaces &amp; Collections</h3>
              <span class="muted">Click to open</span>
            </div>
            <div class="coll-strip">
              <div class="coll-pill-card" data-dash-tab="library"><span>Library Shelf</span><span class="tree-badge">${c.scriptures || 0}</span></div>
              <div class="coll-pill-card" data-dash-tab="dictionary"><span>Dictionary</span><span class="tree-badge">${c.dictionary || 0}</span></div>
              <div class="coll-pill-card" data-dash-tab="concepts"><span>Concepts</span><span class="tree-badge">${c.concepts || 0}</span></div>
              <div class="coll-pill-card" data-dash-tab="faqs"><span>FAQs</span><span class="tree-badge">${c.faqs || 0}</span></div>
              <div class="coll-pill-card" data-dash-tab="canon"><span>108 Canon</span><span class="tree-badge">${c.canon || 0}</span></div>
              <div class="coll-pill-card" data-dash-tab="calendar_events"><span>Calendar</span><span class="tree-badge">${c.calendar_events || 0}</span></div>
              <div class="coll-pill-card" data-dash-tab="assets"><span>Media</span><span class="tree-badge">${d.assets?.total || 0}</span></div>
              <div class="coll-pill-card" id="dashOpenHealth"><span>Health Check</span><span class="tree-badge">${d.audit?.warningCount || 0}</span></div>
            </div>
          </div>
        </div>

        <div class="dash-two-col">
          <div class="card" style="margin:0">
            <div class="editor-header" style="margin-bottom:10px;padding-bottom:8px">
              <h3 style="margin:0;font-size:14px">Continue Working</h3>
              <span class="muted">${recentWork.length ? 'Recent edits' : 'Quick jump'}</span>
            </div>
            ${recentWork.length
              ? recentWork.map((rw, idx) => `
                  <div class="recent-row" data-recent-idx="${idx}">
                    <span><strong>${esc(rw.label)}</strong> <span class="muted" style="margin-left:6px">${esc(rw.sub)}</span></span>
                    <span class="tree-badge">Open →</span>
                  </div>
                `).join('')
              : `<div class="muted" style="font-size:12.5px">Open any scripture, chapter, verse, or concept and your recent items will appear here for 1-click resume.</div>`
            }
          </div>

          <div class="card" style="margin:0">
            <div class="editor-header" style="margin-bottom:10px;padding-bottom:8px">
              <h3 style="margin:0;font-size:14px">Studio Quick Actions</h3>
              <span class="muted">${d.incompleteUnitsCount ? `${d.incompleteUnitsCount} book(s) incomplete` : 'All translations complete'}</span>
            </div>
            <div class="quick-workflow-grid">
              <button type="button" class="quick-wf-btn" id="dashQuickFilterNeeds">
                <strong>${ico('book-open', 12)} Library Shelf (Needs Work)</strong>
                <span>Jump to categorized shelf filtered by gaps</span>
              </button>
              <button type="button" class="quick-wf-btn" id="dashQuickAiOutlines">
                <strong>${ico('sparkles', 12)} AI Chapter Outlines</strong>
                <span>${emptyScs.length ? `Generate chapters for ${emptyScs.length} empty book(s)` : 'Plan chapter structure with AI'}</span>
              </button>
              <button type="button" class="quick-wf-btn" id="dashQuickCalendar">
                <strong>${ico('calendar', 12)} Panchang &amp; Festivals</strong>
                <span>${c.calendar_events || 0} sacred dates &amp; reminders</span>
              </button>
              <button type="button" class="quick-wf-btn" id="dashQuickSync">
                <strong>${ico('cloud', 12)} Sync &amp; Snapshot</strong>
                <span>${d.summary?.backupsCount || 0} local backups · Publish live</span>
              </button>
            </div>
          </div>
        </div>
      </div>
    `;

    $('dashOpenLibrary').onclick = async () => { switchTab('scriptures'); renderSidebar(); await renderLibraryWorkspace(); };
    $('dashNewSc').onclick = () => openNewScriptureModal();
    $('dashNewCat').onclick = () => openCategoryForm(null);
    $('dashSchema')?.addEventListener('click', () => openDatabaseTab());
    $('dashAi').onclick = () => openAiAgentTab({ mode: 'mission' });
    $('dashPrompts')?.addEventListener('click', () => openAiPromptsModal());
    $('btnDashAiFixMeta')?.addEventListener('click', () => {
      const ids = (d.missingMetadata || []).slice(0, 6).map(m => m.id).join(', ');
      savePrefs({ aiPaneOpen: true });
      if ($('aiPromptInput')) {
        $('aiPromptInput').value = `Fill missing Nepali and Hindi metadata (titles, author, theme, summary) for scriptures: ${ids}`;
        $('aiPromptInput').focus();
      }
    });
    $('dashSync').onclick = () => openSyncModal();
    $('dashOpenHealth').onclick = () => openAuditModal();

    $('dashQuickFilterNeeds')?.addEventListener('click', async () => {
      state.homeShelf.status = 'needs_work';
      switchTab('scriptures');
      renderSidebar();
      await renderLibraryWorkspace();
    });
    $('dashQuickAiOutlines')?.addEventListener('click', async () => {
      const targetId = emptyScs[0]?.id || d.bookshelf?.[0]?.id;
      if (!targetId) return toast('Create a scripture first.', 'err');
      switchTab('scriptures');
      await openScripture(targetId);
      openAiChapterOutlinesModal(state.activeRecord || { id: targetId });
    });
    $('dashQuickCalendar')?.addEventListener('click', async () => {
      switchTab('calendar_events');
      await loadGenericList('calendar_events');
      renderCalendarDataTable();
    });
    $('dashQuickSync')?.addEventListener('click', () => openSyncModal());

    el.querySelectorAll('[data-recent-idx]').forEach(row => {
      row.onclick = async () => {
        const item = recentWork[Number(row.dataset.recentIdx)];
        if (item?.entry) await restoreNavEntry(item.entry);
      };
    });

    el.querySelectorAll('[data-dash-sc]').forEach(n => { n.onclick = async () => { switchTab('scriptures'); await openScripture(n.dataset.dashSc); }; });
    el.querySelectorAll('[data-dash-tab]').forEach(n => {
      n.onclick = async () => {
        const t = n.dataset.dashTab;
        if (t === 'library') { switchTab('scriptures'); renderSidebar(); await renderLibraryWorkspace(); }
        else if (t === 'assets') { switchTab('assets'); await loadAssetsManager(); }
        else if (t === 'calendar_events') { switchTab('calendar_events'); await loadGenericList('calendar_events'); renderCalendarDataTable(); }
        else { switchTab('knowledge'); await openKnowledgeCollection(t); }
      };
    });
    el.querySelectorAll('[data-dash-cover]').forEach(btn => { btn.onclick = () => openUploadAssetModal({ defaultFolder: 'covers', defaultScriptureId: btn.dataset.dashCover }); });
    el.querySelectorAll('[data-dash-push]').forEach(btn => {
      btn.onclick = async () => {
        btn.disabled = true; btn.textContent = 'Pushing...';
        try { const r = await api('/api/cloud/push-github', { method: 'POST' }); toast(r.message, 'ok'); renderHomeDashboard(); }
        catch (err) { toast(err.message, 'err'); btn.disabled = false; btn.textContent = 'Push Assets'; }
      };
    });
    el.querySelectorAll('[data-dash-audit]').forEach(btn => { btn.onclick = () => openAuditModal(); });
  } catch (err) {
    el.innerHTML = `<div class="card" style="color:var(--danger)">Failed to load overview: ${esc(err.message)}</div>`;
  }
}

init();
