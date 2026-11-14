import { initializeApp } from 'firebase/app';
import { getAuth, connectAuthEmulator, onAuthStateChanged, signInWithEmailAndPassword, createUserWithEmailAndPassword, updateProfile, sendPasswordResetEmail, signOut } from 'firebase/auth';
import { getFirestore, connectFirestoreEmulator, doc, getDocFromServer, getDocsFromServer, collection, query, orderBy, documentId, limit, startAfter, runTransaction, serverTimestamp } from 'firebase/firestore';

export const COLLECTIONS = ['scriptures', 'chapters', 'verses', 'dictionary', 'concepts', 'faqs', 'canon'];
export const CATEGORIES = { UPANISHADS: 'Upanishads', BHAGAVAD_GITA: 'Bhagavad Gita', BRAHMA_SUTRAS: 'Brahma Sutras', PRAKARANA_GRANTHAS: 'Prakarana Granthas' };
export const FIELDS = {
  scriptures: 'titleSanskrit titleEnglish category vedaOrigin summary centralTheme badgeSymbol authorOrRishi totalVerses totalChapters sortOrder coverAssetPath',
  chapters: 'scriptureId chapterNumber titleSanskrit titleEnglish summary verseCount',
  verses: 'scriptureId scriptureTitle chapterNumber verseNumber chapterTitle reference sanskritVerse transliteration anvaya wordBreakdown asItIsMeaning vedanticExplanation keyConcepts isMahavakya mahavakyaText contemplationQuestion audioAssetUrl sortOrder',
  dictionary: 'sanskritWord transliteration grammaticalCategory rootAndBreakdown literalMeaning vedanticMeaning classicalAnalogy category keyVerses',
  concepts: 'titleSanskrit titleEnglish subtitle coreDefinition analogy deepExplanation practicalInsight relatedVerseIds',
  faqs: 'category questionEnglish questionNepali questionHindi quickAnswerEnglish quickAnswerNepali quickAnswerHindi primaryVerseId scriptureReference keyTags',
  canon: 'number nameSanskrit nameEnglish veda isMajorOrAvailable availableScriptureId briefTheme'
};
export const REQUIRED = { scriptures: ['titleSanskrit', 'titleEnglish', 'category'], chapters: ['scriptureId', 'chapterNumber', 'titleSanskrit', 'titleEnglish'], verses: ['scriptureId', 'chapterNumber', 'verseNumber', 'sanskritVerse'], dictionary: ['sanskritWord', 'transliteration'], concepts: ['titleEnglish', 'coreDefinition'], faqs: ['questionEnglish', 'quickAnswerEnglish'], canon: ['number', 'nameEnglish', 'nameSanskrit', 'veda'] };
export const NUMBER_FIELDS = new Set(['chapterNumber', 'verseNumber', 'verseCount', 'totalVerses', 'totalChapters', 'sortOrder', 'number']);
export const BOOL_FIELDS = new Set(['isMahavakya', 'isMajorOrAvailable', 'isDeleted']);
export const ARRAY_FIELDS = new Set(['keyConcepts', 'keyVerses', 'relatedVerseIds', 'keyTags']);
export const JSON_FIELDS = new Set(['translations', 'wordBreakdown']);
export let auth, db;
export let config = { server: false, preview: false, firebase: null };
export async function initialize() {
  if (document.documentElement.dataset.server === 'true' || import.meta.env.DEV) {
    const r = await fetch('/api/config');
    if (!r.ok) throw new Error('Unable to connect to the website server. Please retry.');
    config = await r.json();
  }
  if (config.firebase) {
    const app = initializeApp(config.firebase); auth = getAuth(app); db = getFirestore(app);
    if (config.emulator) {
      if (!['localhost', '127.0.0.1'].includes(location.hostname)) throw new Error('Emulators are allowed only on a local preview.');
      const [host, port] = config.emulator.firestore.split(':'); connectFirestoreEmulator(db, host, Number(port));
      connectAuthEmulator(auth, `http://${config.emulator.auth}`, { disableWarnings: true });
    }
  }
  return config;
}
export const observeAuth = fn => auth ? onAuthStateChanged(auth, fn) : (fn(null), () => {});
export async function login(email, password, name) {
  if (!auth) throw new Error('Account sign-in is not configured on this preview. You can explore as a guest.');
  if (name) { const r = await createUserWithEmailAndPassword(auth, email, password); await updateProfile(r.user, { displayName: name }); return r.user; }
  return (await signInWithEmailAndPassword(auth, email, password)).user;
}
export const resetPassword = email => auth ? sendPasswordResetEmail(auth, email) : Promise.reject(new Error('Account sign-in is not configured.'));
export async function logout() { if (config.server) await api('/session', { method: 'DELETE' }).catch(() => {}); if (auth) await signOut(auth); }
export async function adminLogin(localToken) {
  if (!config.server) throw new Error('The admin API is not connected to this preview. Start the full website server to manage content.');
  return api('/session', { method: 'POST', body: localToken ? { localToken } : { idToken: await auth?.currentUser?.getIdToken(true) } });
}
export async function api(path, options = {}) {
  const r = await fetch(`/api${path}`, { credentials: 'same-origin', ...options, headers: { 'Content-Type': 'application/json', 'X-Requested-With': 'AtmaDeepaAdmin', ...options.headers }, ...(options.body !== undefined ? { body: JSON.stringify(options.body) } : {}) });
  const type = r.headers.get('content-type');
  if (!type?.includes('application/json')) throw new Error('The website server is not connected.');
  const data = await r.json();
  if (!r.ok) { const e = new Error(data.error || 'Request failed.'); e.status = r.status; e.result = data; throw e; }
  return data;
}
export async function allRecords(name, params = {}) {
  const rows = []; let after = '';
  do {
    const search = new URLSearchParams({ ...params, limit: '500', ...(after ? { after } : {}) });
    const r = await fetch(`/api/${name}?${search}`, { credentials: 'same-origin' });
    const data = await r.json(); if (!r.ok) throw new Error(data.error || 'Unable to load records.');
    rows.push(...data); after = r.headers.get('X-Next-Cursor') || '';
    if (rows.length > 15000) throw new Error('Collection exceeds the browser limit. Use a database export.');
  } while (after);
  return rows;
}
export const canonical = value => Array.isArray(value) ? `[${value.map(canonical).join(',')}]` : value && typeof value === 'object' ? `{${Object.keys(value).sort().map(k => `${JSON.stringify(k)}:${canonical(value[k])}`).join(',')}}` : JSON.stringify(value);
async function cache(action, value) {
  try {
    const database = await new Promise((resolve, reject) => { const r = indexedDB.open('atmadeepa-library', 1); r.onupgradeneeded = () => r.result.createObjectStore('catalog'); r.onsuccess = () => resolve(r.result); r.onerror = () => reject(r.error); });
    return await new Promise((resolve, reject) => { const tx = database.transaction('catalog', action === 'get' ? 'readonly' : 'readwrite'); const r = action === 'get' ? tx.objectStore('catalog').get('verified') : tx.objectStore('catalog').put(value, 'verified'); tx.oncomplete = () => { database.close(); resolve(r.result); }; tx.onerror = () => { database.close(); reject(tx.error); }; });
  } catch { return null; }
}
export async function initialCatalog() {
  const saved = await cache('get');
  if (saved?.scriptures?.length && saved?.version) return saved;
  const r = await fetch('/content/catalog.json'); if (!r.ok) throw new Error('Unable to load the library. Please reload.');
  return r.json();
}
export async function publishedCatalog(current, progress) {
  if (!db) return null;
  const latest = await getDocFromServer(doc(db, 'content_releases/latest'));
  if (!latest.exists()) return null;
  const manifest = latest.data();
  if (manifest.status !== 'published' || manifest.schemaVersion !== 1 || !/^\d+\.\d+\.\d+$/.test(manifest.version)) throw new Error('No valid published edition is available.');
  if (manifest.version === current.version) return null;
  const corpus = { version: manifest.version, fixtureOnly: false };
  for (const name of COLLECTIONS) {
    const rows = []; let cursor;
    do {
      const clauses = [orderBy(documentId()), ...(cursor ? [startAfter(cursor)] : []), limit(400)];
      const snap = await getDocsFromServer(query(collection(db, 'content_releases', manifest.version, name), ...clauses));
      rows.push(...snap.docs.map(d => ({ ...d.data(), id: d.id })));
      if (rows.length > 15000) throw new Error('Published edition exceeds the download limit.');
      cursor = snap.size === 400 ? snap.docs.at(-1) : null;
    } while (cursor);
    rows.sort((a, b) => a.id < b.id ? -1 : a.id > b.id ? 1 : 0);
    const text = rows.map(row => canonical(row) + '\n').join('');
    const hash = [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text)))].map(b => b.toString(16).padStart(2, '0')).join('');
    if (rows.length !== manifest.counts?.[name] || hash !== manifest.hashes?.[name]) throw new Error(`The ${name} download could not be verified. Your previous edition is preserved.`);
    corpus[name] = rows; progress?.(name);
  }
  const parents = new Set(corpus.scriptures.map(s => s.id));
  const chapters = new Set(corpus.chapters.map(c => `${c.scriptureId}/${c.chapterNumber}`));
  if (corpus.chapters.some(c => !parents.has(c.scriptureId)) || corpus.verses.some(v => !chapters.has(`${v.scriptureId}/${v.chapterNumber}`))) throw new Error('The edition has missing parent records.');
  await cache('put', corpus);
  return corpus;
}
export const emptyPrivate = () => ({ bookmarks: [], positions: {}, settings: {} });
export function readPrivate(uid = 'guest') { try { return { ...emptyPrivate(), ...JSON.parse(localStorage.getItem(`atmadeepa:${uid}`) || '{}') }; } catch { return emptyPrivate(); } }
export function writePrivate(uid, data) { localStorage.setItem(`atmadeepa:${uid || 'guest'}`, JSON.stringify(data)); }
export function mergePrivate(local, remote = emptyPrivate(), baseline = emptyPrivate()) {
  const removed = new Set(baseline.bookmarks.filter(id => !local.bookmarks.includes(id)));
  const bookmarks = [...new Set([...(remote.bookmarks || []).filter(id => !removed.has(id)), ...local.bookmarks.filter(id => !baseline.bookmarks.includes(id))])];
  const mergeMap = key => ({ ...remote[key], ...Object.fromEntries(Object.entries(local[key] || {}).filter(([k, v]) => canonical(v) !== canonical(baseline[key]?.[k]))) });
  return { bookmarks, positions: mergeMap('positions'), settings: mergeMap('settings') };
}
export async function syncPrivate(user, local) {
  if (!user || !db) throw new Error('Sign in to synchronize your reading.');
  const ref = doc(db, 'users', user.uid, 'userData', 'sync');
  let baseline; try { baseline = JSON.parse(localStorage.getItem(`atmadeepa:baseline:${user.uid}`)) || emptyPrivate(); } catch { baseline = emptyPrivate(); }
  const merged = await runTransaction(db, async tx => {
    const snap = await tx.get(ref); const remote = snap.exists() ? snap.data() : emptyPrivate();
    const data = mergePrivate(local, remote, baseline);
    tx.set(ref, { ...data, schemaVersion: 1, userId: user.uid, revision: (remote.revision || 0) + 1, updatedAt: serverTimestamp() });
    return data;
  });
  localStorage.setItem(`atmadeepa:baseline:${user.uid}`, JSON.stringify(merged)); writePrivate(user.uid, merged); return merged;
}
export const title = row => row.titleEnglish || row.sanskritWord || row.questionEnglish || row.nameEnglish || row.reference || row.id;
export const friendlyError = e => ({ 'auth/invalid-credential': 'The email or password is incorrect.', 'auth/email-already-in-use': 'An account with this email already exists.', 'auth/weak-password': 'Use a password with at least six characters.', 'auth/invalid-email': 'Enter a valid email address.', 'auth/too-many-requests': 'Too many attempts. Please try again later.' }[e.code] || e.message);
