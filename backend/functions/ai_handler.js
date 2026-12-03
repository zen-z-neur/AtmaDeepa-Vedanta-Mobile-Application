'use strict';

const DEFAULT_GEMINI_MODEL = 'gemini-3.8-flash-lite';
const DEFAULT_SAFETY_SETTINGS = [
  { category: 'HARM_CATEGORY_HARASSMENT', threshold: 'BLOCK_MEDIUM_AND_ABOVE' },
  { category: 'HARM_CATEGORY_HATE_SPEECH', threshold: 'BLOCK_MEDIUM_AND_ABOVE' },
  { category: 'HARM_CATEGORY_SEXUALLY_EXPLICIT', threshold: 'BLOCK_MEDIUM_AND_ABOVE' },
  { category: 'HARM_CATEGORY_DANGEROUS_CONTENT', threshold: 'BLOCK_MEDIUM_AND_ABOVE' },
];
const fail = (status, message) => Object.assign(new Error(message), { status });

function validateInput(body) {
  if (!body || typeof body !== 'object' || Array.isArray(body)) throw fail(400, 'A JSON object is required.');
  const { prompt, instruction, messages } = body;
  if (prompt !== undefined && (typeof prompt !== 'string' || !prompt.trim())) throw fail(400, 'Prompt must be non-empty text.');
  if (instruction !== undefined && typeof instruction !== 'string') throw fail(400, 'Instruction must be text.');
  if (messages !== undefined && (!Array.isArray(messages) || messages.length > 50)) throw fail(400, 'Provide at most 50 messages.');
  const contents = (messages || []).map(message => {
    if (!message || !['user', 'assistant', 'model'].includes(message.role) || typeof message.content !== 'string' || !message.content.trim()) throw fail(400, 'Each message requires a supported role and non-empty text.');
    return { role: message.role === 'user' ? 'user' : 'model', parts: [{ text: message.content }] };
  });
  if (prompt) contents.push({ role: 'user', parts: [{ text: prompt }] });
  if (!contents.length) throw fail(400, 'Missing prompt or messages.');
  if (Buffer.byteLength(JSON.stringify(body), 'utf8') > 128 * 1024) throw fail(413, 'AI request exceeds 128 KiB.');
  return { contents, instruction };
}

function createAiHandler({ pool, generate, verifyIdToken, consumeQuota, timeoutMs = 25000, now = Date.now, logger = console }) {
  return async (req, res) => {
    res.setHeader('Cache-Control', 'no-store');
    if (req.method === 'OPTIONS') return res.status(204).send('');
    if (req.method !== 'POST') return res.status(405).json({ error: 'Use POST.' });
    const controller = new AbortController();
    let timer;
    const disconnect = () => { if (!res.writableEnded) controller.abort(); };
    res.once?.('close', disconnect);
    try {
      const deadline = now() + timeoutMs;
      const timeout = new Promise((_, reject) => {
        timer = setTimeout(() => { controller.abort(); reject(fail(504, 'The AI request timed out. Please try again.')); }, timeoutMs);
      });
      const input = validateInput(req.body);
      const token = /^Bearer\s+(\S+)$/i.exec(req.headers?.authorization || '')?.[1];
      if (!token) throw fail(401, 'Sign in to use managed AI.');
      let user;
      try { user = await Promise.race([verifyIdToken(token), timeout]); }
      catch (error) { if (error.status === 504) throw error; throw fail(401, 'Invalid or expired Firebase ID token.'); }
      if (!user?.uid || user.firebase?.sign_in_provider === 'anonymous') throw fail(403, 'A signed-in account is required.');
      if (!pool.keyCount) throw fail(503, 'Managed AI is not configured.');
      await Promise.race([consumeQuota(user.uid), timeout]);
      const run = async () => {
        const attempted = new Set();
        let lastStatus = 429;
        while (attempted.size < pool.keyCount && !controller.signal.aborted && now() < deadline) {
          const key = pool.getNextAvailableKey(attempted);
          if (!key) break;
          attempted.add(key);
          pool.stats.get(key).requests++;
          try {
            const response = await generate(key, {
              model: DEFAULT_GEMINI_MODEL,
              contents: input.contents,
              config: { systemInstruction: input.instruction, maxOutputTokens: 3072,
                safetySettings: DEFAULT_SAFETY_SETTINGS,
                thinkingConfig: { thinkingLevel: 'low' }, abortSignal: controller.signal,
                httpOptions: { timeout: Math.max(1, deadline - now()), retryOptions: { attempts: 1 } } },
            });
            const blockReason = response?.promptFeedback?.blockReason;
            const finishReason = response?.candidates?.[0]?.finishReason;
            if (blockReason || ['SAFETY', 'PROHIBITED_CONTENT', 'SPII'].includes(finishReason)) {
              throw fail(422, 'This response was filtered for safety. Please rephrase your question or reach out for support if you are in distress.');
            }
            const text = typeof response?.text === 'string' ? response.text.trim() : '';
            if (!text) throw fail(502, 'Empty AI response.');
            pool.markSuccess(key);
            return { text, model: DEFAULT_GEMINI_MODEL };
          } catch (error) {
            if (controller.signal.aborted) throw fail(504, 'The AI request timed out. Please try again.');
            const status = Number(error.status || error.statusCode || 502);
            pool.markError(key);
            // A bad key must not disable the other healthy keys. Never return provider errors/keys.
            if (status === 422) throw error;
            if (![401, 403, 429, 500, 502, 503, 504].includes(status)) throw fail(502, 'The AI provider could not complete the request.');
            pool.markRateLimited(key, status === 401 || status === 403 ? 300 : 60);
            lastStatus = status === 429 ? 429 : 503;
          }
        }
        throw fail(controller.signal.aborted || now() >= deadline ? 504 : lastStatus,
          'Managed AI is temporarily busy. Please retry shortly.');
      };
      return res.status(200).json(await Promise.race([run(), timeout]));
    } catch (error) {
      const status = Number.isInteger(error.status) && error.status >= 400 && error.status <= 599 ? error.status : 503;
      if (!error.status) logger.error({ event: 'ai_dependency_failure', code: String(error.code || 'unknown') });
      if (status === 429 || status === 503) res.setHeader('Retry-After', '60');
      return res.status(status).json({ error: error.status ? error.message : 'Managed AI is temporarily unavailable.', ...(status === 429 ? { retryAfterSeconds: 60 } : {}) });
    } finally {
      clearTimeout(timer);
      res.removeListener?.('close', disconnect);
    }
  };
}

// One receipt per UID; transactions enforce the quota across function instances.
function createQuotaLimiter(getFirestore, { limit = 10, windowMs = 60000, now = Date.now } = {}) {
  return uid => {
    const db = getFirestore();
    const ref = db.collection('_ai_rate_limits').doc(uid);
    return db.runTransaction(async tx => {
      const snapshot = await tx.get(ref);
      const current = snapshot.data();
      const time = now();
      const active = current && current.until > time;
      if (active && current.count >= limit) throw fail(429, 'Too many AI requests. Please retry in a minute.');
      tx.set(ref, { count: active ? current.count + 1 : 1, until: active ? current.until : time + windowMs });
    });
  };
}

module.exports = { createAiHandler, createQuotaLimiter, validateInput, DEFAULT_GEMINI_MODEL };
