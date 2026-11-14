// AtmaDeepa Admin Portal Controller
let currentTab = 'dashboard';
let cachedScriptures = [];
let cachedChapters = [];
let cachedVerses = [];
let cachedDict = [];
let cachedFaqs = [];

let currentScriptureCategory = 'ALL';
let currentDictCategory = 'ALL';
let scriptureViewMode = 'grid';
let verseViewMode = 'cards';
let verseSearchTimer = null;
let verseLoadRequest = 0;
let versePage = 0;
const versePageSize = 25;

document.addEventListener('DOMContentLoaded', () => {
  initTheme();
  initNavigation();
  loadStats();
});

// -------------------------------------------------------------
// 1. Theme Configuration (Light & Dark Mode)
// -------------------------------------------------------------
function initTheme() {
  const savedTheme = PortalTheme.read();
  applyTheme(savedTheme);
}

function toggleTheme() {
  applyTheme(PortalTheme.toggle());
}

function applyTheme(theme) {
  PortalTheme.apply(theme);
  const isDark = theme === 'dark';

  const label = isDark ? 'Light mode' : 'Dark mode';
  const themeIcon = document.getElementById('themeIcon');
  const themeLabel = document.getElementById('themeLabel');
  if (themeIcon) themeIcon.innerHTML = icon(isDark ? 'sun' : 'moon');
  if (themeLabel) themeLabel.textContent = label;
}

// -------------------------------------------------------------
// 2. Navigation & Tab Switching
// -------------------------------------------------------------
function initNavigation() {
  document.querySelectorAll('.nav-item').forEach(button => {
    button.addEventListener('click', () => {
      const tab = button.getAttribute('data-tab');
      switchTab(tab);
    });
  });
}

async function switchTab(tabId, options = {}) {
  // Scripture records are always reached through their parent library path.
  if (['scriptures', 'chapters', 'verses'].includes(tabId)) return openLibrary();
  if (!document.getElementById(`tab-${tabId}`) || !allowLeaveEditor()) return false;
  toggleSidebar(false);
  currentTab = tabId;

  // Update nav item active states
  document.querySelectorAll('.nav-item').forEach(btn => {
    btn.classList.toggle('active', btn.getAttribute('data-tab') === tabId);
    if (btn.classList.contains('active')) btn.setAttribute('aria-current', 'page');
    else btn.removeAttribute('aria-current');
  });

  // Update tab pane visibility
  document.querySelectorAll('.tab-pane').forEach(pane => {
    pane.classList.remove('active');
  });
  const activePane = document.getElementById(`tab-${tabId}`);
  if (activePane) activePane.classList.add('active');

  // Scroll to top
  const main = document.querySelector('.main-content');
  if (main) main.scrollTop = 0;

  // Update Title
  const titles = {
    dashboard: ['Overview', 'Your Vedanta content, thoughtfully managed.'],
    database: ['Reference data', 'Lexicon, concepts, questions, and the canon.'],
    library: ['Scripture library', 'Category → Scripture → Chapter → Shloka'],
    scriptures: ['Scriptures Management', 'Browse, add, and organize canonical texts and treatises'],
    chapters: ['Chapters & Cantos', 'Explore and edit chapter divisions within each scripture'],
    verses: ['Verses & Mantras Browser', 'Browse shlokas, English, Nepali, and Hindi translations'],
    dictionary: ['Sanskrit Lexicon', 'Philosophical terminology, roots, and classical analogies'],
    faqs: ['Acharya FAQs', 'Authoritative Q&A dialogues on spiritual inquiry and Vedanta'],
    publisher: ['Content Release Publisher', 'Deploy updates to mobile users over the air'],
    scripts: ['Content health', 'Find missing content and integrity issues before publication'],
    query: ['Query Builder', 'Construct queries, update records, and run database scripts'],
  };

  if (titles[tabId]) {
    const [title, sub] = titles[tabId];
    document.getElementById('pageTitle').textContent = title;
    document.getElementById('pageSubtitle').textContent = sub;
  }

  if (!options.fromRouter && window.AppRouter) {
    AppRouter.navigate(tabId);
  }

  try {
    if (!options.skipLoad) {
      if (tabId === 'dashboard') await loadStats();
      if (tabId === 'database') await loadDatabase();
      if (tabId === 'library') await loadLibrary();
      if (tabId === 'scriptures') await loadScriptures();
      if (tabId === 'chapters') await prepareChaptersTab(options.scriptureId);
      if (tabId === 'verses') await prepareVersesTab(options.scriptureId, options.chapterNumber);
      if (tabId === 'dictionary') await loadDictionary();
      if (tabId === 'faqs') await loadFaqs();
      if (tabId === 'publisher') await loadPublisherInfo();
      if (tabId === 'query' && typeof QueryConsole !== 'undefined') QueryConsole.loadTemplate('verses_by_chapter');
    }
  } catch (error) { showNotification(error.message, 'error'); }
  return true;
}

async function refreshCurrentTab() {
  if (document.querySelector('.fullpage-editor-pane.active')) return;
  if (currentTab === 'scripts') await runCorpusAudit();
  else await switchTab(currentTab);
}

// -------------------------------------------------------------
// 3. Dashboard Stats
// -------------------------------------------------------------
async function loadStats() {
  try {
    const res = await fetch('/api/stats');
    const data = await res.json();
    updateOverview(data);
    document.getElementById('statScriptures').textContent = (data.scripturesCount ?? 0).toLocaleString();
    document.getElementById('statChapters').textContent = (data.chaptersCount ?? 0).toLocaleString();
    document.getElementById('statVerses').textContent = (data.versesCount ?? 0).toLocaleString();
    document.getElementById('statDictionary').textContent = (data.dictionaryCount ?? 0).toLocaleString();

    if (document.getElementById('badgeScripturesCount')) {
      document.getElementById('badgeScripturesCount').textContent = (data.scripturesCount ?? 0).toLocaleString();
    }
    if (document.getElementById('badgeChaptersCount')) {
      document.getElementById('badgeChaptersCount').textContent = (data.chaptersCount ?? 0).toLocaleString();
    }
    if (document.getElementById('badgeVersesCount')) {
      document.getElementById('badgeVersesCount').textContent = (data.versesCount ?? 0).toLocaleString();
    }

    if (document.getElementById('currentVersionBadge')) {
      document.getElementById('currentVersionBadge').textContent = 'v' + (data.latestVersion || '1.0.0');
    }
    if (document.getElementById('currentVersionHint')) {
      document.getElementById('currentVersionHint').textContent = data.latestVersion || '1.0.0';
    }
  } catch (err) {
    setConnection(false);
    document.getElementById('overviewCollections').innerHTML = '<tr><td colspan="3" class="loading-td">Unable to load your library. Use refresh to reconnect.</td></tr>';
    document.getElementById('lastChecked').textContent = 'Connection failed · Refresh to retry';
    showNotification(err.message, 'error');
  }
}

// -------------------------------------------------------------
// 4. Scriptures Management
// -------------------------------------------------------------
async function loadScriptures() {
  const grid = document.getElementById('scripturesGridContainer');
  const tbody = document.getElementById('scripturesTableBody');
  grid.innerHTML = '<div class="loading-state">Loading scriptures from Cloud Firestore...</div>';
  tbody.innerHTML = '<tr><td colspan="8" class="loading-td">Loading scriptures...</td></tr>';

  try {
    const res = await fetch('/api/scriptures');
    cachedScriptures = await res.json();

    if (!Array.isArray(cachedScriptures) || cachedScriptures.length === 0) {
      grid.innerHTML = '<div class="loading-state">No scriptures found in database.</div>';
      tbody.innerHTML = '<tr><td colspan="8" class="loading-td">No scriptures found.</td></tr>';
      return;
    }

    renderScriptures();
  } catch (err) {
    grid.innerHTML = `<div class="loading-state">Error: ${escapeHtml(err.message)}</div>`;
    tbody.innerHTML = `<tr><td colspan="8" class="loading-td">Error: ${escapeHtml(err.message)}</td></tr>`;
  }
}

function setScriptureCategoryFilter(cat) {
  currentScriptureCategory = cat;
  document.querySelectorAll('#scriptureCategoryPills .pill').forEach(btn => {
    btn.classList.toggle('active', btn.getAttribute('onclick').includes("'" + cat + "'"));
  });
  renderScriptures();
}

function setScriptureViewMode(mode) {
  scriptureViewMode = mode;
  document.getElementById('btnScriptureCardsView').classList.toggle('active', mode === 'grid');
  document.getElementById('btnScriptureTableView').classList.toggle('active', mode === 'table');
  document.getElementById('scripturesGridContainer').classList.toggle('hidden', mode === 'table');
  document.getElementById('scripturesTableContainer').classList.toggle('hidden', mode === 'grid');
}

