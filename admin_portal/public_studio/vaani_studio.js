'use strict';

/* ============================================================================
 * AtmaDeepa Studio — Vaani Sanskrit TTS Engine (Vagdhenu Local AI Workspace)
 * ============================================================================ */

(function attachVaaniStudio(global) {
  const vaaniState = {
    mode: 'generator', // generator | explorer | workbench | queue
    status: null,
    coverage: null,
    selectedScriptureId: '',
    selectedChapterNum: 'all',
    explorerFilter: 'all', // all | missing | generated
    selectedVerseIds: new Set(),
    jobs: [],
    dismissedJobIds: new Set(),
    statusTimer: null,
    jobTimer: null,
    draft: {
      scope: 'chapter', // chapter | multi_chapter | scripture | all_missing
      multiChapterInput: '1',
      mode: 'missing_only',
      voice: 'steer',
      meter: '__auto__',
      nfe: 16,
      speed: 0.90,
      seed: 60,
      encoding: 'opus_lowest',
    },
    workbench: {
      text: 'वसुदेवसुतं देवं कंसचाणूरमर्दनम् ।\nदेवकीपरमानन्दं कृष्णं वन्दे जगद्गुरुम् ॥',
      lastResult: null,
      busy: false,
      targetVerseId: '',
    },
    busyServerAction: false,
  };

  function fmtKB(bytes) {
    const b = Number(bytes) || 0;
    if (b < 1024) return `${b} B`;
    if (b < 1024 * 1024) return `${(b / 1024).toFixed(1)} KB`;
    return `${(b / (1024 * 1024)).toFixed(2)} MB`;
  }

  function vaaniBadgeHtml(st) {
    const s = String(st || 'stopped').toLowerCase();
    if (s === 'ready') return '<span class="pill pill-ok">● Server Ready</span>';
    if (s === 'loading' || s === 'starting') return '<span class="pill pill-warn">⟳ Loading Weights...</span>';
    if (s === 'error') return '<span class="pill" style="background:var(--danger-soft);color:var(--danger)">✗ Error</span>';
    return '<span class="pill">⏹ Stopped</span>';
  }

  function jobStatusBadge(status) {
    const s = String(status || 'queued').toLowerCase();
    if (s === 'running') return '<span class="pill" style="background:var(--ai-soft);color:var(--ai)">● Synthesizing</span>';
    if (s === 'paused') return '<span class="pill pill-warn">⏸ Paused</span>';
    if (s === 'stopped') return '<span class="pill pill-warn">⏹ Cancelled</span>';
    if (s === 'completed') return '<span class="pill pill-ok">✓ Completed</span>';
    if (s === 'completed_with_errors') return '<span class="pill pill-warn">⚠ Partial</span>';
    if (s === 'failed') return '<span class="pill" style="background:var(--danger-soft);color:var(--danger)">✗ Failed</span>';
    return '<span class="pill">Queued</span>';
  }

  function stopPolling() {
    if (vaaniState.statusTimer) { clearInterval(vaaniState.statusTimer); vaaniState.statusTimer = null; }
    if (vaaniState.jobTimer) { clearInterval(vaaniState.jobTimer); vaaniState.jobTimer = null; }
  }

  function ensurePolling(ctx) {
    const st = vaaniState.status;
    const needsStatusPoll = st && (st.status === 'loading' || st.status === 'starting');
    if (needsStatusPoll && !vaaniState.statusTimer) {
      vaaniState.statusTimer = setInterval(async () => {
        if (ctx.state.tab !== 'vaani') { stopPolling(); return; }
        await fetchStatus(ctx);
        renderServerCard(ctx);
        if (vaaniState.status?.status !== 'loading' && vaaniState.status?.status !== 'starting') {
          clearInterval(vaaniState.statusTimer);
          vaaniState.statusTimer = null;
        }
      }, 2500);
    }

    const hasLiveJob = vaaniState.jobs.some(j => ['running', 'paused'].includes(j.status));
    if (hasLiveJob && !vaaniState.jobTimer) {
      vaaniState.jobTimer = setInterval(async () => {
        if (ctx.state.tab !== 'vaani') { stopPolling(); return; }
        const prevCompleted = vaaniState.jobs.reduce((s, j) => s + (j.completedItems || 0), 0);
        await fetchJobs(ctx);
        const nowCompleted = vaaniState.jobs.reduce((s, j) => s + (j.completedItems || 0), 0);
        if (nowCompleted !== prevCompleted) {
          await fetchCoverage(ctx, vaaniState.selectedScriptureId);
          renderVaaniSidebar(ctx);
        }
        renderLiveJobsSection(ctx);
        if (!vaaniState.jobs.some(j => ['running', 'paused'].includes(j.status))) {
          clearInterval(vaaniState.jobTimer);
          vaaniState.jobTimer = null;
          await fetchCoverage(ctx, vaaniState.selectedScriptureId);
          renderVaaniStudio(ctx);
        }
      }, 1800);
    }
  }

  async function fetchStatus(ctx) {
    try {
      vaaniState.status = await ctx.api('/api/vaani/status', { silent: true });
    } catch { /* ignore transient error */ }
  }

  async function fetchCoverage(ctx, scId = '') {
    const q = scId ? `?scriptureId=${encodeURIComponent(scId)}` : '';
    vaaniState.coverage = await ctx.api(`/api/vaani/coverage${q}`, { silent: true });
    const list = vaaniState.coverage?.scriptures || [];
    if (!vaaniState.selectedScriptureId && list.length) {
      const activeTreeSc = ctx.state.selection?.scriptureId;
      const shlokaFirst = list.find(s => s.id === activeTreeSc && s.totalVerses > 0)
        || list.find(s => s.totalVerses > 0)
        || list[0];
      vaaniState.selectedScriptureId = shlokaFirst?.id || '';
      if (vaaniState.selectedScriptureId && vaaniState.selectedScriptureId !== scId) {
        vaaniState.coverage = await ctx.api(`/api/vaani/coverage?scriptureId=${encodeURIComponent(vaaniState.selectedScriptureId)}`, { silent: true });
      }
    }
  }

  async function fetchJobs(ctx) {
    try {
      const res = await ctx.api('/api/vaani/jobs', { silent: true });
      vaaniState.jobs = (res?.jobs || []).filter(j => !vaaniState.dismissedJobIds.has(j.id));
    } catch {}
  }

  function renderVaaniSidebar(ctx) {
    const body = ctx.$('sidebarBody');
    if (!body) return;
    if (ctx.$('sidebarTitle')) ctx.$('sidebarTitle').textContent = 'Vaani TTS Explorer';
    if (ctx.$('treeFilter')) ctx.$('treeFilter').placeholder = 'Filter scriptures by name or ID...';
    ctx.$('scriptureTreeBtns')?.classList.add('hidden');

    const filter = (ctx.$('treeFilter')?.value || '').trim().toLowerCase();
    const list = (vaaniState.coverage?.scriptures || []).filter(s => {
      if (!filter) return s.totalVerses > 0;
      return `${s.titleEnglish} ${s.titleSanskrit} ${s.id} ${s.category}`.toLowerCase().includes(filter);
    });

    const totalGenerated = (vaaniState.coverage?.scriptures || []).reduce((a, b) => a + b.generatedCount, 0);
    const totalVerses = (vaaniState.coverage?.scriptures || []).reduce((a, b) => a + b.totalVerses, 0);
    const totalBytes = (vaaniState.coverage?.scriptures || []).reduce((a, b) => a + b.totalBytes, 0);

    body.innerHTML = `
      <div style="padding:4px 4px 10px">
        <div class="card" style="margin:0 0 10px;padding:9px 10px;background:var(--surface-2)">
          <div style="font-size:11px;font-weight:700;color:var(--muted);text-transform:uppercase">Cloud Audio Library</div>
          <div style="font-size:13.5px;font-weight:700;margin-top:2px">${totalGenerated} / ${totalVerses} Shlokas</div>
          <div class="muted" style="font-size:11px;margin-top:2px">${fmtKB(totalBytes)} offline in cloud_data/audio</div>
        </div>
        <div class="tree-realm-header" style="margin-top:4px">Scriptures with Verses (${list.length})</div>
        ${list.map(sc => {
          const active = sc.id === vaaniState.selectedScriptureId;
          const pct = sc.totalVerses ? Math.round((sc.generatedCount / sc.totalVerses) * 100) : 0;
          const pillCls = sc.generatedCount === sc.totalVerses && sc.totalVerses > 0 ? 'pill-ok' : sc.generatedCount > 0 ? 'pill-warn' : '';
          return `
            <div class="agent-sidebar-job ${active ? 'active' : ''}" data-vaani-sc="${ctx.esc(sc.id)}">
              <div class="agent-sidebar-job-top">
                <span style="overflow:hidden;text-overflow:ellipsis;white-space:nowrap">${ctx.esc(sc.titleEnglish)}</span>
                <span class="pill ${pillCls}" style="font-size:10px">${sc.generatedCount}/${sc.totalVerses}</span>
              </div>
              <div class="muted" style="font-size:10.5px;display:flex;justify-content:space-between">
                <span>${sc.chaptersCount} ch · ${pct}%</span>
                <span>${sc.totalBytes ? fmtKB(sc.totalBytes) : '—'}</span>
              </div>
            </div>
          `;
        }).join('') || '<div class="muted" style="padding:10px;font-size:12px">No matching scriptures found.</div>'}
      </div>
    `;

    body.querySelectorAll('[data-vaani-sc]').forEach(el => {
      el.onclick = async () => {
        vaaniState.selectedScriptureId = el.dataset.vaaniSc;
        vaaniState.selectedChapterNum = 'all';
        vaaniState.selectedVerseIds.clear();
        await fetchCoverage(ctx, vaaniState.selectedScriptureId);
        renderVaaniSidebar(ctx);
        renderVaaniStudio(ctx);
      };
    });
  }

  function renderServerCard(ctx) {
    const slot = ctx.$('vaaniServerCard');
    if (!slot) return;
    const esc = ctx.esc;
    const ico = ctx.ico;
    const st = vaaniState.status || { installed: false, running: false, status: 'stopped', logs: [] };
    const hw = st.hardware;
    const isRunningOrLoading = st.running && ['ready', 'loading', 'starting'].includes(st.status);

    slot.innerHTML = `
      <div class="dash-hero" style="margin-bottom:0">
        <div style="flex:1;min-width:260px">
          <div class="editor-breadcrumb">AtmaDeepa Vaani Studio · Vāgdhenu Offline Sanskrit Chanting AI (127.0.0.1:7860)</div>
          <div style="display:flex;align-items:center;gap:10px;flex-wrap:wrap;margin-top:2px">
            <h1 class="dash-hero-title" style="margin:0">Sanskrit Vaani TTS Studio</h1>
            ${vaaniBadgeHtml(st.status)}
          </div>
          <p class="dash-hero-sub" style="margin-top:4px">
            ${st.installed
              ? (hw
                  ? `${esc(hw.gpu_name)} · VRAM ${hw.vram_allocated_mb}/${hw.vram_total_mb} MB · PyTorch ${esc(hw.torch)} · ${st.meters?.length || 0} Chandas meter(s)`
                  : `Vāgdhenu ready at <code class="mono">${esc(st.vagdhenuDir)}</code> · Click Start Server to load models onto GPU`)
              : `<span style="color:var(--danger)">Vāgdhenu installation not found at ${esc(st.vagdhenuDir)}</span>`}
          </p>
        </div>
        <div style="display:flex;gap:7px;flex-wrap:wrap;align-items:center">
          <button type="button" class="btn btn-sm btn-ai solid" id="btnVaaniStartSrv" ${(!st.installed || isRunningOrLoading || vaaniState.busyServerAction) ? 'disabled' : ''}>${ico('play', 13)} Start Vāgdhenu Server</button>
          <button type="button" class="btn btn-sm btn-danger" id="btnVaaniStopSrv" ${(!isRunningOrLoading || vaaniState.busyServerAction) ? 'disabled' : ''}>${ico('square', 13)} Stop Server</button>
          <button type="button" class="btn btn-sm" id="btnVaaniRefresh">${ico('refresh', 13)} Refresh</button>
          <button type="button" class="btn btn-sm btn-ok" id="btnVaaniOpenSync" title="Review &amp; push generated cloud_data/audio/shloka_vaani/ files to GitHub">${ico('upload-cloud', 13)} Sync to Cloud</button>
        </div>
      </div>
      ${st.logs?.length ? `
        <details style="margin-top:10px">
          <summary class="muted" style="cursor:pointer;font-size:11.5px;font-weight:600">Vāgdhenu Server Console Logs (${st.logs.length})</summary>
          <div class="agent-job-logs" style="margin-top:6px;max-height:140px">${st.logs.slice(-25).map(l => `<div>${esc(l)}</div>`).join('')}</div>
        </details>
      ` : ''}
    `;

    ctx.$('btnVaaniStartSrv').onclick = async () => {
      vaaniState.busyServerAction = true;
      renderServerCard(ctx);
      try {
        vaaniState.status = await ctx.api('/api/vaani/server/start', { method: 'POST', activityLabel: 'Starting Vāgdhenu server...' });
        ctx.toast('Starting Vāgdhenu TTS server (loading model weights onto GPU)...', 'ok');
        ensurePolling(ctx);
      } catch (err) {
        ctx.toast(err.message, 'err');
      } finally {
        vaaniState.busyServerAction = false;
        renderServerCard(ctx);
      }
    };

    ctx.$('btnVaaniStopSrv').onclick = async () => {
      vaaniState.busyServerAction = true;
      renderServerCard(ctx);
      try {
        vaaniState.status = await ctx.api('/api/vaani/server/stop', { method: 'POST', activityLabel: 'Stopping Vāgdhenu server...' });
        ctx.toast('Vāgdhenu server stopped.', 'ok');
      } catch (err) {
        ctx.toast(err.message, 'err');
      } finally {
        vaaniState.busyServerAction = false;
        renderServerCard(ctx);
      }
    };

    ctx.$('btnVaaniRefresh').onclick = () => renderVaaniStudio(ctx);
    ctx.$('btnVaaniOpenSync').onclick = () => ctx.openSyncModal?.();
  }

  function renderJobCardHtml(ctx, job) {
    const esc = ctx.esc;
    const pct = job.totalItems ? Math.min(100, Math.round((job.completedItems / job.totalItems) * 100)) : 0;
    const isRunning = job.status === 'running';
    const isPaused = job.status === 'paused';
    const canRetry = ['stopped', 'failed', 'completed_with_errors'].includes(job.status);
    const savedRatio = job.totalRawBytes > 0 && job.totalCompressedBytes > 0
      ? ` · ${fmtKB(job.totalRawBytes)} WAV → ${fmtKB(job.totalCompressedBytes)} (${Math.round((1 - job.totalCompressedBytes / job.totalRawBytes) * 100)}% smaller)`
      : '';

    return `
      <div class="agent-job-card ${esc(job.status)}">
        <div class="agent-job-head">
          <div>
            <div style="display:flex;align-items:center;gap:8px;flex-wrap:wrap">
              <strong style="font-size:14px">${esc(job.title)}</strong>
              ${jobStatusBadge(job.status)}
              <span class="pill">${esc(job.voice)} · ${esc(job.encoding)}</span>
              <span class="muted" style="font-size:12px">${job.completedItems}/${job.totalItems} clips${savedRatio}</span>
            </div>
            <div class="muted" style="font-size:12px;margin-top:3px">${esc(job.currentLabel || '')}</div>
          </div>
          <div style="display:flex;gap:6px;flex-wrap:wrap">
            ${isRunning ? `<button type="button" class="btn btn-xs" data-vjob-pause="${esc(job.id)}">⏸ Pause</button>` : ''}
            ${isPaused ? `<button type="button" class="btn btn-xs btn-ai solid" data-vjob-resume="${esc(job.id)}">▶ Resume</button>` : ''}
            ${(isRunning || isPaused) ? `<button type="button" class="btn btn-xs btn-danger" data-vjob-cancel="${esc(job.id)}">⏹ Cancel</button>` : ''}
            ${canRetry ? `<button type="button" class="btn btn-xs btn-ai solid" data-vjob-retry="${esc(job.id)}">↻ Retry Remaining</button>` : ''}
            ${(!isRunning && !isPaused) ? `<button type="button" class="btn btn-xs btn-ghost" data-vjob-dismiss="${esc(job.id)}">✕ Close</button>` : ''}
          </div>
        </div>
        <div class="progress-track" style="height:7px"><div class="progress-bar" style="width:${pct}%"></div></div>
        ${job.error ? `<div class="ai-accuracy-note" style="background:var(--danger-soft);color:var(--danger)">${esc(job.error)}</div>` : ''}
        <div class="agent-job-logs" style="max-height:140px">${(job.logs || []).slice(-18).map(l => `<div>${esc(l)}</div>`).join('')}</div>
      </div>
    `;
  }

  function renderLiveJobsSection(ctx) {
    const slot = ctx.$('vaaniLiveJobsPanel');
    if (!slot) return;
    if (!vaaniState.jobs.length) {
      slot.innerHTML = `
        <div class="card" style="text-align:center;padding:24px;color:var(--muted);margin:0">
          <div style="font-weight:700;color:var(--text);margin-bottom:4px">No Vaani Audio Batch Jobs Yet</div>
          <div style="font-size:12.5px">Select a chapter, scripture, or bulk missing mode above to synthesize smallest-size OGG chanting clips into <code class="mono">cloud_data/audio/shloka_vaani/</code>.</div>
        </div>
      `;
      return;
    }
    const jobsToShow = vaaniState.mode === 'queue' ? vaaniState.jobs : vaaniState.jobs.slice(0, 2);
    slot.innerHTML = `<div style="display:flex;flex-direction:column;gap:10px">${jobsToShow.map(j => renderJobCardHtml(ctx, j)).join('')}</div>`;

    slot.querySelectorAll('[data-vjob-pause]').forEach(b => b.onclick = async () => {
      await ctx.api(`/api/vaani/jobs/${encodeURIComponent(b.dataset.vjobPause)}/pause`, { method: 'POST' });
      await fetchJobs(ctx); renderLiveJobsSection(ctx);
    });
    slot.querySelectorAll('[data-vjob-resume]').forEach(b => b.onclick = async () => {
      await ctx.api(`/api/vaani/jobs/${encodeURIComponent(b.dataset.vjobResume)}/resume`, { method: 'POST' });
      await fetchJobs(ctx); ensurePolling(ctx); renderLiveJobsSection(ctx);
    });
    slot.querySelectorAll('[data-vjob-cancel]').forEach(b => b.onclick = async () => {
      await ctx.api(`/api/vaani/jobs/${encodeURIComponent(b.dataset.vjobCancel)}/cancel`, { method: 'POST' });
      await fetchJobs(ctx); renderLiveJobsSection(ctx);
    });
    slot.querySelectorAll('[data-vjob-retry]').forEach(b => b.onclick = async () => {
      await ctx.api(`/api/vaani/jobs/${encodeURIComponent(b.dataset.vjobRetry)}/retry`, { method: 'POST' });
      await fetchJobs(ctx); ensurePolling(ctx); renderLiveJobsSection(ctx);
    });
    slot.querySelectorAll('[data-vjob-dismiss]').forEach(b => b.onclick = () => {
      const id = b.dataset.vjobDismiss;
      vaaniState.dismissedJobIds.add(id);
      vaaniState.jobs = vaaniState.jobs.filter(j => j.id !== id);
      renderLiveJobsSection(ctx);
    });
  }

  async function renderVaaniStudio(ctx, opts = {}) {
    if (opts.scriptureId) vaaniState.selectedScriptureId = opts.scriptureId;
    if (opts.mode) vaaniState.mode = opts.mode;

    await Promise.all([
      fetchStatus(ctx),
      fetchCoverage(ctx, vaaniState.selectedScriptureId),
      fetchJobs(ctx),
    ]);
    if (ctx.state.tab !== 'vaani') return;

    renderVaaniSidebar(ctx);

    ctx.$('emptyState')?.classList.add('hidden');
    const el = ctx.$('editorContent');
    if (!el) return;
    el.classList.remove('hidden');

    const esc = ctx.esc;
    const ico = ctx.ico;
    const st = vaaniState.status || {};
    const detail = vaaniState.coverage?.detail;
    const allSc = (vaaniState.coverage?.scriptures || []).filter(s => s.totalVerses > 0);
    const meters = st.meters || [];
    const profiles = st.encodingProfiles || [
      { id: 'opus_lowest', label: 'Smallest OGG Opus (~18–25 KB/verse · Recommended)' },
      { id: 'opus_balanced', label: 'High-Clarity OGG Opus (~30–40 KB/verse)' },
      { id: 'vorbis_compat', label: 'OGG Vorbis (Universal · ~25–35 KB/verse)' },
      { id: 'wav_raw', label: 'Uncompressed WAV (Largest)' },
    ];
    const chapters = detail?.chapters || [];
    const d = vaaniState.draft;

    let bodyHtml = '';

    if (vaaniState.mode === 'generator') {
      const selectedScSummary = allSc.find(s => s.id === vaaniState.selectedScriptureId);
      const previewChNum = chapters[0]?.chapterNumber ?? 1;
      const previewKey = `${vaaniState.selectedScriptureId || 'gita'}_${String(previewChNum).padStart(2, '0')}_001.ogg`;

      bodyHtml = `
        <div class="card" style="margin:0;display:flex;flex-direction:column;gap:12px">
          <div class="editor-header" style="margin-bottom:0;padding-bottom:8px">
            <div>
              <h3 style="margin:0;font-size:14.5px">Synthesize Sanskrit Chanting Audio Assets</h3>
              <div class="muted" style="font-size:12px">Generates compact offline <code class="mono">.ogg</code> assets into <code class="mono">cloud_data/audio/shloka_vaani/&lt;scriptureId&gt;/</code> &amp; updates <code class="mono">manifest.json</code> for GitHub Sync.</div>
            </div>
            ${selectedScSummary ? `<span class="pill ${selectedScSummary.missingCount === 0 ? 'pill-ok' : 'pill-warn'}">${selectedScSummary.generatedCount}/${selectedScSummary.totalVerses} Done</span>` : ''}
          </div>

          <div class="form-grid">
            <label>Target Scripture
              <select id="vnGenScripture" ${d.scope === 'all_missing' ? 'disabled' : ''}>
                ${allSc.map(s => `<option value="${esc(s.id)}" ${s.id === vaaniState.selectedScriptureId ? 'selected' : ''}>${esc(s.titleEnglish)} (${s.generatedCount}/${s.totalVerses} clips · ${s.chaptersCount} ch)</option>`).join('')}
              </select>
            </label>
            <label>Generation Scope
              <select id="vnGenScope">
                <option value="chapter" ${d.scope === 'chapter' ? 'selected' : ''}>Single Chapter</option>
                <option value="multi_chapter" ${d.scope === 'multi_chapter' ? 'selected' : ''}>Specific Chapters (e.g. 1, 2, 5 or 1-4)</option>
                <option value="scripture" ${d.scope === 'scripture' ? 'selected' : ''}>Entire Scripture (All Chapters)</option>
                <option value="all_missing" ${d.scope === 'all_missing' ? 'selected' : ''}>Bulk Library — All Missing Verses Across All Scriptures</option>
              </select>
            </label>

            <label id="vnSingleChWrap" class="${d.scope === 'chapter' ? '' : 'hidden'}">Select Chapter
              <select id="vnSingleCh">
                ${chapters.map(c => `<option value="${c.chapterNumber}">${c.is_chapter === false ? esc(c.sectionType) : `Ch ${c.chapterNumber}`}: ${esc(c.titleEnglish)} (${c.generatedCount}/${c.totalVerses})</option>`).join('')}
              </select>
            </label>
            <label id="vnMultiChWrap" class="${d.scope === 'multi_chapter' ? '' : 'hidden'}">Chapter Numbers
              <input type="text" id="vnMultiChInput" value="${esc(d.multiChapterInput)}" placeholder="e.g. 1, 2, 3 or 1-6" />
            </label>

            <label>Existing Files Handling
              <select id="vnGenMode">
                <option value="missing_only" ${d.mode === 'missing_only' ? 'selected' : ''}>Missing Audio Only (Skip Existing)</option>
                <option value="overwrite" ${d.mode === 'overwrite' ? 'selected' : ''}>Overwrite &amp; Regenerate All Selected</option>
              </select>
            </label>
            <label>Audio Size &amp; Compression Profile
              <select id="vnGenEncoding">
                ${profiles.map(p => `<option value="${esc(p.id)}" ${p.id === d.encoding ? 'selected' : ''}>${esc(p.label)}</option>`).join('')}
              </select>
            </label>

            <label>Vāgdhenu Voice Checkpoint
              <select id="vnGenVoice">
                <option value="steer" ${d.voice === 'steer' ? 'selected' : ''}>voice_steer — Default Metered Chant (वाग्धेनु)</option>
                <option value="armA" ${d.voice === 'armA' ? 'selected' : ''}>voice_armA — Alternate Timbre (वाग्धेनु-अ)</option>
              </select>
            </label>
            <label>Meter (Chandas)
              <select id="vnGenMeter">
                <option value="__auto__" ${d.meter === '__auto__' ? 'selected' : ''}>✨ Auto-Detect Per Verse (Recommended)</option>
                ${meters.map(m => `<option value="${esc(m)}" ${m === d.meter ? 'selected' : ''}>${esc(m)}</option>`).join('')}
              </select>
            </label>

            <div style="display:grid;grid-template-columns:1fr 1fr 1fr;gap:8px" class="col-span-2">
              <label>NFE Quality Steps (8–64)
                <input type="number" id="vnGenNfe" min="8" max="64" step="4" value="${d.nfe}" />
              </label>
              <label>Chanting Pace (0.60–1.15)
                <input type="number" id="vnGenSpeed" min="0.50" max="1.30" step="0.05" value="${d.speed}" />
              </label>
              <label>Seed
                <input type="number" id="vnGenSeed" min="0" max="9999" value="${d.seed}" />
              </label>
            </div>
          </div>

          <div class="muted" style="font-size:12px;padding:8px 10px;border-radius:var(--radius-sm);background:var(--surface-2);border:1px solid var(--border);display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:6px">
            <span>Output Path Pattern: <code class="mono">cloud_data/audio/shloka_vaani/${esc(vaaniState.selectedScriptureId || '...')}/${esc(previewKey)}</code></span>
            <span>Auto-updates <code class="mono">manifest.json</code> · Streams online via Cloud GitHub Raw</span>
          </div>

          <div style="display:flex;justify-content:flex-end;gap:8px">
            <button type="button" class="btn btn-sm btn-ai solid" id="btnVaaniLaunchBatch">${ico('sparkles', 13)} Generate Audio Assets (Offline First)</button>
          </div>
        </div>
      `;
    } else if (vaaniState.mode === 'explorer') {
      const chFilter = vaaniState.selectedChapterNum;
      let verses = [];
      for (const ch of chapters) {
        if (chFilter !== 'all' && Number(ch.chapterNumber) !== Number(chFilter)) continue;
        for (const v of ch.verses) {
          if (vaaniState.explorerFilter === 'missing' && v.exists) continue;
          if (vaaniState.explorerFilter === 'generated' && !v.exists) continue;
          verses.push(v);
        }
      }
      const checkedCount = verses.filter(v => vaaniState.selectedVerseIds.has(v.id)).length;

      bodyHtml = `
        <div class="card" style="margin:0;display:flex;flex-direction:column;gap:10px">
          <div style="display:flex;align-items:center;justify-content:space-between;gap:10px;flex-wrap:wrap">
            <div>
              <h3 style="margin:0;font-size:14.5px">${esc(detail?.titleEnglish || 'Scripture')} — Chapter &amp; Verse Audio Assets</h3>
              <div class="muted" style="font-size:12px">Play, generate individual shlokas, check exact file sizes, or select verses for custom batch synthesis.</div>
            </div>
            <div style="display:flex;gap:6px;flex-wrap:wrap;align-items:center">
              <select id="vnExpChFilter" style="width:auto;padding:4px 8px;font-size:12px">
                <option value="all" ${chFilter === 'all' ? 'selected' : ''}>All Chapters (${chapters.length})</option>
                ${chapters.map(c => `<option value="${c.chapterNumber}" ${String(c.chapterNumber) === String(chFilter) ? 'selected' : ''}>Ch ${c.chapterNumber}: ${esc(c.titleEnglish)} (${c.generatedCount}/${c.totalVerses})</option>`).join('')}
              </select>
              <select id="vnExpStatusFilter" style="width:auto;padding:4px 8px;font-size:12px">
                <option value="all" ${vaaniState.explorerFilter === 'all' ? 'selected' : ''}>All Verses</option>
                <option value="missing" ${vaaniState.explorerFilter === 'missing' ? 'selected' : ''}>Missing Audio</option>
                <option value="generated" ${vaaniState.explorerFilter === 'generated' ? 'selected' : ''}>Has Audio</option>
              </select>
              <button type="button" class="btn btn-xs btn-ai solid" id="btnVaaniGenSelected" ${checkedCount ? '' : 'disabled'}>Generate Selected (${checkedCount})</button>
            </div>
          </div>

          <div class="table-wrap" style="max-height:420px;overflow:auto">
            <table class="data-table">
              <thead>
                <tr>
                  <th style="width:28px"><input type="checkbox" id="vnExpSelectAll" ${verses.length && checkedCount === verses.length ? 'checked' : ''} /></th>
                  <th>Ref</th>
                  <th>Sanskrit Shloka (Cleaned for Chanting)</th>
                  <th>Asset File</th>
                  <th>Status / Size</th>
                  <th style="width:190px">Actions</th>
                </tr>
              </thead>
              <tbody>
                ${verses.slice(0, 200).map(v => `
                  <tr>
                    <td><input type="checkbox" class="vn-verse-cb" value="${esc(v.id)}" ${vaaniState.selectedVerseIds.has(v.id) ? 'checked' : ''} /></td>
                    <td><strong>${esc(v.reference)}</strong></td>
                    <td class="devanagari" style="max-width:300px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis" title="${esc(v.preparedText)}">${esc(v.preparedText || v.sanskritVerse)}</td>
                    <td><code class="mono" style="font-size:11px">${esc(v.filename)}</code></td>
                    <td>${v.exists ? `<span class="pill pill-ok">${fmtKB(v.bytes)}</span>` : '<span class="pill">Missing</span>'}</td>
                    <td style="display:flex;gap:4px;align-items:center">
                      ${v.exists ? `<button type="button" class="btn btn-xs" data-vplay="${esc(v.audioUrl)}">▶ Play</button>` : ''}
                      <button type="button" class="btn btn-xs btn-ai" data-vsynth="${esc(v.id)}">${v.exists ? '↻ Regen' : '✦ Gen'}</button>
                      ${v.exists ? `<button type="button" class="btn btn-xs btn-danger" data-vdel="${esc(v.filename)}" data-vdelsc="${esc(detail.id)}">🗑</button>` : ''}
                    </td>
                  </tr>
                `).join('') || '<tr><td colspan="6" class="muted" style="text-align:center;padding:18px">No verses match the current filter.</td></tr>'}
              </tbody>
            </table>
          </div>
          <audio id="vnInlinePlayer" controls class="hidden" style="width:100%"></audio>
        </div>
      `;
    } else if (vaaniState.mode === 'workbench') {
      const samples = st.samples || [];
      const res = vaaniState.workbench.lastResult;
      const flatVerses = chapters.flatMap(c => c.verses);

      bodyHtml = `
        <div class="card" style="margin:0;display:flex;flex-direction:column;gap:12px">
          <div class="editor-header" style="margin-bottom:0;padding-bottom:8px">
            <div>
              <h3 style="margin:0;font-size:14.5px">Interactive Sanskrit Chant Test Bench</h3>
              <div class="muted" style="font-size:12px">Audition Vāgdhenu AI meter detection, voice pace, and OGG Opus size savings before batch generation.</div>
            </div>
          </div>

          ${samples.length ? `
            <div style="display:flex;gap:6px;flex-wrap:wrap">
              ${samples.map((s, idx) => `<button type="button" class="chip" data-vsample="${idx}">${esc(s.title)}</button>`).join('')}
            </div>
          ` : ''}

          <label>Sanskrit Verse Input (Devanagari)
            <textarea id="vnWbText" rows="3" class="devanagari">${esc(vaaniState.workbench.text)}</textarea>
          </label>

          <div class="form-grid">
            <label>Voice Checkpoint
              <select id="vnWbVoice">
                <option value="steer" ${d.voice === 'steer' ? 'selected' : ''}>voice_steer (Default)</option>
                <option value="armA" ${d.voice === 'armA' ? 'selected' : ''}>voice_armA (Alternate)</option>
              </select>
            </label>
            <label>Compression Format
              <select id="vnWbEncoding">
                ${profiles.map(p => `<option value="${esc(p.id)}" ${p.id === d.encoding ? 'selected' : ''}>${esc(p.label)}</option>`).join('')}
              </select>
            </label>
            <label>Optional: Save Result to Verse (${esc(detail?.titleEnglish || '')})
              <select id="vnWbSaveVerse">
                <option value="">(Preview Only — Do Not Overwrite File)</option>
                ${flatVerses.slice(0, 200).map(v => `<option value="${esc(v.id)}" ${v.id === vaaniState.workbench.targetVerseId ? 'selected' : ''}>${esc(v.reference)} · ${esc((v.preparedText || '').slice(0, 42))}</option>`).join('')}
              </select>
            </label>
            <div style="display:flex;gap:8px;align-items:flex-end">
              <button type="button" class="btn btn-sm btn-ai solid" style="flex:1" id="btnVnWbRun" ${vaaniState.workbench.busy ? 'disabled' : ''}>${vaaniState.workbench.busy ? 'Synthesizing...' : '🎧 Synthesize & Preview'}</button>
              <button type="button" class="btn btn-sm btn-ok" id="btnVnWbSave" ${vaaniState.workbench.busy ? 'disabled' : ''}>Save to Verse</button>
            </div>
          </div>

          ${res ? `
            <div class="card" style="margin:0;background:var(--surface-2);display:flex;flex-direction:column;gap:8px">
              <div style="display:flex;gap:8px;flex-wrap:wrap;align-items:center">
                <span class="pill pill-ok">✓ Meter: ${esc(res.meter)}</span>
                <span class="pill">${res.durationSec}s audio (${res.renderSec}s render)</span>
                <span class="pill pill-ok">${fmtKB(res.rawWavBytes)} WAV → ${fmtKB(res.compressedBytes)} .${esc(res.format)} (${res.savingsPct}% smaller!)</span>
                ${res.savedAsset ? `<span class="pill pill-ok">Saved: ${esc(res.savedAsset.relPath)}</span>` : ''}
              </div>
              <audio controls autoplay src="${esc(res.audioDataUrl)}" style="width:100%"></audio>
            </div>
          ` : ''}
        </div>
      `;
    } else {
      bodyHtml = '';
    }

    el.innerHTML = `
      <div class="dash-wrap">
        <div class="card" style="margin:0" id="vaaniServerCard"></div>

        <div class="agent-tabs">
          <button type="button" class="agent-tab-btn ${vaaniState.mode === 'generator' ? 'active' : ''}" data-vn-tab="generator">${ico('sparkles', 13)} Bulk &amp; Chapter Generator</button>
          <button type="button" class="agent-tab-btn ${vaaniState.mode === 'explorer' ? 'active' : ''}" data-vn-tab="explorer">${ico('book', 13)} Chapter Verses &amp; Audios</button>
          <button type="button" class="agent-tab-btn ${vaaniState.mode === 'workbench' ? 'active' : ''}" data-vn-tab="workbench">${ico('play', 13)} Test Bench</button>
          <button type="button" class="agent-tab-btn ${vaaniState.mode === 'queue' ? 'active' : ''}" data-vn-tab="queue">${ico('workflow', 13)} Audio Queue (${vaaniState.jobs.length})</button>
        </div>

        ${bodyHtml}

        <div>
          <div class="editor-header" style="margin-bottom:8px;padding-bottom:4px;border-bottom:none">
            <h3 style="margin:0;font-size:14px">Audio Generation Queue ${vaaniState.jobs.length ? `(${vaaniState.jobs.length})` : ''}</h3>
            <span class="muted" style="font-size:12px">Saved to <code class="mono">cloud_data/audio/shloka_vaani/</code> offline first · Push via Sync to Cloud</span>
          </div>
          <div id="vaaniLiveJobsPanel"></div>
        </div>
      </div>
    `;

    renderServerCard(ctx);
    renderLiveJobsSection(ctx);
    ensurePolling(ctx);

    el.querySelectorAll('[data-vn-tab]').forEach(btn => {
      btn.onclick = () => {
        vaaniState.mode = btn.dataset.vnTab;
        renderVaaniStudio(ctx);
      };
    });

    // Generator bindings
    if (vaaniState.mode === 'generator') {
      const syncGenScope = () => {
        const sc = ctx.$('vnGenScope')?.value || 'chapter';
        ctx.$('vnSingleChWrap')?.classList.toggle('hidden', sc !== 'chapter');
        ctx.$('vnMultiChWrap')?.classList.toggle('hidden', sc !== 'multi_chapter');
        if (ctx.$('vnGenScripture')) ctx.$('vnGenScripture').disabled = sc === 'all_missing';
      };
      ctx.$('vnGenScripture')?.addEventListener('change', async e => {
        vaaniState.selectedScriptureId = e.target.value;
        await fetchCoverage(ctx, vaaniState.selectedScriptureId);
        renderVaaniSidebar(ctx);
        renderVaaniStudio(ctx);
      });
      ctx.$('vnGenScope')?.addEventListener('change', e => {
        vaaniState.draft.scope = e.target.value;
        syncGenScope();
      });
      ctx.$('btnVaaniLaunchBatch').onclick = async () => {
        const scopeRaw = ctx.$('vnGenScope').value;
        let scope = scopeRaw;
        let chapterNumbers;
        if (scopeRaw === 'chapter') {
          chapterNumbers = [Number(ctx.$('vnSingleCh')?.value || 1)];
        } else if (scopeRaw === 'multi_chapter') {
          scope = 'chapter';
          const nums = [];
          for (const part of String(ctx.$('vnMultiChInput')?.value || '').split(/[,\s]+/).filter(Boolean)) {
            const m = part.match(/^(\d+)\s*[-–]\s*(\d+)$/);
            if (m) {
              for (let n = Math.min(+m[1], +m[2]); n <= Math.max(+m[1], +m[2]); n++) nums.push(n);
            } else if (/^\d+$/.test(part)) {
              nums.push(Number(part));
            }
          }
          if (!nums.length) return ctx.toast('Enter at least one valid chapter number.', 'err');
          chapterNumbers = [...new Set(nums)];
          vaaniState.draft.multiChapterInput = ctx.$('vnMultiChInput').value;
        }
        vaaniState.draft.mode = ctx.$('vnGenMode').value;
        vaaniState.draft.encoding = ctx.$('vnGenEncoding').value;
        vaaniState.draft.voice = ctx.$('vnGenVoice').value;
        vaaniState.draft.meter = ctx.$('vnGenMeter').value;
        vaaniState.draft.nfe = Number(ctx.$('vnGenNfe').value || 16);
        vaaniState.draft.speed = Number(ctx.$('vnGenSpeed').value || 0.90);
        vaaniState.draft.seed = Number(ctx.$('vnGenSeed').value || 60);

        try {
          await ctx.api('/api/vaani/jobs', {
            method: 'POST',
            body: JSON.stringify({
              scope,
              scriptureId: vaaniState.selectedScriptureId,
              chapterNumbers,
              mode: vaaniState.draft.mode,
              encoding: vaaniState.draft.encoding,
              voice: vaaniState.draft.voice,
              meter: vaaniState.draft.meter,
              nfe: vaaniState.draft.nfe,
              speed: vaaniState.draft.speed,
              seed: vaaniState.draft.seed,
            }),
          });
          await fetchJobs(ctx);
          renderLiveJobsSection(ctx);
          ensurePolling(ctx);
          ctx.toast('Started Vāgdhenu audio batch generation!', 'ok');
        } catch (err) {
          ctx.toast(err.message, 'err');
        }
      };
    }

    // Explorer bindings
    if (vaaniState.mode === 'explorer') {
      ctx.$('vnExpChFilter')?.addEventListener('change', e => {
        vaaniState.selectedChapterNum = e.target.value;
        renderVaaniStudio(ctx);
      });
      ctx.$('vnExpStatusFilter')?.addEventListener('change', e => {
        vaaniState.explorerFilter = e.target.value;
        renderVaaniStudio(ctx);
      });
      ctx.$('vnExpSelectAll')?.addEventListener('change', e => {
        el.querySelectorAll('.vn-verse-cb').forEach(cb => {
          cb.checked = e.target.checked;
          if (e.target.checked) vaaniState.selectedVerseIds.add(cb.value);
          else vaaniState.selectedVerseIds.delete(cb.value);
        });
        const btn = ctx.$('btnVaaniGenSelected');
        if (btn) {
          btn.disabled = vaaniState.selectedVerseIds.size === 0;
          btn.textContent = `Generate Selected (${vaaniState.selectedVerseIds.size})`;
        }
      });
      el.querySelectorAll('.vn-verse-cb').forEach(cb => {
        cb.addEventListener('change', () => {
          if (cb.checked) vaaniState.selectedVerseIds.add(cb.value);
          else vaaniState.selectedVerseIds.delete(cb.value);
          const btn = ctx.$('btnVaaniGenSelected');
          if (btn) {
            btn.disabled = vaaniState.selectedVerseIds.size === 0;
            btn.textContent = `Generate Selected (${vaaniState.selectedVerseIds.size})`;
          }
        });
      });
      ctx.$('btnVaaniGenSelected')?.addEventListener('click', async () => {
        try {
          await ctx.api('/api/vaani/jobs', {
            method: 'POST',
            body: JSON.stringify({
              scope: 'verses',
              scriptureId: vaaniState.selectedScriptureId,
              verseIds: [...vaaniState.selectedVerseIds],
              mode: 'overwrite',
              encoding: vaaniState.draft.encoding,
              voice: vaaniState.draft.voice,
              meter: vaaniState.draft.meter,
              nfe: vaaniState.draft.nfe,
              speed: vaaniState.draft.speed,
              seed: vaaniState.draft.seed,
            }),
          });
          vaaniState.selectedVerseIds.clear();
          await fetchJobs(ctx);
          renderLiveJobsSection(ctx);
          ensurePolling(ctx);
          ctx.toast('Queued selected verses for audio synthesis!', 'ok');
        } catch (err) { ctx.toast(err.message, 'err'); }
      });
      el.querySelectorAll('[data-vplay]').forEach(btn => {
        btn.onclick = () => {
          const pl = ctx.$('vnInlinePlayer');
          if (pl) {
            pl.classList.remove('hidden');
            pl.src = `${btn.dataset.vplay}?t=${Date.now()}`;
            pl.play().catch(() => {});
          }
        };
      });
      el.querySelectorAll('[data-vsynth]').forEach(btn => {
        btn.onclick = async () => {
          btn.disabled = true;
          btn.textContent = '...';
          try {
            const res = await ctx.api('/api/vaani/synthesize', {
              method: 'POST',
              body: JSON.stringify({
                verseId: btn.dataset.vsynth,
                save: true,
                encoding: vaaniState.draft.encoding,
                voice: vaaniState.draft.voice,
                meter: vaaniState.draft.meter,
                nfe: vaaniState.draft.nfe,
                speed: vaaniState.draft.speed,
                seed: vaaniState.draft.seed,
              }),
            });
            ctx.toast(`Saved ${res.savedAsset?.relPath} (${fmtKB(res.compressedBytes)})`, 'ok');
            await renderVaaniStudio(ctx);
          } catch (err) {
            ctx.toast(err.message, 'err');
            btn.disabled = false;
            btn.textContent = '↻';
          }
        };
      });
      el.querySelectorAll('[data-vdel]').forEach(btn => {
        btn.onclick = async () => {
          if (!confirm(`Delete ${btn.dataset.vdel}?`)) return;
          await ctx.api(`/api/vaani/audio/${encodeURIComponent(btn.dataset.vdelsc)}/${encodeURIComponent(btn.dataset.vdel)}`, { method: 'DELETE' });
          ctx.toast('Audio file deleted.', 'ok');
          await renderVaaniStudio(ctx);
        };
      });
    }

    // Workbench bindings
    if (vaaniState.mode === 'workbench') {
      el.querySelectorAll('[data-vsample]').forEach(chip => {
        chip.onclick = () => {
          const s = (st.samples || [])[Number(chip.dataset.vsample)];
          if (s && ctx.$('vnWbText')) {
            ctx.$('vnWbText').value = s.text;
            vaaniState.workbench.text = s.text;
          }
        };
      });
      ctx.$('vnWbText')?.addEventListener('input', e => { vaaniState.workbench.text = e.target.value; });
      const runWb = async (save) => {
        const verseId = ctx.$('vnWbSaveVerse')?.value || '';
        if (save && !verseId) return ctx.toast('Choose a verse in the dropdown to save this clip to.', 'err');
        vaaniState.draft.voice = ctx.$('vnWbVoice')?.value || 'steer';
        vaaniState.draft.encoding = ctx.$('vnWbEncoding')?.value || 'opus_lowest';
        vaaniState.workbench.targetVerseId = verseId;
        vaaniState.workbench.busy = true;
        renderVaaniStudio(ctx);
        try {
          vaaniState.workbench.lastResult = await ctx.api('/api/vaani/synthesize', {
            method: 'POST',
            body: JSON.stringify({
              text: vaaniState.workbench.text,
              verseId: save ? verseId : undefined,
              save,
              voice: vaaniState.draft.voice,
              encoding: vaaniState.draft.encoding,
              nfe: vaaniState.draft.nfe,
              speed: vaaniState.draft.speed,
              seed: vaaniState.draft.seed,
            }),
          });
          if (save) ctx.toast(`Saved audio clip to ${vaaniState.workbench.lastResult.savedAsset?.relPath}!`, 'ok');
        } catch (err) {
          ctx.toast(err.message, 'err');
        } finally {
          vaaniState.workbench.busy = false;
          renderVaaniStudio(ctx);
        }
      };
      ctx.$('btnVnWbRun').onclick = () => runWb(false);
      ctx.$('btnVnWbSave').onclick = () => runWb(true);
    }
  }

  global.AtmaVaaniStudio = {
    state: vaaniState,
    renderVaaniStudio,
    renderVaaniSidebar,
    stopPolling,
  };
})(window);
