'use strict';

// AppRouter for AtmaDeepa Admin Portal
// Enables industry-standard browser back & forward navigation, deep-linking, and URL-hash routing.
const AppRouter = (() => {
  let isNavigatingInternal = false;
  let previousHash = window.location.hash || '#dashboard';

  function currentRoute() {
    const raw = window.location.hash.replace(/^#\/?/, '') || 'dashboard';
    const parts = raw.split('/').filter(Boolean);
    return { raw, path: parts[0] || 'dashboard', params: parts.slice(1) };
  }

  function navigate(hash, replace = false) {
    if (!hash.startsWith('#')) hash = '#' + hash;
    if (window.location.hash === hash) return;
    isNavigatingInternal = hash; // track the exact hash we're setting internally
    if (replace) {
      window.location.replace(hash);
    } else {
      window.location.hash = hash;
    }
    previousHash = hash;
    setTimeout(() => { isNavigatingInternal = false; }, 50);
  }

  async function resolveRoute() {
    const { raw, path, params } = currentRoute();

    try {
      if (path === 'dashboard') {
        await switchTab('dashboard', { fromRouter: true });
      } else if (path === 'library') {
        if (!params.length) {
          await openLibrary(true);
        } else if (params[0] === 'category' && params[1]) {
          await navigateLibrary('category', params[1]);
        } else if (params[0] === 'scripture' && params[1]) {
          await navigateLibrary('scripture', params[1]);
        } else if (params[0] === 'chapter' && params[1]) {
          await navigateLibrary('chapter', params[1]);
        } else {
          await openLibrary(true);
        }
      } else if (path === 'database') {
        const col = params[0] || 'dictionary';
        await openCollection(col);
      } else if (path === 'editor') {
        const [collection, id] = params;
        const targetId = id === 'new' ? '' : (id || '');
        if (collection === 'verses') {
          await editLibraryRecord('verses', targetId);
        } else if (collection === 'scriptures') {
          await editLibraryRecord('scriptures', targetId);
        } else if (collection === 'chapters') {
          await editLibraryRecord('chapters', targetId);
        } else if (collection === 'dictionary') {
          openFullPageDictEditor(targetId);
        } else if (collection === 'faqs') {
          openFullPageFaqEditor(targetId);
        } else if (collection) {
          await openDatabaseRecord(targetId);
        }
      } else if (path === 'query' || path === 'query-builder') {
        await switchTab('query', { fromRouter: true });
      } else if (path === 'publisher') {
        await switchTab('publisher', { fromRouter: true });
      } else if (path === 'scripts' || path === 'health') {
        await switchTab('scripts', { fromRouter: true });
      } else if (path === 'dictionary') {
        await switchTab('dictionary', { fromRouter: true });
      } else if (path === 'faqs') {
        await switchTab('faqs', { fromRouter: true });
      } else {
        await switchTab('dashboard', { fromRouter: true });
      }
    } catch (err) {
      console.warn('Router resolution warning:', err);
    }
  }

  function init() {
    window.addEventListener('hashchange', async () => {
      // Only skip if this is the exact internal navigation we triggered
      if (isNavigatingInternal && window.location.hash === isNavigatingInternal) return;
      if (typeof allowLeaveEditor === 'function' && !allowLeaveEditor()) {
        // Revert hash if user declines to leave unsaved editor
        isNavigatingInternal = window.location.hash;
        window.location.hash = previousHash;
        setTimeout(() => { isNavigatingInternal = false; }, 50);
        return;
      }
      previousHash = window.location.hash;
      await resolveRoute();
    });

    // Handle initial route on startup if hash is provided
    if (window.location.hash && window.location.hash !== '#dashboard') {
      setTimeout(() => resolveRoute(), 100);
    }
  }

  return {
    navigate,
    resolveRoute,
    currentRoute,
    init
  };
})();

window.AppRouter = AppRouter;

document.addEventListener('DOMContentLoaded', () => {
  AppRouter.init();
});