function filterScriptures() {
  renderScriptures();
}

function renderScriptures() {
  const q = (document.getElementById('scriptureSearch').value || '').toLowerCase();
  let list = cachedScriptures.filter(s => {
    const matchCat = currentScriptureCategory === 'ALL' || s.category === currentScriptureCategory;
    const matchQuery = !q ||
      (s.titleEnglish && s.titleEnglish.toLowerCase().includes(q)) ||
      (s.titleSanskrit && s.titleSanskrit.toLowerCase().includes(q)) ||
      (s.vedaOrigin && s.vedaOrigin.toLowerCase().includes(q)) ||
      (s.id && s.id.toLowerCase().includes(q));
    return matchCat && matchQuery;
  });

  // Render Grid
  const grid = document.getElementById('scripturesGridContainer');
  if (list.length === 0) {
    grid.innerHTML = '<div class="loading-state">No scriptures match your filter.</div>';
  } else {
    grid.innerHTML = list.map(displayRecord).map(s => `
      <div class="scripture-card">
        <div class="sc-header">
          <div class="sc-badge-sym">${s.badgeSymbol || 'ॐ'}</div>
          <div class="sc-titles">
            <h3>${s.titleEnglish || ''}</h3>
            <div class="sanskrit-title">${s.titleSanskrit || ''}</div>
          </div>
        </div>

        <div class="sc-meta-row">
          <span class="category-tag">${s.category || 'VEDANTA'}</span>
          ${s.vedaOrigin ? `<span class="veda-tag">${s.vedaOrigin}</span>` : ''}
        </div>

        <div class="sc-summary">${s.summary || s.centralTheme || 'Canonical Vedantic treatise.'}</div>

        <div class="sc-stats-bar">
          <div><span>Chapters:</span> <strong>${s.totalChapters || 1}</strong></div>
          <div><span>Verses:</span> <strong>${s.totalVerses || 0}</strong></div>
        </div>

        <div class="sc-actions">
          <button class="btn btn-secondary" onclick="viewScriptureChapters('${s.id}')"> Chapters</button>
          <button class="btn btn-primary" onclick="viewScriptureVerses('${s.id}')"> Verses</button>
          <button class="btn btn-secondary" onclick="openFullPageScriptureEditor('${s.id}')"> Edit</button>
        </div>
      </div>
    `).join('');
  }

  // Render Table
  const tbody = document.getElementById('scripturesTableBody');
  if (list.length === 0) {
    tbody.innerHTML = '<tr><td colspan="8" class="loading-td">No scriptures match your filter.</td></tr>';
  } else {
    tbody.innerHTML = list.map(displayRecord).map(s => `
      <tr>
        <td><span class="sc-badge-sym" style="width:32px;height:32px;font-size:16px">${s.badgeSymbol || 'ॐ'}</span></td>
        <td class="devanagari-text"><strong>${s.titleSanskrit || ''}</strong></td>
        <td><strong>${s.titleEnglish || ''}</strong></td>
        <td><span class="category-tag">${s.category || ''}</span></td>
        <td><small>${s.vedaOrigin || '-'}</small></td>
        <td>${s.totalChapters || 1}</td>
        <td><strong>${s.totalVerses || 0}</strong></td>
        <td>
          <button class="btn btn-secondary" style="padding:4px 8px;font-size:12px" onclick="viewScriptureChapters('${s.id}')">Chapters</button>
          <button class="btn btn-primary" style="padding:4px 8px;font-size:12px" onclick="viewScriptureVerses('${s.id}')">Verses</button>
          <button class="btn btn-secondary" style="padding:4px 8px;font-size:12px" onclick="openFullPageScriptureEditor('${s.id}')"></button>
        </td>
      </tr>
    `).join('');
  }
}

// -------------------------------------------------------------
// 5. Chapters Management
// -------------------------------------------------------------
async function prepareChaptersTab(scriptureId) {
  const previous = document.getElementById('chapterScriptureSelect').value;
  if (cachedScriptures.length === 0) {
    const res = await fetch('/api/scriptures');
    cachedScriptures = await res.json();
  }

  const select = document.getElementById('chapterScriptureSelect');
  select.innerHTML = '<option value="">Select Scripture...</option>' +
    cachedScriptures.map(displayRecord).map(s => `<option value="${s.id}">${s.titleEnglish} (${s.titleSanskrit})</option>`).join('');

  if (cachedScriptures.length > 0 && !select.value) {
    select.value = scriptureId || previous || (cachedScriptures.some(s => s.id === 'gita') ? 'gita' : cachedScriptures[0].id);
    await loadChaptersForSelectedScripture();
  }
}

async function loadChaptersForSelectedScripture() {
  const scriptureId = document.getElementById('chapterScriptureSelect').value;
  const grid = document.getElementById('chaptersGridContainer');
  if (!scriptureId) {
    grid.innerHTML = '<div class="loading-state">Select a scripture above to view chapters.</div>';
    return;
  }

  grid.innerHTML = '<div class="loading-state">Loading chapters...</div>';
  try {
    const res = await fetch(`/api/chapters?scriptureId=${scriptureId}`);
    cachedChapters = await res.json();

    if (!Array.isArray(cachedChapters) || cachedChapters.length === 0) {
      grid.innerHTML = '<div class="loading-state">No chapters registered for this scripture yet.</div>';
      return;
    }

    renderChapters();
  } catch (err) {
    grid.innerHTML = `<div class="loading-state">Error loading chapters: ${escapeHtml(err.message)}</div>`;
  }
}

function filterChapters() {
  renderChapters();
}

function renderChapters() {
  const q = (document.getElementById('chapterSearch').value || '').toLowerCase();
  const filtered = cachedChapters.filter(c =>
    !q ||
    (c.titleEnglish && c.titleEnglish.toLowerCase().includes(q)) ||
    (c.titleSanskrit && c.titleSanskrit.toLowerCase().includes(q)) ||
    (c.summary && c.summary.toLowerCase().includes(q)) ||
    String(c.chapterNumber).includes(q)
  );

  const grid = document.getElementById('chaptersGridContainer');
  if (filtered.length === 0) {
    grid.innerHTML = '<div class="loading-state">No chapters match your search.</div>';
    return;
  }

  grid.innerHTML = filtered.map(displayRecord).map(c => `
    <div class="chapter-card">
      <div class="ch-number-badge">Chapter ${c.chapterNumber}</div>
      <div class="ch-title-sa">${c.titleSanskrit || ''}</div>
      <div class="ch-title-en">${c.titleEnglish || ''}</div>
      <div class="ch-summary">${c.summary || 'Summary not provided.'}</div>
      <div class="sc-stats-bar">
        <span>Verses in Chapter:</span> <strong>${c.verseCount || 0}</strong>
      </div>
      <div class="ch-actions">
        <button class="btn btn-primary" style="flex:1" onclick="viewChapterVerses('${c.scriptureId}', ${c.chapterNumber})"> Browse Verses</button>
        <button class="btn btn-secondary" onclick="openFullPageChapterEditor('${c.id}')"> Edit</button>
      </div>
    </div>
  `).join('');
}

function viewScriptureChapters(scriptureId) { return switchTab('chapters', { scriptureId }); }

// -------------------------------------------------------------
// 6. Verses Browser (Cards & Table)
// -------------------------------------------------------------
async function prepareVersesTab(scriptureId, chapterNumber) {
  const previous = document.getElementById('verseScriptureSelect').value;
  const previousChapter = document.getElementById('verseChapterSelect').value;
  if (cachedScriptures.length === 0) {
    const res = await fetch('/api/scriptures');
    cachedScriptures = await res.json();
  }

  const select = document.getElementById('verseScriptureSelect');
  select.innerHTML = '<option value="">Select Scripture...</option>' +
    cachedScriptures.map(displayRecord).map(s => `<option value="${s.id}">${s.titleEnglish} (${s.titleSanskrit})</option>`).join('');

  if (!select.value && cachedScriptures.length > 0) {
    select.value = scriptureId || previous || (cachedScriptures.some(s => s.id === 'gita') ? 'gita' : cachedScriptures[0].id);
    await onVerseScriptureChanged(chapterNumber ?? (scriptureId ? '' : previousChapter));
  }
}

