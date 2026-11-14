'use strict';

const iconPaths = {
  overview:'<rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/><rect x="14" y="14" width="7" height="7" rx="1"/>',
  database:'<ellipse cx="12" cy="5" rx="8" ry="3"/><path d="M4 5v7c0 4 16 4 16 0V5M4 12v7c0 4 16 4 16 0v-7"/>',
  book:'<path d="M12 5C8 2 5 3 2 4v15c4-1 7-1 10 2 3-3 6-3 10-2V4c-3-1-6-2-10 1Zm0 0v16"/>',
  chapters:'<path d="M6 3h14v18H6a3 3 0 0 1 0-6h14M3 18V6a3 3 0 0 1 3-3M9 7h7M9 11h5"/>',
  verse:'<path d="M6 3h12v18H6zM9 7h6M9 11h6M9 15h3"/>',
  dictionary:'<path d="M4 3h15v18H4zM8 3v18M11 8h5M11 12h4"/>',
  chat:'<path d="M21 11a8 8 0 0 1-8 8H8l-5 3 1-6a8 8 0 0 1 7-13h2a8 8 0 0 1 8 8Z"/><path d="M8 10h8M8 14h5"/>',
  shield:'<path d="m12 2 8 3v6c0 5-5 9-8 11-3-2-8-6-8-11V5Z"/><path d="m8 11 3 3 5-6"/>',
  upload:'<path d="M12 16V3m-5 5 5-5 5 5M4 15v6h16v-6"/>',
  arrow:'<path d="M4 12h16m-5-5 5 5-5 5"/>',
  refresh:'<path d="M20 10a8 8 0 1 0-2 8M20 3v7h-7"/>',
  leaf:'<path d="M20 3C5 2 1 13 8 18c7 6 14-5 12-15ZM5 22 17 7"/>',
  user:'<circle cx="12" cy="8" r="4"/><path d="M4 22v-3a8 8 0 0 1 16 0v3"/>',
  logout:'<path d="M9 3H3v18h6m6-14 5 5-5 5M9 12h11"/>',
  menu:'<path d="M3 5h18M3 12h18M3 19h18"/>',
  chevrons:'<path d="m9 8 3-3 3 3m-6 8 3 3 3-3"/>',
  search:'<circle cx="10" cy="10" r="6"/><path d="m15 15 6 6"/>',
  plus:'<path d="M12 4v16M4 12h16"/>',
  download:'<path d="M12 3v13m-5-5 5 5 5-5M4 16v5h16v-5"/>',
  languages:'<path d="M2 4h12M8 2v2M4 7c2 4 4 5 8 7M12 4c0 5-5 9-10 11m11 6 5-13 5 13m-8-4h6"/>',
  moon:'<path d="M21 13A9 9 0 0 1 11 3a9 9 0 1 0 10 10Z"/>',
  sun:'<circle cx="12" cy="12" r="4"/><path d="M12 1v2m0 18v2M1 12h2m18 0h2M4 4l2 2m12 12 2 2M4 20l2-2M18 6l2-2"/>',
  trash:'<path d="M3 6h18M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2M10 11v6M14 11v6"/>',
  terminal:'<polyline points="4 17 10 11 4 5"/><line x1="12" y1="19" x2="20" y2="19"/>',
  sparkles:'<path d="m12 3-1.9 5.8a2 2 0 0 1-1.3 1.3L3 12l5.8 1.9a2 2 0 0 1 1.3 1.3L12 21l1.9-5.8a2 2 0 0 1 1.3-1.3L21 12l-5.8-1.9a2 2 0 0 1-1.3-1.3Z"/>',
  check:'<polyline points="20 6 9 17 4 12"/>',
  undo:'<path d="M3 7v6h6M21 17a9 9 0 0 0-9-9 9 9 0 0 0-6 2.3L3 13"/>',
  copy:'<rect width="14" height="14" x="8" y="8" rx="2" ry="2"/><path d="M4 16c-1.1 0-2-.9-2-2V4c0-1.1.9-2 2-2h10c1.1 0 2 .9 2 2"/>',
  edit:'<path d="M12 20h9M16.5 3.5a2.121 2.121 0 0 1 3 3L7 19l-4 1 1-4L16.5 3.5z"/>',
  volume:'<polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><path d="M15.54 8.46a5 5 0 0 1 0 7.07M19.07 4.93a10 10 0 0 1 0 14.14"/>',
  eye:'<path d="M2 12s3-7 10-7 10 7 10 7-3 7-10 7-10-7-10-7Z"/><circle cx="12" cy="12" r="3"/>',
  bookmark:'<path d="m19 21-7-4-7 4V5a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2v16z"/>',
  chevronRight:'<path d="m9 18 6-6-6-6"/>',
  chevronDown:'<path d="m6 9 6 6 6-6"/>',
};
function icon(name) { return `<svg class="ui-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${iconPaths[name] || iconPaths.book}</svg>`; }
function hydrateIcons(root = document) { root.querySelectorAll('[data-icon]').forEach(el => { el.innerHTML = icon(el.dataset.icon); }); }

const collections = [
  { id:'scriptures', title:'Scriptures', description:'Canonical texts & treatises', icon:'book', count:'scripturesCount' },
  { id:'chapters', title:'Chapters', description:'The structure of every scripture', icon:'chapters', count:'chaptersCount' },
  { id:'verses', title:'Verses & mantras', description:'Source text & translations', icon:'verse', count:'versesCount' },
  { id:'dictionary', title:'Sanskrit lexicon', description:'Words, roots & meanings', icon:'dictionary', count:'dictionaryCount' },
  { id:'concepts', title:'Vedanta concepts', description:'Ideas that illuminate the teaching', icon:'leaf', count:'conceptsCount' },
  { id:'faqs', title:'Questions & answers', description:'Guidance for the curious seeker', icon:'chat', count:'faqsCount' },
  { id:'canon', title:'Upanishad canon', description:'The traditional scripture index', icon:'book', count:'canonCount' },
];

