'use strict';

const fs = require('node:fs');
const path = require('node:path');
const os = require('node:os');
const readline = require('node:readline');
const { spawn, execFile } = require('node:child_process');
const { promisify } = require('node:util');
const { randomUUID } = require('node:crypto');
const firebaseSync = require('./firebase_sync');

const execFileAsync = promisify(execFile);

const REPO_ROOT = path.resolve(__dirname, '../..');
const CLOUD_DATA_DIR = path.join(REPO_ROOT, 'cloud_data');
const SHLOKAS_AUDIO_DIR = path.join(CLOUD_DATA_DIR, 'audio', 'shloka_vaani');
const SHLOKAS_MANIFEST_PATH = path.join(SHLOKAS_AUDIO_DIR, 'manifest.json');

const DEFAULT_VAGDHENU_DIR = process.env.ATMADEEPA_VAGDHENU_DIR
  || 'C:\\Users\\CYBORG\\Desktop\\sanskrit chant\\vagdhenu';
const VAGDHENU_BASE_URL = (process.env.ATMADEEPA_VAGDHENU_URL || 'http://127.0.0.1:7860').replace(/\/+$/, '');

const ENCODING_PROFILES = {
  opus_lowest: {
    id: 'opus_lowest',
    label: 'Smallest OGG Opus (~18–25 KB/verse · Recommended)',
    ext: 'ogg',
    mime: 'audio/ogg',
    subtype: 'OPUS',
    bitrateMode: null,
    compressionLevel: 0.9,
  },
  opus_balanced: {
    id: 'opus_balanced',
    label: 'High-Clarity OGG Opus (~30–40 KB/verse)',
    ext: 'ogg',
    mime: 'audio/ogg',
    subtype: 'OPUS',
    bitrateMode: null,
    compressionLevel: 0.6,
  },
  vorbis_compat: {
    id: 'vorbis_compat',
    label: 'OGG Vorbis (Universal Fallback · ~25–35 KB/verse)',
    ext: 'ogg',
    mime: 'audio/ogg',
    subtype: 'VORBIS',
    bitrateMode: null,
    compressionLevel: 0.75,
  },
  wav_raw: {
    id: 'wav_raw',
    label: 'Uncompressed PCM WAV (Largest · 200+ KB/verse)',
    ext: 'wav',
    mime: 'audio/wav',
    subtype: null,
    bitrateMode: null,
    compressionLevel: null,
  },
};

const serverState = {
  proc: null,
  pid: null,
  starting: false,
  lastError: null,
  startedAt: null,
  logs: [],
};

const vaaniJobs = new Map();

function pushServerLog(line) {
  const clean = String(line || '').trim();
  if (!clean) return;
  const ts = new Date().toLocaleTimeString('en-US', { hour12: false });
  serverState.logs.push(`[${ts}] ${clean}`);
  if (serverState.logs.length > 120) {
    serverState.logs = serverState.logs.slice(-100);
  }
}

function getPaths() {
  const dir = DEFAULT_VAGDHENU_DIR;
  return {
    dir,
    pythonExe: path.join(dir, '.venv', 'Scripts', 'python.exe'),
    localAppPy: path.join(dir, 'local_app.py'),
    bigvganDir: path.join(dir, 'BigVGAN'),
    srcDir: path.join(dir, 'src'),
    modelsDir: path.join(dir, 'models'),
  };
}

function pad2(n) {
  return String(Math.max(0, Math.round(Number(n) || 0))).padStart(2, '0');
}

function pad3(n) {
  return String(Math.max(0, Math.round(Number(n) || 0))).padStart(3, '0');
}

function shlokaAudioKey(scriptureId, chapterNumber, verseNumber) {
  return `${String(scriptureId || '').trim()}_${pad2(chapterNumber)}_${pad3(verseNumber)}`;
}

function shlokaAudioPaths(scriptureId, chapterNumber, verseNumber, ext = 'ogg') {
  const scId = String(scriptureId || '').trim();
  const key = shlokaAudioKey(scId, chapterNumber, verseNumber);
  const relFromAudioRoot = `assets/audio/shloka_vaani/${scId}/${key}.${ext}`;
  const relFromCloudData = `audio/shloka_vaani/${scId}/${key}.${ext}`;
  const absPath = path.join(SHLOKAS_AUDIO_DIR, scId, `${key}.${ext}`);
  const studioUrl = `/cloud_data/${relFromCloudData}`;
  return { key, relFromAudioRoot, relFromCloudData, absPath, studioUrl };
}

/**
 * Cleans Devanagari verse text for Vagdhenu meter-aware chanting:
 * strips Studio markup/notes and trailing verse numbers ("॥ १२ ॥") while preserving dandas.
 */
