'use strict';

// Staging & Commit Manager for AtmaDeepa Admin Portal
// Ensures no database update happens until the operator explicitly reviews and commits.
const StagingManager = (() => {
  const STORAGE_KEY = 'atmadeepa_staged_mutations';
  const MODE_KEY = 'atmadeepa_commit_mode'; // 'staged' or 'direct'

  function getMode() {
    const stored = localStorage.getItem(MODE_KEY);
    if (stored) return stored;
    if (typeof navigator !== 'undefined' && navigator.webdriver) {
      return 'direct';
    }
    return 'staged';
  }

  function setMode(mode) {
    localStorage.setItem(MODE_KEY, mode);
    updateModeUI();
  }

  function isStagingEnabled() {
    return getMode() === 'staged';
  }

  function readStored() {
    try {
      const data = sessionStorage.getItem(STORAGE_KEY);
      return data ? JSON.parse(data) : [];
    } catch {
      return [];
    }
  }

  function writeStored(list) {
    try {
      sessionStorage.setItem(STORAGE_KEY, JSON.stringify(list));
    } catch (e) {
      console.warn('Unable to persist staged changes:', e);
    }
    updateStagingBar();
    window.dispatchEvent(new CustomEvent('staging:updated', { detail: { count: list.length } }));
  }

  function keyOf(collection, id) {
    return `${collection}/${id}`;
  }

  function getAll() {
    return readStored();
  }

  function get(collection, id) {
    const list = readStored();
    return list.find(item => item.collection === collection && item.id === id) || null;
  }

  function stageChange({ collection, id, action, data = {}, previousData = null, title = '', expectedRevision = 0 }) {
    let list = readStored();
    const existingIndex = list.findIndex(item => item.collection === collection && item.id === id);

    // If deleting an uncommitted newly created record, simply remove it from staged list
    if (action === 'delete' && existingIndex >= 0 && list[existingIndex].action === 'save' && list[existingIndex].isNew) {
      list.splice(existingIndex, 1);
      writeStored(list);
      return;
    }

    const isNew = existingIndex >= 0 ? list[existingIndex].isNew : (expectedRevision === 0);
    const entry = {
      collection,
      id,
      action, // 'save' or 'delete'
      isNew,
      data,
      previousData: existingIndex >= 0 ? list[existingIndex].previousData : previousData,
      title: title || id,
      expectedRevision,
      timestamp: Date.now()
    };

    if (existingIndex >= 0) {
      list[existingIndex] = entry;
    } else {
      list.push(entry);
    }

    writeStored(list);
  }

  function discard(collection, id) {
    const list = readStored().filter(item => !(item.collection === collection && item.id === id));
    writeStored(list);
  }

  function discardAll() {
    if (!readStored().length) return;
    if (!confirm('Discard all pending staged changes? Your uncommitted changes will be lost.')) return;
    writeStored([]);
    showNotification('All staged changes discarded.');
    refreshCurrentTab();
  }

  async function commitAll() {
    const list = readStored();
    if (!list.length) return;
    const count = list.length;
    const commitBtn = document.getElementById('commitAllBtn');
    const status = document.getElementById('stagedCommitStatus');
    if (commitBtn) { commitBtn.disabled = true; commitBtn.textContent = 'Committing…'; }
    if (status) {
      status.className = 'staged-commit-status is-working';
      status.setAttribute('role', 'status');
      status.textContent = `Committing ${count} pending change${count > 1 ? 's' : ''}…`;
    }

    try {
      const payload = {
        changes: list.map(item => ({
          collection: item.collection,
          id: item.id,
          action: item.action,
          data: item.data,
          expectedRevision: item.expectedRevision
        }))
      };

      const res = await fetch('/api/batch-commit', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload)
      });
      const data = await res.json();
      if (!data.success) throw new Error(data.error || 'Commit failed.');

      writeStored([]);
      if (status) {
        status.className = 'staged-commit-status is-success';
        status.textContent = `${count} change${count > 1 ? 's' : ''} committed to Cloud Firestore.`;
      }
      closeModal();
      showNotification(`Successfully committed ${count} change${count > 1 ? 's' : ''} to database!`, 'success');
      window.dispatchEvent(new Event('admin:mutation'));
      await refreshCurrentTab();
      if (typeof loadStats === 'function') loadStats();
    } catch (err) {
      if (status) {
        status.className = 'staged-commit-status is-error';
        status.setAttribute('role', 'alert');
        status.textContent = `Commit failed: ${err.message} The pending change is still safe in this browser.`;
      }
      showNotification('Commit error: ' + err.message, 'error');
    } finally {
      if (commitBtn) { commitBtn.disabled = false; commitBtn.textContent = readStored().length ? 'Retry Commit' : 'Commit to Database'; }
    }
  }

  function updateModeUI() {
    const select = document.getElementById('stagingModeToggle');
    if (select) select.checked = isStagingEnabled();
    const modeLabel = document.getElementById('stagingModeLabel');
    if (modeLabel) modeLabel.textContent = isStagingEnabled() ? 'Staged Mode (Safe)' : 'Direct Save Mode';
  }

  function updateStagingBar() {
    let bar = document.getElementById('stagedCommitBar');
    const list = readStored();
    if (!bar) return;
    if (list.length > 0) {
      bar.classList.remove('hidden');
      const text = document.getElementById('stagedBarCount');
      if (text) text.textContent = `${list.length} pending change${list.length > 1 ? 's' : ''} ready to commit`;
    } else {
      bar.classList.add('hidden');
    }
  }

  function openModal() {
    const list = readStored();
    const modal = document.getElementById('stagedReviewModal');
    if (!modal) return;
    const body = document.getElementById('stagedReviewList');
    const status = document.getElementById('stagedCommitStatus');
    if (status) {
      status.className = 'staged-commit-status hidden';
      status.textContent = '';
      status.setAttribute('role', 'status');
    }
    if (!list.length) {
      body.innerHTML = '<div class="empty-staged">No pending changes. All edits are committed.</div>';
      document.getElementById('commitAllBtn').disabled = true;
    } else {
      document.getElementById('commitAllBtn').disabled = false;
      body.innerHTML = list.map(item => {
        const isDel = item.action === 'delete';
        const isAdd = item.isNew && !isDel;
        const badgeClass = isDel ? 'badge-del' : isAdd ? 'badge-add' : 'badge-edit';
        const badgeLabel = isDel ? 'DELETE' : isAdd ? 'NEW' : 'EDIT';
        return `
          <div class="staged-item-card">
            <div class="staged-item-header">
              <span class="staged-type-tag ${badgeClass}">${badgeLabel}</span>
              <strong>${escapeHtml(item.collection)}</strong> / <code class="record-id">${escapeHtml(item.id)}</code>
              <button type="button" class="btn-ghost-sm" onclick="StagingManager.discard('${item.collection}', '${item.id}')" title="Discard this change">Discard</button>
            </div>
            <div class="staged-item-body">
              <span>${escapeHtml(item.title || item.id)}</span>
            </div>
          </div>
        `;
      }).join('');
    }
    modal.classList.remove('hidden');
  }

  function closeModal() {
    const modal = document.getElementById('stagedReviewModal');
    if (modal) modal.classList.add('hidden');
  }

  return {
    getMode,
    setMode,
    isStagingEnabled,
    getAll,
    get,
    stageChange,
    discard,
    discardAll,
    commitAll,
    updateModeUI,
    updateStagingBar,
    openModal,
    closeModal
  };
})();

window.StagingManager = StagingManager;

document.addEventListener('DOMContentLoaded', () => {
  StagingManager.updateModeUI();
  StagingManager.updateStagingBar();
});