let databaseCollection = 'dictionary';
let databaseRecords = [], databaseFiltered = [], databasePage = 0, databaseRequest = 0;
let databaseLoaded = false, editingRecord = null;
let editorDirty = false, savingRecord = false;
let notificationTimer;
const pageSize = 15;
let editorOrigin = 'library';

// Hierarchical Navigation Tree State for Reference Data
const dbNavState = {
  mode: 'collection', // 'scriptures' | 'chapters' | 'verses' | 'collection'
  collection: 'dictionary',
  scriptureId: null,
  scripture: null,
  chapterNumber: null,
  chapterId: null,
  chapter: null,
  scripturesTreeOpen: true,
  expandedScriptures: new Set(),
  cachedScripturesList: [],
  cachedChaptersMap: new Map(),
};

function toggleSidebar(open = !document.body.classList.contains('nav-open')) {
  const wasOpen = document.body.classList.contains('nav-open');
  document.body.classList.toggle('nav-open', open);
  document.querySelector('.main-content').inert = open;
  document.querySelector('.mobile-menu')?.setAttribute('aria-expanded', String(open));
  if (open) document.querySelector('.nav-item.active')?.focus();
  else if (wasOpen) document.querySelector('.main-content').focus({preventScroll:true});
}
function allowLeaveEditor() {
  if (savingRecord) return false;
  if (!editorDirty) return true;
  if (!confirm('You have unsaved changes. Leave this editor and discard them?')) return false;
  editorDirty = false;
  return true;
}
function setConnection(connected) {
  document.getElementById('connectionStatus').className = `connection-chip ${connected ? 'connected' : 'failed'}`;
  document.getElementById('connectionLabel').textContent = connected ? 'Database connected' : 'Connection unavailable';
}
function updateOverview(data) {
  const format = value => Number.isFinite(value) ? value.toLocaleString() : '—';
  document.getElementById('overviewCollections').innerHTML = collections.map(c => `<tr><td><div class="collection-cell"><span class="collection-symbol">${icon(c.icon)}</span><div><strong>${c.title}</strong><small>${c.description}</small></div></div></td><td><span class="record-count">${format(data[c.count])}</span></td><td><button class="text-button" onclick="openCollection('${c.id}')" aria-label="Open ${c.title}">Open ${icon('arrow')}</button></td></tr>`).join('');
  document.getElementById('overviewVersion').textContent = data.latestVersion ? `v${data.latestVersion}` : 'Not published';
  document.getElementById('overviewPublished').textContent = data.lastPublished ? `Published ${new Date(data.lastPublished).toLocaleDateString(undefined, { year:'numeric', month:'short', day:'numeric' })}` : 'Your first release starts here.';
  document.getElementById('lastChecked').textContent = `Last checked ${new Date().toLocaleTimeString([], { hour:'2-digit', minute:'2-digit' })}`;
  setConnection(true);
}
async function openCollection(collection) {
  if (collection === 'scriptures') {
    if (!document.getElementById('tab-database').classList.contains('active')) {
      if (!await switchTab('database', { skipLoad:true })) return;
    }
    await selectDbScripturesRoot();
    return;
  }
  if (!document.getElementById('tab-database').classList.contains('active')) {
    if (!await switchTab('database', { skipLoad:true })) return;
  }
  await selectDbCollection(collection);
}

function renderDbCollectionPicker() {
  const picker = document.getElementById('collectionPicker');
  if (!picker) return;

  const isScripturesRootActive = dbNavState.mode === 'scriptures';
  const treeOpen = dbNavState.scripturesTreeOpen;

  let html = `
    <div class="db-tree-group">
      <div class="db-tree-header">
        <span class="db-tree-header-title">SCRIPTURE DATABASE</span>
      </div>
      <div class="db-tree-node db-tree-root ${isScripturesRootActive ? 'active' : ''}">
        <button type="button" class="db-tree-toggle ${treeOpen ? 'open' : ''}" onclick="toggleDbScripturesTree(event)" aria-label="Toggle scripture database layers">
          <svg class="ui-icon chevron-icon" viewBox="0 0 24 24"><path d="m9 18 6-6-6-6"/></svg>
        </button>
        <button type="button" class="db-tree-label" onclick="selectDbScripturesRoot()">
          <span class="db-node-icon">${icon('book')}</span>
          <span class="db-node-text">Scriptures database</span>
          <span class="db-node-badge">${dbNavState.cachedScripturesList.length || ''}</span>
        </button>
      </div>
  `;

  if (treeOpen) {
    html += `<div class="db-tree-children">`;
    for (const sc of dbNavState.cachedScripturesList) {
      const isScOpen = dbNavState.expandedScriptures.has(sc.id);
      const isScActive = dbNavState.mode === 'chapters' && dbNavState.scriptureId === sc.id;
      const chapters = dbNavState.cachedChaptersMap.get(sc.id) || [];
      const chCount = sc.totalChapters || chapters.length || 0;

      html += `
        <div class="db-tree-node db-tree-scripture ${isScActive ? 'active' : ''}">
          <button type="button" class="db-tree-toggle ${isScOpen ? 'open' : ''}" onclick="toggleDbScriptureNode('${sc.id}', event)" aria-label="Toggle ${escapeHtml(sc.titleEnglish)} chapters">
            <svg class="ui-icon chevron-icon" viewBox="0 0 24 24"><path d="m9 18 6-6-6-6"/></svg>
          </button>
          <button type="button" class="db-tree-label" onclick="selectDbScripture('${sc.id}')" title="${escapeHtml(sc.titleEnglish)} (${escapeHtml(sc.titleSanskrit || '')})">
            <span class="db-node-text">${escapeHtml(sc.titleEnglish)}</span>
            ${chCount ? `<span class="db-node-badge">${chCount} ch</span>` : ''}
          </button>
        </div>
      `;

      if (isScOpen) {
        html += `<div class="db-tree-subchildren">`;
        if (chapters.length === 0) {
          html += `<div class="db-tree-loading"><small>Loading chapters…</small></div>`;
        } else {
          for (const ch of chapters) {
            const isChActive = dbNavState.mode === 'verses' && dbNavState.scriptureId === sc.id && dbNavState.chapterNumber === ch.chapterNumber;
            const chTitle = ch.titleEnglish ? `Ch ${ch.chapterNumber}: ${ch.titleEnglish}` : `Chapter ${ch.chapterNumber}`;
            html += `
              <div class="db-tree-node db-tree-chapter ${isChActive ? 'active' : ''}">
                <button type="button" class="db-tree-label" onclick="selectDbChapter('${sc.id}', ${ch.chapterNumber}, '${ch.id}')" title="${escapeHtml(chTitle)}">
                  <span class="db-subnode-icon">${icon('chapters')}</span>
                  <span class="db-node-text">${escapeHtml(chTitle)}</span>
                  ${ch.verseCount ? `<span class="db-node-badge">${ch.verseCount} v</span>` : ''}
                </button>
              </div>
            `;
          }
        }
        html += `</div>`;
      }
    }
    html += `</div>`;
  }

  html += `</div>`;

  // Reference collections section
  const refCollections = collections.filter(c => !libraryCoreCollections.includes(c.id));
  html += `
    <div class="db-tree-group" style="margin-top:16px">
      <div class="db-tree-header">
        <span class="db-tree-header-title">REFERENCE COLLECTIONS</span>
      </div>
  `;

  for (const c of refCollections) {
    const isColActive = dbNavState.mode === 'collection' && dbNavState.collection === c.id;
    html += `
      <button class="collection-choice ${isColActive ? 'active' : ''}" onclick="selectDbCollection('${c.id}')" aria-pressed="${isColActive}">
        ${icon(c.icon)}
        <span class="db-node-text">${c.title}</span>
      </button>
    `;
  }
  html += `</div>`;

  picker.innerHTML = html;
  hydrateIcons(picker);
}

