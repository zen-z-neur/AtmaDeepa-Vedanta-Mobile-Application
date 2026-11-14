'use strict';

const libraryCategories = [
  {id:'UPANISHADS', title:'Upanishads', subtitle:'Śruti · The source teachings', description:'Open a text to care for its details, chapters, and mantras.'},
  {id:'BHAGAVAD_GITA', title:'Bhagavad Gita', subtitle:'Smṛti · The dialogue of wisdom', description:'Work through the scripture, its chapters, and their shlokas.'},
  {id:'BRAHMA_SUTRAS', title:'Brahma Sutras', subtitle:'Nyāya · A systematic inquiry', description:'Follow the text into its chapter divisions and sutras.'},
  {id:'PRAKARANA_GRANTHAS', title:'Prakarana Granthas', subtitle:'Treatises · Foundations of Vedanta', description:'Choose a treatise, then its chapters and passages.'},
];
const libraryState = {
  level:'categories', category:null, scripture:null, chapter:null,
  rows:[], loaded:false, request:0, editing:null, highlight:null, reveal:null,
};
const libraryViews = new Map();
const libraryPageSize = 20;
let libraryEditorLoading = false;
const libraryCoreCollections = ['scriptures','chapters','verses'];
function libraryCategory() { return libraryCategories.find(c => c.id === libraryState.category); }
function libraryViewKey() {
  return [libraryState.level,libraryState.category,libraryState.scripture?.id,libraryState.chapter?.id].join('/');
}
function libraryView() {
  const key = libraryViewKey();
  if (!libraryViews.has(key)) libraryViews.set(key,{search:'',page:0});
  return libraryViews.get(key);
}
function libraryAction(action, label, id = '', classes = 'btn btn-secondary') {
  return `<button type="button" class="${classes}" data-library-action="${action}" data-id="${escapeHtml(id)}">${label}</button>`;
}
function libraryPath() {
  if (typeof editorOrigin !== 'undefined' && editorOrigin === 'database') {
    const parts = ['DATABASE'];
    if (typeof dbNavState !== 'undefined') {
      if (dbNavState.scripture) parts.push(dbNavState.scripture.titleEnglish || dbNavState.scripture.id);
      if (dbNavState.chapterNumber) parts.push(`Chapter ${dbNavState.chapterNumber}`);
    }
    return parts.join(' / ');
  }
  return [libraryCategory()?.title,libraryState.scripture?.titleEnglish,
    libraryState.chapter ? `Chapter ${libraryState.chapter.chapterNumber} · ${libraryState.chapter.titleEnglish || ''}` : null]
    .filter(Boolean).join(' / ');
}
function libraryBreadcrumbs() {
  const items = [libraryAction('root','Categories')];
  if (libraryState.category) items.push(libraryAction('category',escapeHtml(libraryCategory()?.title || ''),libraryState.category));
  if (libraryState.scripture) items.push(libraryAction('scripture',escapeHtml(libraryState.scripture.titleEnglish || libraryState.scripture.id),libraryState.scripture.id));
  if (libraryState.chapter) items.push(`<span aria-current="page">Chapter ${Number(libraryState.chapter.chapterNumber)}</span>`);
  document.getElementById('libraryBreadcrumbs').innerHTML = items.join('<span aria-hidden="true">/</span>');
  const step = ['categories','category','scripture','chapter'].indexOf(libraryState.level);
  document.querySelectorAll('.library-steps li').forEach((item,index) => {
    item.classList.toggle('active',index === step);
    if (index === step) item.setAttribute('aria-current','step'); else item.removeAttribute('aria-current');
  });
}

async function openLibrary(reset = false) {
  if (!allowLeaveEditor()) return false;
  if (reset) Object.assign(libraryState,{level:'categories',category:null,scripture:null,chapter:null});
  return switchTab('library');
}