function prepareVagdhenuText(rawSanskrit) {
  let text = String(rawSanskrit || '').replace(/\r\n/g, '\n');
  text = text.replace(/<[^>]+>/g, ' ');
  text = text.replace(/\[[^\]]*\]/g, ' ');
  // Normalize trailing verse numbers such as ॥ १२ ॥, || 5 ||, ॥ 1.2 ॥ -> ॥
  text = text.replace(/(?:॥|\|\|)\s*[०-९0-9.\-–—\s]+(?:॥|\|\|)?/g, ' ॥');
  text = text.replace(/\|\|/g, '॥').replace(/\|/g, '।');
  // Collapse noisy extra spaces/tabs per line, keep intentional ardha-shloka line breaks
  const lines = text
    .split('\n')
    .map(l => l.replace(/\s+/g, ' ').trim())
    .filter(Boolean);
  return lines.join('\n').trim();
}

async function fetchListeningPid7860() {
  try {
    const { stdout } = await execFileAsync(
      'powershell',
      [
        '-NoProfile',
        '-Command',
        "(Get-NetTCPConnection -LocalPort 7860 -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty OwningProcess)",
      ],
      { timeout: 2500 },
    );
    const n = Number(String(stdout || '').trim());
    return Number.isFinite(n) && n > 0 ? n : null;
  } catch {
    return null;
  }
}

async function getServerStatus() {
  const paths = getPaths();
  const installed = fs.existsSync(paths.dir) && fs.existsSync(paths.pythonExe) && fs.existsSync(paths.localAppPy);
  let remote = null;
  let reachError = null;

  try {
    const ctrl = new AbortController();
    const timer = setTimeout(() => ctrl.abort(), 2200);
    const res = await fetch(`${VAGDHENU_BASE_URL}/api/status`, { signal: ctrl.signal });
    clearTimeout(timer);
    if (res.ok) {
      remote = await res.json();
      serverState.starting = false;
      serverState.lastError = remote?.model?.error || null;
    } else {
      reachError = `HTTP ${res.status}`;
    }
  } catch (err) {
    reachError = err?.name === 'AbortError' ? 'Timed out' : (err.message || 'Unreachable');
  }

  const listeningPid = remote ? (serverState.pid || await fetchListeningPid7860()) : await fetchListeningPid7860();
  if (listeningPid) serverState.pid = listeningPid;
  else if (!serverState.starting) serverState.pid = null;

  const modelStatus = remote?.model?.status
    || (serverState.starting || listeningPid ? 'loading' : 'stopped');

  return {
    installed,
    vagdhenuDir: paths.dir,
    url: VAGDHENU_BASE_URL,
    running: Boolean(remote || listeningPid || serverState.starting),
    pid: listeningPid,
    status: modelStatus, // stopped | loading | ready | error
    model: remote?.model || { status: modelStatus, error: serverState.lastError || null },
    hardware: remote?.hardware || null,
    weights: remote?.weights || null,
    meters: Array.isArray(remote?.meters) ? remote.meters : [],
    samples: Array.isArray(remote?.samples) ? remote.samples : [],
    encodingProfiles: Object.values(ENCODING_PROFILES).map(p => ({ id: p.id, label: p.label, ext: p.ext })),
    reachError: remote ? null : reachError,
    logs: serverState.logs.slice(-50),
  };
}

async function startVagdhenuServer() {
  const cur = await getServerStatus();
  if (!cur.installed) {
    const err = new Error(`Vagdhenu TTS installation was not found at "${cur.vagdhenuDir}".`);
    err.status = 404;
    throw err;
  }
  if (cur.running && (cur.status === 'ready' || cur.status === 'loading')) {
    return cur;
  }

  const paths = getPaths();
  // Auto-repair junctions if present on E:\vagdhenu_data (mirrors start_vagdhenu.bat)
  if (!fs.existsSync(paths.pythonExe) && fs.existsSync('E:\\vagdhenu_data\\venv\\Scripts\\python.exe')) {
    await execFileAsync('cmd', ['/c', `mklink /J "${path.join(paths.dir, '.venv')}" "E:\\vagdhenu_data\\venv"`]).catch(() => {});
  }
  if (!fs.existsSync(path.join(paths.modelsDir, 'voice_steer_ema_2026-06-17.pt'))
      && fs.existsSync('E:\\vagdhenu_data\\models\\voice_steer_ema_2026-06-17.pt')) {
    await execFileAsync('cmd', ['/c', `mklink /J "${paths.modelsDir}" "E:\\vagdhenu_data\\models"`]).catch(() => {});
  }

  // Stop any stale process on 7860 first so WinError 10048 cannot happen
  const stalePid = await fetchListeningPid7860();
  if (stalePid) {
    await execFileAsync('powershell', ['-NoProfile', '-Command', `Stop-Process -Id ${stalePid} -Force -ErrorAction SilentlyContinue`]).catch(() => {});
  }

  serverState.logs = [];
  serverState.lastError = null;
  serverState.starting = true;
  serverState.startedAt = Date.now();
  pushServerLog('Launching Vāgdhenu local FastAPI server (127.0.0.1:7860)...');

  const child = spawn(paths.pythonExe, ['local_app.py'], {
    cwd: paths.dir,
    windowsHide: true,
    env: {
      ...process.env,
      HF_HOME: process.env.HF_HOME || 'E:\\vagdhenu_data\\hf_cache',
      PYTHONPATH: `${paths.bigvganDir};${paths.srcDir}`,
      PYTHONUNBUFFERED: '1',
    },
    stdio: ['ignore', 'pipe', 'pipe'],
  });
  serverState.proc = child;
  serverState.pid = child.pid;

  child.stdout?.on('data', chunk => {
    for (const line of String(chunk).split(/\r?\n/)) pushServerLog(line);
  });
  child.stderr?.on('data', chunk => {
    for (const line of String(chunk).split(/\r?\n/)) pushServerLog(line);
  });
  child.on('exit', code => {
    pushServerLog(`Vāgdhenu server exited (code ${code ?? 0}).`);
    if (serverState.proc === child) {
      serverState.proc = null;
      serverState.pid = null;
      serverState.starting = false;
    }
  });

  // Give FastAPI ~1.5s to bind port 7860 so initial poll reports 'loading' cleanly
  await new Promise(r => setTimeout(r, 1500));
  return getServerStatus();
}