function toggleDbScripturesTree(event) {
  event.stopPropagation();
  dbNavState.scripturesTreeOpen = !dbNavState.scripturesTreeOpen;
  renderDbCollectionPicker();
}

async function toggleDbScriptureNode(scriptureId, event) {
  event.stopPropagation();
  if (dbNavState.expandedScriptures.has(scriptureId)) {
    dbNavState.expandedScriptures.delete(scriptureId);
  } else {
    dbNavState.expandedScriptures.add(scriptureId);
    if (!dbNavState.cachedChaptersMap.has(scriptureId)) {
      try {
        const rows = await (await fetch(`/api/chapters?scriptureId=${encodeURIComponent(scriptureId)}`)).json();
        rows.sort((a,b) => (a.chapterNumber || 0) - (b.chapterNumber || 0));
        dbNavState.cachedChaptersMap.set(scriptureId, rows);
      } catch {}
    }
  }
  renderDbCollectionPicker();
}

async function selectDbScripturesRoot() {
  dbNavState.mode = 'scriptures';
  databaseCollection = 'scriptures';
  dbNavState.scriptureId = null;
  dbNavState.scripture = null;
  dbNavState.chapterNumber = null;
  dbNavState.chapterId = null;
  dbNavState.chapter = null;
  renderDbCollectionPicker();
  await loadDbScripturesTable();
}

async function selectDbScripture(scriptureId) {
  dbNavState.mode = 'chapters';
  databaseCollection = 'chapters';
  dbNavState.scriptureId = scriptureId;
  dbNavState.scripture = dbNavState.cachedScripturesList.find(s => s.id === scriptureId) || { id: scriptureId, titleEnglish: scriptureId };
  dbNavState.chapterNumber = null;
  dbNavState.chapterId = null;
  dbNavState.chapter = null;
  dbNavState.expandedScriptures.add(scriptureId);
  renderDbCollectionPicker();
  await loadDbChaptersTable(scriptureId);
}

async function selectDbChapter(scriptureId, chapterNumber, chapterId) {
  dbNavState.mode = 'verses';
  databaseCollection = 'verses';
  dbNavState.scriptureId = scriptureId;
  dbNavState.scripture = dbNavState.cachedScripturesList.find(s => s.id === scriptureId) || { id: scriptureId, titleEnglish: scriptureId };
  dbNavState.chapterNumber = chapterNumber;
  dbNavState.chapterId = chapterId;
  const chapters = dbNavState.cachedChaptersMap.get(scriptureId) || [];
  dbNavState.chapter = chapters.find(c => c.chapterNumber === chapterNumber) || { chapterNumber, id: chapterId };
  renderDbCollectionPicker();
  await loadDbVersesTable(scriptureId, chapterNumber);
}

async function selectDbCollection(collectionId) {
  dbNavState.mode = 'collection';
  dbNavState.collection = collectionId;
  databaseCollection = collectionId;
  renderDbCollectionPicker();
  await loadDatabase(collectionId);
}