async function loadLibrary() {
  const request = ++libraryState.request;
  libraryState.loaded = false;
  libraryState.editing = null;
  const body = document.getElementById('libraryBody');
  body.innerHTML = '<div class="panel library-empty" role="status">Loading this part of your library…</div>';
  libraryBreadcrumbs();
  try {
    let rows;
    if (libraryState.level === 'categories' || libraryState.level === 'category') {
      const scriptures = await (await fetch('/api/scriptures')).json();
      if (request !== libraryState.request) return;
      cachedScriptures = scriptures;
      rows = libraryState.level === 'categories' ? scriptures : scriptures.filter(s => s.category === libraryState.category);
      rows.sort((a,b) => (a.sortOrder || 0)-(b.sortOrder || 0) || String(a.titleEnglish).localeCompare(String(b.titleEnglish)));
    } else {
      const scripture = await (await fetch(`/api/scriptures/${encodeURIComponent(libraryState.scripture.id)}`)).json();
      if (request !== libraryState.request) return;
      if (scripture.isDeleted || scripture.category !== libraryState.category) throw new Error('This scripture changed or was removed. Return to its category and reload.');
      libraryState.scripture = scripture;
      cachedScriptures = [scripture,...cachedScriptures.filter(s => s.id !== scripture.id)];
      if (libraryState.level === 'scripture') {
        rows = await (await fetch(`/api/chapters?scriptureId=${encodeURIComponent(scripture.id)}`)).json();
        if (request !== libraryState.request) return;
        cachedChapters = rows;
        rows.sort((a,b) => a.chapterNumber-b.chapterNumber);
      } else {
        const chapter = await (await fetch(`/api/chapters/${encodeURIComponent(libraryState.chapter.id)}`)).json();
        if (request !== libraryState.request) return;
        if (chapter.isDeleted || chapter.scriptureId !== scripture.id) throw new Error('This chapter changed or was removed. Return to its scripture and reload.');
        libraryState.chapter = chapter;
        cachedChapters = [chapter,...cachedChapters.filter(c => c.id !== chapter.id)];
        rows = await (await fetch(`/api/verses?scriptureId=${encodeURIComponent(scripture.id)}&chapterNumber=${chapter.chapterNumber}`)).json();
        if (request !== libraryState.request) return;
        rows.sort((a,b) => a.verseNumber-b.verseNumber);
        cachedVerses = rows;
      }
    }
    libraryState.rows = rows;
    if (libraryState.reveal && libraryState.level === 'chapter') {
      const view = libraryView();
      view.search = '';
      view.page = Math.max(0,Math.floor(rows.findIndex(row => row.id === libraryState.reveal)/libraryPageSize));
      libraryState.reveal = null;
    }
    libraryState.loaded = true;
    libraryBreadcrumbs();
    renderLibrary();
  } catch (error) {
    if (request !== libraryState.request) return;
    body.innerHTML = `<div class="panel library-empty"><p>${escapeHtml(error.message)}</p>${libraryAction('retry','Try again')}${libraryAction('up','Back to parent')}${libraryAction('root','All categories')}</div>`;
  }
}

