'use strict';
async function runCorpusAudit() {
  const button = document.getElementById('runAuditButton');
  button.disabled = true; button.textContent = 'Checking your library…';
  try {
    const report = await (await fetch('/api/audit')).json();
    const errors = report.errors || [], warnings = report.warnings || [];
    const count = Object.values(report.counts || {}).reduce((sum,n) => sum + n,0);
    document.getElementById('auditSummary').innerHTML = `<div class="panel audit-stat"><strong>${count.toLocaleString()}</strong><p>Records checked</p></div><div class="panel audit-stat errors"><strong>${errors.length.toLocaleString()}</strong><p>Errors to resolve</p></div><div class="panel audit-stat warnings"><strong>${warnings.length.toLocaleString()}</strong><p>Completeness warnings</p></div>`;
    const group = (title,items,open) => `<details class="panel audit-result-group" ${open ? 'open' : ''}><summary>${title} · ${items.length.toLocaleString()}</summary><ul>${items.map(item => `<li>${escapeHtml(item)}</li>`).join('')}</ul></details>`;
    document.getElementById('auditResults').innerHTML = `${errors.length ? group('Fix before publishing',errors,true) : '<div class="panel panel-header"><span>No structural errors found.</span><button class="text-button" onclick="switchTab(\'publisher\')">Go to publishing →</button></div>'}${warnings.length ? group('Review before publishing',warnings,false) : ''}`;
    document.getElementById('auditOutput').textContent = JSON.stringify(report,null,2);
    document.getElementById('auditRaw').hidden = false;
  } catch (error) { showNotification(error.message,'error'); }
  finally { button.disabled = false; button.innerHTML = `${icon('shield')} Run content audit`; }
}

async function restoreRelease() {
  const input = document.getElementById('restoreReleaseVersion'), version = input.value.trim();
  if (!/^(0|[1-9]\d{0,5})\.(0|[1-9]\d{0,5})\.(0|[1-9]\d{0,5})$/.test(version)) { showNotification('Enter an existing release version, such as 1.2.0.','error'); input.focus(); return; }
  if (!confirm(`Restore release ${version} for all readers? Draft content stays in the library.`)) return;
  const button = document.getElementById('restoreReleaseButton'); button.disabled = true;
  try {
    await fetch('/api/releases/rollback',{ method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({version}) });
    showNotification(`Active release restored to ${version}.`); await loadStats(); await loadPublisherInfo();
  } catch (error) { showNotification(error.message,'error'); }
  finally { button.disabled = false; }
}

function updateTranslationReview(verse) {
  const tools = document.getElementById('verseReviewTools'); tools.hidden = false;
  tools.innerHTML = `<div><strong>Translation review</strong><p class="form-hint">Saved translations need a publisher’s review before they are included in a release.</p><div class="review-actions">${['en','ne','hi'].map(locale => { const translation = verse.translations?.[locale], reviewed = translation?.reviewStatus === 'reviewed'; return `<button type="button" class="btn btn-secondary" onclick="reviewTranslation('${locale}')" ${reviewed || !translation?.meaning ? 'disabled' : ''}>${{en:'English',ne:'नेपाली',hi:'हिन्दी'}[locale]} · ${reviewed ? 'Reviewed' : translation?.meaning ? 'Mark reviewed' : 'No translation'}</button>`; }).join('')}</div></div>`;
  if (document.getElementById('operatorRole').textContent === 'Editor') tools.querySelectorAll('button').forEach(button => { button.disabled = true; button.title = 'A publisher or administrator must review translations.'; });
}
async function reviewTranslation(locale) {
  if (editorDirty) { showNotification('Save your changes before reviewing this translation.','error'); return; }
  const id = document.getElementById('fpvId').value;
  try {
    await fetch(`/api/reviews/verses/${encodeURIComponent(id)}`,{ method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({ locale,expectedRevision:recordRevisions.get(`verses/${id}`) ?? 0 }) });
    const verse = await (await fetch(`/api/verses/${encodeURIComponent(id)}`)).json();
    updateTranslationReview(verse); showNotification('Translation marked as reviewed.');
  } catch (error) { showNotification(error.message,'error'); }
}

document.addEventListener('DOMContentLoaded',() => {
  const form = document.getElementById('publishForm');
  const guidance = document.createElement('div'); guidance.className = 'publish-checklist';
  guidance.innerHTML = '<div><strong>Review → publish → sync</strong><p class="form-hint">Start with a content audit. Resolve errors and review completeness warnings. Publishing creates a versioned snapshot for the mobile app.</p><button type="button" class="text-button" onclick="switchTab(\'scripts\')">Check content health →</button></div>';
  form.prepend(guidance);
  const label = document.createElement('label'); label.className = 'publish-checklist';
  label.innerHTML = '<input type="checkbox" id="acknowledgeWarnings"><span>I have reviewed the content audit and accept its completeness warnings.</span>';
  form.insertBefore(label,form.querySelector('button[type="submit"]'));
  const tools = document.createElement('details'); tools.className = 'release-tools';
  tools.innerHTML = '<summary>Restore an earlier release</summary><p>Activate an existing published version for readers. Your draft library is preserved.</p><label for="restoreReleaseVersion">Published version</label><div class="release-tools-row"><input id="restoreReleaseVersion" class="form-control" placeholder="e.g. 1.0.0" aria-label="Version to restore"><button class="btn btn-secondary" type="button" id="restoreReleaseButton" disabled onclick="restoreRelease()">Restore release</button></div>';
  form.appendChild(tools);
});