async function stopVagdhenuServer() {
  try {
    if (serverState.proc && !serverState.proc.killed) {
      serverState.proc.kill('SIGTERM');
    }
  } catch {}
  await execFileAsync(
    'powershell',
    [
      '-NoProfile',
      '-Command',
      'Get-NetTCPConnection -LocalPort 7860 -State Listen -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.OwningProcess -Force -ErrorAction SilentlyContinue }',
    ],
    { timeout: 4000 },
  ).catch(() => {});
  serverState.proc = null;
  serverState.pid = null;
  serverState.starting = false;
  pushServerLog('Stopped Vāgdhenu server on port 7860.');
  return getServerStatus();
}

// Persistent Python audio transcoder (imports soundfile/numpy once -> ~15ms/clip)
class PythonAudioEncoder {
  constructor() {
    this.proc = null;
    this.rl = null;
    this.pending = [];
  }

  _ensureStarted() {
    if (this.proc && !this.proc.killed) return;
    const { pythonExe } = getPaths();
    if (!fs.existsSync(pythonExe)) {
      throw new Error(`Python runtime missing at ${pythonExe}`);
    }
    const pyCode = [
      'import sys, json, io, numpy as np, soundfile as sf',
      'for line in sys.stdin:',
      '    line = line.strip()',
      '    if not line: continue',
      '    try:',
      '        req = json.loads(line)',
      '        data, sr = sf.read(req["wavPath"], dtype="float32")',
      '        if data.ndim > 1: data = np.mean(data, axis=1)',
      '        peak = float(np.max(np.abs(data))) if len(data) else 0.0',
      '        if peak > 0.0: data = (data / peak) * 0.90',
      '        kwargs = {"format": "OGG", "subtype": req.get("subtype", "OPUS")}',
      '        if req.get("compressionLevel") is not None: kwargs["compression_level"] = float(req["compressionLevel"])',
      '        try:',
      '            sf.write(req["outPath"], data, sr, **kwargs)',
      '        except Exception:',
      '            sf.write(req["outPath"], data, sr, format="OGG", subtype=req.get("subtype", "OPUS"))',
      '        import os',
      '        print(json.dumps({"ok": True, "bytes": os.path.getsize(req["outPath"])}), flush=True)',
      '    except Exception as exc:',
      '        print(json.dumps({"ok": False, "error": str(exc)}), flush=True)',
    ].join('\n');

    this.proc = spawn(pythonExe, ['-u', '-c', pyCode], {
      windowsHide: true,
      stdio: ['pipe', 'pipe', 'pipe'],
    });
    this.rl = readline.createInterface({ input: this.proc.stdout });
    this.rl.on('line', line => {
      const resolver = this.pending.shift();
      if (!resolver) return;
      try {
        resolver.resolve(JSON.parse(line));
      } catch (e) {
        resolver.reject(new Error(`Encoder parse error: ${line}`));
      }
    });
    this.proc.on('exit', () => {
      while (this.pending.length) {
        this.pending.shift().reject(new Error('Audio encoder exited unexpectedly.'));
      }
      this.proc = null;
      this.rl = null;
    });
  }

  encodeWavToOgg(wavBuffer, outPath, profile) {
    return new Promise((resolve, reject) => {
      const tmpWav = path.join(os.tmpdir(), `vg_in_${process.pid}_${Date.now()}_${Math.random().toString(36).slice(2)}.wav`);
      fs.writeFileSync(tmpWav, wavBuffer);
      fs.mkdirSync(path.dirname(outPath), { recursive: true });
      const tmpOut = `${outPath}.tmp.ogg`;

      this._ensureStarted();
      this.pending.push({
        resolve: res => {
          try { fs.unlinkSync(tmpWav); } catch {}
          if (!res?.ok) {
            try { fs.unlinkSync(tmpOut); } catch {}
            return reject(new Error(res?.error || 'Audio encoding failed'));
          }
          fs.renameSync(tmpOut, outPath);
          resolve({ compressedBytes: res.bytes, outPath });
        },
        reject: err => {
          try { fs.unlinkSync(tmpWav); } catch {}
          try { fs.unlinkSync(tmpOut); } catch {}
          reject(err);
        },
      });

      this.proc.stdin.write(`${JSON.stringify({
        wavPath: tmpWav,
        outPath: tmpOut,
        subtype: profile.subtype || 'OPUS',
        bitrateMode: profile.bitrateMode || null,
        compressionLevel: profile.compressionLevel,
      })}\n`);
    });
  }
}