async function onVerseScriptureChanged(selectedChapter = '') {
  const scriptureId = document.getElementById('verseScriptureSelect').value;
  const chapterSelect = document.getElementById('verseChapterSelect');
  chapterSelect.innerHTML = '<option value="">All Chapters</option>';

  if (scriptureId) {
    const res = await fetch(`/api/chapters?scriptureId=${scriptureId}`);
    const chapters = await res.json();
    if (document.getElementById('verseScriptureSelect').value !== scriptureId) return;
    if (Array.isArray(chapters)) {
      chapterSelect.innerHTML += chapters.map(displayRecord).map(c => `<option value="${c.chapterNumber}">Chapter ${c.chapterNumber}: ${c.titleEnglish}</option>`).join('');
    }
  }
  if ([...chapterSelect.options].some(o => o.value === String(selectedChapter))) chapterSelect.value = selectedChapter;
  await loadVersesList();
}

function debounceVerseSearch() {
  clearTimeout(verseSearchTimer);
  verseSearchTimer = setTimeout(() => {
    loadVersesList();
  }, 250);
}

function setVerseViewMode(mode) {
  verseViewMode = mode;
  document.getElementById('btnVerseCardsView').classList.toggle('active', mode === 'cards');
  document.getElementById('btnVerseTableView').classList.toggle('active', mode === 'table');
  document.getElementById('versesCardsContainer').classList.toggle('hidden', mode === 'table');
  document.getElementById('versesTableContainer').classList.toggle('hidden', mode === 'cards');
}

async function loadVersesList() {
  const request = ++verseLoadRequest;
  const scriptureId = document.getElementById('verseScriptureSelect').value;
  const chapterNumber = document.getElementById('verseChapterSelect').value;
  const search = document.getElementById('verseSearch').value.trim();
  const cardsContainer = document.getElementById('versesCardsContainer');
  const tbody = document.getElementById('versesTableBody');
  const summary = document.getElementById('versesCountSummary');

  if (!scriptureId) {
    cardsContainer.innerHTML = '<div class="loading-state">Please select a scripture above to load verses.</div>';
    tbody.innerHTML = '<tr><td colspan="5" class="loading-td">Select a scripture above to load verses.</td></tr>';
    summary.textContent = 'No scripture selected';
    return;
  }

  cardsContainer.innerHTML = '<div class="loading-state">Loading verses from Cloud Firestore...</div>';
  tbody.innerHTML = '<tr><td colspan="5" class="loading-td">Loading verses...</td></tr>';
  summary.textContent = 'Querying Firestore...';

  try {
    let url = `/api/verses?scriptureId=${encodeURIComponent(scriptureId)}&limit=100`;
    if (chapterNumber) url += `&chapterNumber=${chapterNumber}`;
    if (search) url += `&search=${encodeURIComponent(search)}`;

    const res = await fetch(url);
    const rows = await res.json();
    if (request !== verseLoadRequest) return;
    cachedVerses = rows;

    if (!Array.isArray(cachedVerses) || cachedVerses.length === 0) {
      cardsContainer.innerHTML = '<div class="loading-state">No verses found matching this selection.</div>';
      tbody.innerHTML = '<tr><td colspan="5" class="loading-td">No verses found in this selection.</td></tr>';
      summary.textContent = '0 verses found';
      return;
    }

    versePage = 0;
    renderVersesView();
  } catch (err) {
    if (request !== verseLoadRequest) return;
    cardsContainer.innerHTML = `<div class="loading-state">Error loading verses: ${escapeHtml(err.message)}</div>`;
    tbody.innerHTML = `<tr><td colspan="5" class="loading-td">Error: ${escapeHtml(err.message)}</td></tr>`;
    summary.textContent = 'Error loading verses';
  }
}

function renderVersesView() {
  const start = versePage * versePageSize;
  const visible = cachedVerses.slice(start, start + versePageSize);
  document.getElementById('versesCountSummary').innerHTML = `Showing <strong>${start + 1}–${Math.min(start + versePageSize, cachedVerses.length)} of ${cachedVerses.length} verses</strong> <button class="btn btn-secondary" onclick="changeVersePage(-1)" ${versePage === 0 ? 'disabled' : ''}>Previous page</button> <button class="btn btn-secondary" onclick="changeVersePage(1)" ${start + versePageSize >= cachedVerses.length ? 'disabled' : ''}>Next page</button>`;
  renderVerseCards(visible);
  renderVerseTable(visible);
}

function changeVersePage(direction) {
  versePage = Math.max(0, Math.min(Math.ceil(cachedVerses.length / versePageSize) - 1, versePage + direction));
  renderVersesView();
  document.querySelector('.main-content').scrollTop = 0;
}

function renderVerseCards(verses) {
  const container = document.getElementById('versesCardsContainer');
  container.innerHTML = verses.map(displayRecord).map(v => {
    const trans = v.translations || {};
    const hasNe = !!(trans.ne && (trans.ne.meaning || trans.ne.commentary));
    const hasHi = !!(trans.hi && (trans.hi.meaning || trans.hi.commentary));
    const wordList = Array.isArray(v.wordBreakdown) ? v.wordBreakdown : [];

    return `
      <div class="verse-card" id="vcard_${v.id}">
        <div class="vc-header">
          <div class="vc-ref-group">
            <span class="vc-ref-badge">${v.reference || v.id}</span>
            <span class="vc-chapter-name">${v.chapterTitle || `Chapter ${v.chapterNumber || 1}`}</span>
            ${v.isMahavakya ? '<span class="mahavakya-badge"> Mahāvākya</span>' : ''}
          </div>
          <div class="vc-actions">
            <button class="btn btn-primary" onclick="openFullPageVerseEditor('${v.id}')"> Edit Shloka</button>
            <button class="btn btn-danger" onclick="deleteVerse('${v.id}')" aria-label="Delete verse ${v.id}">Delete</button>
          </div>
        </div>

        <div class="vc-sanskrit">${v.sanskritVerse || ''}</div>
        ${v.transliteration ? `<div class="vc-translit">${v.transliteration}</div>` : ''}

        ${v.anvaya ? `
          <div class="vc-anvaya-box">
            <strong>अन्वयः (Anvaya):</strong> ${v.anvaya}
          </div>
        ` : ''}

        <!-- Interactive Multi-Language Tabs on Card -->
        <div class="vc-lang-tabs">
          <div class="vc-tab-bar">
            <button class="vc-tab-btn active" onclick="switchCardLang('${v.id}', 'en')"> English</button>
            <button class="vc-tab-btn" onclick="switchCardLang('${v.id}', 'ne')"> नेपाली (Nepali) ${hasNe ? '' : ''}</button>
            <button class="vc-tab-btn" onclick="switchCardLang('${v.id}', 'hi')"> हिन्दी (Hindi) ${hasHi ? '' : ''}</button>
            ${wordList.length > 0 ? `<button class="vc-tab-btn" onclick="switchCardLang('${v.id}', 'wb')"> पदच्छेद (${wordList.length} words)</button>` : ''}
          </div>

          <!-- English Panel -->
          <div class="vc-tab-content" id="card_${v.id}_en">
            <div class="vc-section">
              <div class="vc-section-label">Direct Translation (As-It-Is)</div>
              <div class="vc-meaning-text">${v.asItIsMeaning || '<span style="color:var(--text-muted);font-style:italic">Translation not added yet.</span>'}</div>
            </div>
            ${v.vedanticExplanation ? `
              <div class="vc-section">
                <div class="vc-section-label">Vedantic Commentary</div>
                <div class="vc-commentary-text">${v.vedanticExplanation}</div>
              </div>
            ` : ''}
            ${v.contemplationQuestion ? `
              <div class="vc-section">
                <div class="vc-section-label">Nididhyasana / Contemplation</div>
                <div class="vc-contemplation-text"> ${v.contemplationQuestion}</div>
              </div>
            ` : ''}
          </div>

          <!-- Nepali Panel -->
          <div class="vc-tab-content hidden" id="card_${v.id}_ne">
            <div class="vc-section">
              <div class="vc-section-label">नेपाली सरल भावार्थ</div>
              <div class="vc-meaning-text devanagari-text">${trans.ne?.meaning || '<span style="color:var(--text-muted);font-style:italic">नेपाली अनुवाद उपलब्ध छैन। सम्पादन गर्न माथिको Edit थिच्नुहोस्।</span>'}</div>
            </div>
            ${trans.ne?.commentary ? `
              <div class="vc-section">
                <div class="vc-section-label">वेदान्तिक व्याख्या / भाष्य</div>
                <div class="vc-commentary-text devanagari-text">${trans.ne.commentary}</div>
              </div>
            ` : ''}
            ${trans.ne?.contemplation ? `
              <div class="vc-section">
                <div class="vc-section-label">निदिध्यासन मनन प्रश्न</div>
                <div class="vc-contemplation-text devanagari-text"> ${trans.ne.contemplation}</div>
              </div>
            ` : ''}
          </div>

          <!-- Hindi Panel -->
          <div class="vc-tab-content hidden" id="card_${v.id}_hi">
            <div class="vc-section">
              <div class="vc-section-label">हिन्दी यथार्थ भावार्थ</div>
              <div class="vc-meaning-text devanagari-text">${trans.hi?.meaning || '<span style="color:var(--text-muted);font-style:italic">हिन्दी अनुवाद उपलब्ध नहीं है। जोड़ने के लिए Edit बटन दबाएं।</span>'}</div>
            </div>
            ${trans.hi?.commentary ? `
              <div class="vc-section">
                <div class="vc-section-label">वेदान्तिक भाष्य</div>
                <div class="vc-commentary-text devanagari-text">${trans.hi.commentary}</div>
              </div>
            ` : ''}
            ${trans.hi?.contemplation ? `
              <div class="vc-section">
                <div class="vc-section-label">निदिध्यासन साधना प्रश्न</div>
                <div class="vc-contemplation-text devanagari-text"> ${trans.hi.contemplation}</div>
              </div>
            ` : ''}
          </div>

          <!-- Word Breakdown Panel -->
          ${wordList.length > 0 ? `
            <div class="vc-tab-content hidden" id="card_${v.id}_wb">
              <table class="word-breakdown-table">
                <thead>
                  <tr>
                    <th>पदम् (Word)</th>
                    <th>IAST</th>
                    <th>व्याकरणम् (Grammar)</th>
                    <th>Direct Meaning</th>
                  </tr>
                </thead>
                <tbody>
                  ${wordList.map(w => `
                    <tr>
                      <td class="word-sa">${w.sanskritWord || ''}</td>
                      <td class="word-translit">${w.transliteration || ''}</td>
                      <td><small>${w.grammaticalRole || ''}</small></td>
                      <td>${w.directMeaning || ''}</td>
                    </tr>
                  `).join('')}
                </tbody>
              </table>
            </div>
          ` : ''}
        </div>
      </div>
    `;
  }).join('');
}