async function loadDbScripturesTable() {
  const request = ++databaseRequest;
  databaseLoaded = false;
  databaseRecords = []; databaseFiltered = []; databasePage = 0;
  document.getElementById('explorerPath').textContent = 'CONTENT / SCRIPTURES';
  document.getElementById('explorerTitle').textContent = 'Scriptures database';
  document.getElementById('databaseSearch').value = '';
  document.getElementById('databaseRows').innerHTML = '<tr><td colspan="4" class="loading-td">Loading scriptures database…</td></tr>';
  document.getElementById('exportRecords').disabled = true;
  try {
    const rows = await (await fetch('/api/scriptures')).json();
    if (request !== databaseRequest) return;
    rows.sort((a,b) => (a.sortOrder || 0) - (b.sortOrder || 0) || String(a.titleEnglish).localeCompare(String(b.titleEnglish)));
    databaseRecords = rows;
    dbNavState.cachedScripturesList = rows;
    cachedScriptures = rows;
    databaseLoaded = true;
    renderDbCollectionPicker();
    filterDatabase();
  } catch (error) {
    if (request !== databaseRequest) return;
    document.getElementById('databaseRows').innerHTML = `<tr><td colspan="4" class="loading-td">${escapeHtml(error.message)}<button class="btn btn-secondary empty-action" onclick="loadDbScripturesTable()">Try again</button></td></tr>`;
    document.getElementById('databaseCount').textContent = 'Scriptures could not be loaded';
  }
}

async function loadDbChaptersTable(scriptureId) {
  const request = ++databaseRequest;
  databaseLoaded = false;
  databaseRecords = []; databaseFiltered = []; databasePage = 0;
  const scTitle = dbNavState.scripture?.titleEnglish || scriptureId;
  document.getElementById('explorerPath').textContent = `CONTENT / SCRIPTURES / ${scTitle.toUpperCase()}`;
  document.getElementById('explorerTitle').textContent = `${scTitle} — Chapters`;
  document.getElementById('databaseSearch').value = '';
  document.getElementById('databaseRows').innerHTML = `<tr><td colspan="4" class="loading-td">Loading chapters for ${escapeHtml(scTitle)}…</td></tr>`;
  document.getElementById('exportRecords').disabled = true;
  try {
    const rows = await (await fetch(`/api/chapters?scriptureId=${encodeURIComponent(scriptureId)}`)).json();
    if (request !== databaseRequest) return;
    rows.sort((a,b) => (a.chapterNumber || 0) - (b.chapterNumber || 0));
    databaseRecords = rows;
    dbNavState.cachedChaptersMap.set(scriptureId, rows);
    cachedChapters = rows;
    databaseLoaded = true;
    renderDbCollectionPicker();
    filterDatabase();
  } catch (error) {
    if (request !== databaseRequest) return;
    document.getElementById('databaseRows').innerHTML = `<tr><td colspan="4" class="loading-td">${escapeHtml(error.message)}<button class="btn btn-secondary empty-action" onclick="loadDbChaptersTable('${escapeHtml(scriptureId)}')">Try again</button></td></tr>`;
    document.getElementById('databaseCount').textContent = 'Chapters could not be loaded';
  }
}

async function loadDbVersesTable(scriptureId, chapterNumber) {
  const request = ++databaseRequest;
  databaseLoaded = false;
  databaseRecords = []; databaseFiltered = []; databasePage = 0;
  const scTitle = dbNavState.scripture?.titleEnglish || scriptureId;
  document.getElementById('explorerPath').textContent = `CONTENT / SCRIPTURES / ${scTitle.toUpperCase()} / CHAPTER ${chapterNumber}`;
  document.getElementById('explorerTitle').textContent = `Chapter ${chapterNumber} — Verses & Mantras`;
  document.getElementById('databaseSearch').value = '';
  document.getElementById('databaseRows').innerHTML = `<tr><td colspan="4" class="loading-td">Loading verses for Chapter ${chapterNumber}…</td></tr>`;
  document.getElementById('exportRecords').disabled = true;
  try {
    const rows = await (await fetch(`/api/verses?scriptureId=${encodeURIComponent(scriptureId)}&chapterNumber=${chapterNumber}`)).json();
    if (request !== databaseRequest) return;
    rows.sort((a,b) => (a.verseNumber || 0) - (b.verseNumber || 0));
    databaseRecords = rows;
    cachedVerses = rows;
    databaseLoaded = true;
    filterDatabase();
  } catch (error) {
    if (request !== databaseRequest) return;
    document.getElementById('databaseRows').innerHTML = `<tr><td colspan="4" class="loading-td">${escapeHtml(error.message)}<button class="btn btn-secondary empty-action" onclick="loadDbVersesTable('${escapeHtml(scriptureId)}', ${chapterNumber})">Try again</button></td></tr>`;
    document.getElementById('databaseCount').textContent = 'Verses could not be loaded';
  }
}

async function reloadCurrentDbView() {
  if (dbNavState.mode === 'scriptures') return loadDbScripturesTable();
  if (dbNavState.mode === 'chapters') return loadDbChaptersTable(dbNavState.scriptureId);
  if (dbNavState.mode === 'verses') return loadDbVersesTable(dbNavState.scriptureId, dbNavState.chapterNumber);
  return loadDatabase(databaseCollection);
}