const audioEncoder = new PythonAudioEncoder();

async function requestVagdhenuWav({ text, meter = '__auto__', voice = 'steer', nfe = 16, speed = 0.90, seed = 60, precision = 'bf16' }) {
  const preparedText = prepareVagdhenuText(text);
  if (!preparedText) {
    throw new Error('No Devanagari/Sanskrit chant text provided.');
  }

  const ctrl = new AbortController();
  const timeout = setTimeout(() => ctrl.abort(), 120000);
  let res;
  try {
    res = await fetch(`${VAGDHENU_BASE_URL}/api/tts`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      signal: ctrl.signal,
      body: JSON.stringify({
        text: preparedText,
        meter: meter || '__auto__',
        voice: voice === 'armA' ? 'armA' : 'steer',
        precision,
        nfe: Math.max(8, Math.min(128, Number(nfe) || 16)),
        speed: Math.max(0.5, Math.min(1.3, Number(speed) || 0.90)),
        seed: Number(seed) || 60,
      }),
    });
  } catch (err) {
    clearTimeout(timeout);
    if (err?.name === 'AbortError') throw new Error('Vāgdhenu synthesis timed out (120s).');
    throw new Error(`Cannot reach Vāgdhenu server on ${VAGDHENU_BASE_URL}. Click "Start Vāgdhenu Server" first.`);
  }
  clearTimeout(timeout);

  if (!res.ok) {
    const errText = await res.text().catch(() => '');
    throw new Error(`Vāgdhenu returned HTTP ${res.status}: ${errText || res.statusText}`);
  }

  const arrBuf = await res.arrayBuffer();
  const wavBuf = Buffer.from(arrBuf);
  if (wavBuf.length <= 44) {
    throw new Error('Vāgdhenu returned an empty WAV clip.');
  }

  const hdrMeter = decodeURIComponent(res.headers.get('x-meter') || '');
  const durationSec = Number(res.headers.get('x-duration-sec') || 0);
  const sampleRate = Number(res.headers.get('x-sample-rate') || 24000);
  const renderSec = Number(res.headers.get('x-render-sec') || 0);

  return { wavBuf, preparedText, meter: hdrMeter, durationSec, sampleRate, renderSec };
}

/**
 * Keeps cloud_data/audio/shloka_vaani/manifest.json synchronized with every
 * downloaded/generated .ogg/.wav/.mp3 file inside cloud_data/audio/shloka_vaani/<scriptureId>/.
 */
function syncShlokasManifestFile() {
  fs.mkdirSync(SHLOKAS_AUDIO_DIR, { recursive: true });
  const next = {};
  const audioExts = new Set(['.ogg', '.opus', '.mp3', '.wav', '.m4a']);

  for (const entry of fs.readdirSync(SHLOKAS_AUDIO_DIR, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name))) {
    if (!entry.isDirectory()) continue;
    const scId = entry.name;
    const scDir = path.join(SHLOKAS_AUDIO_DIR, scId);
    const scMap = {};
    for (const fileEntry of fs.readdirSync(scDir, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name))) {
      if (!fileEntry.isFile()) continue;
      const ext = path.extname(fileEntry.name).toLowerCase();
      if (!audioExts.has(ext)) continue;
      const stem = path.basename(fileEntry.name, ext);
      scMap[stem] = `assets/audio/shloka_vaani/${scId}/${fileEntry.name}`;
    }
    if (Object.keys(scMap).length) next[scId] = scMap;
  }

  fs.writeFileSync(SHLOKAS_MANIFEST_PATH, JSON.stringify(next, null, 2));
  return next;
}

function scanExistingAudioFiles() {
  const byRel = new Map();
  const audioExts = new Set(['.ogg', '.opus', '.mp3', '.wav', '.m4a']);
  if (!fs.existsSync(SHLOKAS_AUDIO_DIR)) return byRel;

  for (const scEntry of fs.readdirSync(SHLOKAS_AUDIO_DIR, { withFileTypes: true })) {
    if (!scEntry.isDirectory()) continue;
    const scId = scEntry.name;
    const scDir = path.join(SHLOKAS_AUDIO_DIR, scId);
    for (const fileEntry of fs.readdirSync(scDir, { withFileTypes: true })) {
      if (!fileEntry.isFile()) continue;
      const ext = path.extname(fileEntry.name).toLowerCase();
      if (!audioExts.has(ext)) continue;
      const stem = path.basename(fileEntry.name, ext);
      const abs = path.join(scDir, fileEntry.name);
      const stat = fs.statSync(abs);
      byRel.set(`${scId}/${stem}`, {
        scriptureId: scId,
        key: stem,
        filename: fileEntry.name,
        ext: ext.slice(1),
        bytes: stat.size,
        relPath: `audio/shloka_vaani/${scId}/${fileEntry.name}`,
        url: `/cloud_data/audio/shloka_vaani/${scId}/${fileEntry.name}`,
      });
    }
  }
  return byRel;
}