function switchCardLang(verseId, lang) {
  const card = document.getElementById(`vcard_${verseId}`);
  if (!card) return;

  card.querySelectorAll('.vc-tab-btn').forEach(btn => btn.classList.remove('active'));
  event.target.classList.add('active');

  card.querySelectorAll('.vc-tab-content').forEach(panel => panel.classList.add('hidden'));
  const target = document.getElementById(`card_${verseId}_${lang}`);
  if (target) target.classList.remove('hidden');
}

function renderVerseTable(verses) {
  const tbody = document.getElementById('versesTableBody');
  tbody.innerHTML = verses.map(displayRecord).map(v => {
    const trans = v.translations || {};
    const hasNe = !!trans.ne?.meaning;
    const hasHi = !!trans.hi?.meaning;

    return `
      <tr>
        <td><strong>${v.reference || v.id}</strong></td>
        <td class="devanagari-text" style="max-width:320px;white-space:pre-line">${v.sanskritVerse || ''}</td>
        <td style="max-width:320px"><small>${v.asItIsMeaning || '-'}</small></td>
        <td>
          <span class="translation-badge"> En</span>
          ${hasNe ? '<span class="translation-badge"> Ne</span>' : '<span class="translation-missing">Ne: -</span>'}
          ${hasHi ? '<span class="translation-badge"> Hi</span>' : '<span class="translation-missing">Hi: -</span>'}
        </td>
        <td>
          <button class="btn btn-primary" style="padding:4px 8px;font-size:12px" onclick="openFullPageVerseEditor('${v.id}')"> Edit</button>
          <button class="btn btn-danger" style="padding:4px 8px;font-size:12px" onclick="deleteVerse('${v.id}')" aria-label="Delete verse ${v.id}">Delete</button>
        </td>
      </tr>
    `;
  }).join('');
}

function viewScriptureVerses(scriptureId) { return switchTab('verses', { scriptureId }); }
function viewChapterVerses(scriptureId, chapterNumber) { return switchTab('verses', { scriptureId, chapterNumber }); }

// -------------------------------------------------------------
// 7. FULL-PAGE VERSE EDITOR (NO POPUPS - 100% NATURAL SCROLL)
// -------------------------------------------------------------
async function openFullPageVerseEditor(verseId) {
  if (!allowLibraryEditor('verses', verseId)) return;
  if (!allowLeaveEditor()) return;
  editorDirty = false;
  document.querySelectorAll('.tab-pane').forEach(p => p.classList.remove('active'));
  document.getElementById('tab-verse-editor').classList.add('active');
  document.getElementById('fpvScriptureId').disabled = false;

  // Scroll to top
  const main = document.querySelector('.main-content');
  if (main) main.scrollTop = 0;

  await ensureEditorScriptures();
  document.getElementById('verseReviewTools').hidden = true;

  // Clear word breakdown table
  document.getElementById('wordBreakdownTableBody').innerHTML = '';

  if (!verseId) {
    // New Verse
    const currentScripture = libraryState.scripture.id;
    const currentChapter = libraryState.chapter.chapterNumber;

    document.getElementById('fpvTitle').textContent = 'Add New Shloka / Mantra';
    document.getElementById('fpvBreadcrumb').textContent = `Verses / ${currentScripture} / Chapter ${currentChapter}`;
    document.getElementById('fullPageVerseForm').reset();
    document.getElementById('fpvScriptureId').value = currentScripture;
    document.getElementById('fpvChapterNumber').value = currentChapter;
    document.getElementById('fpvVerseNumber').value = nextLibraryNumber('verseNumber');
    document.getElementById('fpvChapterNumber').readOnly = true;
    document.getElementById('fpvVerseNumber').readOnly = false;
    document.getElementById('fpvId').value = `${currentScripture}_${currentChapter}_${nextLibraryNumber('verseNumber')}`;
    document.getElementById('fpvId').readOnly = false;
    const scriptureTitle = libraryState.scripture?.titleEnglish || currentScripture;
    document.getElementById('fpvReference').value = `${scriptureTitle} ${currentChapter}.${nextLibraryNumber('verseNumber')}`;
    switchFullPageEditorLang('en');
    decorateLibraryEditor('verses');
    return;
  }

  // Load existing verse
  try {
    const res = await fetch(`/api/verses/${verseId}`);
    const v = await res.json();
    assertLibraryRecord('verses', v);

    document.getElementById('fpvTitle').textContent = `Edit verse: ${v.reference || v.id}`;
    document.getElementById('fpvBreadcrumb').textContent = `Verses / ${v.scriptureId} / Chapter ${v.chapterNumber || 1} / ${v.reference || v.id}`;

    document.getElementById('fpvId').value = v.id || '';
    document.getElementById('fpvId').readOnly = true;
    document.getElementById('fpvScriptureId').value = v.scriptureId || '';
    document.getElementById('fpvChapterNumber').value = v.chapterNumber || 1;
    document.getElementById('fpvVerseNumber').value = v.verseNumber || 1;
    document.getElementById('fpvReference').value = v.reference || '';

    document.getElementById('fpvIsMahavakya').checked = !!v.isMahavakya;
    document.getElementById('fpvMahavakyaText').value = v.mahavakyaText || '';

    document.getElementById('fpvSanskrit').value = v.sanskritVerse || '';
    document.getElementById('fpvTranslit').value = v.transliteration || '';
    document.getElementById('fpvAnvaya').value = v.anvaya || '';

    // English
    document.getElementById('fpvMeaningEn').value = v.translations?.en?.meaning || v.asItIsMeaning || '';
    document.getElementById('fpvCommentaryEn').value = v.translations?.en?.commentary || v.vedanticExplanation || '';
    document.getElementById('fpvContemplationEn').value = v.translations?.en?.contemplation || v.contemplationQuestion || '';

    // Nepali
    const trans = v.translations || {};
    document.getElementById('fpvMeaningNe').value = trans.ne?.meaning || '';
    document.getElementById('fpvCommentaryNe').value = trans.ne?.commentary || '';
    document.getElementById('fpvContemplationNe').value = trans.ne?.contemplation || '';

    // Hindi
    document.getElementById('fpvMeaningHi').value = trans.hi?.meaning || '';
    document.getElementById('fpvCommentaryHi').value = trans.hi?.commentary || '';
    document.getElementById('fpvContemplationHi').value = trans.hi?.contemplation || '';

    // Word Breakdown rows
    const words = Array.isArray(v.wordBreakdown) ? v.wordBreakdown : [];
    const tbody = document.getElementById('wordBreakdownTableBody');
    tbody.innerHTML = '';
    words.forEach(w => addWordBreakdownRow(w));

    document.getElementById('fpvScriptureId').disabled = true;
    document.getElementById('fpvChapterNumber').readOnly = true;
    document.getElementById('fpvVerseNumber').readOnly = true;
    updateTranslationReview(v);
    switchFullPageEditorLang('en');
    decorateLibraryEditor('verses');
  } catch (err) {
    showNotification('Error loading verse data: ' + err.message, 'error');
    await returnToLibrary();
  }
}

