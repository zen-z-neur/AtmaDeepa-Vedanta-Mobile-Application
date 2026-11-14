'use strict';
const passwordInput = document.getElementById('password');
const passwordToggle = document.getElementById('passwordToggle');
passwordToggle.addEventListener('click', () => {
  const visible = passwordInput.type === 'text';
  passwordInput.type = visible ? 'password' : 'text';
  const label = visible ? 'Show password' : 'Hide password';
  passwordToggle.setAttribute('aria-label', label);
  passwordToggle.title = label;
  passwordToggle.setAttribute('aria-pressed', String(!visible));
});
let config;
fetch('/api/config').then(r => r.json()).then(data => {
  config = data;
  document.getElementById('localFields').hidden = !data.localLoginEnabled;
  document.getElementById('signInButton').disabled = false;
  document.getElementById('signInButton').textContent = 'Sign in to workspace';
}).catch(() => { document.getElementById('loginError').textContent = 'Cannot connect to the admin server. Refresh to try again.'; document.getElementById('signInButton').textContent = 'Connection unavailable'; });
document.getElementById('loginForm').addEventListener('submit', async event => {
  event.preventDefault();
  const error = document.getElementById('loginError');
  error.textContent = '';
  const button = document.getElementById('signInButton');
  if (button.disabled) return;
  button.disabled = true; button.textContent = 'Signing in…';
  try {
    const localToken = document.getElementById('localToken').value;
    let payload;
    if (localToken) payload = { localToken };
    else {
      if (!document.getElementById('email').value || !document.getElementById('password').value) throw new Error('Enter your email address and password.');
      if (!config?.apiKey) throw new Error('Firebase web API key is not configured on the server.');
      const response = await fetch(`https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${encodeURIComponent(config.apiKey)}`, {
        method: 'POST', headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ email: document.getElementById('email').value, password: document.getElementById('password').value, returnSecureToken: true }),
      });
      const result = await response.json();
      if (!response.ok) throw new Error('Sign-in failed. Check your email and password.');
      payload = { idToken: result.idToken };
    }
    const response = await fetch('/api/session', { method: 'POST', headers: { 'Content-Type': 'application/json', 'X-Requested-With': 'AtmaDeepaAdmin' }, body: JSON.stringify(payload) });
    const result = await response.json();
    if (!response.ok) throw new Error(result.error);
    document.getElementById('password').value = '';
    document.getElementById('localToken').value = '';
    location.replace('/');
  } catch (failure) { error.textContent = failure.message; }
  finally { button.disabled = false; button.textContent = 'Sign in to workspace'; }
});