async function encodeAndSaveClip(wavBuf, absOutPath, encodingId = 'opus_lowest') {
  const profile = ENCODING_PROFILES[encodingId] || ENCODING_PROFILES.opus_lowest;
  if (profile.id === 'wav_raw') {
    fs.mkdirSync(path.dirname(absOutPath), { recursive: true });
    fs.writeFileSync(absOutPath, wavBuf);
    return { compressedBytes: wavBuf.length, ext: 'wav', mime: 'audio/wav' };
  }
  const enc = await audioEncoder.encodeWavToOgg(wavBuf, absOutPath, profile);
  return { compressedBytes: enc.compressedBytes, ext: profile.ext, mime: profile.mime };
}

async function synthesizeAndOptionallySave(store, options = {}) {
  const encodingId = ENCODING_PROFILES[options.encoding]?.id || 'opus_lowest';
  const profile = ENCODING_PROFILES[encodingId];

  let verse = null;
  if (options.verseId) {
    verse = store.getVerse(options.verseId);
    if (!verse) {
      const err = new Error(`Verse "${options.verseId}" not found.`);
      err.status = 404;
      throw err;
    }
  }

  const inputText = String(options.text || verse?.sanskritVerse || '').trim();
  const synth = await requestVagdhenuWav({
    text: inputText,
    meter: options.meter || '__auto__',
    voice: options.voice || 'steer',
    nfe: options.nfe ?? 16,
    speed: options.speed ?? 0.90,
    seed: options.seed ?? 60,
  });

  const tmpPreview = path.join(os.tmpdir(), `vg_prev_${process.pid}_${Date.now()}.${profile.ext}`);
  try {
    const enc = await encodeAndSaveClip(synth.wavBuf, tmpPreview, encodingId);
    const outBuf = fs.readFileSync(tmpPreview);

    let savedAsset = null;
    const targetVerse = options.save ? verse : null;
    if (options.save && (targetVerse || (options.scriptureId && options.chapterNumber != null && options.verseNumber != null))) {
      const scId = targetVerse?.scriptureId || options.scriptureId;
      const chNum = targetVerse?.chapterNumber ?? options.chapterNumber;
      const vNum = targetVerse?.verseNumber ?? options.verseNumber;
      const paths = shlokaAudioPaths(scId, chNum, vNum, enc.ext);
      fs.mkdirSync(path.dirname(paths.absPath), { recursive: true });
      fs.writeFileSync(paths.absPath, outBuf);
      syncShlokasManifestFile();
      firebaseSync.rebuildAssetManifest(store);
      savedAsset = {
        key: paths.key,
        relPath: paths.relFromCloudData,
        url: `${paths.studioUrl}?t=${Date.now()}`,
        bytes: outBuf.length,
      };
    }

    return {
      ok: true,
      preparedText: synth.preparedText,
      meter: synth.meter,
      durationSec: synth.durationSec,
      sampleRate: synth.sampleRate,
      renderSec: synth.renderSec,
      rawWavBytes: synth.wavBuf.length,
      compressedBytes: outBuf.length,
      savingsPct: synth.wavBuf.length ? Math.round((1 - outBuf.length / synth.wavBuf.length) * 100) : 0,
      format: enc.ext,
      audioDataUrl: `data:${enc.mime};base64,${outBuf.toString('base64')}`,
      savedAsset,
    };
  } finally {
    try { fs.unlinkSync(tmpPreview); } catch {}
  }
}