function closeFullPageVerseEditor() {
  return returnToLibrary();
}

function switchFullPageEditorLang(lang) {
  document.querySelectorAll('.editor-lang-tabs .lang-tab-btn').forEach(btn => {
    btn.classList.toggle('active', btn.textContent.toLowerCase().includes(lang === 'en' ? 'english' : lang === 'ne' ? 'नेपाली' : 'हिन्दी'));
  });
  document.querySelectorAll('.fpe-lang-panel').forEach(p => p.classList.remove('active'));
  const target = document.getElementById(`fpe-lang-${lang}`);
  if (target) target.classList.add('active');
}

function addWordBreakdownRow(data = {}) {
  data = displayRecord(data);
  const tbody = document.getElementById('wordBreakdownTableBody');
  const tr = document.createElement('tr');
  tr.innerHTML = `
    <td><input type="text" class="devanagari-input wb-sa" value="${data.sanskritWord || ''}" placeholder="पदम्..."></td>
    <td><input type="text" class="wb-translit" value="${data.transliteration || ''}" placeholder="IAST..."></td>
    <td><input type="text" class="wb-grammar" value="${data.grammaticalRole || ''}" placeholder="प्रथमा..."></td>
    <td><input type="text" class="wb-meaning" value="${data.directMeaning || ''}" placeholder="Direct meaning..."></td>
    <td style="text-align:center"><button type="button" class="btn-del-row" onclick="editorDirty = true; this.closest('tr').remove()" title="Delete word" aria-label="Delete word">×</button></td>
  `;
  tbody.appendChild(tr);
}

function submitFullPageVerseForm() {
  document.getElementById('fullPageVerseForm').requestSubmit();
}

async function handleFullPageVerseSave(e) {
  e.preventDefault();
  const id = document.getElementById('fpvId').value.trim();
  const scriptureId = document.getElementById('fpvScriptureId').value;
  const chapterNumber = parseInt(document.getElementById('fpvChapterNumber').value, 10);
  const verseNumber = parseInt(document.getElementById('fpvVerseNumber').value, 10);

  // Collect word breakdown
  const wordRows = document.querySelectorAll('#wordBreakdownTableBody tr');
  const wordBreakdown = [];
  wordRows.forEach(tr => {
    const sanskritWord = tr.querySelector('.wb-sa')?.value.trim();
    const transliteration = tr.querySelector('.wb-translit')?.value.trim();
    const grammaticalRole = tr.querySelector('.wb-grammar')?.value.trim();
    const directMeaning = tr.querySelector('.wb-meaning')?.value.trim();
    if (sanskritWord || directMeaning) {
      wordBreakdown.push({ sanskritWord, transliteration, grammaticalRole, directMeaning });
    }
  });

  const payload = {
    id,
    scriptureId,
    chapterNumber,
    verseNumber,
    reference: document.getElementById('fpvReference').value,
    sanskritVerse: document.getElementById('fpvSanskrit').value,
    transliteration: document.getElementById('fpvTranslit').value,
    anvaya: document.getElementById('fpvAnvaya').value,
    asItIsMeaning: document.getElementById('fpvMeaningEn').value,
    vedanticExplanation: document.getElementById('fpvCommentaryEn').value,
    contemplationQuestion: document.getElementById('fpvContemplationEn').value,
    isMahavakya: document.getElementById('fpvIsMahavakya').checked,
    mahavakyaText: document.getElementById('fpvMahavakyaText').value || null,
    wordBreakdown,
    translations: {
      en: {
        meaning: document.getElementById('fpvMeaningEn').value,
        commentary: document.getElementById('fpvCommentaryEn').value,
        contemplation: document.getElementById('fpvContemplationEn').value,
      },
      ne: {
        meaning: document.getElementById('fpvMeaningNe').value,
        commentary: document.getElementById('fpvCommentaryNe').value,
        contemplation: document.getElementById('fpvContemplationNe').value,
      },
      hi: {
        meaning: document.getElementById('fpvMeaningHi').value,
        commentary: document.getElementById('fpvCommentaryHi').value,
        contemplation: document.getElementById('fpvContemplationHi').value,
      }
    }
  };

  if (typeof StagingManager !== 'undefined' && StagingManager.isStagingEnabled()) {
    if (typeof assertLibraryWriteContext === 'function') assertLibraryWriteContext('verses', payload, 'POST');
    StagingManager.stageChange({
      collection: 'verses',
      id: payload.id,
      action: 'save',
      data: payload,
      title: payload.reference || payload.id,
      expectedRevision: libraryState.editing?.id ? (recordRevisions.get(`verses/${payload.id}`) ?? 0) : 0,
      isNew: !libraryState.editing?.id,
    });
    showNotification(`Shloka '${payload.reference || id}' staged in pending changes! Review and commit to save.`);
    await finishLibrarySave('verses', id, true);
    return;
  }

  try {
    const res = await fetch('/api/verses', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload),
    });
    const result = await res.json();
    if (result.success) {
      showNotification(`Shloka '${payload.reference || id}' saved successfully to Cloud Firestore!`, 'success');
      await finishLibrarySave('verses', id);
    } else {
      showNotification('Error saving verse: ' + result.error, 'error');
    }
  } catch (err) {
    showNotification('Network error: ' + err.message, 'error');
  }
}

async function deleteVerse(id) {
  if (!confirm(`Are you sure you want to soft-delete verse '${id}' from Cloud Firestore?`)) {
    return;
  }
  try {
    const res = await fetch(`/api/verses/${id}`, { method: 'DELETE' });
    const data = await res.json();
    if (data.success) {
      showNotification(`Verse '${id}' deleted from database.`, 'success');
    } else {
      showNotification('Delete error: ' + data.error, 'error');
    }
  } catch (err) {
    showNotification('Failed to delete: ' + err.message, 'error');
  }
}

// -------------------------------------------------------------
// 8. FULL-PAGE SCRIPTURE EDITOR
// -------------------------------------------------------------
async function openFullPageScriptureEditor(id) {
  if (!allowLibraryEditor('scriptures', id)) return;
  if (!allowLeaveEditor()) return;
  editorDirty = false;
  document.querySelectorAll('.tab-pane').forEach(p => p.classList.remove('active'));
  document.getElementById('tab-scripture-editor').classList.add('active');

  const main = document.querySelector('.main-content');
  if (main) main.scrollTop = 0;

  if (!id) {
    const nextSortOrder = Math.max(0, ...(cachedScriptures || []).map(s => Number(s.sortOrder) || 0)) + 1;
    document.getElementById('fpsTitle').textContent = `Add New Scripture (#${nextSortOrder})`;
    document.getElementById('fullPageScriptureForm').reset();
    document.getElementById('fpsId').readOnly = false;
    document.getElementById('fpsCategory').value = libraryState.category || 'UPANISHADS';
    document.getElementById('fpsTotalVerses').value = 0;
    decorateLibraryEditor('scriptures');
    return;
  }

  let s = cachedScriptures.find(item => item.id === id);
  if (!s) {
    try {
      const res = await fetch(`/api/scriptures/${encodeURIComponent(id)}`);
      s = await res.json();
    } catch {}
  }
  if (!s) return;

  document.getElementById('fpsTitle').textContent = `Edit Scripture: ${s.titleEnglish}`;
  document.getElementById('fpsId').value = s.id || '';
  document.getElementById('fpsId').readOnly = true;
  document.getElementById('fpsCategory').value = s.category || 'UPANISHADS';
  document.getElementById('fpsTitleEn').value = s.titleEnglish || '';
  document.getElementById('fpsTitleSa').value = s.titleSanskrit || '';
  document.getElementById('fpsBadge').value = s.badgeSymbol || '';
  document.getElementById('fpsTotalChapters').value = s.totalChapters || 1;
  document.getElementById('fpsTotalVerses').value = s.totalVerses || 0;
  setVedicOriginValue(s.vedaOrigin || '');
  document.getElementById('fpsTheme').value = s.centralTheme || '';
  document.getElementById('fpsSummary').value = s.summary || '';
  decorateLibraryEditor('scriptures');
}

function setVedicOriginValue(value) {
  const select = document.getElementById('fpsVeda');
  select.querySelector('option[data-existing-origin]')?.remove();
  if (value && ![...select.options].some(option => option.value === value)) {
    const option = document.createElement('option');
    option.value = value;
    option.textContent = `${value} (existing value)`;
    option.dataset.existingOrigin = 'true';
    select.append(option);
  }
  select.value = value;
}