function renderLibrary() {
  const body = document.getElementById('libraryBody');
  if (libraryState.level === 'categories') {
    const categoryIcons = {
      'UPANISHADS': 'ॐ',
      'BHAGAVAD_GITA': '🪷',
      'BRAHMA_SUTRAS': '⚖️',
      'PRAKARANA_GRANTHAS': '📜'
    };
    const categorySanskrit = {
      'UPANISHADS': 'श्रुति प्रस्थानम् · Śruti',
      'BHAGAVAD_GITA': 'स्मृति प्रस्थानम् · Smṛti',
      'BRAHMA_SUTRAS': 'न्याय प्रस्थानम् · Nyāya',
      'PRAKARANA_GRANTHAS': 'प्रकरण ग्रन्थाः · Treatises'
    };

    body.innerHTML = `
      <div class="library-hero-banner">
        <div class="library-hero-content">
          <span class="library-hero-badge"><span class="om-symbol">ॐ</span> THE SACRED SHASTRA LIBRARY</span>
          <h2>Timeless Wisdom, Luminous & Alive</h2>
          <p>Immerse in the foundational canon of Advaita Vedanta. Explore the four great pillars of wisdom — eternal Śruti revelations, the living dialogue of the Bhagavad Gita, the systematic logic of the Brahma Sutras, and clarifying introductory treatises.</p>
        </div>
        <div class="library-hero-decoration" aria-hidden="true">
          <div class="sacred-mandala-orb">ॐ</div>
        </div>
      </div>

      <div class="library-category-grid">
        ${libraryCategories.map(c => {
          const count = libraryState.rows.filter(s => s.category === c.id).length;
          const emblem = categoryIcons[c.id] || '📖';
          const saLabel = categorySanskrit[c.id] || c.subtitle;
          return `
            <button type="button" class="panel library-category" data-library-action="category" data-id="${c.id}">
              <div class="category-card-top">
                <span class="category-emblem">${emblem}</span>
                <span class="category-sanskrit-tag">${escapeHtml(saLabel)}</span>
              </div>
              <strong>${escapeHtml(c.title)}</strong>
              <span class="category-desc">${escapeHtml(c.description)}</span>
              <small class="category-stats">
                <span>${count} ${count === 1 ? 'scripture' : 'scriptures'} available</span>
                <span class="category-explore-link">Explore scriptures ${icon('arrow')}</span>
              </small>
            </button>
          `;
        }).join('')}
      </div>
      <p class="library-note">Select a canon category above to begin exploring its scriptures, chapters, and sacred verses.</p>
    `;
    return;
  }

  const level = libraryState.level;
  const chapter = libraryState.chapter, scripture = libraryState.scripture;
  const selected = level === 'category' ? libraryCategory() : level === 'scripture' ? scripture : chapter;
  const title = level === 'chapter' ? `Chapter ${chapter.chapterNumber} · ${chapter.titleEnglish || 'Untitled chapter'}` : selected.titleEnglish || selected.title;
  const child = level === 'category' ? 'Scriptures' : level === 'scripture' ? 'Chapters' : 'Shlokas & mantras';
  const summary = level === 'category' ? selected.description : selected.summary || 'Add a summary in the details editor to guide the next reader.';
  const editAction = level === 'scripture'
    ? `<div class="table-actions">${libraryAction('edit-scripture','Edit scripture details',scripture.id,'btn btn-primary')}<button type="button" class="btn btn-secondary btn-del-row-action" data-library-action="delete-scripture" data-id="${escapeHtml(scripture.id)}">${icon('trash')} Delete scripture</button></div>`
    : level === 'chapter'
    ? `<div class="table-actions">${libraryAction('edit-chapter','Edit chapter details',chapter.id,'btn btn-primary')}<button type="button" class="btn btn-secondary btn-del-row-action" data-library-action="delete-chapter" data-id="${escapeHtml(chapter.id)}">${icon('trash')} Delete chapter</button></div>`
    : '';

  body.innerHTML = `
    <section class="panel library-parent">
      <div class="library-parent-top">
        <div>
          <p class="eyebrow">${level === 'category' ? 'CANONICAL CATEGORY' : level === 'scripture' ? 'SCRIPTURE OVERVIEW' : 'CHAPTER OVERVIEW'}</p>
          <h3 id="libraryScopeTitle" tabindex="-1">${escapeHtml(title)}</h3>
          ${selected.titleSanskrit ? `<p class="library-sanskrit">${escapeHtml(selected.titleSanskrit)}</p>` : ''}
        </div>
        <div class="library-parent-actions">
          ${libraryAction('up','← Back to parent')}
          ${editAction}
        </div>
      </div>
      <p class="library-summary">${escapeHtml(summary)}</p>
      ${level === 'scripture' ? `
        ${scripture.centralTheme ? `<div class="scripture-theme-callout"><span class="quote-glyph">“</span>${escapeHtml(scripture.centralTheme)}<span class="quote-glyph">”</span></div>` : ''}
        <dl class="library-facts">
          <div><dt>Vedic origin</dt><dd>${escapeHtml(scripture.vedaOrigin || 'Not specified')}</dd></div>
          <div><dt>Author / Rishi</dt><dd>${escapeHtml(scripture.authorOrRishi || 'Vedic Tradition')}</dd></div>
          <div><dt>Available chapters</dt><dd>${libraryState.rows.length}</dd></div>
          <div><dt>Declared total verses</dt><dd>${Number(scripture.totalVerses) || 0}</dd></div>
        </dl>
      ` : level === 'chapter' ? `
        <div class="chapter-reader-meta-bar">
          <span class="chapter-meta-chip">📖 ${libraryState.rows.length} passages loaded</span>
          <span class="chapter-meta-chip">Total verses: ${Number(chapter.verseCount) || libraryState.rows.length}</span>
          <span class="chapter-meta-hint">💡 Click 'Copy' on any verse to copy the Sanskrit and translation</span>
        </div>
      ` : ''}
    </section>

    <section class="panel library-children">
      <div class="panel-header">
        <div>
          <p class="eyebrow">EXPLORE & READ · ${level.toUpperCase()}</p>
          <h3>${child}</h3>
        </div>
        ${libraryAction('add',level === 'category' ? 'Add scripture' : level === 'scripture' ? 'Add chapter' : 'Add shloka','','btn btn-primary')}
      </div>
      <div class="explorer-toolbar library-reader-toolbar">
        <div class="search-box">
          ${icon('search')}
          <input class="search-input" id="librarySearch" type="search" aria-label="Search ${child.toLowerCase()} in this ${level}" placeholder="Search ${child.toLowerCase()} in this ${level}…" value="${escapeHtml(libraryView().search)}">
        </div>
      </div>
      <div id="libraryRows"></div>
      <div class="table-pagination">
        <span id="libraryCount" role="status"></span>
        <div>
          ${libraryAction('previous','Previous')}
          <span id="libraryPage"></span>
          ${libraryAction('next','Next')}
        </div>
      </div>
    </section>
  `;
  renderLibraryRows();
}