async function loadDatabase(collection = databaseCollection) {
  // Ensure scriptures list is cached for the hierarchical tree
  if (!dbNavState.cachedScripturesList.length) {
    try {
      const scRows = await (await fetch('/api/scriptures')).json();
      scRows.sort((a,b) => (a.sortOrder || 0) - (b.sortOrder || 0) || String(a.titleEnglish).localeCompare(String(b.titleEnglish)));
      dbNavState.cachedScripturesList = scRows;
      cachedScriptures = scRows;
    } catch {}
  }

  if (libraryCoreCollections.includes(collection)) return openLibrary(true);

  dbNavState.mode = 'collection';
  dbNavState.collection = collection;
  databaseCollection = collection;
  const request = ++databaseRequest;
  databaseLoaded = false;
  databaseRecords = []; databaseFiltered = []; databasePage = 0;
  const info = collections.find(c => c.id === collection) || { title: collection };
  renderDbCollectionPicker();
  document.getElementById('explorerPath').textContent = `CONTENT / ${collection.toUpperCase()}`;
  document.getElementById('explorerTitle').textContent = info.title;
  document.getElementById('databaseSearch').value = '';
  renderDatabase();
  document.getElementById('databaseRows').innerHTML = '<tr><td colspan="4" class="loading-td">Loading collection…</td></tr>';
  document.getElementById('exportRecords').disabled = true;
  try {
    const rows = await (await fetch(`/api/${collection}`)).json();
    if (request !== databaseRequest) return;
    databaseRecords = rows;
    databaseLoaded = true;
    filterDatabase();
  } catch (error) {
    if (request !== databaseRequest) return;
    document.getElementById('databaseRows').innerHTML = `<tr><td colspan="4" class="loading-td">${escapeHtml(error.message)}<button class="btn btn-secondary empty-action" onclick="loadDatabase()">Try again</button></td></tr>`;
    document.getElementById('databaseCount').textContent = 'Collection could not be loaded';
  }
}
function recordTitle(row) { return row.titleEnglish || row.reference || row.sanskritWord || row.questionEnglish || row.nameEnglish || row.id; }
function filterDatabase() {
  const query = document.getElementById('databaseSearch').value.trim().toLocaleLowerCase();
  databaseFiltered = databaseRecords.filter(row => !query || JSON.stringify(row).toLocaleLowerCase().includes(query));
  databasePage = 0;
  renderDatabase();
}
function renderDatabase() {
  const start = databasePage * pageSize;
  const rows = databaseFiltered.slice(start, start + pageSize);
  document.getElementById('databaseRows').innerHTML = rows.length ? rows.map(displayRecord).map(row => {
    const currentCol = dbNavState.mode === 'scriptures' ? 'scriptures'
      : dbNavState.mode === 'chapters' ? 'chapters'
      : dbNavState.mode === 'verses' ? 'verses'
      : databaseCollection;
    const staged = typeof StagingManager !== 'undefined' ? StagingManager.get(currentCol, row.id) : null;
    const isStagedDel = staged?.action === 'delete';
    const isStagedEdit = staged?.action === 'save' && !staged.isNew;
    const isStagedNew = staged?.action === 'save' && staged.isNew;
    const badge = isStagedDel ? '<span class="staged-pill staged-del">Staged Deleted</span>'
      : isStagedNew ? '<span class="staged-pill staged-new">Staged New</span>'
      : isStagedEdit ? '<span class="staged-pill staged-edit">Staged Edit</span>' : '';
    const rowClass = isStagedDel ? 'class="staged-row-deleted"' : '';
    const actionControls = isStagedDel
      ? `<div class="table-actions"><button type="button" class="btn-ghost-sm" onclick="StagingManager.discard('${currentCol}', '${row.id}'); renderDatabase();">Undo</button></div>`
      : `<div class="table-actions">
           <button class="text-button" onclick="openDatabaseRecord('${escapeHtml(row.id)}')" aria-label="Edit ${escapeHtml(row.id)}">Edit ${icon('arrow')}</button>
           <button class="btn-table-del" onclick="deleteDatabaseRow('${escapeHtml(row.id)}')" aria-label="Delete ${escapeHtml(row.id)}" title="Delete record">${icon('trash')} Delete</button>
         </div>`;

    // Format RECORD column according to the active hierarchical layer
    let recordDisplayHtml = '';
    if (dbNavState.mode === 'scriptures') {
      const catBadge = row.category ? `<span class="db-pill-tag db-pill-cat">${escapeHtml(row.category.replace(/_/g, ' '))}</span>` : '';
      const vedaBadge = row.vedaOrigin ? `<span class="db-pill-tag">${escapeHtml(row.vedaOrigin)}</span>` : '';
      const metaInfo = `<span class="db-record-meta">${Number(row.totalChapters) || 0} chapters · ${Number(row.totalVerses) || 0} verses</span>`;
      recordDisplayHtml = `
        <button class="record-title" onclick="openDatabaseRecord('${escapeHtml(row.id)}')">${escapeHtml(row.titleEnglish || row.id)}</button>
        ${badge}
        <span class="record-preview devanagari-sub">${escapeHtml(row.titleSanskrit || '')}</span>
        <div class="db-cell-tags">${catBadge}${vedaBadge}${metaInfo}</div>
      `;
    } else if (dbNavState.mode === 'chapters') {
      const verseMeta = `<span class="db-record-meta">${Number(row.verseCount) || 0} verses</span>`;
      const summarySnippet = row.summary ? `<span class="db-summary-snip">${escapeHtml(row.summary).slice(0, 95)}…</span>` : '';
      recordDisplayHtml = `
        <button class="record-title" onclick="openDatabaseRecord('${escapeHtml(row.id)}')">Chapter ${Number(row.chapterNumber)} · ${escapeHtml(row.titleEnglish || 'Untitled')}</button>
        ${badge}
        <span class="record-preview devanagari-sub">${escapeHtml(row.titleSanskrit || '')}</span>
        <div class="db-cell-tags">${verseMeta}${summarySnippet}</div>
      `;
    } else if (dbNavState.mode === 'verses') {
      const isMaha = row.isMahavakya ? '<span class="mahavakya-badge">✨ Mahāvākya</span>' : '';
      const sanskritSnip = row.sanskritVerse ? `<span class="record-preview devanagari-verse-snip">${escapeHtml(row.sanskritVerse).slice(0, 110)}</span>` : '';
      const meaning = row.asItIsMeaning || row.translations?.en?.meaning || '';
      const meaningSnip = meaning ? `<span class="db-meaning-snip">${escapeHtml(meaning).slice(0, 100)}…</span>` : '';
      recordDisplayHtml = `
        <button class="record-title" onclick="openDatabaseRecord('${escapeHtml(row.id)}')">${escapeHtml(row.reference || ('Shloka ' + (row.verseNumber || row.id)))}</button>
        ${badge} ${isMaha}
        ${sanskritSnip}
        ${meaningSnip}
      `;
    } else {
      recordDisplayHtml = `
        <button class="record-title" onclick="openDatabaseRecord('${escapeHtml(row.id)}')">${recordTitle(row)}</button>
        ${badge}
        <span class="record-preview">${row.titleSanskrit || row.sanskritVerse || row.transliteration || row.nameSanskrit || row.category || 'Content record'}</span>
      `;
    }

    return `
      <tr ${rowClass}>
        <td>${recordDisplayHtml}</td>
        <td><span class="record-id">${escapeHtml(row.id)}</span></td>
        <td><span class="record-count">${Number(row.revision) || 0}</span></td>
        <td>${actionControls}</td>
      </tr>
    `;
  }).join('') : `<tr><td colspan="4" class="loading-td">${databaseRecords.length ? 'No records match your search. Try another word or record ID.' : 'No records in this collection. Add a record to begin.'}</td></tr>`;
  const total = databaseFiltered.length;
  document.getElementById('databaseCount').textContent = total ? `${start + 1}–${Math.min(start + pageSize,total)} of ${total.toLocaleString()} records` : '0 records';
  document.getElementById('databasePage').textContent = `${databasePage + 1} / ${Math.max(1,Math.ceil(total/pageSize))}`;
  document.getElementById('databasePrevious').disabled = databasePage === 0;
  document.getElementById('databaseNext').disabled = start + pageSize >= total;
  document.getElementById('exportRecords').disabled = !databaseLoaded || !total;
}
function changeDatabasePage(direction) {
  databasePage = Math.max(0, Math.min(Math.max(0,Math.ceil(databaseFiltered.length/pageSize)-1), databasePage + direction));
  renderDatabase();
}
function exportDatabaseRecords() {
  if (!databaseLoaded || !databaseFiltered.length) return;
  const url = URL.createObjectURL(new Blob([JSON.stringify(databaseFiltered,null,2)], { type:'application/json' }));
  const link = document.createElement('a'); link.href = url;
  const prefix = dbNavState.mode === 'scriptures' ? 'scriptures'
    : dbNavState.mode === 'chapters' ? `${dbNavState.scriptureId}-chapters`
    : dbNavState.mode === 'verses' ? `${dbNavState.scriptureId}-ch${dbNavState.chapterNumber}-verses`
    : databaseCollection;
  link.download = `atmadeepa-${prefix}-${new Date().toISOString().slice(0,10)}.json`; link.click();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
  showNotification(`Exported ${databaseFiltered.length.toLocaleString()} matching records.`);
}

