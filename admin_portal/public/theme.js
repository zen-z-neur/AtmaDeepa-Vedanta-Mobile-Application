'use strict';
// Apply the saved theme before rendering either the workspace or sign-in page.
const themeControlIcons = {
  moon: '<svg class="ui-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 13A9 9 0 0 1 11 3a9 9 0 1 0 10 10Z"></path></svg>',
  sun: '<svg class="ui-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="4"></circle><path d="M12 1v2m0 18v2M1 12h2m18 0h2M4 4l2 2m12 12 2 2M4 20l2-2M18 6l2-2"></path></svg>',
};
window.PortalTheme = {
  read() {
    try {
      const saved = localStorage.getItem('atmadeepa_theme');
      if (saved === 'dark' || saved === 'light') return saved;
    } catch { /* The portal also works when browser storage is unavailable. */ }
    return 'light';
  },
  apply(theme) {
    theme = theme === 'dark' ? 'dark' : 'light';
    document.documentElement.dataset.theme = theme;
    const favicon = document.getElementById('themeFavicon');
    if (favicon) favicon.setAttribute('href', 'images/logo-square-light.png');
    const chromeColor = document.querySelector('meta[name="theme-color"]');
    if (chromeColor) chromeColor.content = theme === 'dark' ? '#140E0C' : '#F5ECE6';

    const isDark = theme === 'dark';
    const nextTheme = isDark ? 'light' : 'dark';
    document.querySelectorAll('[data-theme-switch]').forEach(control => {
      control.setAttribute('aria-checked', String(isDark));
      control.setAttribute('aria-label', `Switch to ${nextTheme} mode`);
      control.title = `Switch to ${nextTheme} mode`;
    });
    const sidebarIcon = document.getElementById('themeIcon');
    const sidebarLabel = document.getElementById('themeLabel');
    if (sidebarIcon) sidebarIcon.innerHTML = themeControlIcons[isDark ? 'sun' : 'moon'];
    if (sidebarLabel) sidebarLabel.textContent = `${nextTheme[0].toUpperCase()}${nextTheme.slice(1)} mode`;
  },
  toggle() {
    const current = document.documentElement.dataset.theme === 'dark' ? 'dark' : 'light';
    const nextTheme = current === 'dark' ? 'light' : 'dark';
    try { localStorage.setItem('atmadeepa_theme', nextTheme); } catch { /* The switch still works without storage. */ }
    this.apply(nextTheme);
    return nextTheme;
  },
};
PortalTheme.apply(PortalTheme.read());

document.addEventListener('DOMContentLoaded', () => {
  document.querySelectorAll('[data-theme-switch]').forEach(control => {
    control.addEventListener('click', () => PortalTheme.toggle());
  });
  PortalTheme.apply(PortalTheme.read());
});