function closeFullPageScriptureEditor() {
  return returnToLibrary();
}

function submitFullPageScriptureForm() {
  document.getElementById('fullPageScriptureForm').requestSubmit();
}

async function handleFullPageScriptureSave(e) {
  e.preventDefault();
  const id = document.getElementById('fpsId').value.trim();
  const existing = cachedScriptures.find(scripture => scripture.id === id);
  const nextSortOrder = Math.max(0, ...(cachedScriptures || []).map(scripture => Number(scripture.sortOrder) || 0)) + 1;
  const payload = {
    id,
    category: document.getElementById('fpsCategory').value,
    titleEnglish: document.getElementById('fpsTitleEn').value.trim(),
    titleSanskrit: document.getElementById('fpsTitleSa').value.trim(),
    badgeSymbol: document.getElementById('fpsBadge').value.trim(),
    totalChapters: parseInt(document.getElementById('fpsTotalChapters').value, 10),
    totalVerses: parseInt(document.getElementById('fpsTotalVerses').value, 10),
    vedaOrigin: document.getElementById('fpsVeda').value,
    centralTheme: document.getElementById('fpsTheme').value.trim(),
    summary: document.getElementById('fpsSummary').value.trim(),
    sortOrder: Number.isSafeInteger(existing?.sortOrder) ? existing.sortOrder : nextSortOrder,
  };

  if (typeof StagingManager !== 'undefined' && StagingManager.isStagingEnabled()) {
    if (typeof assertLibraryWriteContext === 'function') assertLibraryWriteContext('scriptures', payload, 'POST');
    StagingManager.stageChange({
      collection: 'scriptures',
      id: payload.id,
      action: 'save',
      data: payload,
      title: payload.titleEnglish || payload.id,
      expectedRevision: libraryState.editing?.id ? (recordRevisions.get(`scriptures/${payload.id}`) ?? 0) : 0,
      isNew: !libraryState.editing?.id,
    });
    showNotification(`Scripture '${payload.titleEnglish}' staged in pending changes!`);
    await finishLibrarySave('scriptures', id, true);
    return;
  }

  try {
    const res = await fetch('/api/scriptures', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload),
    });
    const data = await res.json();
    if (data.success) {
      showNotification(`Scripture '${payload.titleEnglish}' saved to Cloud Firestore!`, 'success');
      await finishLibrarySave('scriptures', id);
      loadStats();
    } else {
      showNotification('Error saving scripture: ' + data.error, 'error');
    }
  } catch (err) {
    showNotification('Failed to save: ' + err.message, 'error');
  }
}

// -------------------------------------------------------------
// 9. FULL-PAGE CHAPTER EDITOR
// -------------------------------------------------------------
async function openFullPageChapterEditor(id) {
  if (!allowLibraryEditor('chapters', id)) return;
  if (!allowLeaveEditor()) return;
  editorDirty = false;
  document.querySelectorAll('.tab-pane').forEach(p => p.classList.remove('active'));
  document.getElementById('tab-chapter-editor').classList.add('active');
  await ensureEditorScriptures();
  document.getElementById('fpcScriptureId').disabled = false;

  const main = document.querySelector('.main-content');
  if (main) main.scrollTop = 0;

  if (!id) {
    const scriptureId = libraryState.scripture.id;
    const nextNum = nextLibraryNumber('chapterNumber');
    document.getElementById('fpcTitle').textContent = `Add New Chapter (${nextNum})`;
    document.getElementById('fullPageChapterForm').reset();
    document.getElementById('fpcScriptureId').value = scriptureId;
    document.getElementById('fpcId').value = `${scriptureId}_ch_${nextNum}`;
    document.getElementById('fpcNumber').value = nextNum;
    document.getElementById('fpcId').readOnly = false;
    document.getElementById('fpcNumber').readOnly = false;
    document.getElementById('fpcTitleEn').value = `Chapter ${nextNum}`;
    decorateLibraryEditor('chapters');
    return;
  }

  let c = cachedChapters.find(item => item.id === id);
  if (!c) {
    try {
      const res = await fetch(`/api/chapters/${encodeURIComponent(id)}`);
      c = await res.json();
    } catch {}
  }
  if (!c) return;

  document.getElementById('fpcTitle').textContent = `Edit Chapter ${c.chapterNumber}: ${c.titleEnglish}`;
  document.getElementById('fpcId').value = c.id;
  document.getElementById('fpcId').readOnly = true;
  document.getElementById('fpcScriptureId').value = c.scriptureId;
  document.getElementById('fpcNumber').value = c.chapterNumber;
  document.getElementById('fpcNumber').readOnly = true;
  document.getElementById('fpcScriptureId').disabled = true;
  document.getElementById('fpcTitleEn').value = c.titleEnglish || '';
  document.getElementById('fpcTitleSa').value = c.titleSanskrit || '';
  document.getElementById('fpcVerseCount').value = c.verseCount || 0;
  document.getElementById('fpcSummary').value = c.summary || '';
}

function closeFullPageChapterEditor() {
  return returnToLibrary();
}

function submitFullPageChapterForm() {
  document.getElementById('fullPageChapterForm').requestSubmit();
}

async function handleFullPageChapterSave(e) {
  e.preventDefault();
  const id = document.getElementById('fpcId').value.trim();
  const payload = {
    id,
    scriptureId: document.getElementById('fpcScriptureId').value,
    chapterNumber: parseInt(document.getElementById('fpcNumber').value, 10),
    titleEnglish: document.getElementById('fpcTitleEn').value,
    titleSanskrit: document.getElementById('fpcTitleSa').value,
    verseCount: parseInt(document.getElementById('fpcVerseCount').value, 10),
    summary: document.getElementById('fpcSummary').value,
  };

  if (typeof StagingManager !== 'undefined' && StagingManager.isStagingEnabled()) {
    if (typeof assertLibraryWriteContext === 'function') assertLibraryWriteContext('chapters', payload, 'POST');
    StagingManager.stageChange({
      collection: 'chapters',
      id: payload.id,
      action: 'save',
      data: payload,
      title: `Chapter ${payload.chapterNumber}: ${payload.titleEnglish || payload.id}`,
      expectedRevision: libraryState.editing?.id ? (recordRevisions.get(`chapters/${payload.id}`) ?? 0) : 0,
      isNew: !libraryState.editing?.id,
    });
    showNotification(`Chapter ${payload.chapterNumber} staged in pending changes!`);
    await finishLibrarySave('chapters', id, true);
    return;
  }

  try {
    const res = await fetch('/api/chapters', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload),
    });
    const data = await res.json();
    if (data.success) {
      showNotification(`Chapter ${payload.chapterNumber} saved to Firestore!`, 'success');
      await finishLibrarySave('chapters', id);
    } else {
      showNotification('Error saving chapter: ' + data.error, 'error');
    }
  } catch (err) {
    showNotification('Failed to save: ' + err.message, 'error');
  }
}

// -------------------------------------------------------------
// 10. Sanskrit Lexicon & FULL-PAGE EDITOR
// -------------------------------------------------------------
async function loadDictionary() {
  const container = document.getElementById('dictCardsContainer');
  container.innerHTML = '<div class="loading-state">Loading Sanskrit lexicon from Firestore...</div>';

  try {
    const res = await fetch('/api/dictionary');
    cachedDict = await res.json();

    if (!Array.isArray(cachedDict) || cachedDict.length === 0) {
      container.innerHTML = '<div class="loading-state">No lexicon terms found.</div>';
      return;
    }

    renderDictionary();
  } catch (err) {
    container.innerHTML = `<div class="loading-state">Error: ${escapeHtml(err.message)}</div>`;
  }
}

function setDictCategoryFilter(cat) {
  currentDictCategory = cat;
  document.querySelectorAll('#dictCategoryPills .pill').forEach(btn => {
    btn.classList.toggle('active', btn.textContent.toUpperCase().includes(cat === 'ALL' ? 'ALL' : cat.toUpperCase()));
  });
  renderDictionary();
}

function filterDictionary() {
  renderDictionary();
}