async function deleteDatabaseRow(id) {
  const collection = dbNavState.mode === 'scriptures' ? 'scriptures'
    : dbNavState.mode === 'chapters' ? 'chapters'
    : dbNavState.mode === 'verses' ? 'verses'
    : databaseCollection;
  if (!confirm(`Delete “${id}” from ${collection}?`)) return;
  if (typeof StagingManager !== 'undefined' && StagingManager.isStagingEnabled()) {
    StagingManager.stageChange({
      collection,
      id,
      action: 'delete',
      title: id,
      expectedRevision: recordRevisions.get(`${collection}/${id}`) ?? 0
    });
    renderDatabase();
    showNotification(`Record “${id}” staged for deletion. Review and commit to apply.`);
    return;
  }
  try {
    await fetch(`/api/${collection}/${encodeURIComponent(id)}`, { method: 'DELETE' });
    showNotification(`Record “${id}” deleted from database.`);
    await reloadCurrentDbView();
  } catch (err) {
    showNotification(err.message, 'error');
  }
}

const extraFields = {
  concepts:[['titleEnglish','English title','text',true],['titleSanskrit','Sanskrit title'],['subtitle','Subtitle'],['coreDefinition','Core definition','textarea',true],['analogy','Analogy','textarea'],['deepExplanation','Detailed explanation','textarea'],['practicalInsight','Practical insight','textarea'],['relatedVerseIds','Related verse IDs','array']],
  canon:[['number','Canon number','number',true],['nameEnglish','English name','text',true],['nameSanskrit','Sanskrit name','text',true],['veda','Vedic origin','text',true],['isMajorOrAvailable','Major or available','checkbox'],['availableScriptureId','Available scripture ID'],['briefTheme','Brief theme','textarea']],
};
async function ensureEditorScriptures() {
  if (!cachedScriptures.length) cachedScriptures = await (await fetch('/api/scriptures')).json();
  for (const id of ['fpvScriptureId','fpcScriptureId']) {
    const select = document.getElementById(id), value = select.value;
    select.innerHTML = cachedScriptures.map(displayRecord).map(s => `<option value="${s.id}">${s.titleEnglish}</option>`).join('');
    if (cachedScriptures.some(s => s.id === value)) select.value = value;
  }
}
async function openDatabaseRecord(id) {
  editorOrigin = 'database';
  const mode = dbNavState.mode;

  // 1. SCRIPTURES LAYER EDIT / ADD
  if (mode === 'scriptures') {
    try {
      const row = id ? await (await fetch(`/api/scriptures/${encodeURIComponent(id)}`)).json() : { category: 'UPANISHADS' };
      libraryState.loaded = true;
      libraryState.level = 'category';
      libraryState.category = row.category || 'UPANISHADS';
      libraryState.editing = { collection: 'scriptures', id: id || null };
      if (id) cachedScriptures = [row, ...cachedScriptures.filter(r => r.id !== id)];
      openFullPageScriptureEditor(id);
      const backBtn = document.querySelector('#tab-scripture-editor .back-btn');
      if (backBtn) backBtn.textContent = '← Database';
    } catch (err) { showNotification(err.message, 'error'); }
    return;
  }

  // 2. CHAPTERS LAYER EDIT / ADD
  if (mode === 'chapters') {
    try {
      const scriptureId = dbNavState.scriptureId;
      const scripture = dbNavState.scripture || { id: scriptureId, category: 'UPANISHADS' };
      const row = id ? await (await fetch(`/api/chapters/${encodeURIComponent(id)}`)).json() : { scriptureId };
      libraryState.loaded = true;
      libraryState.level = 'scripture';
      libraryState.category = scripture.category || 'UPANISHADS';
      libraryState.scripture = scripture;
      libraryState.chapter = row;
      libraryState.editing = { collection: 'chapters', id: id || null };
      await ensureEditorScriptures();
      if (id) cachedChapters = [row, ...cachedChapters.filter(r => r.id !== id)];
      await openFullPageChapterEditor(id);
      const sel = document.getElementById('fpcScriptureId');
      if (sel && scriptureId) sel.value = scriptureId;
      const backBtn = document.querySelector('#tab-chapter-editor .back-btn');
      if (backBtn) backBtn.textContent = '← Database';
    } catch (err) { showNotification(err.message, 'error'); }
    return;
  }

  // 3. VERSES LAYER EDIT / ADD
  if (mode === 'verses') {
    try {
      const scriptureId = dbNavState.scriptureId;
      const scripture = dbNavState.scripture || { id: scriptureId, category: 'UPANISHADS' };
      const chapter = dbNavState.chapter || { chapterNumber: dbNavState.chapterNumber, id: dbNavState.chapterId };
      const row = id ? await (await fetch(`/api/verses/${encodeURIComponent(id)}`)).json() : { scriptureId, chapterNumber: dbNavState.chapterNumber };
      libraryState.loaded = true;
      libraryState.level = 'chapter';
      libraryState.category = scripture.category || 'UPANISHADS';
      libraryState.scripture = scripture;
      libraryState.chapter = chapter;
      libraryState.rows = databaseRecords;
      libraryState.editing = { collection: 'verses', id: id || null };
      await ensureEditorScriptures();
      if (id) cachedVerses = [row, ...cachedVerses.filter(r => r.id !== id)];
      await openFullPageVerseEditor(id);
      const scSel = document.getElementById('fpvScriptureId');
      if (scSel && scriptureId) scSel.value = scriptureId;
      const chInput = document.getElementById('fpvChapterNumber');
      if (chInput && dbNavState.chapterNumber) chInput.value = dbNavState.chapterNumber;
      const backBtn = document.querySelector('#tab-verse-editor .back-btn');
      if (backBtn) backBtn.textContent = '← Database';
    } catch (err) { showNotification(err.message, 'error'); }
    return;
  }

  // 4. REFERENCE DATA COLLECTIONS (DICTIONARY, CONCEPTS, FAQS, CANON)
  const collection = databaseCollection;
  try {
    const row = id ? await (await fetch(`/api/${collection}/${encodeURIComponent(id)}`)).json() : {};
    if (collection !== databaseCollection) return;
    if (['chapters','verses'].includes(collection)) await ensureEditorScriptures();
    if (collection === 'dictionary') { if (id) cachedDict = [row,...cachedDict.filter(r => r.id !== id)]; openFullPageDictEditor(id); }
    else if (collection === 'faqs') { if (id) cachedFaqs = [row,...cachedFaqs.filter(r => r.id !== id)]; openFullPageFaqEditor(id); }
    else {
      if (!allowLeaveEditor()) return;
      editingRecord = { collection, id };
      const info = collections.find(c => c.id === collection) || { title: collection };
      document.querySelectorAll('.tab-pane').forEach(p => p.classList.remove('active'));
      document.getElementById('tab-record-editor').classList.add('active');
      document.getElementById('recordEditorTitle').textContent = `${id ? 'Edit' : 'Add'} ${info.title.toLowerCase()}`;
      
      // Auto-increment support for new records
      if (!id && collection === 'canon') {
        const nextNum = Math.max(0, ...databaseRecords.map(r => Number(r.number) || 0)) + 1;
        row.number = nextNum;
        row.id = String(nextNum);
      }
      
      const fields = [['id','Record ID','text',true], ...extraFields[collection]];
      document.getElementById('recordFields').innerHTML = fields.map(([key,label,type = 'text',required]) => {
        const value = row[key] ?? '';
        const attrs = `id="record-${key}" name="${key}" class="form-control" ${required ? 'required' : ''} ${key === 'id' && id ? 'readonly' : ''}`;
        const control = type === 'textarea' ? `<textarea ${attrs} rows="4">${escapeHtml(value)}</textarea>` : type === 'checkbox' ? `<input id="record-${key}" name="${key}" type="checkbox" ${value === true ? 'checked' : ''}>` : `<input ${attrs} type="${type === 'array' ? 'text' : type}" ${type === 'number' ? 'min="1" max="1000000" step="1"' : ''} value="${escapeHtml(Array.isArray(value) ? value.join(', ') : value)}">`;
        return `<div class="form-group"><label for="record-${key}">${label}${required ? ' *' : ''}</label>${control}${type === 'array' ? '<small class="form-hint">Separate record IDs with commas.</small>' : ''}${key === 'id' ? '<small class="form-hint">A permanent identifier using letters, numbers, underscores, or hyphens.</small>' : ''}</div>`;
      }).join('');
      document.querySelector('.main-content').scrollTop = 0;
      document.getElementById('record-id').focus();
    }
  } catch (error) { showNotification(error.message, 'error'); }
}
async function saveDatabaseRecord(event) {
  event.preventDefault();
  if (savingRecord) return;
  const { collection } = editingRecord;
  const payload = { id:document.getElementById('record-id').value.trim() };
  for (const [key,,type] of extraFields[collection]) {
    const input = document.getElementById(`record-${key}`);
    payload[key] = type === 'checkbox' ? input.checked : type === 'number' ? Number(input.value) : type === 'array' ? input.value.split(',').map(v => v.trim()).filter(Boolean) : input.value;
  }
  if (typeof StagingManager !== 'undefined' && StagingManager.isStagingEnabled()) {
    StagingManager.stageChange({
      collection,
      id: payload.id,
      action: 'save',
      data: payload,
      title: payload.titleEnglish || payload.nameEnglish || payload.sanskritWord || payload.id,
      expectedRevision: editingRecord?.id ? (recordRevisions.get(`${collection}/${payload.id}`) ?? 0) : 0
    });
    editorDirty = false;
    await switchTab('database');
    showNotification('Record staged in Pending Changes queue. Review and commit to save.');
    return;
  }
  try {
    await fetch(`/api/${collection}`, { method:'POST', headers:{ 'Content-Type':'application/json' }, body:JSON.stringify(payload) });
    editorDirty = false;
    await switchTab('database');
    showNotification('Record saved to the draft library.');
  } catch (error) { showNotification(error.message, 'error'); }
}
async function signOut() {
  if (!allowLeaveEditor()) return;
  try { await fetch('/api/session', { method:'DELETE' }); location.replace('/login.html'); }
  catch (error) { showNotification(error.message, 'error'); }
}

