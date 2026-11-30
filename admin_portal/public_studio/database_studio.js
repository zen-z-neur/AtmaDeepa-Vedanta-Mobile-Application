'use strict';

/* ============================================================================
 * AtmaDeepa Studio — Database Tables, Visual ER Schema, Illustrations & Workflows
 * ============================================================================ */
(function () {
  const esc = s => String(s ?? '').replace(/[&<>"']/g, m => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[m]));

  const dbState = {
    view: 'schema', // 'schema' | 'browse' | 'illustrations'
    selectedTable: 'scriptures',
    query: '',
    page: 1,
    pageSize: 25,
    sortBy: '',
    sortDir: 'asc',
    snapshot: null,
    tableResult: null,
  };

  function getSelectedTableMeta(snapshot) {
    return (snapshot?.tables || []).find(t => t.name === dbState.selectedTable)
      || snapshot?.tables?.[0]
      || null;
  }

  function renderErDiagramSvg(snapshot) {
    const counts = Object.fromEntries((snapshot?.tables || []).map(t => [t.name, t.rowCount]));
    const sel = dbState.selectedTable;
    const node = (id, x, y, w, h, title, sub, groupColor, badgeText) => {
      const isSel = sel === id;
      const stroke = isSel ? 'var(--accent)' : 'var(--border-strong)';
      const bg = isSel ? 'var(--accent-soft)' : 'var(--surface)';
      return `
        <g class="er-node ${isSel ? 'selected' : ''}" data-er-table="${esc(id)}">
          <rect class="er-box" x="${x}" y="${y}" width="${w}" height="${h}" rx="8" fill="${bg}" stroke="${stroke}" stroke-width="${isSel ? 2.4 : 1.3}" />
          <rect x="${x}" y="${y}" width="5" height="${h}" rx="2.5" fill="${groupColor}" />
          <text x="${x + 14}" y="${y + 22}" font-size="12.5" font-weight="700" fill="var(--text)">${esc(title)}</text>
          <text x="${x + 14}" y="${y + 39}" font-size="10.5" fill="var(--muted)">${esc(sub)}</text>
          <rect x="${x + w - 54}" y="${y + 11}" width="44" height="18" rx="9" fill="var(--surface-3)" stroke="var(--border)" />
          <text x="${x + w - 32}" y="${y + 23.5}" text-anchor="middle" font-size="10.5" font-weight="700" fill="var(--text)">${esc(badgeText)}</text>
        </g>
      `;
    };

    const edge = (x1, y1, x2, y2, label = '', dashed = false) => {
      const mx = (x1 + x2) / 2;
      const my = (y1 + y2) / 2;
      return `
        <path d="M ${x1} ${y1} C ${mx} ${y1}, ${mx} ${y2}, ${x2} ${y2}" fill="none" stroke="var(--border-strong)" stroke-width="1.5" ${dashed ? 'stroke-dasharray="4 3"' : ''} marker-end="url(#erArrow)" />
        ${label ? `<rect x="${mx - 22}" y="${my - 9}" width="44" height="16" rx="4" fill="var(--surface-2)" /><text x="${mx}" y="${my + 2.5}" text-anchor="middle" font-size="9.5" font-weight="600" fill="var(--muted)">${esc(label)}</text>` : ''}
      `;
    };

    return `
      <div class="er-canvas-wrap">
        <svg class="er-svg" viewBox="0 0 980 420" xmlns="http://www.w3.org/2000/svg">
          <defs>
            <marker id="erArrow" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
              <path d="M 0 1 L 8 5 L 0 9 z" fill="var(--muted)" />
            </marker>
          </defs>

          <!-- Group Labels -->
          <text x="18" y="22" font-size="10.5" font-weight="700" fill="var(--muted)" letter-spacing="0.06em">1. CONTENT HIERARCHY</text>
          <text x="485" y="22" font-size="10.5" font-weight="700" fill="var(--muted)" letter-spacing="0.06em">2. THREE CONTENT ENGINES</text>
          <text x="745" y="22" font-size="10.5" font-weight="700" fill="var(--muted)" letter-spacing="0.06em">3. KNOWLEDGE, CALENDAR &amp; APP</text>

          <!-- Relations -->
          ${edge(115, 92, 115, 130, '1:N')}
          ${edge(115, 188, 115, 226, '1:N')}
          ${edge(220, 255, 485, 68, 'Shloka')}
          ${edge(220, 255, 485, 152, 'Prose')}
          ${edge(220, 255, 485, 236, 'Ritual')}
          ${edge(735, 160, 220, 160, 'FK', true)}
          ${edge(735, 244, 220, 168, 'Ref', true)}

          <!-- Core Hierarchy -->
          ${node('categories', 18, 36, 202, 56, 'categories', 'Core Vedanta & Heritage', '#9a5418', counts.categories ?? 0)}
          ${node('scriptures', 18, 132, 202, 56, 'scriptures', 'Master Book Catalog + Covers', '#9a5418', counts.scriptures ?? 0)}
          ${node('chapters', 18, 228, 202, 56, 'chapters', 'Chapters + ChapterBody', '#9a5418', counts.chapters ?? 0)}

          <!-- 3 Engines -->
          ${node('verses', 485, 40, 212, 56, 'verses', 'SHLOKA_STUDY (Word + EN/NE/HI)', '#4f46e5', counts.verses ?? 0)}
          ${node('reading_blocks', 485, 124, 212, 56, 'reading_blocks', 'DIRECT_READING (Katha Blocks)', '#4f46e5', counts.reading_blocks ?? 0)}
          ${node('vidhi_steps', 485, 208, 212, 56, 'vidhi_steps', 'RITUAL_VIDHI (Puja Steps)', '#4f46e5', counts.vidhi_steps ?? 0)}

          <!-- Knowledge & Calendar -->
          ${node('dictionary', 735, 40, 225, 52, 'dictionary', 'Sanskrit Lexicon + Roots', '#15803d', counts.dictionary ?? 0)}
          ${node('concepts', 735, 102, 225, 52, 'concepts', 'Advaita Concepts + Art', '#15803d', counts.concepts ?? 0)}
          ${node('faqs', 735, 164, 225, 52, 'faqs', 'Acharya Q&A Dialogues', '#15803d', counts.faqs ?? 0)}
          ${node('canon', 735, 226, 225, 52, 'canon', '108 Upanishad Canon', '#15803d', counts.canon ?? 0)}
          ${node('calendar_events', 735, 288, 225, 52, 'calendar_events', 'AD/BS/Tithi Occasions', '#a16207', counts.calendar_events ?? 0)}

          <!-- Mobile Drift Local User Store + Media Banner -->
          <rect x="18" y="314" width="679" height="90" rx="8" fill="var(--surface)" stroke="var(--border)" stroke-dasharray="4 3" />
          <text x="32" y="336" font-size="11" font-weight="700" fill="var(--text)">MOBILE APP LOCAL TABLES (Flutter Drift SQLite — Read/Write on Device)</text>
          <text x="32" y="356" font-size="11" fill="var(--muted)">• user_bookmarks (FK → verses)   • user_reading_positions (FK → scriptures)   • user_reflections (Journal)</text>
          <text x="32" y="375" font-size="11" fill="var(--muted)">• user_library_bookmarks &amp; positions (reading_blocks / vidhi_steps)   • user_calendar_events   • content_sync_metadata</text>
          <text x="32" y="393" font-size="10.5" fill="var(--accent)">Media CDN (cloud_data/): covers/ · concepts/ · inner_states/ · Scriptures/ · audio/ · content/*.json.gz</text>
        </svg>
      </div>
    `;
  }

  function renderTableColumnsAndArt(snapshot, tbl) {
    if (!tbl) return '';
    const colsHtml = (tbl.columns || []).map(c => `
      <tr>
        <td><code class="mono" style="font-size:12px">${esc(c.name)}</code></td>
        <td><span class="pill">${esc(c.type)}</span></td>
        <td>${c.required ? '<span class="pill pill-accent">Required</span>' : '<span class="muted">Optional</span>'}</td>
        <td>${esc(c.desc)}</td>
      </tr>
    `).join('');

    let artHtml = '';
    if (tbl.name === 'scriptures') {
      const items = (snapshot.illustrationsPreview?.scriptures || []).slice(0, 12);
      artHtml = `
        <div style="margin-top:14px">
          <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px">
            <strong style="font-size:12.5px">Linked Cover Illustrations (${items.filter(i => i.coverUrl).length}/${snapshot.illustrationsPreview?.scriptures?.length || 0} linked)</strong>
            <button type="button" class="btn btn-xs" id="btnDbOpenMediaCovers">Open Media Gallery</button>
          </div>
          <div class="illust-strip">
            ${items.map(s => `
              <div class="illust-mini" data-db-open-sc="${esc(s.id)}" style="cursor:pointer" title="Open ${esc(s.titleEnglish)}">
                ${s.coverUrl ? `<img src="${esc(s.coverUrl)}" loading="lazy" alt="${esc(s.titleEnglish)}" />` : `<div style="height:84px;display:flex;align-items:center;justify-content:center;background:var(--surface-3);color:var(--muted);font-size:11px">No Cover</div>`}
                <div class="illust-mini-cap">${esc(s.titleEnglish)}</div>
              </div>
            `).join('')}
          </div>
        </div>
      `;
    } else if (tbl.name === 'concepts') {
      const items = snapshot.illustrationsPreview?.concepts || [];
      const bucket = (snapshot.mediaBuckets || []).find(b => b.key === 'concepts');
      const extraSamples = bucket?.samples || [];
      artHtml = `
        <div style="margin-top:14px">
          <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px">
            <strong style="font-size:12.5px">Concept Illustrations (cloud_data/concepts/ · ${extraSamples.length}+ files)</strong>
            <button type="button" class="btn btn-xs" id="btnDbOpenMediaConcepts">Manage Illustrations</button>
          </div>
          <div class="illust-strip">
            ${(items.length ? items : extraSamples).map(c => `
              <div class="illust-mini">
                ${(c.illustrationUrl || c.url) ? `<img src="${esc(c.illustrationUrl || c.url)}" loading="lazy" alt="${esc(c.titleEnglish || c.filename)}" />` : `<div style="height:84px;display:flex;align-items:center;justify-content:center;background:var(--surface-3);color:var(--muted);font-size:11px">No Art</div>`}
                <div class="illust-mini-cap">${esc(c.titleEnglish || c.filename)}</div>
              </div>
            `).join('')}
          </div>
        </div>
      `;
    }

    return `
      <div class="card">
        <div class="editor-header" style="margin-bottom:10px">
          <div>
            <div class="editor-breadcrumb">Table Schema · <code class="mono">${esc(tbl.primaryKey)}</code> · ${esc(tbl.storage)}</div>
            <h3 class="editor-title" style="font-size:16px">${esc(tbl.label)} (<code class="mono">${esc(tbl.name)}</code> · ${tbl.rowCount.toLocaleString()} rows)</h3>
          </div>
          <div class="editor-actions">
            <button type="button" class="btn btn-sm btn-ai" id="btnDbAskAiTable">${window.svgIcon('sparkles', 13)} Ask AI on ${esc(tbl.name)}</button>
            <button type="button" class="btn btn-sm btn-primary" id="btnDbBrowseRows">${window.svgIcon('table', 13)} Browse ${tbl.rowCount.toLocaleString()} Rows</button>
          </div>
        </div>
        <p class="muted" style="margin:0 0 12px">${esc(tbl.description)}</p>
        <div class="table-wrap">
          <table class="data-table">
            <thead><tr><th>Column / Field</th><th>Type</th><th>Constraint</th><th>Description</th></tr></thead>
            <tbody>${colsHtml}</tbody>
          </table>
        </div>
        ${artHtml}
      </div>
    `;
  }

  function summarizeRowPreview(tableName, row) {
    if (tableName === 'categories') return { key: row.code, title: row.titleEnglish, sub: `${row.realm} · ${row.titleSanskrit || ''}`, meta: `Order ${row.sortOrder ?? 1}` };
    if (tableName === 'scriptures') return { key: row.id, title: row.titleEnglish, sub: `${row.category} · ${row.contentEngine}`, meta: `${row.totalChapters || 0} ch · ${row.totalUnits ?? row.totalVerses ?? 0} units`, img: row._coverUrl };
    if (tableName === 'chapters') return { key: row.id, title: `${row.scriptureId} · Ch ${row.chapterNumber}: ${row.titleEnglish}`, sub: row.titleSanskrit || '', meta: row.is_chapter === false ? `Extra (${row.sectionType})` : `${row.verseCount || row.unitCount || 0} units` };
    if (tableName === 'verses') return { key: row.id, title: `${row.scriptureId} ${row.chapterNumber}.${row.verseNumber}`, sub: (row.sanskritVerse || '').slice(0, 80), meta: (row.asItIsMeaning || '').slice(0, 70) };
    if (tableName === 'reading_blocks') return { key: row.id, title: `${row.scriptureId} Ch ${row.chapterNumber} §${row.blockNumber}`, sub: row.blockType, meta: (row.primaryText || '').slice(0, 75) };
    if (tableName === 'vidhi_steps') return { key: row.id, title: `${row.scriptureId} Step #${row.stepNumber}`, sub: row.stepType, meta: row.titleTranslations?.en || row.titleTranslations?.ne || '' };
    if (tableName === 'dictionary') return { key: row.id, title: `${row.sanskritWord} (${row.transliteration || ''})`, sub: row.category || 'Lexicon', meta: (row.literalMeaning || '').slice(0, 75) };
    if (tableName === 'concepts') return { key: row.id, title: `${row.titleEnglish} · ${row.titleSanskrit || ''}`, sub: row.subtitle || 'Concept', meta: (row.coreDefinition || '').slice(0, 70), img: row._illustrationUrl };
    if (tableName === 'faqs') return { key: row.id, title: row.questionEnglish, sub: row.category || 'FAQ', meta: (row.quickAnswerEnglish || '').slice(0, 75) };
    if (tableName === 'canon') return { key: row.id, title: `${row.number}. ${row.nameEnglish}`, sub: `${row.veda} · ${row.nameSanskrit || ''}`, meta: row.availableScriptureId ? `Linked: ${row.availableScriptureId}` : 'Reference' };
    if (tableName === 'calendar_events') return { key: row.id, title: row.titleEn, sub: `${row.category} · ${row.region}`, meta: `${row.dateType} · ${(row.recommendedScriptureIds || []).length} scripture(s)` };
    return { key: row.id || '', title: JSON.stringify(row).slice(0, 60), sub: '', meta: '' };
  }

  function renderIllustrationsGalleryView(snapshot) {
    const buckets = snapshot?.mediaBuckets || [];
    const conceptsArt = snapshot?.illustrationsPreview?.concepts || [];
    const scripturesArt = snapshot?.illustrationsPreview?.scriptures || [];

    return `
      <div class="card">
        <div class="editor-header" style="margin-bottom:10px">
          <div>
            <div class="editor-breadcrumb">Visual Assets &amp; Illustrations</div>
            <h3 class="editor-title" style="font-size:16px">Database-Linked Illustrations &amp; Media Architecture</h3>
          </div>
          <button type="button" class="btn btn-sm btn-primary" id="btnDbOpenMediaTab">${window.svgIcon('image', 13)} Open Full Media Manager</button>
        </div>
        <div class="schema-grid">
          ${buckets.map(b => `
            <div class="schema-card" data-db-media-folder="${esc(b.key)}">
              <div style="display:flex;justify-content:space-between;align-items:center">
                <strong>${esc(b.label)}</strong>
                <span class="pill pill-accent">${b.fileCount} files</span>
              </div>
              <div class="muted">${esc(b.desc)}</div>
              <code class="mono" style="font-size:11px;color:var(--muted)">cloud_data/${esc(b.key)}/</code>
            </div>
          `).join('')}
        </div>
      </div>

      <div class="card">
        <h4 style="margin:0 0 10px">Scripture Book Covers (${scripturesArt.filter(s => s.coverUrl).length}/${scripturesArt.length} linked)</h4>
        <div class="illust-strip">
          ${scripturesArt.map(s => `
            <div class="illust-mini" data-db-open-sc="${esc(s.id)}" style="cursor:pointer">
              ${s.coverUrl ? `<img src="${esc(s.coverUrl)}" loading="lazy" alt="${esc(s.titleEnglish)}" />` : `<div style="height:84px;display:flex;align-items:center;justify-content:center;background:var(--danger-soft);color:var(--danger);font-size:11px;font-weight:600">Missing Cover</div>`}
              <div class="illust-mini-cap">${esc(s.titleEnglish)}</div>
            </div>
          `).join('')}
        </div>
      </div>

      <div class="card">
        <h4 style="margin:0 0 10px">Concept &amp; Inner State Illustrations</h4>
        <div class="illust-strip">
          ${(buckets.find(b => b.key === 'concepts')?.samples || []).map(f => `
            <div class="illust-mini">
              <img src="${esc(f.url)}" loading="lazy" alt="${esc(f.filename)}" />
              <div class="illust-mini-cap">concepts/${esc(f.filename)}</div>
            </div>
          `).join('')}
          ${(buckets.find(b => b.key === 'inner_states')?.samples || []).map(f => `
            <div class="illust-mini">
              <img src="${esc(f.url)}" loading="lazy" alt="${esc(f.filename)}" />
              <div class="illust-mini-cap">inner_states/${esc(f.filename)}</div>
            </div>
          `).join('')}
          ${(buckets.find(b => b.key === 'Scriptures')?.samples || []).map(f => `
            <div class="illust-mini">
              <img src="${esc(f.url)}" loading="lazy" alt="${esc(f.filename)}" />
              <div class="illust-mini-cap">Scriptures/${esc(f.filename)}</div>
            </div>
          `).join('')}
        </div>
        ${conceptsArt.length ? `<div class="muted" style="margin-top:8px">Concepts in database: ${conceptsArt.map(c => esc(c.id)).join(', ')}</div>` : ''}
      </div>
    `;
  }

  async function renderDatabaseStudio(ctx) {
    const { api, $, openModal, openScripture, openChapter, openVerse, openReadingBlock, openVidhiStep, openGenericEditor, loadGenericList, switchTab, loadAssetsManager, setAiPromptAndFocus, updateAiContext, state, toast } = ctx;

    state.selection = { type: 'database_table', table: dbState.selectedTable, id: dbState.selectedTable };
    updateAiContext();

    if (!dbState.snapshot) {
      dbState.snapshot = await api('/api/schema');
    }
    const snapshot = dbState.snapshot;

    // Render left sidebar table directory
    $('sidebarTitle').textContent = 'Database Schema';
    $('sidebarTools').classList.add('hidden');
    $('scriptureTreeBtns').classList.add('hidden');

    const filter = ($('treeFilter')?.value || '').trim().toLowerCase();
    const tables = (snapshot.tables || []).filter(t => !filter || `${t.name} ${t.label} ${t.description}`.toLowerCase().includes(filter));
    const userTables = (snapshot.mobileUserTables || []).filter(t => !filter || `${t.name} ${t.label}`.toLowerCase().includes(filter));

    $('sidebarBody').innerHTML = `
      <div class="tree-realm-header">Studio &amp; Cloud Tables (${tables.length})</div>
      ${tables.map(t => `
        <div class="tree-row ${dbState.selectedTable === t.name ? 'selected' : ''}" data-db-select="${esc(t.name)}">
          ${window.svgIcon('table', 13)}
          <span class="tree-label">${esc(t.label)}</span>
          <span class="tree-badge">${t.rowCount}</span>
        </div>
      `).join('')}
      <div class="tree-realm-header">Mobile App Local Tables (${userTables.length})</div>
      ${userTables.map(t => `
        <div class="tree-row" data-db-mobile="${esc(t.name)}" title="${esc(t.desc)}">
          ${window.svgIcon('lock', 12)}
          <span class="tree-label">${esc(t.name)}</span>
          <span class="tree-badge">Device</span>
        </div>
      `).join('')}
    `;

    $('sidebarBody').querySelectorAll('[data-db-select]').forEach(el => {
      el.onclick = () => {
        dbState.selectedTable = el.dataset.dbSelect;
        dbState.page = 1;
        renderDatabaseStudio(ctx);
      };
    });
    $('sidebarBody').querySelectorAll('[data-db-mobile]').forEach(el => {
      el.onclick = () => {
        const m = (snapshot.mobileUserTables || []).find(x => x.name === el.dataset.dbMobile);
        if (!m) return;
        openModal(`Mobile Drift Table: ${m.name}`, `
          <p class="muted" style="margin-top:0">${esc(m.desc)}</p>
          <div class="table-wrap">
            <table class="data-table">
              <thead><tr><th>Column</th><th>Scope</th></tr></thead>
              <tbody>${m.columns.map(c => `<tr><td><code class="mono">${esc(c)}</code></td><td>Local SQLite on Device</td></tr>`).join('')}</tbody>
            </table>
          </div>
        `);
      };
    });

    $('emptyState').classList.add('hidden');
    const el = $('editorContent');
    el.classList.remove('hidden');

    const tblMeta = getSelectedTableMeta(snapshot);
    let bodyHtml = '';
    if (dbState.view === 'schema') {
      bodyHtml = `
        <div class="card">
          <div style="display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:8px;margin-bottom:10px">
            <div>
              <strong style="font-size:13.5px">Interactive Entity-Relationship (ER) Map</strong>
              <div class="muted">Click any table node below to inspect its schema, foreign keys, and linked illustrations.</div>
            </div>
            <span class="pill pill-accent">Schema v${esc(snapshot.schemaVersion)} · ${snapshot.tables.length} Cloud Tables + ${snapshot.mobileUserTables.length} Device Tables</span>
          </div>
          ${renderErDiagramSvg(snapshot)}
        </div>
        ${renderTableColumnsAndArt(snapshot, tblMeta)}
      `;
    } else if (dbState.view === 'illustrations') {
      bodyHtml = renderIllustrationsGalleryView(snapshot);
    } else {
      // Live Data Browser
      dbState.tableResult = await api(`/api/table/${encodeURIComponent(dbState.selectedTable)}?q=${encodeURIComponent(dbState.query)}&page=${dbState.page}&pageSize=${dbState.pageSize}&sortBy=${encodeURIComponent(dbState.sortBy)}&sortDir=${dbState.sortDir}`);
      const res = dbState.tableResult;
      bodyHtml = `
        <div class="card">
          <div class="editor-header" style="margin-bottom:10px">
            <div>
              <div class="editor-breadcrumb">Live Table Inspector · <code class="mono">${esc(res.table)}</code></div>
              <h3 class="editor-title" style="font-size:16px">${esc(tblMeta?.label || res.table)} (${res.total.toLocaleString()} matching rows)</h3>
            </div>
            <div class="editor-actions">
              <button type="button" class="btn btn-sm btn-ai" id="btnDbBrowserAskAi">${window.svgIcon('sparkles', 13)} AI Analyze / Edit</button>
              <button type="button" class="btn btn-sm" id="btnDbExportJson">${window.svgIcon('download', 13)} Export JSON</button>
            </div>
          </div>

          <div style="display:flex;gap:8px;flex-wrap:wrap;margin-bottom:12px">
            <select id="dbTableSelect" style="width:200px">
              ${snapshot.tables.map(t => `<option value="${esc(t.name)}" ${t.name === dbState.selectedTable ? 'selected' : ''}>${esc(t.label)} (${t.rowCount})</option>`).join('')}
            </select>
            <input type="text" id="dbTableQuery" value="${esc(dbState.query)}" placeholder="Search rows by ID, title, text, Sanskrit..." style="flex:1;min-width:200px" />
            <button type="button" class="btn btn-sm" id="btnDbRunSearch">Search</button>
          </div>

          <div class="table-wrap">
            <table class="data-table">
              <thead>
                <tr>
                  <th style="width:44px">Media</th>
                  <th>Record &amp; Key</th>
                  <th>Meta / Engine</th>
                  <th style="width:118px">Actions</th>
                </tr>
              </thead>
              <tbody>
                ${res.rows.map((row, idx) => {
                  const p = summarizeRowPreview(res.table, row);
                  return `
                    <tr>
                      <td>${p.img ? `<img src="${esc(p.img)}" alt="" style="width:32px;height:42px;object-fit:cover;border-radius:4px;border:1px solid var(--border)" onerror="this.style.display='none'" />` : `<span class="muted">—</span>`}</td>
                      <td style="min-width:170px">
                        <strong>${esc(p.title)}</strong>
                        <div><code class="mono" style="font-size:11px;color:var(--accent)">${esc(p.key)}</code></div>
                        ${p.sub ? `<div class="muted devanagari" style="font-size:11.5px">${esc(p.sub)}</div>` : ''}
                      </td>
                      <td class="muted" style="font-size:11.5px">${esc(p.meta)}</td>
                      <td style="white-space:nowrap">
                        <button type="button" class="btn btn-xs" data-db-json="${idx}">JSON</button>
                        <button type="button" class="btn btn-xs btn-primary" data-db-open="${idx}">Open</button>
                      </td>
                    </tr>
                  `;
                }).join('') || '<tr><td colspan="4" class="muted" style="text-align:center;padding:24px">No rows match your filter.</td></tr>'}
              </tbody>
            </table>
          </div>

          <div style="display:flex;justify-content:space-between;align-items:center;margin-top:12px;flex-wrap:wrap;gap:8px">
            <span class="muted">Page ${res.page} of ${res.totalPages} · ${res.total} total rows</span>
            <div style="display:flex;gap:6px">
              <button type="button" class="btn btn-sm" id="btnDbPrev" ${res.page <= 1 ? 'disabled' : ''}>Prev</button>
              <button type="button" class="btn btn-sm" id="btnDbNext" ${res.page >= res.totalPages ? 'disabled' : ''}>Next</button>
            </div>
          </div>
        </div>
      `;
    }

    el.innerHTML = `
      <div class="card" style="padding:14px 18px">
        <div class="editor-header" style="margin-bottom:0;border-bottom:none;padding-bottom:0">
          <div>
            <div class="editor-breadcrumb">Developer Studio · Database Architecture</div>
            <h2 class="editor-title">Database Tables, Schema &amp; Illustrations</h2>
          </div>
          <div class="seg-bar">
            <button type="button" class="seg-btn ${dbState.view === 'schema' ? 'active' : ''}" data-db-view="schema">${window.svgIcon('workflow', 13)} Schema &amp; ER Map</button>
            <button type="button" class="seg-btn ${dbState.view === 'browse' ? 'active' : ''}" data-db-view="browse">${window.svgIcon('table', 13)} Table Data Browser</button>
            <button type="button" class="seg-btn ${dbState.view === 'illustrations' ? 'active' : ''}" data-db-view="illustrations">${window.svgIcon('image', 13)} Illustrations Map</button>
          </div>
        </div>
      </div>
      ${bodyHtml}
    `;

    el.querySelectorAll('[data-db-view]').forEach(b => {
      b.onclick = () => { dbState.view = b.dataset.dbView; renderDatabaseStudio(ctx); };
    });
    el.querySelectorAll('[data-er-table]').forEach(n => {
      n.onclick = () => { dbState.selectedTable = n.dataset.erTable; dbState.page = 1; renderDatabaseStudio(ctx); };
    });
    if ($('btnDbBrowseRows')) {
      $('btnDbBrowseRows').onclick = () => { dbState.view = 'browse'; renderDatabaseStudio(ctx); };
    }
    if ($('btnDbAskAiTable')) {
      $('btnDbAskAiTable').onclick = () => setAiPromptAndFocus(`Inspect the "${dbState.selectedTable}" table in the database: summarize coverage, missing translations, or suggest improvements.`);
    }
    if ($('btnDbBrowserAskAi')) {
      $('btnDbBrowserAskAi').onclick = () => setAiPromptAndFocus(`Audit the "${dbState.selectedTable}" table for missing fields or data quality issues.`);
    }
    if ($('btnDbOpenMediaCovers') || $('btnDbOpenMediaConcepts') || $('btnDbOpenMediaTab')) {
      const btn = $('btnDbOpenMediaCovers') || $('btnDbOpenMediaConcepts') || $('btnDbOpenMediaTab');
      btn.onclick = async () => { switchTab('assets'); await loadAssetsManager(); };
    }
    el.querySelectorAll('[data-db-media-folder]').forEach(card => {
      card.onclick = async () => { ctx.state.assetFolder = card.dataset.dbMediaFolder; switchTab('assets'); await loadAssetsManager(); };
    });
    el.querySelectorAll('[data-db-open-sc]').forEach(node => {
      node.onclick = async () => { switchTab('scriptures'); await openScripture(node.dataset.dbOpenSc); };
    });

    if ($('dbTableSelect')) {
      $('dbTableSelect').onchange = e => { dbState.selectedTable = e.target.value; dbState.page = 1; dbState.query = ''; renderDatabaseStudio(ctx); };
    }
    if ($('btnDbRunSearch')) {
      $('btnDbRunSearch').onclick = () => { dbState.query = $('dbTableQuery').value.trim(); dbState.page = 1; renderDatabaseStudio(ctx); };
    }
    if ($('dbTableQuery')) {
      $('dbTableQuery').onkeydown = e => { if (e.key === 'Enter') { dbState.query = $('dbTableQuery').value.trim(); dbState.page = 1; renderDatabaseStudio(ctx); } };
    }
    if ($('btnDbPrev')) $('btnDbPrev').onclick = () => { dbState.page = Math.max(1, dbState.page - 1); renderDatabaseStudio(ctx); };
    if ($('btnDbNext')) $('btnDbNext').onclick = () => { dbState.page++; renderDatabaseStudio(ctx); };

    if ($('btnDbExportJson')) {
      $('btnDbExportJson').onclick = () => {
        const rows = dbState.tableResult?.rows || [];
        const blob = new Blob([JSON.stringify(rows, null, 2)], { type: 'application/json' });
        const a = document.createElement('a');
        a.href = URL.createObjectURL(blob);
        a.download = `atmadeepa_${dbState.selectedTable}_page${dbState.page}.json`;
        a.click();
        toast(`Exported ${rows.length} rows as JSON`, 'ok');
      };
    }

    el.querySelectorAll('[data-db-json]').forEach(btn => {
      btn.onclick = () => {
        const row = dbState.tableResult?.rows?.[Number(btn.dataset.dbJson)];
        if (!row) return;
        openModal(`JSON Row Inspector — ${dbState.selectedTable}`, `<pre class="ai-script-code" style="max-height:68vh">${esc(JSON.stringify(row, null, 2))}</pre>`);
      };
    });

    el.querySelectorAll('[data-db-open]').forEach(btn => {
      btn.onclick = async () => {
        const row = dbState.tableResult?.rows?.[Number(btn.dataset.dbOpen)];
        if (!row) return;
        const t = dbState.selectedTable;
        if (t === 'categories') { switchTab('scriptures'); ctx.openCategoryForm(row.code); }
        else if (t === 'scriptures') { switchTab('scriptures'); await openScripture(row.id); }
        else if (t === 'chapters') { switchTab('scriptures'); await openChapter(row.id); }
        else if (t === 'verses') { switchTab('scriptures'); await openVerse(row.id); }
        else if (t === 'reading_blocks') { switchTab('scriptures'); await openReadingBlock(row.id); }
        else if (t === 'vidhi_steps') { switchTab('scriptures'); await openVidhiStep(row.id); }
        else if (t === 'calendar_events') { switchTab('calendar_events'); await loadGenericList('calendar_events'); openGenericEditor('calendar_events', row); }
        else { switchTab('knowledge'); state.knowledgeCollection = t; await loadGenericList(t); openGenericEditor(t, row); }
      };
    });
  }

  async function renderWorkflowsStudio(ctx) {
    const { api, $, openAuditModal, openSyncModal, loadAssetsManager, switchTab, refreshTree, toast, state, updateAiContext } = ctx;
    state.selection = { type: 'workflows', id: 'workflows' };
    updateAiContext();

    $('sidebarTitle').textContent = 'Workflows';
    $('sidebarTools').classList.add('hidden');
    $('scriptureTreeBtns').classList.add('hidden');
    $('sidebarBody').innerHTML = `
      <div class="tree-realm-header">Studio Pipelines</div>
      <div class="tree-row selected">${window.svgIcon('workflow', 13)}<span class="tree-label">Release &amp; Sync Pipeline</span></div>
      <div class="tree-row" id="wfSideAudit">${window.svgIcon('check-circle', 13)}<span class="tree-label">Health Audit</span></div>
      <div class="tree-row" id="wfSideSync">${window.svgIcon('cloud', 13)}<span class="tree-label">Cloud Sync &amp; Release</span></div>
      <div class="tree-row" id="wfSideMedia">${window.svgIcon('image', 13)}<span class="tree-label">Asset &amp; GitHub CDN</span></div>
    `;
    $('wfSideAudit').onclick = () => openAuditModal();
    $('wfSideSync').onclick = () => openSyncModal();
    $('wfSideMedia').onclick = async () => { switchTab('assets'); await loadAssetsManager(); };

    $('emptyState').classList.add('hidden');
    const el = $('editorContent');
    el.classList.remove('hidden');

    const [audit, backupsRes, dash] = await Promise.all([
      api('/api/audit'),
      api('/api/backups'),
      api('/api/dashboard'),
    ]);
    const backups = backupsRes.backups || [];

    el.innerHTML = `
      <div class="card">
        <div class="editor-header">
          <div>
            <div class="editor-breadcrumb">Developer Studio · Automation &amp; Publishing</div>
            <h2 class="editor-title">Database Workflows &amp; Snapshots</h2>
          </div>
          <div class="editor-actions">
            <button type="button" class="btn btn-sm" id="wfRunAudit">${window.svgIcon('check-circle', 13)} Health Check (${audit.errorCount} err)</button>
            <button type="button" class="btn btn-sm" id="wfRebuildBundle">${window.svgIcon('package', 13)} Rebuild Offline Bundles</button>
            <button type="button" class="btn btn-sm btn-primary" id="wfOpenSync">${window.svgIcon('cloud', 13)} Cloud Sync &amp; Publish</button>
          </div>
        </div>

        <div class="workflow-steps">
          <div class="wf-step-card">
            <div class="wf-step-num">1. Authoring</div>
            <strong>Structured Content</strong>
            <span class="muted">${dash.summary?.counts?.scriptures || 0} Scriptures, ${dash.summary?.counts?.chapters || 0} Chapters, ${(dash.summary?.counts?.verses || 0) + (dash.summary?.counts?.reading_blocks || 0)} Units</span>
          </div>
          <div class="wf-step-card">
            <div class="wf-step-num">2. AI Pipeline</div>
            <strong>Enrich &amp; Source Parse</strong>
            <span class="muted">Context-aware &amp; context-free editing + verbatim Source Text updating</span>
          </div>
          <div class="wf-step-card">
            <div class="wf-step-num">3. Validation</div>
            <strong>Structural Audit</strong>
            <span class="muted" style="color:${audit.ok ? 'var(--ok)' : 'var(--danger)'}">${audit.ok ? '0 errors (Ready)' : `${audit.errorCount} blocking errors`} · ${audit.warningCount} notes</span>
          </div>
          <div class="wf-step-card">
            <div class="wf-step-num">4. Bundle &amp; CDN</div>
            <strong>Split Gzip + Manifest</strong>
            <span class="muted">${dash.assets?.total || 0} cloud assets · ${dash.assets?.pendingPushCount || 0} pending Git push</span>
          </div>
          <div class="wf-step-card">
            <div class="wf-step-num">5. Live Delta Sync</div>
            <strong>Firestore &amp; Mobile App</strong>
            <span class="muted">Delta patches sync directly to Flutter Drift SQLite without full re-download</span>
          </div>
        </div>
      </div>

      <div class="card">
        <div class="editor-header" style="margin-bottom:10px">
          <div>
            <h3 style="margin:0;font-size:15px">Workspace Backups &amp; Point-in-Time Restore (${backups.length})</h3>
            <span class="muted">Automatic safety backups created before bulk imports, AI applies, deletes, or cloud pulls.</span>
          </div>
        </div>
        <div class="table-wrap">
          <table class="data-table">
            <thead><tr><th>Snapshot Filename</th><th>Created</th><th>Size</th><th style="width:120px">Action</th></tr></thead>
            <tbody>
              ${backups.slice(0, 20).map(b => `
                <tr>
                  <td><code class="mono" style="font-size:12px">${esc(b.name)}</code></td>
                  <td class="muted">${esc(new Date(b.mtime || b.createdAt || Date.now()).toLocaleString())}</td>
                  <td class="muted">${Math.max(1, Math.round((b.size || 0) / 1024))} KB</td>
                  <td><button type="button" class="btn btn-xs" data-wf-restore="${esc(b.name)}">Restore</button></td>
                </tr>
              `).join('') || '<tr><td colspan="4" class="muted">No backups created yet.</td></tr>'}
            </tbody>
          </table>
        </div>
      </div>
    `;

    $('wfRunAudit').onclick = () => openAuditModal();
    $('wfOpenSync').onclick = () => openSyncModal();
    $('wfRebuildBundle').onclick = async () => {
      try {
        const r = await api('/api/cloud/export-bundle', { method: 'POST' });
        toast(`Rebuilt bundles (${r.gzipMB} MB) & manifest.json!`, 'ok');
        renderWorkflowsStudio(ctx);
      } catch (err) { toast(err.message, 'err'); }
    };
    el.querySelectorAll('[data-wf-restore]').forEach(btn => {
      btn.onclick = async () => {
        const name = btn.dataset.wfRestore;
        if (!confirm(`Restore workspace from snapshot "${name}"?`)) return;
        try {
          await api('/api/undo', { method: 'POST', body: JSON.stringify({ name }) });
          await refreshTree();
          toast(`Restored snapshot ${name}`, 'ok');
          renderWorkflowsStudio(ctx);
        } catch (err) { toast(err.message, 'err'); }
      };
    });
  }

  window.AtmaDatabaseStudio = {
    renderDatabaseStudio,
    renderWorkflowsStudio,
    invalidateSchemaCache() { dbState.snapshot = null; },
  };
})();