function renderDictionary() {
  const q = (document.getElementById('dictSearch').value || '').toLowerCase();
  const filtered = cachedDict.filter(d => {
    const matchCat = currentDictCategory === 'ALL' || (d.category && d.category.includes(currentDictCategory));
    const matchQuery = !q ||
      (d.sanskritWord && d.sanskritWord.toLowerCase().includes(q)) ||
      (d.transliteration && d.transliteration.toLowerCase().includes(q)) ||
      (d.literalMeaning && d.literalMeaning.toLowerCase().includes(q)) ||
      (d.vedanticMeaning && d.vedanticMeaning.toLowerCase().includes(q)) ||
      (d.classicalAnalogy && d.classicalAnalogy.toLowerCase().includes(q));
    return matchCat && matchQuery;
  });

  const container = document.getElementById('dictCardsContainer');
  if (filtered.length === 0) {
    container.innerHTML = '<div class="loading-state">No terms match your search.</div>';
    return;
  }

  container.innerHTML = filtered.map(displayRecord).map(d => `
    <div class="dict-card">
      <div style="display:flex;justify-content:space-between;align-items:flex-start">
        <div>
          <div class="dict-word-sa">${d.sanskritWord || ''}</div>
          <div class="dict-translit">${d.transliteration || ''}</div>
        </div>
        <button class="btn btn-secondary" style="padding:4px 8px;font-size:12px" onclick="openFullPageDictEditor('${d.id}')"> Edit</button>
      </div>

      <div class="sc-meta-row">
        <span class="category-tag">${d.category || 'Tattva'}</span>
        ${d.grammaticalCategory ? `<span class="veda-tag">${d.grammaticalCategory}</span>` : ''}
      </div>

      <div class="dict-meaning"><strong>Literal:</strong> ${d.literalMeaning || '-'}</div>
      <div class="dict-meaning"><strong>Vedantic Meaning:</strong> ${d.vedanticMeaning || '-'}</div>

      ${d.classicalAnalogy ? `<div class="dict-analogy"> <strong>Analogy:</strong> ${d.classicalAnalogy}</div>` : ''}
      ${d.rootAndBreakdown ? `<div class="dict-root"> <strong>Root:</strong> ${d.rootAndBreakdown}</div>` : ''}
      
      <div class="table-actions" style="margin-top:14px;display:flex;gap:8px">
        <button class="btn btn-secondary" style="padding:4px 8px;font-size:12px" onclick="openFullPageDictEditor('${d.id}')">Edit</button>
        <button class="btn btn-secondary btn-del-row-action" style="padding:4px 8px;font-size:12px" onclick="deleteDictionaryWord('${d.id}')" title="Delete term">Delete</button>
      </div>
    </div>
  `).join('');
}

async function openFullPageDictEditor(id) {
  if (!allowLeaveEditor()) return;
  editorDirty = false;
  document.querySelectorAll('.tab-pane').forEach(p => p.classList.remove('active'));
  document.getElementById('tab-dict-editor').classList.add('active');

  const main = document.querySelector('.main-content');
  if (main) main.scrollTop = 0;

  if (!id) {
    document.getElementById('fpdTitle').textContent = 'Add Sanskrit Lexicon Term';
    document.getElementById('fullPageDictForm').reset();
    document.getElementById('fpdId').readOnly = false;
    return;
  }

  let d = cachedDict.find(item => item.id === id);
  if (!d) {
    try {
      const res = await fetch(`/api/dictionary/${encodeURIComponent(id)}`);
      d = await res.json();
    } catch {}
  }
  if (!d) return;

  document.getElementById('fpdTitle').textContent = `Edit Term: ${d.sanskritWord}`;
  document.getElementById('fpdId').value = d.id;
  document.getElementById('fpdId').readOnly = true;
  document.getElementById('fpdCategory').value = d.category || '';
  document.getElementById('fpdWord').value = d.sanskritWord || '';
  document.getElementById('fpdTranslit').value = d.transliteration || '';
  document.getElementById('fpdGrammar').value = d.grammaticalCategory || '';
  document.getElementById('fpdLiteral').value = d.literalMeaning || '';
  document.getElementById('fpdVedantic').value = d.vedanticMeaning || '';
  document.getElementById('fpdAnalogy').value = d.classicalAnalogy || '';
  document.getElementById('fpdRoot').value = d.rootAndBreakdown || '';
}

function closeFullPageDictEditor() {
  switchTab('dictionary');
}

function submitFullPageDictForm() {
  document.getElementById('fullPageDictForm').requestSubmit();
}

async function handleFullPageDictSave(e) {
  e.preventDefault();
  const id = document.getElementById('fpdId').value.trim();
  const payload = {
    id,
    category: document.getElementById('fpdCategory').value,
    sanskritWord: document.getElementById('fpdWord').value,
    transliteration: document.getElementById('fpdTranslit').value,
    grammaticalCategory: document.getElementById('fpdGrammar').value,
    literalMeaning: document.getElementById('fpdLiteral').value,
    vedanticMeaning: document.getElementById('fpdVedantic').value,
    classicalAnalogy: document.getElementById('fpdAnalogy').value,
    rootAndBreakdown: document.getElementById('fpdRoot').value,
  };

  if (typeof StagingManager !== 'undefined' && StagingManager.isStagingEnabled()) {
    StagingManager.stageChange({
      collection: 'dictionary',
      id: payload.id,
      action: 'save',
      data: payload,
      title: payload.sanskritWord || payload.id,
      expectedRevision: recordRevisions.get(`dictionary/${payload.id}`) ?? 0,
      isNew: !document.getElementById('fpdId').readOnly,
    });
    showNotification(`Lexicon term '${payload.sanskritWord}' staged in pending changes!`);
    closeFullPageDictEditor();
    loadDictionary();
    return;
  }

  try {
    const res = await fetch('/api/dictionary', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload),
    });
    const data = await res.json();
    if (data.success) {
      showNotification(`Lexicon term '${payload.sanskritWord}' saved to Firestore!`, 'success');
      closeFullPageDictEditor();
      loadDictionary();
    } else {
      showNotification('Error saving term: ' + data.error, 'error');
    }
  } catch (err) {
    showNotification('Failed to save: ' + err.message, 'error');
  }
}

async function deleteDictionaryWord(id) {
  if (!confirm(`Delete Sanskrit term '${id}' from database?`)) return;
  if (typeof StagingManager !== 'undefined' && StagingManager.isStagingEnabled()) {
    StagingManager.stageChange({
      collection: 'dictionary',
      id,
      action: 'delete',
      title: id,
      expectedRevision: recordRevisions.get(`dictionary/${id}`) ?? 0
    });
    cachedDict = cachedDict.filter(d => d.id !== id);
    renderDictionary();
    showNotification(`Term '${id}' staged for deletion.`);
    return;
  }
  try {
    const res = await fetch(`/api/dictionary/${encodeURIComponent(id)}`, { method: 'DELETE' });
    const data = await res.json();
    if (data.success) {
      showNotification(`Term '${id}' deleted from database.`, 'success');
      loadDictionary();
    } else {
      showNotification('Delete error: ' + data.error, 'error');
    }
  } catch (err) {
    showNotification(err.message, 'error');
  }
}

// -------------------------------------------------------------
// 11. Acharya FAQs & FULL-PAGE EDITOR
// -------------------------------------------------------------
async function loadFaqs() {
  const container = document.getElementById('faqsContainer');
  container.innerHTML = '<div class="loading-state">Loading FAQs from Cloud Firestore...</div>';

  try {
    const res = await fetch('/api/faqs');
    cachedFaqs = await res.json();

    if (!Array.isArray(cachedFaqs) || cachedFaqs.length === 0) {
      container.innerHTML = '<div class="loading-state">No FAQs found in database.</div>';
      return;
    }

    renderFaqs();
  } catch (err) {
    container.innerHTML = `<div class="loading-state">Error: ${escapeHtml(err.message)}</div>`;
  }
}

function filterFaqs() {
  renderFaqs();
}

