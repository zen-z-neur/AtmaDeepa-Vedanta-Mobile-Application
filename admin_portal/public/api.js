'use strict';
// The forms always send the revision that was loaded, never silently overwrite
// a newer edit. Raw records stay raw; HTML escaping happens only during rendering.
const recordRevisions = new Map();
const nativeFetch = window.fetch.bind(window);
window.fetch = async function(input, options = {}) {
  const url = new URL(input, window.location.origin);
  if (url.origin !== location.origin || !url.pathname.startsWith('/api/')) return nativeFetch(input, options);
  const method = (options.method || 'GET').toUpperCase();
  const parts = url.pathname.split('/').filter(Boolean);
  const content = ['scriptures', 'chapters', 'verses', 'dictionary', 'concepts', 'faqs', 'canon'].includes(parts[1]);
  const headers = new Headers(options.headers);
  headers.set('X-Requested-With', 'AtmaDeepaAdmin');
  let body = options.body;
  if (content && ['POST', 'DELETE'].includes(method)) {
    const data = body ? JSON.parse(body) : {};
    const id = data.id || decodeURIComponent(parts[2]);
    if (typeof assertLibraryWriteContext === 'function') assertLibraryWriteContext(parts[1],{...data,id},method);
    const identity = method === 'POST' ? document.querySelector('.fullpage-editor-pane.active input[id$="Id"], .fullpage-editor-pane.active #record-id') : null;
    data.expectedRevision = identity && !identity.readOnly ? 0 : recordRevisions.get(`${parts[1]}/${id}`) ?? 0;
    body = JSON.stringify(data);
    headers.set('Content-Type', 'application/json');
  }
  if (content && method === 'GET' && parts.length === 2) {
    // Follow server cursors so chapter/verse browsers never silently truncate.
    url.searchParams.delete('page');
    url.searchParams.set('limit', '500');
  }
  const isSave = content && method === 'POST';
  const saveButtons = isSave ? [...document.querySelectorAll('.fullpage-editor-pane.active button')].filter(button => button.type === 'submit' || /submitFullPage|requestSubmit/.test(button.getAttribute('onclick') || '')) : [];
  const previousDisabled = saveButtons.map(button => button.disabled);
  if (isSave) {
    if (savingRecord) throw new Error('A save is already in progress.');
    savingRecord = true;
    saveButtons.forEach(button => { button.disabled = true; });
    document.querySelector('.fullpage-editor-pane.active')?.setAttribute('aria-busy','true');
  }
  try {
  let response = await nativeFetch(url, { ...options, method, headers, body });
  if (response.status === 401) { location.assign('/login.html'); throw new Error('Sign in required.'); }
  if (!response.ok) {
    const error = await response.json().catch(() => ({}));
    throw new Error(error.error || `Request failed (${response.status}).`);
  }
  if (!content) return response;
  const data = await response.clone().json();
  if (method === 'GET') {
    let cursor = response.headers.get('X-Next-Cursor');
    if (Array.isArray(data)) {
      while (cursor) {
        if (data.length >= 15000) throw new Error('Too many records. Select a scripture/chapter filter.');
        url.searchParams.set('after', cursor);
        const next = await nativeFetch(url, { headers });
        if (!next.ok) throw new Error('Could not load the complete result. Reload this view.');
        data.push(...await next.json()); cursor = next.headers.get('X-Next-Cursor');
      }
    }
    for (const row of Array.isArray(data) ? data : [data]) {
      if (row.id) recordRevisions.set(`${parts[1]}/${row.id}`, row.revision || 0);
    }
    if (Array.isArray(data) && ['chapters', 'verses'].includes(parts[1])) {
      data.sort((a, b) => String(a.scriptureId).localeCompare(String(b.scriptureId)) || (a.chapterNumber || 0) - (b.chapterNumber || 0) || (a.verseNumber || 0) - (b.verseNumber || 0));
    }
    return new Response(JSON.stringify(data), { status: 200, headers: { 'Content-Type': 'application/json' } });
  }
  if (['POST','DELETE'].includes(method)) window.dispatchEvent(new Event('admin:mutation'));
  if (data.id && data.revision) recordRevisions.set(`${parts[1]}/${data.id}`, data.revision);
  return response;
  } finally {
    if (isSave) {
      savingRecord = false;
      saveButtons.forEach((button,index) => { button.disabled = previousDisabled[index]; });
      document.querySelector('.fullpage-editor-pane.active')?.removeAttribute('aria-busy');
    }
  }
};
function escapeHtml(value) {
  return String(value ?? '').replace(/[&<>"']/g, ch => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[ch]);
}
function displayRecord(row) {
  if (row.id && !/^[\p{L}\p{N}][\p{L}\p{M}\p{N}_-]{0,159}$/u.test(row.id)) throw new Error('Unsafe legacy ID. Run the corpus audit.');
  const numeric = new Set(['chapterNumber', 'verseNumber', 'totalChapters', 'totalVerses', 'verseCount', 'number', 'sortOrder']);
  function escape(value, key) {
    if (numeric.has(key)) return Number.isSafeInteger(value) ? value : 0;
    if (Array.isArray(value)) return value.map(v => escape(v));
    if (value && typeof value === 'object') return Object.fromEntries(Object.entries(value).map(([k, v]) => [k, escape(v, k)]));
    return typeof value === 'string' ? escapeHtml(value) : value;
  }
  return escape(row);
}