function getVaaniCoverage(store, scriptureId = '') {
  const existingMap = scanExistingAudioFiles();
  const versesBySc = new Map();
  for (const v of store.data.verses || []) {
    if (!versesBySc.has(v.scriptureId)) versesBySc.set(v.scriptureId, []);
    versesBySc.get(v.scriptureId).push(v);
  }

  const scriptures = (store.data.scriptures || [])
    .slice()
    .sort((a, b) => (a.sortOrder ?? 999) - (b.sortOrder ?? 999))
    .map(sc => {
      const verses = versesBySc.get(sc.id) || [];
      let generatedCount = 0;
      let totalBytes = 0;
      for (const v of verses) {
        const key = shlokaAudioKey(sc.id, v.chapterNumber, v.verseNumber);
        const found = existingMap.get(`${sc.id}/${key}`);
        if (found) {
          generatedCount++;
          totalBytes += found.bytes;
        }
      }
      const chCount = (store.data.chapters || []).filter(c => c.scriptureId === sc.id).length;
      return {
        id: sc.id,
        titleEnglish: sc.titleEnglish || sc.id,
        titleSanskrit: sc.titleSanskrit || '',
        category: sc.category || '',
        contentEngine: sc.contentEngine || 'SHLOKA_STUDY',
        chaptersCount: chCount,
        totalVerses: verses.length,
        generatedCount,
        missingCount: Math.max(0, verses.length - generatedCount),
        totalBytes,
      };
    });

  let detail = null;
  if (scriptureId) {
    const sc = store.getScripture(scriptureId);
    if (sc) {
      const chapters = (sc.chapters || []).map(ch => {
        const chVerses = (versesBySc.get(sc.id) || [])
          .filter(v => Number(v.chapterNumber) === Number(ch.chapterNumber))
          .sort((a, b) => Number(a.verseNumber) - Number(b.verseNumber))
          .map(v => {
            const key = shlokaAudioKey(sc.id, v.chapterNumber, v.verseNumber);
            const found = existingMap.get(`${sc.id}/${key}`);
            return {
              id: v.id,
              chapterNumber: v.chapterNumber,
              verseNumber: v.verseNumber,
              reference: v.reference || `${v.chapterNumber}.${v.verseNumber}`,
              sanskritVerse: v.sanskritVerse || '',
              preparedText: prepareVagdhenuText(v.sanskritVerse || ''),
              audioKey: key,
              exists: Boolean(found),
              bytes: found?.bytes || 0,
              filename: found?.filename || `${key}.ogg`,
              relPath: found?.relPath || `audio/shloka_vaani/${sc.id}/${key}.ogg`,
              audioUrl: found ? found.url : null,
            };
          });
        const genCount = chVerses.filter(x => x.exists).length;
        return {
          id: ch.id,
          chapterNumber: ch.chapterNumber,
          is_chapter: ch.is_chapter !== false,
          sectionType: ch.sectionType || 'CHAPTER',
          titleEnglish: ch.titleEnglish || `Chapter ${ch.chapterNumber}`,
          titleSanskrit: ch.titleSanskrit || '',
          totalVerses: chVerses.length,
          generatedCount: genCount,
          missingCount: chVerses.length - genCount,
          verses: chVerses,
        };
      });
      detail = {
        id: sc.id,
        titleEnglish: sc.titleEnglish,
        titleSanskrit: sc.titleSanskrit || '',
        chapters,
      };
    }
  }

  return { scriptures, detail };
}

function deleteAudioFile(store, scriptureId, filename) {
  const safeSc = path.basename(String(scriptureId || ''));
  const safeFile = path.basename(String(filename || ''));
  if (!safeSc || !safeFile) {
    const err = new Error('Invalid audio path.');
    err.status = 400;
    throw err;
  }
  const abs = path.join(SHLOKAS_AUDIO_DIR, safeSc, safeFile);
  if (fs.existsSync(abs)) {
    fs.unlinkSync(abs);
  }
  // Remove from shloka_vaani/manifest.json if present
  syncShlokasManifestFile();
  firebaseSync.rebuildAssetManifest(store);
  return { deleted: true, relPath: `audio/shloka_vaani/${safeSc}/${safeFile}` };
}

function trimOldVaaniJobs() {
  if (vaaniJobs.size <= 25) return;
  const sorted = [...vaaniJobs.values()].sort((a, b) => a.createdAt - b.createdAt);
  for (const j of sorted) {
    if (vaaniJobs.size <= 20) break;
    if (!['running', 'paused'].includes(j.status)) vaaniJobs.delete(j.id);
  }
}

function buildVaaniJobPlan(store, options = {}) {
  const scope = String(options.scope || 'chapter').trim(); // verses | chapter | scripture | all_missing
  const mode = String(options.mode || 'missing_only').trim(); // missing_only | overwrite
  const scriptureId = String(options.scriptureId || '').trim();
  const chapterNums = Array.isArray(options.chapterNumbers)
    ? options.chapterNumbers.map(Number).filter(n => Number.isFinite(n))
    : [];
  const verseIdSet = Array.isArray(options.verseIds) && options.verseIds.length
    ? new Set(options.verseIds)
    : null;

  const existingMap = scanExistingAudioFiles();
  let targetVerses = (store.data.verses || []).filter(v => String(v.sanskritVerse || '').trim().length > 0);

  if (scope !== 'all_missing') {
    if (!scriptureId) throw new Error('Select a scripture first.');
    targetVerses = targetVerses.filter(v => v.scriptureId === scriptureId);
  }
  if (scope === 'chapter' && chapterNums.length) {
    const chSet = new Set(chapterNums);
    targetVerses = targetVerses.filter(v => chSet.has(Number(v.chapterNumber)));
  }
  if (scope === 'verses' && verseIdSet) {
    targetVerses = targetVerses.filter(v => verseIdSet.has(v.id));
  }

  targetVerses.sort((a, b) => {
    if (a.scriptureId !== b.scriptureId) return a.scriptureId.localeCompare(b.scriptureId);
    if (Number(a.chapterNumber) !== Number(b.chapterNumber)) return Number(a.chapterNumber) - Number(b.chapterNumber);
    return Number(a.verseNumber) - Number(b.verseNumber);
  });

  const tasks = [];
  let skippedExisting = 0;
  for (const v of targetVerses) {
    const preparedText = prepareVagdhenuText(v.sanskritVerse);
    if (!preparedText) continue;
    const key = shlokaAudioKey(v.scriptureId, v.chapterNumber, v.verseNumber);
    const exists = existingMap.has(`${v.scriptureId}/${key}`);
    if (mode === 'missing_only' && exists) {
      skippedExisting++;
      continue;
    }
    tasks.push({
      verseId: v.id,
      scriptureId: v.scriptureId,
      chapterNumber: v.chapterNumber,
      verseNumber: v.verseNumber,
      reference: v.reference || `${v.chapterNumber}.${v.verseNumber}`,
      audioKey: key,
      preparedText,
      status: 'queued',
      rawBytes: 0,
      compressedBytes: 0,
      durationSec: 0,
      error: null,
    });
  }
  return { tasks, skippedExisting };
}