function renderFaqs() {
  const q = (document.getElementById('faqSearch').value || '').toLowerCase();
  const filtered = cachedFaqs.filter(f =>
    !q ||
    (f.questionEnglish && f.questionEnglish.toLowerCase().includes(q)) ||
    (f.questionNepali && f.questionNepali.toLowerCase().includes(q)) ||
    (f.questionHindi && f.questionHindi.toLowerCase().includes(q)) ||
    (f.quickAnswerEnglish && f.quickAnswerEnglish.toLowerCase().includes(q))
  );

  const container = document.getElementById('faqsContainer');
  if (filtered.length === 0) {
    container.innerHTML = '<div class="loading-state">No FAQs match your search.</div>';
    return;
  }

  container.innerHTML = filtered.map(displayRecord).map(f => `
    <div class="faq-card">
      <div style="display:flex;justify-content:space-between;align-items:flex-start">
        <div>
          <span class="category-tag" style="margin-bottom:6px;display:inline-block">${f.category || 'SPIRITUAL_INQUIRY'}</span>
          <div class="faq-question">${f.questionEnglish || ''}</div>
        </div>
        <div class="table-actions">
          <button class="btn btn-secondary" style="padding:4px 8px;font-size:12px" onclick="openFullPageFaqEditor('${f.id}')">Edit</button>
          <button class="btn btn-secondary btn-del-row-action" style="padding:4px 8px;font-size:12px" onclick="deleteFaq('${f.id}')" title="Delete FAQ">Delete</button>
        </div>
      </div>

      <div class="faq-lang-group">
        <div class="faq-lang-box">
          <strong> English Quick Answer</strong>
          <p>${f.quickAnswerEnglish || '-'}</p>
        </div>

        ${f.questionNepali || f.quickAnswerNepali ? `
          <div class="faq-lang-box">
            <strong> नेपाली प्रश्न र उत्तर</strong>
            <p class="devanagari-text" style="font-weight:600;margin-bottom:4px">${f.questionNepali || ''}</p>
            <p class="devanagari-text">${f.quickAnswerNepali || '-'}</p>
          </div>
        ` : ''}

        ${f.questionHindi || f.quickAnswerHindi ? `
          <div class="faq-lang-box">
            <strong> हिन्दी प्रश्न और उत्तर</strong>
            <p class="devanagari-text" style="font-weight:600;margin-bottom:4px">${f.questionHindi || ''}</p>
            <p class="devanagari-text">${f.quickAnswerHindi || '-'}</p>
          </div>
        ` : ''}
      </div>

      ${f.primaryVerseId ? `<small style="color:var(--text-muted)">Referenced Verse: <code style="color:var(--accent-gold)">${f.primaryVerseId}</code></small>` : ''}
    </div>
  `).join('');
}

async function openFullPageFaqEditor(id) {
  if (!allowLeaveEditor()) return;
  editorDirty = false;
  document.querySelectorAll('.tab-pane').forEach(p => p.classList.remove('active'));
  document.getElementById('tab-faq-editor').classList.add('active');

  const main = document.querySelector('.main-content');
  if (main) main.scrollTop = 0;

  if (!id) {
    document.getElementById('fpfTitle').textContent = 'Add Spiritual FAQ';
    document.getElementById('fullPageFaqForm').reset();
    document.getElementById('fpfId').readOnly = false;
    return;
  }

  let f = cachedFaqs.find(item => item.id === id);
  if (!f) {
    try {
      const res = await fetch(`/api/faqs/${encodeURIComponent(id)}`);
      f = await res.json();
    } catch {}
  }
  if (!f) return;

  document.getElementById('fpfTitle').textContent = `Edit FAQ: ${f.id}`;
  document.getElementById('fpfId').value = f.id;
  document.getElementById('fpfId').readOnly = true;
  document.getElementById('fpfCategory').value = f.category || '';
  document.getElementById('fpfQuestionEn').value = f.questionEnglish || '';
  document.getElementById('fpfAnswerEn').value = f.quickAnswerEnglish || '';
  document.getElementById('fpfQuestionNe').value = f.questionNepali || '';
  document.getElementById('fpfAnswerNe').value = f.quickAnswerNepali || '';
  document.getElementById('fpfQuestionHi').value = f.questionHindi || '';
  document.getElementById('fpfAnswerHi').value = f.quickAnswerHindi || '';
  document.getElementById('fpfVerseRef').value = f.primaryVerseId || '';
}

function closeFullPageFaqEditor() {
  switchTab('faqs');
}

function submitFullPageFaqForm() {
  document.getElementById('fullPageFaqForm').requestSubmit();
}

async function handleFullPageFaqSave(e) {
  e.preventDefault();
  const id = document.getElementById('fpfId').value.trim();
  const payload = {
    id,
    category: document.getElementById('fpfCategory').value,
    questionEnglish: document.getElementById('fpfQuestionEn').value,
    quickAnswerEnglish: document.getElementById('fpfAnswerEn').value,
    questionNepali: document.getElementById('fpfQuestionNe').value,
    quickAnswerNepali: document.getElementById('fpfAnswerNe').value,
    questionHindi: document.getElementById('fpfQuestionHi').value,
    quickAnswerHindi: document.getElementById('fpfAnswerHi').value,
    primaryVerseId: document.getElementById('fpfVerseRef').value,
  };

  if (typeof StagingManager !== 'undefined' && StagingManager.isStagingEnabled()) {
    StagingManager.stageChange({
      collection: 'faqs',
      id: payload.id,
      action: 'save',
      data: payload,
      title: payload.questionEnglish || payload.id,
      expectedRevision: recordRevisions.get(`faqs/${payload.id}`) ?? 0,
      isNew: !document.getElementById('fpfId').readOnly,
    });
    showNotification(`FAQ staged in pending changes!`);
    closeFullPageFaqEditor();
    loadFaqs();
    return;
  }

  try {
    const res = await fetch('/api/faqs', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload),
    });
    const data = await res.json();
    if (data.success) {
      showNotification(`FAQ saved successfully to Firestore!`, 'success');
      closeFullPageFaqEditor();
      loadFaqs();
    } else {
      showNotification('Error saving FAQ: ' + data.error, 'error');
    }
  } catch (err) {
    showNotification('Failed to save: ' + err.message, 'error');
  }
}

async function deleteFaq(id) {
  if (!confirm(`Delete FAQ '${id}' from database?`)) return;
  if (typeof StagingManager !== 'undefined' && StagingManager.isStagingEnabled()) {
    StagingManager.stageChange({
      collection: 'faqs',
      id,
      action: 'delete',
      title: id,
      expectedRevision: recordRevisions.get(`faqs/${id}`) ?? 0
    });
    cachedFaqs = cachedFaqs.filter(f => f.id !== id);
    renderFaqs();
    showNotification(`FAQ '${id}' staged for deletion.`);
    return;
  }
  try {
    const res = await fetch(`/api/faqs/${encodeURIComponent(id)}`, { method: 'DELETE' });
    const data = await res.json();
    if (data.success) {
      showNotification(`FAQ '${id}' deleted from database.`, 'success');
      loadFaqs();
    } else {
      showNotification('Delete error: ' + data.error, 'error');
    }
  } catch (err) {
    showNotification(err.message, 'error');
  }
}

// -------------------------------------------------------------
// 12. Content Publisher
// -------------------------------------------------------------
async function loadPublisherInfo() {
  try {
    const res = await fetch('/api/stats');
    const data = await res.json();
    const current = data.latestVersion || '0.0.0';
    document.getElementById('pubCurrentVersion').textContent = data.latestVersion ? 'v' + current : 'Not published';
    document.getElementById('pubTotalScriptures').textContent = data.scripturesCount ?? 0;
    document.getElementById('pubTotalVerses').textContent = data.versesCount ?? 0;

    const parts = current.split('.').map(part => Number(part));
    if (parts.length === 3 && parts.every(part => Number.isInteger(part) && part >= 0)) {
      parts[2] += 1;
      document.getElementById('nextReleaseVersion').value = parts.join('.');
    }
  } catch (err) { showNotification(err.message, 'error'); }
}

async function handlePublishRelease(e) {
  e.preventDefault();
  const version = document.getElementById('nextReleaseVersion').value.trim();
  const releaseNotes = document.getElementById('releaseNotes').value.trim();

  if (savingRecord) return;
  if (!confirm(`Are you sure you want to publish release '${version}' to all mobile applications?`)) {
    return;
  }

  const publishButton = document.querySelector('#publishForm button[type="submit"]');
  publishButton.disabled = true;
  publishButton.textContent = 'Building release…';
  savingRecord = true;
  try {
    const res = await fetch('/api/releases/publish', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ version, releaseNotes, acknowledgeWarnings: document.getElementById('acknowledgeWarnings')?.checked === true }),
    });
    const data = await res.json();
    if (data.success) {
      showNotification(`Release '${version}' successfully published to Cloud Firestore!`, 'success');
      loadStats();
      loadPublisherInfo();
      document.getElementById('releaseNotes').value = '';
    } else {
      showNotification('Publishing error: ' + data.error, 'error');
    }
  } catch (err) {
    showNotification(err.message, 'error');
  } finally {
    publishButton.disabled = false;
    publishButton.textContent = 'Publish content release';
    savingRecord = false;
  }
}

// -------------------------------------------------------------
// 13. Interactive Query & Script Runner
// -------------------------------------------------------------
// Utilities
// -------------------------------------------------------------
function showNotification(msg, type = 'success') {
  const banner = document.getElementById('notificationBanner');
  clearTimeout(notificationTimer);
  banner.textContent = msg;
  banner.className = `notification ${type}`;
  banner.setAttribute('role', type === 'error' ? 'alert' : 'status');
  notificationTimer = setTimeout(() => banner.classList.add('hidden'), type === 'error' ? 10000 : 5000);
}