async function deleteCurrentRecord() {
  if (savingRecord) return;
  const pane = document.querySelector('.fullpage-editor-pane.active');
  const addresses = {
    'tab-verse-editor':['verses','fpvId'], 'tab-scripture-editor':['scriptures','fpsId'],
    'tab-chapter-editor':['chapters','fpcId'], 'tab-dict-editor':['dictionary','fpdId'],
    'tab-faq-editor':['faqs','fpfId'], 'tab-record-editor':[editingRecord?.collection,'record-id'],
  };
  const [collection,inputId] = addresses[pane?.id] || [];
  const input = document.getElementById(inputId);
  if (!input?.readOnly || !collection) return;
  if (!confirm(`Delete “${input.value}” from the draft library?${editorDirty ? ' Your unsaved changes will be discarded.' : ''}`)) return;
  
  if (typeof StagingManager !== 'undefined' && StagingManager.isStagingEnabled()) {
    StagingManager.stageChange({
      collection,
      id: input.value,
      action: 'delete',
      title: input.value,
      expectedRevision: recordRevisions.get(`${collection}/${input.value}`) ?? 0
    });
    editorDirty = false;
    if (libraryCoreCollections.includes(collection)) await returnAfterLibraryDelete(collection);
    else await openCollection(collection);
    showNotification(`Record “${input.value}” staged for deletion. Review and commit to apply.`);
    return;
  }

  const button = pane.querySelector('.delete-record-button'); if (button) button.disabled = true;
  try {
    await fetch(`/api/${collection}/${encodeURIComponent(input.value)}`, {method:'DELETE'});
    editorDirty = false;
    if (libraryCoreCollections.includes(collection)) await returnAfterLibraryDelete(collection);
    else await openCollection(collection);
    showNotification('Record deleted from the draft library.');
  } catch (error) { showNotification(error.message,'error'); }
  finally { if (button) button.disabled = false; }
}