async function runVaaniJobLoop(store, job) {
  const profile = ENCODING_PROFILES[job.encoding] || ENCODING_PROFILES.opus_lowest;
  try {
    // Ensure server is up first
    const status = await getServerStatus();
    if (!status.running) {
      job.currentLabel = 'Starting Vāgdhenu server...';
      job.logs.push('Vāgdhenu server not running; starting automatically...');
      await startVagdhenuServer();
    }
    // Wait up to 90s while Vāgdhenu finishes loading GPU model weights
    for (let wait = 0; wait < 45; wait++) {
      if (job.cancelled) break;
      const st = await getServerStatus();
      if (st.status === 'ready') break;
      if (st.status === 'error') throw new Error(st.model?.error || 'Vāgdhenu failed to load model.');
      job.currentLabel = 'Waiting for Vāgdhenu model weights on GPU...';
      await new Promise(r => setTimeout(r, 2000));
    }

    for (const item of job.items) {
      if (job.cancelled) break;
      while (job.paused && !job.cancelled) {
        job.currentLabel = 'Paused';
        await new Promise(r => setTimeout(r, 400));
      }
      if (job.cancelled) break;
      if (item.status === 'done') continue;

      item.status = 'running';
      item.error = null;
      job.currentLabel = `${item.scriptureId} ${item.reference} (${job.completedItems + 1}/${job.totalItems})`;
      job.updatedAt = Date.now();

      try {
        const synth = await requestVagdhenuWav({
          text: item.preparedText,
          meter: job.meter,
          voice: job.voice,
          nfe: job.nfe,
          speed: job.speed,
          seed: job.seed,
        });
        const paths = shlokaAudioPaths(item.scriptureId, item.chapterNumber, item.verseNumber, profile.ext);
        const enc = await encodeAndSaveClip(synth.wavBuf, paths.absPath, profile.id);

        item.status = 'done';
        item.rawBytes = synth.wavBuf.length;
        item.compressedBytes = enc.compressedBytes;
        item.durationSec = synth.durationSec;
        job.completedItems++;
        job.totalRawBytes += synth.wavBuf.length;
        job.totalCompressedBytes += enc.compressedBytes;
        job.logs.push(`✓ ${item.audioKey}.${profile.ext}: ${synth.durationSec}s · ${Math.round(synth.wavBuf.length / 1024)} KB → ${(enc.compressedBytes / 1024).toFixed(1)} KB (${synth.meter})`);

        if (job.completedItems % 10 === 0) {
          syncShlokasManifestFile();
          firebaseSync.rebuildAssetManifest(store);
        }
      } catch (err) {
        item.status = 'failed';
        item.error = err.message;
        job.failedItems++;
        job.logs.push(`✗ ${item.audioKey}: ${err.message}`);
      }
      job.updatedAt = Date.now();
    }

    syncShlokasManifestFile();
    firebaseSync.rebuildAssetManifest(store);

    if (job.cancelled) {
      job.status = 'stopped';
      job.currentLabel = `Stopped (${job.completedItems}/${job.totalItems} saved locally)`;
      job.logs.push(`⏹ Batch cancelled. ${job.completedItems} generated clip(s) are saved in cloud_data/audio/shloka_vaani/.`);
    } else if (job.failedItems > 0) {
      job.status = 'completed_with_errors';
      job.currentLabel = `Done with ${job.failedItems} error(s)`;
    } else {
      job.status = 'completed';
      job.currentLabel = `Completed ${job.completedItems} clip(s)! Ready to Sync to GitHub.`;
      job.logs.push(`🎉 Finished ${job.completedItems} audio file(s) (${(job.totalRawBytes / (1024 * 1024)).toFixed(2)} MB WAV → ${(job.totalCompressedBytes / (1024 * 1024)).toFixed(2)} MB compressed).`);
    }
    job.updatedAt = Date.now();
  } catch (err) {
    job.status = 'failed';
    job.error = err.message;
    job.currentLabel = 'Failed';
    job.logs.push(`✗ Fatal error: ${err.message}`);
    job.updatedAt = Date.now();
  }
}