function renderLibraryRows() {
  const view = libraryView(), query = view.search.trim().toLocaleLowerCase();
  const rows = libraryState.rows.filter(row => !query || JSON.stringify(row).toLocaleLowerCase().includes(query));
  view.page = Math.max(0,Math.min(view.page,Math.ceil(rows.length/libraryPageSize)-1));
  const start = view.page*libraryPageSize, page = rows.slice(start,start+libraryPageSize), level = libraryState.level;

  document.getElementById('libraryRows').innerHTML = page.length ? page.map(row => {
    const title = level === 'category' ? row.titleEnglish : level === 'scripture' ? `Chapter ${row.chapterNumber} · ${row.titleEnglish || 'Untitled chapter'}` : row.reference || `Shloka ${row.verseNumber}`;
    const subtitle = level === 'chapter' ? row.sanskritVerse : row.titleSanskrit || row.summary || '';
    const action = level === 'category' ? 'scripture' : level === 'scripture' ? 'chapter' : 'edit-verse';
    const label = level === 'category' ? 'Open scripture' : level === 'scripture' ? 'Open chapter' : 'Edit shloka';
    const staged = typeof StagingManager !== 'undefined' ? StagingManager.get(level === 'category' ? 'scriptures' : level === 'scripture' ? 'chapters' : 'verses', row.id) : null;
    const isStagedDel = staged?.action === 'delete';
    const badge = isStagedDel ? '<span class="staged-pill staged-del">Staged Deleted</span>' : '';

    // 1. CHAPTER LEVEL: VERSE / SHLOKA READER VIEW (Visual Reading Priority)
    if (level === 'chapter') {
      const isMaha = row.isMahavakya;
      const mahavakyaBanner = isMaha ? `
        <div class="reader-mahavakya-banner">
          <span class="mahavakya-star">✨</span>
          <strong>महावाक्यम् (Great Upanishadic Utterance):</strong>
          <span>${escapeHtml(row.mahavakyaText || 'Supreme Truth')}</span>
        </div>
      ` : '';

      const translit = row.transliteration ? `<div class="reader-translit">${escapeHtml(row.transliteration)}</div>` : '';
      const anvaya = row.anvaya ? `
        <div class="reader-anvaya-card">
          <span class="anvaya-tag">अन्वयः (Word Order)</span>
          <p class="anvaya-text">${escapeHtml(row.anvaya)}</p>
        </div>
      ` : '';

      const meaningEn = row.asItIsMeaning || row.translations?.en?.meaning || '';
      const commentaryEn = row.vedanticExplanation || row.translations?.en?.commentary || '';
      const contemplation = row.contemplationQuestion || row.translations?.en?.contemplation || '';

      const wordList = row.wordBreakdown || row.translations?.en?.words || [];
      const wordBreakdownHtml = wordList.length ? `
        <details class="reader-words-accordion">
          <summary class="reader-words-summary">
            <span class="ui-icon">${icon('dictionary')}</span> पदच्छेदः · Word-by-Word Analysis (${wordList.length} words)
          </summary>
          <div class="reader-words-table-wrap">
            <table class="reader-words-table">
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
                    <td class="sa-word">${escapeHtml(w.sanskritWord || '')}</td>
                    <td class="sa-translit">${escapeHtml(w.transliteration || '')}</td>
                    <td class="sa-role">${escapeHtml(w.grammaticalRole || '')}</td>
                    <td class="sa-meaning">${escapeHtml(w.directMeaning || '')}</td>
                  </tr>
                `).join('')}
              </tbody>
            </table>
          </div>
        </details>
      ` : '';

      return `
        <article class="library-record library-reader-card ${row.id === libraryState.highlight ? 'library-record-highlight' : ''} ${isStagedDel ? 'staged-row-deleted' : ''}">
          <div class="reader-card-header">
            <div class="reader-ref-group">
              <span class="reader-ref-pill">${escapeHtml(title)}</span>
              ${badge}
            </div>
            <div class="reader-card-actions">
              <button type="button" class="btn btn-sm btn-ghost btn-copy-shloka" onclick="copyShlokaVerse('${escapeHtml(row.id)}')">
                ${icon('copy')} Copy
              </button>
              ${libraryAction('edit-verse', 'Edit shloka', row.id, 'btn btn-secondary btn-sm')}
              <button type="button" class="btn btn-secondary btn-sm btn-del-row-action" data-library-action="delete-verse" data-id="${escapeHtml(row.id)}" title="Delete shloka">${icon('trash')} Delete</button>
            </div>
          </div>

          ${mahavakyaBanner}

          <div class="reader-shloka-container">
            <div class="sacred-shloka-text devanagari-text">${escapeHtml(row.sanskritVerse || '')}</div>
          </div>

          ${translit}
          ${anvaya}
          ${wordBreakdownHtml}

          <div class="reader-translations-grid">
            ${meaningEn ? `
              <div class="reader-meaning-block">
                <span class="reader-lang-label">DIRECT TRANSLATION (AS-IT-IS)</span>
                <p class="reader-meaning-text">${escapeHtml(meaningEn)}</p>
              </div>
            ` : ''}

            ${commentaryEn ? `
              <div class="reader-commentary-block">
                <span class="reader-lang-label">VEDANTIC COMMENTARY (भाष्य)</span>
                <p class="reader-commentary-text">${escapeHtml(commentaryEn)}</p>
              </div>
            ` : ''}

            ${contemplation ? `
              <div class="reader-nididhyasana-block">
                <span class="nididhyasana-title"><span class="ui-icon">${icon('leaf')}</span> निदिध्यासन · CONTEMPLATIVE INQUIRY</span>
                <p class="nididhyasana-question">${escapeHtml(contemplation)}</p>
              </div>
            ` : ''}
          </div>

          <div class="reader-card-footer">
            <small>${escapeHtml(row.id)} · Revision ${Number(row.revision)||0}</small>
          </div>
        </article>
      `;
    }

    // 2. SCRIPTURE LEVEL: CHAPTERS SHOWCASE
    if (level === 'scripture') {
      return `
        <article class="library-record chapter-showcase-card ${row.id === libraryState.highlight ? 'library-record-highlight' : ''} ${isStagedDel ? 'staged-row-deleted' : ''}">
          <div class="chapter-card-left">
            <div class="chapter-emblem">
              <span class="chapter-emblem-sa">अध्याय ${row.chapterNumber}</span>
              <span class="chapter-emblem-en">CH ${row.chapterNumber}</span>
            </div>
          </div>
          <div class="chapter-card-body">
            <div class="chapter-card-titles">
              <h4>${escapeHtml(title)} ${badge}</h4>
              ${row.titleSanskrit ? `<p class="library-sanskrit">${escapeHtml(row.titleSanskrit)}</p>` : ''}
            </div>
            ${row.summary ? `<p class="chapter-summary-text">${escapeHtml(row.summary)}</p>` : ''}
            <div class="chapter-meta-row">
              <span class="chapter-verse-chip">${row.verseCount ? `${row.verseCount} verses` : 'Verses available'}</span>
              <small>${escapeHtml(row.id)} · Revision ${Number(row.revision)||0}</small>
            </div>
          </div>
          <div class="chapter-card-actions">
            ${libraryAction('chapter', 'Open chapter', row.id, 'btn btn-primary')}
            ${libraryAction('edit-chapter', 'Edit chapter', row.id, 'btn btn-secondary')}
            <button type="button" class="btn btn-secondary btn-del-row-action" data-library-action="delete-chapter" data-id="${escapeHtml(row.id)}" title="Delete chapter">${icon('trash')}</button>
          </div>
        </article>
      `;
    }

    // 3. CATEGORY LEVEL: SCRIPTURES SHOWCASE
    return `
      <article class="library-record scripture-showcase-card ${row.id === libraryState.highlight ? 'library-record-highlight' : ''} ${isStagedDel ? 'staged-row-deleted' : ''}">
        <div class="scripture-card-symbol">
          <span class="scripture-icon-box">${icon('book')}</span>
        </div>
        <div class="scripture-card-body">
          <div class="scripture-card-titles">
            <h4>${escapeHtml(title)} ${badge}</h4>
            ${row.titleSanskrit ? `<p class="library-sanskrit">${escapeHtml(row.titleSanskrit)}</p>` : ''}
          </div>
          ${row.summary ? `<p class="scripture-summary-text">${escapeHtml(row.summary)}</p>` : ''}
          <div class="scripture-tags-row">
            ${row.vedaOrigin ? `<span class="tag-pill tag-veda">${escapeHtml(row.vedaOrigin)}</span>` : ''}
            <span class="tag-pill tag-meta">${Number(row.totalChapters)||0} chapters · ${Number(row.totalVerses)||0} verses</span>
            <small>${escapeHtml(row.id)} · Revision ${Number(row.revision)||0}</small>
          </div>
        </div>
        <div class="scripture-card-actions">
          ${libraryAction('scripture', 'Open scripture', row.id, 'btn btn-primary')}
          ${libraryAction('edit-scripture', 'Edit scripture', row.id, 'btn btn-secondary')}
          <button type="button" class="btn btn-secondary btn-del-row-action" data-library-action="delete-scripture" data-id="${escapeHtml(row.id)}" title="Delete scripture">${icon('trash')}</button>
        </div>
      </article>
    `;
  }).join('') : `<div class="library-empty"><p>${query ? 'Nothing matches in this parent. Clear the search or try another word.' : 'There are no child records here yet. Add one using the button above.'}</p>${query ? libraryAction('clear-search','Clear search') : ''}</div>`;

  document.getElementById('libraryCount').textContent = rows.length ? `${start+1}–${Math.min(start+libraryPageSize,rows.length)} of ${rows.length} records` : '0 records';
  document.getElementById('libraryPage').textContent = `${view.page+1} / ${Math.max(1,Math.ceil(rows.length/libraryPageSize))}`;
  document.querySelector('#libraryBody [data-library-action="previous"]').disabled = view.page === 0;
  document.querySelector('#libraryBody [data-library-action="next"]').disabled = start+libraryPageSize >= rows.length;
}

window.copyShlokaVerse = function(verseId) {
  const row = libraryState.rows.find(r => r.id === verseId);
  if (!row) return;
  const parts = [
    row.reference || verseId,
    row.sanskritVerse || '',
    row.transliteration ? `(${row.transliteration})` : '',
    '',
    row.asItIsMeaning || row.translations?.en?.meaning || '',
    row.vedanticExplanation ? `\nCommentary: ${row.vedanticExplanation}` : '',
  ].filter(Boolean);
  if (navigator.clipboard) {
    navigator.clipboard.writeText(parts.join('\n')).then(() => {
      showNotification('Shloka copied to clipboard.');
    }).catch(() => {
      showNotification('Copied to clipboard.');
    });
  }
};

async function navigateLibrary(action, id) {
  if (!allowLeaveEditor()) return;
  if (action === 'root') Object.assign(libraryState,{level:'categories',category:null,scripture:null,chapter:null});
  if (action === 'category') {
    if (!libraryCategories.some(c => c.id === id)) return;
    Object.assign(libraryState,{level:'category',category:id,scripture:null,chapter:null});
  }
  if (action === 'scripture') {
    const row = libraryState.level === 'category' ? libraryState.rows.find(r => r.id === id) : libraryState.scripture?.id === id ? libraryState.scripture : null;
    if (!row || row.category !== libraryState.category) return;
    Object.assign(libraryState,{level:'scripture',scripture:row,chapter:null});
  }
  if (action === 'chapter') {
    const row = libraryState.rows.find(r => r.id === id);
    if (libraryState.level !== 'scripture' || !row || row.scriptureId !== libraryState.scripture?.id) return;
    Object.assign(libraryState,{level:'chapter',chapter:row});
  }
  if (action === 'up') {
    if (libraryState.level === 'chapter') Object.assign(libraryState,{level:'scripture',chapter:null});
    else if (libraryState.level === 'scripture') Object.assign(libraryState,{level:'category',scripture:null,chapter:null});
    else Object.assign(libraryState,{level:'categories',category:null,scripture:null,chapter:null});
  }
  await switchTab('library');
}

function allowLibraryEditor(collection, id) {
  if (typeof editorOrigin !== 'undefined' && editorOrigin === 'database') return true;
  const state = libraryState;
  const allowed = state.loaded && (collection === 'scriptures'
    ? !!state.category && (!id ? state.level === 'category' : state.level === 'scripture' && state.scripture?.id === id)
    : collection === 'chapters' ? !!state.scripture && (!id ? state.level === 'scripture' : state.level === 'chapter' && state.chapter?.id === id)
    : state.level === 'chapter' && !!state.chapter && (!id || state.rows.some(r => r.id === id)));
  if (!allowed) {
    showNotification('Open a category, scripture, and chapter before editing its child records.','error');
    return false;
  }
  return true;
}
function assertLibraryRecord(collection, row) {
  if (row.isDeleted) throw new Error('This record was removed. Reload its parent before continuing.');
  if (collection === 'scriptures' && row.category !== libraryState.category ||
      collection === 'chapters' && row.scriptureId !== libraryState.scripture?.id ||
      collection === 'verses' && (row.scriptureId !== libraryState.scripture?.id || row.chapterNumber !== libraryState.chapter?.chapterNumber)) {
    throw new Error('This record does not belong to the selected library path. Reopen its parent.');
  }
}
function assertLibraryWriteContext(collection, row, method) {
  if (!libraryCoreCollections.includes(collection)) return;
  if (typeof editorOrigin !== 'undefined' && editorOrigin === 'database') return;
  if (libraryEditorLoading || libraryState.editing?.collection !== collection ||
      !allowLibraryEditor(collection,libraryState.editing.id)) throw new Error('Open this record from its parent before saving.');
  if (libraryState.editing.id && libraryState.editing.id !== row.id) throw new Error('The selected record ID cannot be changed.');
  if (method === 'POST') assertLibraryRecord(collection,row);
}
function nextLibraryNumber(field) { return Math.max(0,...libraryState.rows.map(r => Number(r[field])||0))+1; }
function decorateLibraryEditor(collection) {
  const pane = document.getElementById(`tab-${collection === 'verses' ? 'verse' : collection === 'chapters' ? 'chapter' : 'scripture'}-editor`);
  let path = pane.querySelector('.library-editor-path');
  if (!path) { path = document.createElement('p'); path.className = 'library-editor-path'; pane.querySelector('form').prepend(path); }
  path.textContent = libraryPath();
  pane.querySelector('.back-btn').textContent = editorOrigin === 'database' ? '← Database' : '← Back to parent';
  if (collection === 'scriptures') document.getElementById('fpsCategory').disabled = true;
  if (collection === 'chapters') document.getElementById('fpcScriptureId').disabled = true;
  if (collection === 'verses') {
    document.getElementById('fpvScriptureId').disabled = true;
    document.getElementById('fpvChapterNumber').readOnly = true;
    document.getElementById('fpvBreadcrumb').textContent = libraryPath();
  }
}
async function editLibraryRecord(collection, id) {
  if (!allowLibraryEditor(collection,id) || !allowLeaveEditor() || libraryEditorLoading) return;
  editorOrigin = 'library';
  libraryState.editing = {collection,id:id || null};
  libraryEditorLoading = true;
  try {
    if (collection === 'scriptures') openFullPageScriptureEditor(id);
    if (collection === 'chapters') await openFullPageChapterEditor(id);
    if (collection === 'verses') await openFullPageVerseEditor(id);
    decorateLibraryEditor(collection);
    document.querySelector('.fullpage-editor-pane.active input:not([readonly]):not([disabled]),.fullpage-editor-pane.active textarea')?.focus({preventScroll:true});
  } catch (error) { showNotification(error.message,'error'); }
  finally { libraryEditorLoading = false; }
}
async function returnToLibrary() {
  if (!allowLeaveEditor()) return false;
  libraryState.editing = null;
  if (editorOrigin === 'database') {
    await switchTab('database', { skipLoad: true });
    await reloadCurrentDbView();
    return true;
  }
  return switchTab('library');
}
async function finishLibrarySave(collection, id, staged = false) {
  editorDirty = false;
  libraryState.highlight = id;
  if (editorOrigin === 'database') {
    await switchTab('database', { skipLoad: true });
    await reloadCurrentDbView();
    return;
  }
  const isNew = !libraryState.editing?.id;
  if (staged && isNew) {
    if (collection === 'scriptures') Object.assign(libraryState,{level:'category',scripture:null,chapter:null});
    if (collection === 'chapters') Object.assign(libraryState,{level:'scripture',chapter:null});
  } else {
    if (collection === 'verses' && isNew) libraryState.reveal = id;
    if (collection === 'scriptures') Object.assign(libraryState,{level:'scripture',scripture:{id},chapter:null});
    if (collection === 'chapters') Object.assign(libraryState,{level:'chapter',chapter:{id}});
  }
  await returnToLibrary();
}
async function returnAfterLibraryDelete(collection) {
  editorDirty = false;
  if (collection === 'scriptures') Object.assign(libraryState,{level:'category',scripture:null,chapter:null});
  if (collection === 'chapters') Object.assign(libraryState,{level:'scripture',chapter:null});
  await returnToLibrary();
}

document.addEventListener('click', async event => {
  const button = event.target.closest('[data-library-action]');
  if (!button || button.disabled) return;
  const {libraryAction:action,id} = button.dataset;
  if (action === 'next') { libraryView().page++; renderLibraryRows(); return; }
  if (action === 'previous') { libraryView().page--; renderLibraryRows(); return; }
  if (action === 'clear-search') {
    const view = libraryView(); view.search = ''; view.page = 0;
    const input = document.getElementById('librarySearch'); if (input) input.value = '';
    renderLibraryRows();
    return;
  }
  if (action.startsWith('edit-')) return editLibraryRecord({ 'edit-scripture':'scriptures','edit-chapter':'chapters','edit-verse':'verses' }[action],id);
  if (action === 'add') return editLibraryRecord({category:'scriptures',scripture:'chapters',chapter:'verses'}[libraryState.level]);
  if (action === 'delete-verse') {
    if (!confirm(`Delete shloka “${id}”?`)) return;
    if (typeof StagingManager !== 'undefined' && StagingManager.isStagingEnabled()) {
      StagingManager.stageChange({ collection:'verses', id, action:'delete', title:id, expectedRevision:recordRevisions.get(`verses/${id}`) ?? 0 });
      libraryState.rows = libraryState.rows.filter(r => r.id !== id);
      renderLibraryRows();
      showNotification(`Shloka “${id}” staged for deletion.`);
      return;
    }
    try {
      await fetch(`/api/verses/${encodeURIComponent(id)}`, { method:'DELETE' });
      showNotification(`Shloka “${id}” deleted from database.`);
      await loadLibrary();
    } catch(err) { showNotification(err.message, 'error'); }
    return;
  }
  if (action === 'delete-chapter') {
    if (!confirm(`Delete chapter “${id}”? Ensure all child shlokas are deleted first.`)) return;
    if (typeof StagingManager !== 'undefined' && StagingManager.isStagingEnabled()) {
      StagingManager.stageChange({ collection:'chapters', id, action:'delete', title:id, expectedRevision:recordRevisions.get(`chapters/${id}`) ?? 0 });
      await returnAfterLibraryDelete('chapters');
      showNotification(`Chapter “${id}” staged for deletion.`);
      return;
    }
    try {
      await fetch(`/api/chapters/${encodeURIComponent(id)}`, { method:'DELETE' });
      showNotification(`Chapter “${id}” deleted from database.`);
      await returnAfterLibraryDelete('chapters');
    } catch(err) { showNotification(err.message, 'error'); }
    return;
  }
  if (action === 'delete-scripture') {
    if (!confirm(`Delete scripture “${id}”? Ensure all child chapters and shlokas are deleted first.`)) return;
    if (typeof StagingManager !== 'undefined' && StagingManager.isStagingEnabled()) {
      StagingManager.stageChange({ collection:'scriptures', id, action:'delete', title:id, expectedRevision:recordRevisions.get(`scriptures/${id}`) ?? 0 });
      await returnAfterLibraryDelete('scriptures');
      showNotification(`Scripture “${id}” staged for deletion.`);
      return;
    }
    try {
      await fetch(`/api/scriptures/${encodeURIComponent(id)}`, { method:'DELETE' });
      showNotification(`Scripture “${id}” deleted from database.`);
      await returnAfterLibraryDelete('scriptures');
    } catch(err) { showNotification(err.message, 'error'); }
    return;
  }
  await navigateLibrary(action,id);
});
document.addEventListener('input', event => {
  if (event.target.id !== 'librarySearch') return;
  const view = libraryView(); view.search = event.target.value; view.page = 0;
  renderLibraryRows();
});

document.addEventListener('DOMContentLoaded', () => {
  const browse = document.querySelector('#tab-dashboard .page-heading > button');
  browse.innerHTML = `${icon('book')} Browse scripture library ${icon('arrow')}`;
  browse.onclick = () => openLibrary(true);
  const hero = document.querySelector('#tab-dashboard .hero-btn');
  hero.innerHTML = `Open scripture library ${icon('arrow')}`;
  hero.onclick = () => openLibrary(true);
  document.querySelector('#tab-dashboard .collections-panel .panel-header .text-button').onclick = () => openLibrary(true);
  document.querySelectorAll('#tab-scriptures,#tab-chapters,#tab-verses').forEach(pane => { pane.hidden = true; });
});