document.addEventListener('DOMContentLoaded', async () => {
  hydrateIcons();
  document.querySelectorAll('.form-group').forEach(group => {
    const label = group.querySelector('label'), input = group.querySelector('input[id],select[id],textarea[id]');
    if (label && input && !label.htmlFor) label.htmlFor = input.id;
  });
  document.querySelectorAll('.search-input').forEach(input => { if (!input.hasAttribute('aria-label')) input.setAttribute('aria-label',input.placeholder); });
  document.querySelectorAll('.fullpage-editor-pane form').forEach(form => {
    const status = document.createElement('span'); status.className = 'editor-save-state'; status.textContent = 'Draft library · Changes need a release to reach readers'; status.setAttribute('aria-live','polite'); form.prepend(status);
    const remove = document.createElement('button'); remove.type = 'button'; remove.className = 'btn btn-danger delete-record-button'; remove.textContent = 'Delete record'; remove.addEventListener('click',deleteCurrentRecord); form.querySelector('.editor-page-bottombar').prepend(remove);
  });
  try {
    const session = await (await fetch('/api/session')).json();
    document.getElementById('operatorRole').textContent = `${session.role.charAt(0).toUpperCase()}${session.role.slice(1)}`;
    const canPublish = ['admin','publisher'].includes(session.role);
    document.querySelectorAll('#publishForm button[type="submit"], #restoreReleaseButton').forEach(b => { b.disabled = !canPublish; if (!canPublish) b.title = 'A publisher or administrator account is required.'; });
  } catch (error) { setConnection(false); }
});
document.addEventListener('input', event => {
  if (event.target.closest('.fullpage-editor-pane.active form')) {
    editorDirty = true;
    const status = event.target.closest('form').querySelector('.editor-save-state');
    if (status) status.textContent = 'Unsaved changes';
  }
});
document.addEventListener('click', event => {
  if (event.target.closest('.btn-del-row') && event.target.closest('.fullpage-editor-pane.active')) editorDirty = true;
});
document.addEventListener('keydown', event => {
  if (event.key === 'Tab' && document.body.classList.contains('nav-open')) {
    const focusable = [...document.querySelectorAll('.sidebar a,.sidebar button')].filter(el => !el.disabled && el.getClientRects().length);
    const first = focusable[0], last = focusable.at(-1);
    if (event.shiftKey && document.activeElement === first) { event.preventDefault(); last.focus(); }
    if (!event.shiftKey && document.activeElement === last) { event.preventDefault(); first.focus(); }
  }
  if (event.key === 'Escape') { toggleSidebar(false); document.querySelector('.mobile-menu')?.focus(); }
  if ((event.ctrlKey || event.metaKey) && event.key.toLowerCase() === 's') {
    const form = document.querySelector('.fullpage-editor-pane.active form');
    if (form) { event.preventDefault(); if (!savingRecord) form.requestSubmit(); }
  }
});
window.addEventListener('beforeunload', event => { if (editorDirty || savingRecord) { event.preventDefault(); event.returnValue = ''; } });
window.addEventListener('admin:mutation', () => { editorDirty = false; });