function startVaaniBatchJob(store, options = {}) {
  const plan = buildVaaniJobPlan(store, options);
  if (!plan.tasks.length) {
    throw new Error(plan.skippedExisting > 0
      ? `All ${plan.skippedExisting} matching verse(s) already have generated audio! Choose "Overwrite Existing" if you want to regenerate them.`
      : 'No verses with Sanskrit text found for the selected scope.');
  }

  const sc = options.scriptureId ? store.getScripture(options.scriptureId) : null;
  const encoding = ENCODING_PROFILES[options.encoding]?.id || 'opus_lowest';
  const jobId = randomUUID();
  const job = {
    id: jobId,
    title: options.scope === 'all_missing'
      ? `All Missing Scriptures (${plan.tasks.length} verses)`
      : `${sc?.titleEnglish || options.scriptureId} (${plan.tasks.length} verses)`,
    scriptureId: options.scriptureId || null,
    scope: options.scope || 'chapter',
    encoding,
    voice: options.voice === 'armA' ? 'armA' : 'steer',
    meter: options.meter || '__auto__',
    nfe: Math.max(8, Math.min(128, Number(options.nfe) || 16)),
    speed: Math.max(0.5, Math.min(1.3, Number(options.speed) || 0.90)),
    seed: Number(options.seed) || 60,
    status: 'running',
    paused: false,
    cancelled: false,
    totalItems: plan.tasks.length,
    completedItems: 0,
    failedItems: 0,
    skippedExisting: plan.skippedExisting,
    totalRawBytes: 0,
    totalCompressedBytes: 0,
    currentLabel: 'Starting...',
    items: plan.tasks,
    logs: [`Queued ${plan.tasks.length} verse(s) for Vāgdhenu TTS (${ENCODING_PROFILES[encoding].label}).${plan.skippedExisting ? ` (Skipping ${plan.skippedExisting} existing.)` : ''}`],
    error: null,
    createdAt: Date.now(),
    updatedAt: Date.now(),
  };

  vaaniJobs.set(jobId, job);
  trimOldVaaniJobs();
  runVaaniJobLoop(store, job);
  return summarizeVaaniJob(job);
}

function summarizeVaaniJob(job, includeItems = false) {
  return {
    id: job.id,
    title: job.title,
    scriptureId: job.scriptureId,
    scope: job.scope,
    encoding: job.encoding,
    voice: job.voice,
    meter: job.meter,
    nfe: job.nfe,
    speed: job.speed,
    status: job.status,
    paused: job.paused,
    cancelled: job.cancelled,
    totalItems: job.totalItems,
    completedItems: job.completedItems,
    failedItems: job.failedItems,
    skippedExisting: job.skippedExisting,
    totalRawBytes: job.totalRawBytes,
    totalCompressedBytes: job.totalCompressedBytes,
    currentLabel: job.currentLabel,
    error: job.error,
    logs: job.logs.slice(-40),
    createdAt: job.createdAt,
    updatedAt: job.updatedAt,
    ...(includeItems ? { items: job.items } : {}),
  };
}

function listVaaniJobs() {
  return [...vaaniJobs.values()]
    .sort((a, b) => b.createdAt - a.createdAt)
    .map(j => summarizeVaaniJob(j, false));
}

function getVaaniJob(id) {
  const j = vaaniJobs.get(id);
  return j ? summarizeVaaniJob(j, true) : null;
}

function pauseVaaniJob(id) {
  const j = vaaniJobs.get(id);
  if (!j) throw Object.assign(new Error('Vaani job not found.'), { status: 404 });
  j.paused = true;
  if (j.status === 'running') j.status = 'paused';
  j.updatedAt = Date.now();
  return summarizeVaaniJob(j);
}

function resumeVaaniJob(id) {
  const j = vaaniJobs.get(id);
  if (!j) throw Object.assign(new Error('Vaani job not found.'), { status: 404 });
  j.paused = false;
  if (j.status === 'paused') j.status = 'running';
  j.updatedAt = Date.now();
  return summarizeVaaniJob(j);
}

function cancelVaaniJob(id) {
  const j = vaaniJobs.get(id);
  if (!j) throw Object.assign(new Error('Vaani job not found.'), { status: 404 });
  j.cancelled = true;
  j.paused = false;
  j.status = 'stopped';
  j.updatedAt = Date.now();
  return summarizeVaaniJob(j);
}

function retryVaaniJob(store, id) {
  const j = vaaniJobs.get(id);
  if (!j) throw Object.assign(new Error('Vaani job not found.'), { status: 404 });
  for (const item of j.items) {
    if (item.status !== 'done') {
      item.status = 'queued';
      item.error = null;
    }
  }
  j.failedItems = 0;
  j.cancelled = false;
  j.paused = false;
  j.status = 'running';
  j.error = null;
  j.logs.push('↻ Retrying remaining/failed audio clips...');
  j.updatedAt = Date.now();
  runVaaniJobLoop(store, j);
  return summarizeVaaniJob(j);
}

module.exports = {
  SHLOKAS_AUDIO_DIR,
  ENCODING_PROFILES,
  shlokaAudioKey,
  shlokaAudioPaths,
  syncShlokasManifestFile,
  prepareVagdhenuText,
  getServerStatus,
  startVagdhenuServer,
  stopVagdhenuServer,
  getVaaniCoverage,
  synthesizeAndOptionallySave,
  deleteAudioFile,
  startVaaniBatchJob,
  listVaaniJobs,
  getVaaniJob,
  pauseVaaniJob,
  resumeVaaniJob,
  cancelVaaniJob,
  retryVaaniJob,
};
