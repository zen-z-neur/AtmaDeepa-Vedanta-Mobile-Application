'use strict';

/* ============================================================================
 * AtmaDeepa Studio — Autonomous AI Agent & Multi-Stage Parallel Batch Manager
 * ============================================================================ */

(function attachAiAgentStudio(global) {
  const agentState = {
    mode: 'mission', // mission | new_scripture | existing_scripture | source_import | collection_bulk | queue
    selectedJobId: null,
    jobs: [],
    dismissedJobIds: new Set(),
    pollTimer: null,
    lastPlan: null,
    missionPrompt: '',
    selectedScriptureId: '',
    planning: false,
    planStopped: false,
    planAbortCtrl: null,
    sourceDraft: {
      targetType: 'auto',
      updateMode: 'preserve_upsert',
      scriptureId: '',
      newScriptureName: '',
      category: 'PRAKARANA_GRANTHAS',
      chapterMode: 'auto_split', // auto_split | single
      chapterNumber: 1,
      startVerseNumber: 1,
      sourceText: '',
      fileName: '',
      instruction: '',
      batchSize: 5,
      concurrency: 2,
      languages: ['en', 'ne', 'hi', 'sa'],
    },
  };

  function statusBadgeHtml(status) {
    const s = String(status || 'queued').toLowerCase();
    if (s === 'running') return '<span class="pill" style="background:var(--ai-soft);color:var(--ai)">● Running</span>';
    if (s === 'paused') return '<span class="pill pill-warn">⏸ Paused</span>';
    if (s === 'stopped' || s === 'cancelled') return '<span class="pill pill-warn">⏹ Stopped</span>';
    if (s === 'completed' || s === 'done') return '<span class="pill pill-ok">✓ Completed</span>';
    if (s === 'completed_with_errors') return '<span class="pill pill-warn">⚠ Partial (Retryable)</span>';
    if (s === 'failed') return '<span class="pill" style="background:var(--danger-soft);color:var(--danger)">✗ Failed</span>';
    return '<span class="pill">Queued</span>';
  }

  function stageIcon(st) {
    if (st === 'done') return '✓';
    if (st === 'running') return '⟳';
    if (st === 'failed') return '✗';
    if (st === 'stopped') return '⏹';
    return '○';
  }

  function parseChapterRangeInput(raw) {
    const text = String(raw || '').trim();
    if (!text) return [];
    const out = new Set();
    for (const part of text.split(/[,\s]+/).filter(Boolean)) {
      const m = part.match(/^(\d+)\s*[-–]\s*(\d+)$/);
      if (m) {
        const a = Number(m[1]), b = Number(m[2]);
        for (let n = Math.min(a, b); n <= Math.max(a, b); n++) if (n >= 1) out.add(n);
      } else {
        const n = Number(part);
        if (Number.isFinite(n) && n >= 1) out.add(n);
      }
    }
    return [...out].sort((a, b) => a - b);
  }

  function allScripturesFromTree(ctx) {
    const cats = ctx.state.tree?.categories || [];
    const list = [];
    for (const c of cats) {
      for (const sc of c.scriptures || []) list.push({ ...sc, categoryTitle: c.titleEnglish || c.code });
    }
    return list;
  }

  function summarizeSourceText(text) {
    const clean = String(text || '').trim();
    if (!clean) return 'Paste text or upload a .txt / .md file';
    const blocks = clean.split(/\n\s*\n+/).filter(Boolean).length;
    const chMatches = clean.match(/^(?:#{1,3}\s*)?(?:chapter|adhyaya|sarga|kanda|अध्याय)\b/gim) || [];
    return `${clean.length.toLocaleString()} chars · ~${blocks} block(s)${chMatches.length ? ` · ${chMatches.length} chapter marker(s)` : ''}`;
  }

  async function fetchJobs(ctx) {
    try {
      const res = await ctx.api('/api/ai/jobs', { silent: true });
      agentState.jobs = (Array.isArray(res?.jobs) ? res.jobs : []).filter(j => !agentState.dismissedJobIds.has(j.id));
      if (!agentState.selectedJobId && agentState.jobs.length) {
        agentState.selectedJobId = agentState.jobs[0].id;
      } else if (agentState.selectedJobId && !agentState.jobs.some(j => j.id === agentState.selectedJobId)) {
        agentState.selectedJobId = agentState.jobs[0]?.id || null;
      }
    } catch { /* ignore transient poll errors */ }
  }

  function stopAgentPolling() {
    if (agentState.pollTimer) {
      clearInterval(agentState.pollTimer);
      agentState.pollTimer = null;
    }
  }

  function ensureAgentPolling(ctx) {
    const hasLive = agentState.jobs.some(j => ['running', 'paused'].includes(j.status));
    if (!hasLive) {
      stopAgentPolling();
      return;
    }
    if (agentState.pollTimer) return;
    agentState.pollTimer = setInterval(async () => {
      if (ctx.state.tab !== 'ai_agent') {
        stopAgentPolling();
        return;
      }
      const prevApplied = agentState.jobs.reduce((s, j) => s + (j.appliedCount || 0), 0);
      await fetchJobs(ctx);
      const nextApplied = agentState.jobs.reduce((s, j) => s + (j.appliedCount || 0), 0);
      if (nextApplied > prevApplied) ctx.refreshTree({ silent: true }).catch(() => {});
      renderAgentSidebar(ctx);
      renderLiveBatchManagerPanel(ctx);
      const stillLive = agentState.jobs.some(j => ['running', 'paused'].includes(j.status));
      if (!stillLive) {
        stopAgentPolling();
        ctx.refreshTree({ silent: true }).catch(() => {});
      }
    }, 1200);
  }

  function renderJobDetailHtml(job, ctx) {
    const { esc } = ctx;
    if (!job) {
      return `
        <div class="card" style="margin:0;text-align:center;padding:24px">
          <div style="font-weight:700;font-size:14px;margin-bottom:4px">No Batch Jobs Running Yet</div>
          <div class="muted" style="font-size:12.5px">Launch a Full Scripture pipeline, Existing Scripture batch, .txt Source Import, or Knowledge bulk mission above to manage stages, parallel workers, Pause/Stop, and Retry here.</div>
        </div>
      `;
    }
    const pct = job.totalSteps ? Math.min(100, Math.round((job.completedSteps / job.totalSteps) * 100)) : (job.status === 'completed' ? 100 : 0);
    const isRunning = job.status === 'running';
    const isPaused = job.status === 'paused';
    const canRetry = Boolean(job.canRetry || ['stopped', 'cancelled', 'failed', 'completed_with_errors'].includes(job.status));
    const pendingChangesCount = !job.autoApplyPerBatch && !job._appliedManually ? (job.versesGenerated || 0) : 0;
    const canApply = pendingChangesCount > 0;

    return `
      <div class="agent-job-card ${esc(job.status)}">
        <div class="agent-job-head">
          <div>
            <div style="display:flex;align-items:center;gap:8px;flex-wrap:wrap">
              <strong style="font-size:14.5px">${esc(job.scriptureTitle || 'AI Agent Job')}</strong>
              ${statusBadgeHtml(job.status)}
              <span class="pill">${job.concurrency || 1}x Parallel</span>
              <span class="muted" style="font-size:12px">${job.completedSteps}/${job.totalSteps} step(s) · ${job.appliedCount || job.versesGenerated || 0} saved</span>
            </div>
            <div class="muted" style="font-size:12px;margin-top:3px">${esc(job.currentLabel || '')}</div>
          </div>
          <div style="display:flex;gap:6px;flex-wrap:wrap;align-items:center">
            ${job.scriptureId ? `<button type="button" class="btn btn-xs" data-agent-open-sc="${esc(job.scriptureId)}">Open Scripture →</button>` : ''}
            ${isRunning ? `<button type="button" class="btn btn-xs" data-agent-pause="${esc(job.id)}">⏸ Pause</button>` : ''}
            ${isPaused ? `<button type="button" class="btn btn-xs btn-ai solid" data-agent-resume="${esc(job.id)}">▶ Resume</button>` : ''}
            ${(isRunning || isPaused) ? `<button type="button" class="btn btn-xs btn-danger" data-agent-stop="${esc(job.id)}">⏹ Cancel</button>` : ''}
            ${canRetry ? `<button type="button" class="btn btn-xs btn-ai solid" data-agent-retry="${esc(job.id)}">↻ Retry Remaining</button>` : ''}
            ${canApply ? `<button type="button" class="btn btn-xs btn-ok" data-agent-apply="${esc(job.id)}">✓ Apply (${pendingChangesCount})</button>` : ''}
            ${(!isRunning && !isPaused) ? `<button type="button" class="btn btn-xs btn-ghost" data-agent-dismiss="${esc(job.id)}" title="Close / dismiss this batch job">✕ Close</button>` : ''}
          </div>
        </div>

        <div class="progress-track" style="height:8px"><div class="progress-bar" style="width:${pct}%"></div></div>

        ${Array.isArray(job.activeWorkers) && job.activeWorkers.length ? `
          <div class="agent-workers-bar">
            <span class="muted" style="font-weight:700">Active Workers:</span>
            ${job.activeWorkers.map(w => `<span class="agent-worker-chip">⚡ ${esc(w)}</span>`).join('')}
          </div>
        ` : ''}

        ${Array.isArray(job.stages) && job.stages.length ? `
          <div class="agent-stage-track">
            ${job.stages.map((st, idx) => `
              <div class="agent-stage-node ${esc(st.status || 'pending')}">
                <div class="agent-stage-title">
                  <span>${idx + 1}. ${esc(st.title)}</span>
                  <span>${stageIcon(st.status)}</span>
                </div>
                <div class="agent-stage-sub">${st.totalBatches ? `${st.doneBatches || 0}/${st.totalBatches} batch(es)` : esc(st.status || 'pending')}</div>
              </div>
            `).join('')}
          </div>
        ` : ''}

        ${Array.isArray(job.batches) && job.batches.length ? `
          <div>
            <div class="muted" style="font-size:11px;font-weight:700;text-transform:uppercase;margin-bottom:4px">Batch Queue (${job.batches.length})</div>
            <div class="agent-batch-grid">
              ${job.batches.map(b => `
                <span class="agent-batch-pill ${esc(b.status)}" title="${esc(b.error ? `Error: ${b.error}` : `${b.label} · ${b.status}${b.count ? ` (${b.count} items)` : ''}${b.durationMs ? ` · ${(b.durationMs / 1000).toFixed(1)}s` : ''}`)}">
                  ${stageIcon(b.status)} ${esc(b.label)}${b.count ? ` (${b.count})` : ''}
                </span>
              `).join('')}
            </div>
          </div>
        ` : ''}

        ${job.error ? `<div class="ai-accuracy-note" style="background:var(--danger-soft);color:var(--danger);border-color:rgba(185,28,28,0.3)">${esc(job.error)}</div>` : ''}

        <div class="agent-job-logs">
          ${(job.logs || []).slice(-25).map(l => `<div>${esc(l)}</div>`).join('')}
        </div>
      </div>
    `;
  }

  function bindJobCardActions(container, ctx) {
    container.querySelectorAll('[data-agent-pause]').forEach(btn => {
      btn.onclick = async () => {
        await ctx.api(`/api/ai/jobs/${encodeURIComponent(btn.dataset.agentPause)}/pause`, { method: 'POST' });
        await fetchJobs(ctx);
        renderAgentSidebar(ctx);
        renderLiveBatchManagerPanel(ctx);
        ctx.toast('Batch job paused.', 'ok');
      };
    });
    container.querySelectorAll('[data-agent-resume]').forEach(btn => {
      btn.onclick = async () => {
        await ctx.api(`/api/ai/jobs/${encodeURIComponent(btn.dataset.agentResume)}/resume`, { method: 'POST' });
        await fetchJobs(ctx);
        ensureAgentPolling(ctx);
        renderAgentSidebar(ctx);
        renderLiveBatchManagerPanel(ctx);
        ctx.toast('Batch job resumed.', 'ok');
      };
    });
    container.querySelectorAll('[data-agent-stop]').forEach(btn => {
      btn.onclick = async () => {
        await ctx.api(`/api/ai/jobs/${encodeURIComponent(btn.dataset.agentStop)}/cancel`, { method: 'POST' });
        await fetchJobs(ctx);
        renderAgentSidebar(ctx);
        renderLiveBatchManagerPanel(ctx);
        ctx.toast('Batch job stopped. Saved batches remain intact.', 'ok');
      };
    });
    container.querySelectorAll('[data-agent-retry]').forEach(btn => {
      btn.onclick = async () => {
        try {
          const newJob = await ctx.api(`/api/ai/jobs/${encodeURIComponent(btn.dataset.agentRetry)}/retry`, { method: 'POST' });
          agentState.selectedJobId = newJob.id;
          ctx.attachJobToDrawer?.(newJob.id);
          await fetchJobs(ctx);
          ensureAgentPolling(ctx);
          renderAgentSidebar(ctx);
          renderLiveBatchManagerPanel(ctx);
          ctx.toast('Retrying remaining batches...', 'ok');
        } catch (err) { ctx.toast(err.message, 'err'); }
      };
    });
    container.querySelectorAll('[data-agent-apply]').forEach(btn => {
      btn.onclick = async () => {
        const job = agentState.jobs.find(j => j.id === btn.dataset.agentApply);
        if (!job) return;
        try {
          const fullJob = await ctx.api(`/api/ai/jobs/${encodeURIComponent(job.id)}`);
          if (!fullJob?.result?.changeset) return ctx.toast('No preview changeset found.', 'err');
          await ctx.api('/api/ai/apply', {
            method: 'POST',
            body: JSON.stringify({ changeset: fullJob.result.changeset, label: `ai_agent_${job.scriptureId || 'batch'}` }),
          });
          job._appliedManually = true;
          await ctx.refreshTree?.();
          renderLiveBatchManagerPanel(ctx);
          ctx.toast(`Applied generated changes for ${job.scriptureTitle}!`, 'ok');
        } catch (err) { ctx.toast(err.message, 'err'); }
      };
    });
    container.querySelectorAll('[data-agent-open-sc]').forEach(btn => {
      btn.onclick = async () => {
        ctx.switchTab('scriptures');
        await ctx.openScripture(btn.dataset.agentOpenSc);
      };
    });
    container.querySelectorAll('[data-agent-dismiss]').forEach(btn => {
      btn.onclick = () => {
        const id = btn.dataset.agentDismiss;
        agentState.dismissedJobIds.add(id);
        agentState.jobs = agentState.jobs.filter(j => j.id !== id);
        if (agentState.selectedJobId === id) {
          agentState.selectedJobId = agentState.jobs[0]?.id || null;
        }
        renderAgentSidebar(ctx);
        renderLiveBatchManagerPanel(ctx);
      };
    });
  }

  function renderLiveBatchManagerPanel(ctx) {
    const panel = document.getElementById('agentLiveBatchPanel');
    if (!panel) return;
    const selected = agentState.jobs.find(j => j.id === agentState.selectedJobId) || agentState.jobs[0] || null;
    panel.innerHTML = renderJobDetailHtml(selected, ctx);
    bindJobCardActions(panel, ctx);
  }

  function renderAgentSidebar(ctx) {
    const { $, esc, ico } = ctx;
    if ($('sidebarTitle')) $('sidebarTitle').textContent = 'AI Agent';
    if ($('treeFilter')) $('treeFilter').placeholder = 'Filter scriptures or jobs...';
    $('sidebarTools')?.classList.add('hidden');
    $('scriptureTreeBtns')?.classList.add('hidden');

    const body = $('sidebarBody');
    if (!body) return;
    const filter = ($('treeFilter')?.value || '').trim().toLowerCase();
    const allSc = allScripturesFromTree(ctx);
    const emptyOrIncomplete = allSc
      .filter(s => (s.totalChapters || 0) === 0 || (s.totalUnits ?? s.totalVerses ?? 0) === 0)
      .filter(s => !filter || `${s.titleEnglish} ${s.id}`.toLowerCase().includes(filter));
    const filteredJobs = agentState.jobs.filter(j => !filter || `${j.scriptureTitle} ${j.status} ${j.type}`.toLowerCase().includes(filter));

    const navItems = [
      ['mission', 'Prompt Mission Planner', 'sparkles'],
      ['new_scripture', 'Build Full Scripture', 'book'],
      ['existing_scripture', 'Existing Scripture Batch', 'layers'],
      ['source_import', 'From Source / .txt File', 'file-text'],
      ['collection_bulk', 'Knowledge & Calendar Bulk', 'database'],
      ['queue', `Batch Manager (${agentState.jobs.length})`, 'workflow'],
    ];

    body.innerHTML = `
      <div style="padding:4px 2px 10px;display:flex;flex-direction:column;gap:5px">
        <div class="tree-section-label">Agent Workspaces</div>
        ${navItems.map(([id, label, icon]) => `
          <div class="tree-row ${agentState.mode === id ? 'selected' : ''}" data-agent-mode="${id}">
            ${ico(icon, 13)}<span class="tree-label">${esc(label)}</span>
          </div>
        `).join('')}
      </div>

      <div style="padding:6px 2px 10px;border-top:1px solid var(--border)">
        <div class="tree-section-label">Active &amp; Recent Jobs (${filteredJobs.length})</div>
        ${filteredJobs.length ? filteredJobs.slice(0, 8).map(j => {
          const pct = j.totalSteps ? Math.min(100, Math.round((j.completedSteps / j.totalSteps) * 100)) : (j.status === 'completed' ? 100 : 0);
          return `
            <div class="agent-sidebar-job ${agentState.selectedJobId === j.id ? 'active' : ''}" data-agent-pick-job="${esc(j.id)}">
              <div class="agent-sidebar-job-top">
                <span style="overflow:hidden;text-overflow:ellipsis;white-space:nowrap">${esc(j.scriptureTitle)}</span>
                <span class="muted" style="font-size:10.5px">${pct}%</span>
              </div>
              <div class="progress-track" style="height:4px"><div class="progress-bar" style="width:${pct}%"></div></div>
              <div style="display:flex;justify-content:space-between;align-items:center;font-size:10.5px" class="muted">
                <span>${esc(j.status)} · ${j.concurrency || 1}x</span>
                <span>${j.appliedCount || j.versesGenerated || 0} saved</span>
              </div>
            </div>
          `;
        }).join('') : '<div class="muted" style="font-size:11.5px;padding:6px 4px">No batch jobs yet.</div>'}
      </div>

      <div style="padding:6px 2px 10px;border-top:1px solid var(--border)">
        <div class="tree-section-label">Quick Batch Targets (${emptyOrIncomplete.length} Empty)</div>
        ${emptyOrIncomplete.length ? emptyOrIncomplete.slice(0, 8).map(s => `
          <div class="tree-row" data-agent-target-sc="${esc(s.id)}" title="Pre-select in Existing Scripture Batch Engine">
            ${ico('book', 12)}
            <span class="tree-label">${esc(s.titleEnglish)}</span>
            <span class="tree-badge">${s.totalChapters || 0}ch</span>
          </div>
        `).join('') : '<div class="muted" style="font-size:11.5px;padding:6px 4px">All scriptures have content!</div>'}
      </div>
    `;

    body.querySelectorAll('[data-agent-mode]').forEach(row => {
      row.onclick = () => {
        agentState.mode = row.dataset.agentMode;
        renderAiAgentStudio(ctx);
      };
    });
    body.querySelectorAll('[data-agent-pick-job]').forEach(card => {
      card.onclick = () => {
        agentState.selectedJobId = card.dataset.agentPickJob;
        if (agentState.mode !== 'queue') agentState.mode = 'queue';
        renderAiAgentStudio(ctx);
      };
    });
    body.querySelectorAll('[data-agent-target-sc]').forEach(row => {
      row.onclick = () => {
        agentState.selectedScriptureId = row.dataset.agentTargetSc;
        agentState.mode = 'existing_scripture';
        renderAiAgentStudio(ctx);
      };
    });
  }

  function renderPlanPreviewHtml(plan, ctx) {
    const { esc, ico } = ctx;
    if (agentState.planning) {
      return `
        <div class="op-progress-box">
          <div class="op-progress-head">
            <span><span class="activity-spinner" style="display:inline-block;margin-right:6px"></span>Analyzing mission &amp; dividing work into stages...</span>
            <button type="button" class="btn btn-xs btn-danger" id="btnAgentStopPlan">⏹ Stop</button>
          </div>
          <div class="progress-track"><div class="progress-bar indeterminate"></div></div>
        </div>
      `;
    }
    if (agentState.planStopped) {
      return `
        <div class="ai-stopped-box">
          <div style="display:flex;align-items:center;justify-content:space-between;gap:8px">
            <strong style="color:var(--warn)">⏹ Mission Planning Stopped</strong>
            <button type="button" class="btn btn-xs btn-ai solid" id="btnAgentRetryPlan">↻ Retry Planning</button>
          </div>
          <div class="muted" style="font-size:12px">You cancelled planning before the AI returned a batch schedule.</div>
        </div>
      `;
    }
    if (!plan) return '';

    const stageLabels = [];
    if (plan.missionType === 'full_scripture' || plan.missionType === 'scripture_complete') {
      if (plan.stages?.metadata) stageLabels.push(plan.missionType === 'full_scripture' ? '1. Create Metadata' : 'Enrich Metadata');
      if (plan.stages?.outlines) stageLabels.push('Authentic Chapter Outlines');
      if (plan.stages?.content) stageLabels.push(plan.contentEngine === 'DIRECT_READING' && plan.contentMode === 'chapter_body' ? 'Book Chapter Bodies (EN/NE/HI)' : `${plan.contentEngine} Auto-Sized Batches`);
      if (plan.stages?.wordBreakdown) stageLabels.push('Padaccheda Word-by-Word');
      if (plan.stages?.translateMissing) stageLabels.push('Translate Missing NE/HI');
    } else if (plan.missionType === 'collection_batch') {
      stageLabels.push(`${plan.collectionAction} on ${plan.collection} (${plan.collectionCount} items)`);
    } else {
      stageLabels.push('Direct Single-Shot Studio Command');
    }

    return `
      <div class="agent-plan-preview">
        <div style="display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap">
          <div>
            <strong style="font-size:13.5px;color:var(--ai)">${ico('sparkles', 13)} Planned Mission: ${esc(plan.title)}</strong>
            <div style="font-size:12px;margin-top:2px">${esc(plan.summary)}</div>
          </div>
          <span class="pill">${esc(plan.missionType.replace('_', ' '))}</span>
        </div>

        <div style="display:flex;gap:6px;flex-wrap:wrap;align-items:center;font-size:12px">
          <strong>Stages:</strong>
          ${stageLabels.map((s, i) => `<span class="pill" style="background:var(--surface);border:1px solid var(--border)">${i + 1}. ${esc(s)}</span>`).join('<span class="muted">→</span>')}
        </div>

        <div style="display:flex;gap:10px;align-items:center;flex-wrap:wrap;font-size:12px">
          ${plan.scriptureName ? `<span>Target: <strong>${esc(plan.scriptureName)}</strong> (${esc(plan.contentEngine)})</span>` : ''}
          <label style="display:inline-flex;align-items:center;gap:5px">Parallel Workers:
            <select id="agentPlanConcurrency" style="width:auto;padding:3px 6px;font-size:12px">
              <option value="1" ${plan.recommendedConcurrency === 1 ? 'selected' : ''}>1x (Safe)</option>
              <option value="2" ${plan.recommendedConcurrency === 2 ? 'selected' : ''}>2x (Fast)</option>
              <option value="3" ${plan.recommendedConcurrency === 3 ? 'selected' : ''}>3x (Turbo)</option>
              <option value="4" ${plan.recommendedConcurrency === 4 ? 'selected' : ''}>4x (Max)</option>
            </select>
          </label>
          <div style="margin-left:auto;display:flex;gap:6px;flex-wrap:wrap">
            ${plan.missionType !== 'direct_prompt' ? `<button type="button" class="btn btn-sm" id="btnAgentEditPlanInForm">Customize Form</button>` : ''}
            <button type="button" class="btn btn-sm btn-ai solid" id="btnAgentExecutePlan">${ico('sparkles', 13)} ${plan.missionType === 'direct_prompt' ? 'Run Direct Command' : 'Launch Staged Pipeline'}</button>
          </div>
        </div>
      </div>
    `;
  }

  async function renderAiAgentStudio(ctx, opts = {}) {
    const { $, esc, ico, state } = ctx;
    if (opts.mode) agentState.mode = opts.mode;
    if (opts.prompt !== undefined) agentState.missionPrompt = opts.prompt;
    if (opts.scriptureId) {
      agentState.selectedScriptureId = opts.scriptureId;
      agentState.sourceDraft.scriptureId = opts.scriptureId;
    }
    if (opts.sourcePatch && typeof opts.sourcePatch === 'object') {
      Object.assign(agentState.sourceDraft, opts.sourcePatch);
    }

    state.selection = { type: 'ai_agent', id: agentState.mode };
    ctx.updateAiContext();
    $('emptyState').classList.add('hidden');
    const el = $('editorContent');
    el.classList.remove('hidden');

    await fetchJobs(ctx);
    renderAgentSidebar(ctx);

    const aiStatus = state.aiStatus || {};
    const allSc = allScripturesFromTree(ctx);
    const categories = state.tree?.categories || [];
    const activeScId = agentState.selectedScriptureId || allSc[0]?.id || '';
    const activeSc = allSc.find(s => s.id === activeScId) || allSc[0] || null;
    const runningCount = agentState.jobs.filter(j => j.status === 'running').length;
    const sd = agentState.sourceDraft;
    if (!sd.scriptureId && activeScId) sd.scriptureId = activeScId;

    let formHtml = '';
    if (agentState.mode === 'mission') {
      formHtml = `
        <div class="card" style="margin:0;display:flex;flex-direction:column;gap:10px">
          <div class="editor-header" style="margin-bottom:0;padding-bottom:8px">
            <div>
              <h3 style="margin:0;font-size:14.5px">Autonomous Prompt Mission Planner</h3>
              <div class="muted" style="font-size:12px">Describe any goal — the AI Agent automatically resolves authentic chapters &amp; verse counts and splits work into parallel stages (Metadata → Outlines → Batches → Padaccheda).</div>
            </div>
            <button type="button" class="btn btn-xs btn-ai" id="btnAgentOpenPrompts">${ico('code', 12)} Browse Agent Prompts</button>
          </div>

          <div class="shelf-filter-row">
            <span class="muted" style="font-size:11px;font-weight:700;text-transform:uppercase">Quick Missions:</span>
            <button type="button" class="shelf-chip" data-quick-mission="Generate the complete scripture &quot;Narada Bhakti Sutra&quot; under Prakarana Granthas (SHLOKA_STUDY): create EN/NE/HI/SA metadata, generate authentic chapter outlines, and generate all sutras in parallel batches with Padaccheda word-by-word and EN/NE/HI commentary.">+ Full Shloka Scripture</button>
            <button type="button" class="shelf-chip" data-quick-mission="Create a complete DIRECT_READING sacred book titled &quot;Devi Mahatmya Narrative&quot; under Puranas &amp; Mahatmyas: first create metadata, then all chapter outlines, then formatted chapter bodies across English, Nepali, and Hindi.">+ Full Book / Kathā</button>
            <button type="button" class="shelf-chip" data-quick-mission="For ${esc(activeSc?.titleEnglish || 'Kaivalya Upanishad')} (${esc(activeSc?.id || 'kaivalya')}): enrich missing EN/NE/HI metadata, fill all missing verses in parallel batches matching its authentic per-chapter counts, and generate complete Padaccheda word-by-word details for every verse.">Complete Existing Scripture</button>
            <button type="button" class="shelf-chip" data-quick-mission="Generate Padaccheda word-by-word breakdowns (Sanskrit, IAST, Grammar, EN, NE, HI) for all verses missing wordBreakdown in ${esc(activeSc?.titleEnglish || 'Isha Upanishad')} (${esc(activeSc?.id || 'isha')}).">Batch Padaccheda Words</button>
            <button type="button" class="shelf-chip" data-quick-mission="Bulk generate 20 Advaita Vedanta Sanskrit dictionary words covering Mind, Witness Consciousness, and Sadhana in EN, NE, and HI without duplicating existing words.">+ 20 Dictionary Terms</button>
          </div>

          <textarea id="agentMissionInput" rows="4" placeholder="Example: Generate the whole scripture 'Bhaja Govindam' (or 'Fill all missing verses across all chapters of Kaivalya Upanishad')...">${esc(agentState.missionPrompt)}</textarea>

          <div style="display:flex;gap:8px;justify-content:flex-end;flex-wrap:wrap">
            <button type="button" class="btn btn-sm" id="btnAgentRunDirect">Run Direct Single-Shot</button>
            <button type="button" class="btn btn-sm btn-ai solid" id="btnAgentPlanMission">${ico('sparkles', 13)} Plan Staged Batch Pipeline</button>
          </div>

          <div id="agentPlanPreviewWrap">${renderPlanPreviewHtml(agentState.lastPlan, ctx)}</div>
        </div>
      `;
    } else if (agentState.mode === 'new_scripture') {
      formHtml = `
        <div class="card" style="margin:0;display:flex;flex-direction:column;gap:12px">
          <div class="editor-header" style="margin-bottom:0;padding-bottom:8px">
            <div>
              <h3 style="margin:0;font-size:14.5px">Build Full New Scripture (End-to-End Pipeline)</h3>
              <div class="muted" style="font-size:12px">Automatically executes: <strong>Stage 1 Metadata</strong> → <strong>Stage 2 Authentic Chapter Outlines</strong> → <strong>Stage 3 Parallel Batches (All Verses / Chapters)</strong>.</div>
            </div>
          </div>

          <div class="form-grid">
            <label>Scripture / Book Name *
              <input type="text" id="agNewName" placeholder="e.g. Narada Bhakti Sutra, Bhagavad Gita, Devi Mahatmya..." />
            </label>
            <label>Optional ID Slug
              <input type="text" id="agNewId" placeholder="Auto-generated from name if blank" />
            </label>
            <label>Library Category
              <select id="agNewCat">
                ${categories.map(c => `<option value="${esc(c.code)}">${esc(c.titleEnglish)} (${c.realm === 'CORE_VEDANTA' ? 'Vedanta' : 'Heritage'})</option>`).join('')}
              </select>
            </label>
            <label>Book Format (Content Engine)
              <select id="agNewEngine">
                <option value="SHLOKA_STUDY">Sanskrit Scripture (Shlokas &amp; Padaccheda)</option>
                <option value="DIRECT_READING">Book / Kathā / Purana (Direct Reading)</option>
                <option value="RITUAL_VIDHI">Ritual / Pūjā Vidhi Guide</option>
              </select>
            </label>
            <label>Chapters &amp; Verse Sizing
              <select id="agNewSizeMode">
                <option value="auto" selected>Auto — Authentic Scripture Structure (Recommended)</option>
                <option value="custom">Custom Chapter / Unit Count</option>
              </select>
            </label>
            <label>Batch Chunk &amp; Parallel Workers
              <div style="display:grid;grid-template-columns:1fr 1.4fr;gap:8px">
                <input type="number" id="agNewBatchSize" min="1" max="10" value="5" title="Items per AI call (batch chunk size)" />
                <select id="agNewConcurrency">
                  <option value="1">1x Sequential</option>
                  <option value="2" selected>2x Parallel</option>
                  <option value="3">3x Turbo Parallel</option>
                  <option value="4">4x Max Parallel</option>
                </select>
              </div>
            </label>
            <label id="agNewCustomChWrap" class="hidden">Custom Target Chapters (0 = Auto)
              <input type="number" id="agNewChapters" min="0" max="120" value="0" />
            </label>
            <label id="agNewCustomUnitsWrap" class="hidden">Custom Units per Chapter (Optional Cap)
              <input type="number" id="agNewUnits" min="1" max="150" value="10" />
            </label>
            <label id="agNewDirectModeWrap" class="hidden col-span-2">Book Content Mode
              <select id="agNewDirectMode">
                <option value="chapter_body">Full Formatted Chapter Bodies (EN / NE / HI Prose)</option>
                <option value="fill_missing">Structured Reading Blocks (reading_blocks)</option>
              </select>
            </label>
          </div>

          <div class="muted" id="agNewAutoHint" style="font-size:12px;padding:7px 10px;border-radius:var(--radius-sm);background:var(--ai-soft);border:1px solid var(--ai-border)">
            <strong>Auto Scripture Structure:</strong> AI automatically detects each chapter's true traditional verse count (for example, Ch 1 = 47, Ch 2 = 72) and generates all verses chapter-by-chapter in parallel batches of 5.
          </div>

          <div class="agent-stage-checks">
            <label class="check-inline"><input type="checkbox" id="agNewPrelim" /> Include Preliminary (Maṅgalācaraṇa / Pūrvāṅga)</label>
            <label class="check-inline"><input type="checkbox" id="agNewConcl" /> Include Concluding (Phalaśruti)</label>
            <label class="check-inline"><input type="checkbox" id="agNewGenContent" checked /> Run Stage 3 (Generate Full Content Batches)</label>
            <label class="check-inline"><input type="checkbox" id="agNewAutoSave" checked /> Auto-Save Each Batch (Undo Safe)</label>
          </div>

          <label>Detailed Prompt / Scholarly Guidance (Optional)
            <textarea id="agNewInst" rows="3" placeholder="Optional tradition, commentary voice, chapter breakdown guidance, or specific focus across EN, NE, HI..."></textarea>
          </label>

          <div style="display:flex;justify-content:flex-end;gap:8px">
            <button type="button" class="btn btn-sm btn-ai solid" id="btnLaunchFullScripture">${ico('sparkles', 13)} Launch Full Scripture Pipeline</button>
          </div>
        </div>
      `;
    } else if (agentState.mode === 'existing_scripture') {
      formHtml = `
        <div class="card" style="margin:0;display:flex;flex-direction:column;gap:12px">
          <div class="editor-header" style="margin-bottom:0;padding-bottom:8px">
            <div>
              <h3 style="margin:0;font-size:14.5px">Existing Scripture Batch Pipeline</h3>
              <div class="muted" style="font-size:12px">Select any existing scripture to populate chapters, verses/blocks/prose, Padaccheda word-by-word, and EN/NE/HI translations in parallel batches.</div>
            </div>
          </div>

          <div class="form-grid">
            <label class="col-span-2">Target Scripture
              <select id="agExSc">
                ${allSc.map(s => `<option value="${esc(s.id)}" ${s.id === activeScId ? 'selected' : ''}>${esc(s.titleEnglish)} (${esc(s.categoryTitle)} · ${s.contentEngine || 'SHLOKA_STUDY'} · ${s.totalChapters || 0} Ch · ${s.totalUnits ?? s.totalVerses ?? 0} Units)</option>`).join('')}
              </select>
            </label>
            <label>Chapter Scope
              <select id="agExScope">
                <option value="all">All Chapters</option>
                <option value="empty">Empty Chapters Only (0 Units)</option>
                <option value="custom">Specific Chapter Numbers (e.g. 1,2 or 1-5)</option>
              </select>
            </label>
            <label id="agExCustomChWrap" class="hidden">Chapter Numbers
              <input type="text" id="agExCustomCh" placeholder="e.g. 1, 2, 3 or 1-6" />
            </label>
            <label>Content Generation Mode
              <select id="agExContentMode">
                <option value="fill_missing">Fill Missing Only (Preserve Existing)</option>
                <option value="overwrite">Generate &amp; Overwrite All</option>
                <option value="chapter_body">Book Chapter Bodies (Master + Faithful EN/NE/HI Translations)</option>
                <option value="translate_chapter_body">Align / Re-Translate Chapter Bodies (Match Master Lang → EN/NE/HI)</option>
                <option value="overwrite_chapter_body">Regenerate Fresh Book Chapter Bodies + Sync EN/NE/HI</option>
              </select>
            </label>
            <label>Per-Chapter Verse / Unit Sizing
              <select id="agExUnitsMode">
                <option value="auto" selected>Auto — Authentic Per-Chapter Counts (Recommended)</option>
                <option value="fixed">Fixed Count Per Chapter Override</option>
              </select>
            </label>
            <label id="agExFixedUnitsWrap" class="hidden">Fixed Units Per Chapter
              <input type="number" id="agExUnits" min="1" max="300" value="12" />
            </label>
            <label>Batch Size (per AI request)
              <input type="number" id="agExBatchSize" min="1" max="10" value="5" />
            </label>
            <label>Parallel AI Workers
              <select id="agExConcurrency">
                <option value="1">1x — Safe Sequential</option>
                <option value="2" selected>2x — Fast Parallel (Recommended)</option>
                <option value="3">3x — Turbo Parallel</option>
                <option value="4">4x — Max Parallel</option>
              </select>
            </label>
          </div>

          <div>
            <div class="muted" style="font-size:11px;font-weight:700;text-transform:uppercase;margin-bottom:6px">Pipeline Stages to Execute (In Order)</div>
            <div class="agent-stage-checks">
              <label class="check-inline"><input type="checkbox" id="agExStMeta" /> 1. Enrich EN/NE/HI Metadata</label>
              <label class="check-inline"><input type="checkbox" id="agExStOutlines" ${(activeSc?.totalChapters || 0) === 0 ? 'checked' : ''} /> 2. Generate Missing Outlines</label>
              <label class="check-inline"><input type="checkbox" id="agExStContent" checked /> 3. Generate / Fill All Verses or Blocks</label>
              <label class="check-inline"><input type="checkbox" id="agExStWords" /> 4. Padaccheda Word-by-Word</label>
              <label class="check-inline"><input type="checkbox" id="agExStTranslate" /> 5. Translate Missing NE / HI</label>
            </div>
          </div>

          <label>Custom Agent Instruction (Optional)
            <textarea id="agExInst" rows="3" placeholder="e.g. Ensure authentic Advaita commentary in Nepali &amp; Hindi, resolve all Sanskrit sandhi cleanly in Padaccheda..."></textarea>
          </label>

          <div style="display:flex;justify-content:flex-end;gap:8px">
            <button type="button" class="btn btn-sm btn-ai solid" id="btnLaunchExistingPipeline">${ico('sparkles', 13)} Launch Staged Batch Pipeline</button>
          </div>
        </div>
      `;
    } else if (agentState.mode === 'source_import') {
      const isKnowledgeTarget = ['dictionary', 'concepts', 'faqs', 'canon', 'calendar_events'].includes(sd.targetType);
      const isNewSc = !isKnowledgeTarget && sd.scriptureId === '__new__';
      formHtml = `
        <div class="card" style="margin:0;display:flex;flex-direction:column;gap:12px">
          <div class="editor-header" style="margin-bottom:0;padding-bottom:8px">
            <div>
              <h3 style="margin:0;font-size:14.5px">From Source / .txt File Batch Generator</h3>
              <div class="muted" style="font-size:12px">Upload <code>.txt</code> / <code>.md</code> files or paste authentic Sanskrit shlokas, whole books, Kathās, or word lists — AI preserves every source line verbatim and generates IAST, Padaccheda, and EN/NE/HI batches in parallel.</div>
            </div>
            <label class="btn btn-sm btn-primary" style="cursor:pointer;flex-direction:row;gap:6px">
              ${ico('upload', 13)} Upload .txt / .md File
              <input type="file" id="agSrcFile" accept=".txt,.md,.text" class="hidden" />
            </label>
          </div>

          <div class="form-grid">
            <label>Target Content Type
              <select id="agSrcTarget">
                <option value="auto" ${sd.targetType === 'auto' ? 'selected' : ''}>Auto-Detect From Scripture</option>
                <option value="verses" ${sd.targetType === 'verses' ? 'selected' : ''}>Sanskrit Verses / Shlokas</option>
                <option value="chapter_body" ${sd.targetType === 'chapter_body' ? 'selected' : ''}>Book Chapter Body (Prose + Tags)</option>
                <option value="reading_blocks" ${sd.targetType === 'reading_blocks' ? 'selected' : ''}>Structured Reading Blocks</option>
                <option value="vidhi_steps" ${sd.targetType === 'vidhi_steps' ? 'selected' : ''}>Ritual Vidhi Steps</option>
                <option value="dictionary" ${sd.targetType === 'dictionary' ? 'selected' : ''}>Dictionary Terms</option>
                <option value="concepts" ${sd.targetType === 'concepts' ? 'selected' : ''}>Vedanta Concepts</option>
                <option value="faqs" ${sd.targetType === 'faqs' ? 'selected' : ''}>Acharya FAQs</option>
                <option value="canon" ${sd.targetType === 'canon' ? 'selected' : ''}>108 Canon</option>
                <option value="calendar_events" ${sd.targetType === 'calendar_events' ? 'selected' : ''}>Calendar Events</option>
              </select>
            </label>
            <label>Import Mode
              <select id="agSrcUpdateMode">
                <option value="preserve_upsert" ${sd.updateMode === 'preserve_upsert' ? 'selected' : ''}>Preserve Verbatim &amp; Upsert</option>
                <option value="update_existing_only" ${sd.updateMode === 'update_existing_only' ? 'selected' : ''}>Update Existing Only</option>
                <option value="translate_or_clean" ${sd.updateMode === 'translate_or_clean' ? 'selected' : ''}>Translate Selected Languages Only</option>
              </select>
            </label>
          </div>

          <div id="agSrcScriptureSection" class="${isKnowledgeTarget ? 'hidden' : ''}">
            <div class="form-grid">
              <label class="col-span-2">Target Scripture
                <select id="agSrcScripture">
                  <option value="__new__" ${sd.scriptureId === '__new__' ? 'selected' : ''}>+ Create New Scripture from This Source File</option>
                  ${allSc.map(s => `<option value="${esc(s.id)}" ${s.id === sd.scriptureId ? 'selected' : ''}>${esc(s.titleEnglish)} (${esc(s.categoryTitle)} · ${s.contentEngine || 'SHLOKA_STUDY'})</option>`).join('')}
                </select>
              </label>
              <label class="${isNewSc ? '' : 'hidden'}" id="agSrcNewNameWrap">New Scripture Name *
                <input type="text" id="agSrcNewName" value="${esc(sd.newScriptureName)}" placeholder="Enter new scripture or book title..." />
              </label>
              <label class="${isNewSc ? '' : 'hidden'}" id="agSrcNewCatWrap">Category
                <select id="agSrcNewCat">
                  ${categories.map(c => `<option value="${esc(c.code)}" ${c.code === sd.category ? 'selected' : ''}>${esc(c.titleEnglish)}</option>`).join('')}
                </select>
              </label>
              <label>Chapter Handling
                <select id="agSrcChapterMode">
                  <option value="auto_split" ${sd.chapterMode === 'auto_split' ? 'selected' : ''}>Auto-Split Multi-Chapter File (Chapter / अध्याय markers)</option>
                  <option value="single" ${sd.chapterMode === 'single' ? 'selected' : ''}>Import Into Specific Single Chapter</option>
                </select>
              </label>
              <div class="${sd.chapterMode === 'single' ? '' : 'hidden'}" id="agSrcSingleChWrap" style="display:grid;grid-template-columns:1fr 1fr;gap:8px">
                <label>Chapter #
                  <input type="number" id="agSrcChapterNum" min="1" value="${sd.chapterNumber}" />
                </label>
                <label>Start Unit #
                  <input type="number" id="agSrcStartNum" min="1" value="${sd.startVerseNumber}" />
                </label>
              </div>
            </div>
          </div>

          <div style="display:flex;align-items:center;justify-content:space-between;gap:10px;flex-wrap:wrap;padding:8px 10px;border-radius:var(--radius-md);background:var(--surface-2);border:1px solid var(--border)">
            <div class="ai-lang-checks" style="margin:0">
              <span class="muted" style="font-size:11px;font-weight:700">Languages:</span>
              ${['en', 'ne', 'hi', 'sa'].map(l => `<label class="ai-lang-pill"><input type="checkbox" class="ag-src-lang" value="${l}" ${sd.languages.includes(l) ? 'checked' : ''} /> ${l.toUpperCase()}</label>`).join('')}
            </div>
            <div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap">
              <label style="display:inline-flex;align-items:center;gap:5px;font-size:12px">Batch:
                <input type="number" id="agSrcBatchSize" min="1" max="10" value="${sd.batchSize}" style="width:56px;padding:3px 6px" />
              </label>
              <label style="display:inline-flex;align-items:center;gap:5px;font-size:12px">Workers:
                <select id="agSrcConcurrency" style="width:auto;padding:3px 6px;font-size:12px">
                  <option value="1" ${sd.concurrency === 1 ? 'selected' : ''}>1x</option>
                  <option value="2" ${sd.concurrency === 2 ? 'selected' : ''}>2x Parallel</option>
                  <option value="3" ${sd.concurrency === 3 ? 'selected' : ''}>3x Parallel</option>
                  <option value="4" ${sd.concurrency === 4 ? 'selected' : ''}>4x Parallel</option>
                </select>
              </label>
            </div>
          </div>

          <div>
            <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:4px">
              <span style="font-size:12px;font-weight:600">Source Content ${sd.fileName ? `<span class="pill pill-ok">${esc(sd.fileName)}</span>` : ''}</span>
              <span class="muted" id="agSrcStats" style="font-size:11.5px">${esc(summarizeSourceText(sd.sourceText))}</span>
            </div>
            <textarea id="agSrcText" rows="9" class="devanagari" placeholder="Upload a .txt/.md scripture file above or paste shlokas / chapters here (separate shlokas/blocks by blank lines or Chapter headings like 'Chapter 1', 'अध्याय १')...">${esc(sd.sourceText)}</textarea>
          </div>

          <label>Extra Processing Instruction (Optional)
            <input type="text" id="agSrcInst" value="${esc(sd.instruction)}" placeholder="e.g. Preserve original Nepali/Sanskrit lines verbatim, generate Padaccheda for every verse, fill missing Hindi meanings..." />
          </label>

          <div style="display:flex;justify-content:flex-end;gap:8px">
            ${sd.sourceText ? `<button type="button" class="btn btn-sm" id="btnClearSrcText">Clear Text</button>` : ''}
            <button type="button" class="btn btn-sm btn-ai solid" id="btnLaunchSourceBatch">${ico('sparkles', 13)} Run Source Batch Import</button>
          </div>
        </div>
      `;
    } else if (agentState.mode === 'collection_bulk') {
      formHtml = `
        <div class="card" style="margin:0;display:flex;flex-direction:column;gap:12px">
          <div class="editor-header" style="margin-bottom:0;padding-bottom:8px">
            <div>
              <h3 style="margin:0;font-size:14.5px">Knowledge Base &amp; Calendar Parallel Bulk Agent</h3>
              <div class="muted" style="font-size:12px">Batch-author or translate Dictionary, Vedanta Concepts, FAQs, 108 Canon, and Sacred Calendar Events with automatic deduplication &amp; backups.</div>
            </div>
          </div>

          <div class="form-grid">
            <label>Target Collection
              <select id="agColName">
                <option value="dictionary">Sanskrit Dictionary (Vocabulary)</option>
                <option value="concepts">Vedanta Concepts</option>
                <option value="faqs">Acharya FAQs</option>
                <option value="canon">108 Upanishad Canon</option>
                <option value="calendar_events">Sacred Calendar Events</option>
              </select>
            </label>
            <label>Bulk Operation
              <select id="agColAction">
                <option value="bulk_generate_collection">Generate New Multilingual Entries</option>
                <option value="bulk_translate_collection">Translate Missing Nepali / Hindi</option>
                <option value="bulk_update_collection">Enrich &amp; Update Existing Entries</option>
              </select>
            </label>
            <label id="agColCountWrap">How Many New Entries
              <input type="number" id="agColCount" min="1" max="150" value="20" />
            </label>
            <label id="agColMissingWrap" class="hidden">Missing Language Target
              <select id="agColMissing">
                <option value="ne">Missing Nepali (NE)</option>
                <option value="hi">Missing Hindi (HI)</option>
                <option value="all">All Existing Items</option>
              </select>
            </label>
            <label>Batch Size
              <input type="number" id="agColBatch" min="2" max="10" value="8" />
            </label>
            <label>Parallel AI Workers
              <select id="agColConcurrency">
                <option value="1">1x — Safe Sequential</option>
                <option value="2" selected>2x — Fast Parallel</option>
                <option value="3">3x — Turbo Parallel</option>
              </select>
            </label>
          </div>

          <label>Topic / Focus Instruction
            <textarea id="agColInst" rows="3" placeholder="e.g. Key Advaita meditation &amp; mind vocabulary from Vivekacudamani, or Nepal/India Ekadashi &amp; Jayanti occasions..."></textarea>
          </label>

          <div style="display:flex;justify-content:flex-end;gap:8px">
            <button type="button" class="btn btn-sm btn-ai solid" id="btnLaunchColBulk">${ico('sparkles', 13)} Launch Bulk Collection Job</button>
          </div>
        </div>
      `;
    }

    el.innerHTML = `
      <div class="dash-wrap">
        <div class="dash-hero">
          <div>
            <div class="editor-breadcrumb">AtmaDeepa AI Agent · Autonomous Multi-Stage &amp; Parallel Batch Engine</div>
            <h1 class="dash-hero-title">AI Agent Studio</h1>
            <p class="dash-hero-sub">
              Provider: <strong>${esc(aiStatus.providerLabel || aiStatus.provider || 'Gemini')}</strong> ·
              Model: <code class="mono">${esc(aiStatus.model || 'auto')}</code> ·
              ${runningCount ? `<span style="color:var(--ai);font-weight:700">${runningCount} Active Pipeline(s)</span>` : '<span>Ready for Batch Missions</span>'}
            </p>
          </div>
          <div style="display:flex;gap:7px;flex-wrap:wrap">
            <button type="button" class="btn btn-sm btn-ai" id="btnAgentHeroPrompts">${ico('code', 13)} Agent Prompts</button>
            <button type="button" class="btn btn-sm" id="btnAgentHeroSettings">${ico('settings', 13)} AI Settings</button>
            <button type="button" class="btn btn-sm" id="btnAgentHeroRefresh">${ico('refresh', 13)} Refresh</button>
          </div>
        </div>

        <div class="agent-tabs">
          <button type="button" class="agent-tab-btn ${agentState.mode === 'mission' ? 'active' : ''}" data-ag-tab="mission">${ico('sparkles', 13)} Prompt Mission</button>
          <button type="button" class="agent-tab-btn ${agentState.mode === 'new_scripture' ? 'active' : ''}" data-ag-tab="new_scripture">${ico('book', 13)} Full New Scripture</button>
          <button type="button" class="agent-tab-btn ${agentState.mode === 'existing_scripture' ? 'active' : ''}" data-ag-tab="existing_scripture">${ico('layers', 13)} Existing Scripture Batch</button>
          <button type="button" class="agent-tab-btn ${agentState.mode === 'source_import' ? 'active' : ''}" data-ag-tab="source_import">${ico('file-text', 13)} From Source / .txt</button>
          <button type="button" class="agent-tab-btn ${agentState.mode === 'collection_bulk' ? 'active' : ''}" data-ag-tab="collection_bulk">${ico('database', 13)} Knowledge &amp; Calendar</button>
          <button type="button" class="agent-tab-btn ${agentState.mode === 'queue' ? 'active' : ''}" data-ag-tab="queue">${ico('workflow', 13)} Batch Manager (${agentState.jobs.length})</button>
        </div>

        ${formHtml}

        <div>
          <div class="editor-header" style="margin-bottom:8px;padding-bottom:4px;border-bottom:none">
            <h3 style="margin:0;font-size:14px">Live Batch Manager ${agentState.jobs.length ? `(${agentState.jobs.length} Job${agentState.jobs.length === 1 ? '' : 's'})` : ''}</h3>
            <span class="muted" style="font-size:12px">Auto-saves every batch with Undo snapshot · Pause, Stop &amp; Retry anytime</span>
          </div>
          <div id="agentLiveBatchPanel"></div>
        </div>
      </div>
    `;

    renderLiveBatchManagerPanel(ctx);
    ensureAgentPolling(ctx);

    $('btnAgentHeroPrompts').onclick = () => ctx.openAiPromptsModal?.();
    $('btnAgentHeroSettings').onclick = () => ctx.openSettingsModal?.();
    $('btnAgentHeroRefresh').onclick = () => renderAiAgentStudio(ctx);
    el.querySelectorAll('[data-ag-tab]').forEach(btn => {
      btn.onclick = () => { agentState.mode = btn.dataset.agTab; renderAiAgentStudio(ctx); };
    });

    // ---- Bind Mode 1: Mission Planner ----
    const runPlanMission = async () => {
      const promptText = $('agentMissionInput')?.value.trim() || agentState.missionPrompt.trim();
      if (!promptText) return ctx.toast('Enter a mission prompt first.', 'err');
      agentState.missionPrompt = promptText;
      agentState.planning = true;
      agentState.planStopped = false;
      agentState.lastPlan = null;
      const ctrl = new AbortController();
      agentState.planAbortCtrl = ctrl;
      const wrap = $('agentPlanPreviewWrap');
      if (wrap) wrap.innerHTML = renderPlanPreviewHtml(null, ctx);
      $('btnAgentStopPlan')?.addEventListener('click', () => ctrl.abort());
      try {
        const plan = await ctx.api('/api/ai/agent/plan', {
          method: 'POST',
          signal: ctrl.signal,
          activityLabel: 'AI Agent planning staged batches...',
          body: JSON.stringify({ prompt: promptText, selection: ctx.state.selection || {} }),
        });
        agentState.planning = false;
        agentState.planAbortCtrl = null;
        agentState.lastPlan = plan;
        if (wrap) wrap.innerHTML = renderPlanPreviewHtml(plan, ctx);
        bindPlanButtons();
      } catch (err) {
        agentState.planning = false;
        agentState.planAbortCtrl = null;
        if (err?.isAbort) {
          agentState.planStopped = true;
          if (wrap) wrap.innerHTML = renderPlanPreviewHtml(null, ctx);
          $('btnAgentRetryPlan')?.addEventListener('click', runPlanMission);
          ctx.toast('Mission planning stopped.');
        } else {
          if (wrap) wrap.innerHTML = `<div class="ai-accuracy-note" style="background:var(--danger-soft);color:var(--danger)">${esc(err.message)}</div>`;
        }
      }
    };

    const bindPlanButtons = () => {
      const plan = agentState.lastPlan;
      if (!plan) return;
      $('btnAgentEditPlanInForm')?.addEventListener('click', () => {
        if (plan.missionType === 'full_scripture') agentState.mode = 'new_scripture';
        else if (plan.missionType === 'scripture_complete') {
          agentState.selectedScriptureId = plan.scriptureId || agentState.selectedScriptureId;
          agentState.mode = 'existing_scripture';
        } else if (plan.missionType === 'collection_batch') {
          agentState.mode = 'collection_bulk';
        }
        renderAiAgentStudio(ctx);
      });
      $('btnAgentExecutePlan')?.addEventListener('click', async () => {
        const conc = Number($('agentPlanConcurrency')?.value) || plan.recommendedConcurrency || 2;
        if (plan.missionType === 'direct_prompt') {
          ctx.setAiPromptAndFocus(plan.instruction || agentState.missionPrompt);
          ctx.runDrawerPromptNow?.();
          return;
        }
        try {
          const job = await ctx.api('/api/ai/agent/run', {
            method: 'POST',
            body: JSON.stringify({
              pipelineType: plan.missionType,
              scriptureName: plan.scriptureName,
              scriptureId: plan.scriptureId,
              category: plan.category,
              realm: plan.realm,
              contentEngine: plan.contentEngine,
              targetChapters: plan.targetChapters,
              unitsMode: 'auto',
              includePreliminary: plan.includePreliminary,
              includeConcluding: plan.includeConcluding,
              contentMode: plan.contentMode,
              chapterNumbers: plan.chapterNumbers,
              stages: plan.stages,
              collection: plan.collection,
              collectionAction: plan.collectionAction,
              collectionCount: plan.collectionCount,
              concurrency: conc,
              instruction: plan.instruction,
              autoApplyPerBatch: true,
            }),
          });
          agentState.selectedJobId = job.id;
          ctx.attachJobToDrawer?.(job.id);
          await fetchJobs(ctx);
          ensureAgentPolling(ctx);
          renderAgentSidebar(ctx);
          renderLiveBatchManagerPanel(ctx);
          ctx.toast(`Launched AI Agent pipeline: ${job.scriptureTitle}`, 'ok');
        } catch (err) { ctx.toast(err.message, 'err'); }
      });
    };

    if (agentState.mode === 'mission') {
      $('btnAgentOpenPrompts')?.addEventListener('click', () => ctx.openAiPromptsModal?.());
      el.querySelectorAll('[data-quick-mission]').forEach(chip => {
        chip.onclick = () => {
          agentState.missionPrompt = chip.dataset.quickMission;
          if ($('agentMissionInput')) $('agentMissionInput').value = agentState.missionPrompt;
          $('agentMissionInput')?.focus();
        };
      });
      $('agentMissionInput')?.addEventListener('input', e => { agentState.missionPrompt = e.target.value; });
      $('btnAgentPlanMission')?.addEventListener('click', runPlanMission);
      $('btnAgentRunDirect')?.addEventListener('click', () => {
        const p = $('agentMissionInput')?.value.trim();
        if (!p) return ctx.toast('Enter a prompt first.', 'err');
        ctx.setAiPromptAndFocus(p);
        ctx.runDrawerPromptNow?.();
      });
      bindPlanButtons();
      if (opts.autoPlan && agentState.missionPrompt.trim()) {
        runPlanMission();
      }
    }

    // ---- Bind Mode 2: Build Full Scripture ----
    if (agentState.mode === 'new_scripture') {
      const syncNewUi = () => {
        const eng = $('agNewEngine')?.value;
        const sizeMode = $('agNewSizeMode')?.value || 'auto';
        $('agNewDirectModeWrap')?.classList.toggle('hidden', eng !== 'DIRECT_READING');
        $('agNewCustomChWrap')?.classList.toggle('hidden', sizeMode !== 'custom');
        $('agNewCustomUnitsWrap')?.classList.toggle('hidden', sizeMode !== 'custom');
        $('agNewAutoHint')?.classList.toggle('hidden', sizeMode !== 'auto');
      };
      $('agNewEngine')?.addEventListener('change', syncNewUi);
      $('agNewSizeMode')?.addEventListener('change', syncNewUi);
      syncNewUi();

      $('btnLaunchFullScripture').onclick = async () => {
        const name = $('agNewName')?.value.trim();
        if (!name) return ctx.toast('Enter a scripture or book name first.', 'err');
        const catCode = $('agNewCat')?.value || 'PRAKARANA_GRANTHAS';
        const catObj = categories.find(c => c.code === catCode);
        const eng = $('agNewEngine')?.value || 'SHLOKA_STUDY';
        const sizeMode = $('agNewSizeMode')?.value || 'auto';
        try {
          const job = await ctx.api('/api/ai/agent/run', {
            method: 'POST',
            body: JSON.stringify({
              pipelineType: 'full_scripture',
              scriptureName: name,
              scriptureId: $('agNewId')?.value.trim() || '',
              category: catCode,
              realm: catObj?.realm || 'SACRED_HERITAGE',
              contentEngine: eng,
              targetChapters: sizeMode === 'custom' ? (Number($('agNewChapters')?.value) || 0) : 0,
              unitsMode: sizeMode === 'custom' ? 'fixed' : 'auto',
              unitsPerChapter: sizeMode === 'custom' ? (Number($('agNewUnits')?.value) || 10) : 0,
              contentMode: eng === 'DIRECT_READING' ? ($('agNewDirectMode')?.value || 'chapter_body') : 'fill_missing',
              batchSize: Number($('agNewBatchSize')?.value) || 5,
              concurrency: Number($('agNewConcurrency')?.value) || 2,
              includePreliminary: Boolean($('agNewPrelim')?.checked),
              includeConcluding: Boolean($('agNewConcl')?.checked),
              stages: { metadata: true, outlines: true, content: Boolean($('agNewGenContent')?.checked) },
              autoApplyPerBatch: Boolean($('agNewAutoSave')?.checked),
              instruction: $('agNewInst')?.value.trim() || '',
            }),
          });
          agentState.selectedJobId = job.id;
          ctx.attachJobToDrawer?.(job.id);
          await fetchJobs(ctx);
          ensureAgentPolling(ctx);
          renderAgentSidebar(ctx);
          renderLiveBatchManagerPanel(ctx);
          ctx.toast(`Full Scripture pipeline started for "${name}"!`, 'ok');
        } catch (err) { ctx.toast(err.message, 'err'); }
      };
    }

    // ---- Bind Mode 3: Existing Scripture Batch ----
    if (agentState.mode === 'existing_scripture') {
      $('agExSc')?.addEventListener('change', e => { agentState.selectedScriptureId = e.target.value; });
      $('agExScope')?.addEventListener('change', e => {
        $('agExCustomChWrap')?.classList.toggle('hidden', e.target.value !== 'custom');
      });
      $('agExUnitsMode')?.addEventListener('change', e => {
        $('agExFixedUnitsWrap')?.classList.toggle('hidden', e.target.value !== 'fixed');
      });
      $('btnLaunchExistingPipeline').onclick = async () => {
        const scId = $('agExSc')?.value;
        if (!scId) return ctx.toast('Select a scripture first.', 'err');
        const scope = $('agExScope')?.value || 'all';
        const customCh = scope === 'custom' ? parseChapterRangeInput($('agExCustomCh')?.value) : [];
        if (scope === 'custom' && !customCh.length) {
          return ctx.toast('Enter valid chapter numbers (e.g. 1, 2 or 1-5).', 'err');
        }
        const unitsMode = $('agExUnitsMode')?.value || 'auto';
        try {
          const job = await ctx.api('/api/ai/agent/run', {
            method: 'POST',
            body: JSON.stringify({
              pipelineType: 'scripture_complete',
              scriptureId: scId,
              chapterScope: scope,
              chapterNumbers: customCh,
              contentMode: $('agExContentMode')?.value || 'fill_missing',
              unitsMode,
              unitsPerChapter: unitsMode === 'fixed' ? (Number($('agExUnits')?.value) || 12) : 0,
              batchSize: Number($('agExBatchSize')?.value) || 5,
              concurrency: Number($('agExConcurrency')?.value) || 2,
              stages: {
                metadata: Boolean($('agExStMeta')?.checked),
                outlines: Boolean($('agExStOutlines')?.checked),
                content: Boolean($('agExStContent')?.checked),
                wordBreakdown: Boolean($('agExStWords')?.checked),
                translateMissing: Boolean($('agExStTranslate')?.checked),
              },
              instruction: $('agExInst')?.value.trim() || '',
              autoApplyPerBatch: true,
            }),
          });
          agentState.selectedJobId = job.id;
          ctx.attachJobToDrawer?.(job.id);
          await fetchJobs(ctx);
          ensureAgentPolling(ctx);
          renderAgentSidebar(ctx);
          renderLiveBatchManagerPanel(ctx);
          ctx.toast(`AI Agent pipeline started for "${job.scriptureTitle}"!`, 'ok');
        } catch (err) { ctx.toast(err.message, 'err'); }
      };
    }

    // ---- Bind Mode 4: From Source / .txt File Batch Import ----
    if (agentState.mode === 'source_import') {
      const syncSourceUi = () => {
        const t = $('agSrcTarget')?.value || 'auto';
        const isKn = ['dictionary', 'concepts', 'faqs', 'canon', 'calendar_events'].includes(t);
        const scVal = $('agSrcScripture')?.value || '';
        const isNew = !isKn && scVal === '__new__';
        const chMode = $('agSrcChapterMode')?.value || 'auto_split';
        $('agSrcScriptureSection')?.classList.toggle('hidden', isKn);
        $('agSrcNewNameWrap')?.classList.toggle('hidden', !isNew);
        $('agSrcNewCatWrap')?.classList.toggle('hidden', !isNew);
        $('agSrcSingleChWrap')?.classList.toggle('hidden', chMode !== 'single');
      };
      $('agSrcTarget')?.addEventListener('change', e => { sd.targetType = e.target.value; syncSourceUi(); });
      $('agSrcUpdateMode')?.addEventListener('change', e => { sd.updateMode = e.target.value; });
      $('agSrcScripture')?.addEventListener('change', e => { sd.scriptureId = e.target.value; syncSourceUi(); });
      $('agSrcNewName')?.addEventListener('input', e => { sd.newScriptureName = e.target.value; });
      $('agSrcNewCat')?.addEventListener('change', e => { sd.category = e.target.value; });
      $('agSrcChapterMode')?.addEventListener('change', e => { sd.chapterMode = e.target.value; syncSourceUi(); });
      $('agSrcChapterNum')?.addEventListener('change', e => { sd.chapterNumber = Number(e.target.value) || 1; });
      $('agSrcStartNum')?.addEventListener('change', e => { sd.startVerseNumber = Number(e.target.value) || 1; });
      $('agSrcBatchSize')?.addEventListener('change', e => { sd.batchSize = Number(e.target.value) || 5; });
      $('agSrcConcurrency')?.addEventListener('change', e => { sd.concurrency = Number(e.target.value) || 2; });
      $('agSrcInst')?.addEventListener('input', e => { sd.instruction = e.target.value; });
      el.querySelectorAll('.ag-src-lang').forEach(cb => {
        cb.addEventListener('change', () => {
          sd.languages = Array.from(el.querySelectorAll('.ag-src-lang:checked')).map(c => c.value);
        });
      });

      $('agSrcFile')?.addEventListener('change', async e => {
        const f = e.target.files?.[0];
        if (!f) return;
        const txt = await f.text();
        sd.fileName = f.name;
        sd.sourceText = txt;
        if (!sd.newScriptureName) sd.newScriptureName = f.name.replace(/\.[^.]+$/, '').replace(/[_-]+/g, ' ');
        renderAiAgentStudio(ctx);
        ctx.toast(`Loaded ${f.name} (${txt.length.toLocaleString()} chars)`, 'ok');
      });

      $('agSrcText')?.addEventListener('input', e => {
        sd.sourceText = e.target.value;
        if ($('agSrcStats')) $('agSrcStats').textContent = summarizeSourceText(sd.sourceText);
      });

      $('btnClearSrcText')?.addEventListener('click', () => {
        sd.sourceText = '';
        sd.fileName = '';
        renderAiAgentStudio(ctx);
      });

      $('btnLaunchSourceBatch')?.addEventListener('click', async () => {
        const text = $('agSrcText')?.value.trim() || sd.sourceText.trim();
        if (!text) return ctx.toast('Upload a .txt/.md file or paste source text first.', 'err');
        const targetType = $('agSrcTarget')?.value || 'auto';
        const scriptureId = $('agSrcScripture')?.value || '';
        const newScriptureName = $('agSrcNewName')?.value.trim() || '';
        const catCode = $('agSrcNewCat')?.value || sd.category;
        const catObj = categories.find(c => c.code === catCode);
        const langs = Array.from(el.querySelectorAll('.ag-src-lang:checked')).map(c => c.value);
        try {
          const job = await ctx.api('/api/ai/agent/run', {
            method: 'POST',
            body: JSON.stringify({
              pipelineType: 'source_import',
              targetType,
              updateMode: $('agSrcUpdateMode')?.value || 'preserve_upsert',
              scriptureId,
              scriptureName: newScriptureName,
              category: catCode,
              realm: catObj?.realm || 'SACRED_HERITAGE',
              chapterMode: $('agSrcChapterMode')?.value || 'auto_split',
              chapterNumber: Number($('agSrcChapterNum')?.value) || 1,
              startVerseNumber: Number($('agSrcStartNum')?.value) || 1,
              sourceText: text,
              instruction: $('agSrcInst')?.value.trim() || '',
              languages: langs.length ? langs : ['en', 'ne', 'hi', 'sa'],
              batchSize: Number($('agSrcBatchSize')?.value) || 5,
              concurrency: Number($('agSrcConcurrency')?.value) || 2,
              autoApplyPerBatch: true,
            }),
          });
          agentState.selectedJobId = job.id;
          ctx.attachJobToDrawer?.(job.id);
          await fetchJobs(ctx);
          ensureAgentPolling(ctx);
          renderAgentSidebar(ctx);
          renderLiveBatchManagerPanel(ctx);
          ctx.toast(`Source batch import started (${job.scriptureTitle})!`, 'ok');
        } catch (err) { ctx.toast(err.message, 'err'); }
      });
    }

    // ---- Bind Mode 5: Knowledge & Calendar Bulk ----
    if (agentState.mode === 'collection_bulk') {
      const syncColUi = () => {
        const act = $('agColAction')?.value;
        $('agColCountWrap')?.classList.toggle('hidden', act !== 'bulk_generate_collection');
        $('agColMissingWrap')?.classList.toggle('hidden', act !== 'bulk_translate_collection');
      };
      $('agColAction')?.addEventListener('change', syncColUi);
      syncColUi();

      $('btnLaunchColBulk').onclick = async () => {
        try {
          const job = await ctx.api('/api/ai/agent/run', {
            method: 'POST',
            body: JSON.stringify({
              pipelineType: 'collection_batch',
              collection: $('agColName')?.value || 'dictionary',
              collectionAction: $('agColAction')?.value || 'bulk_generate_collection',
              collectionCount: Number($('agColCount')?.value) || 20,
              missingLang: $('agColMissing')?.value || 'ne',
              batchSize: Number($('agColBatch')?.value) || 8,
              concurrency: Number($('agColConcurrency')?.value) || 2,
              instruction: $('agColInst')?.value.trim() || '',
              autoApplyPerBatch: true,
            }),
          });
          agentState.selectedJobId = job.id;
          ctx.attachJobToDrawer?.(job.id);
          await fetchJobs(ctx);
          ensureAgentPolling(ctx);
          renderAgentSidebar(ctx);
          renderLiveBatchManagerPanel(ctx);
          ctx.toast(`Bulk job started for ${job.scriptureTitle}!`, 'ok');
        } catch (err) { ctx.toast(err.message, 'err'); }
      };
    }
  }

  global.AtmaAiAgentStudio = {
    renderAiAgentStudio,
    renderAgentSidebar,
    stopAgentPolling,
    state: agentState,
  };
})(window);
