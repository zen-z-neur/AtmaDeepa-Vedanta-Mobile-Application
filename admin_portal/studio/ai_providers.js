'use strict';
// Registry of AI providers + models available in the Scripture Studio.
// tier: 'free' (generous free tier / free models), 'paid', 'free+paid' (free tier with paid upgrade), 'local'.
// Any provider also accepts a custom model id typed by the user.

const PROVIDERS = [
  {
    id: 'gemini', label: 'Google Gemini', kind: 'gemini', tier: 'free+paid',
    keyUrl: 'https://aistudio.google.com/apikey', keyHint: 'AIza...',
    docsUrl: 'https://ai.google.dev/gemini-api/docs/models',
    models: [
      { id: 'gemini-3.8-flash-lite', label: 'Gemini 3.8 Flash-Lite (Recommended — Fastest)', tier: 'free+paid' },
      { id: 'gemini-3.5-flash-lite', label: 'Gemini 3.5 Flash-Lite (Recommended — Ultra Fast)', tier: 'free+paid' },
      { id: 'gemini-4-hydrogen', label: 'Gemini 4 Hydrogen (Balanced Reasoning & Speed)', tier: 'free+paid' },
      { id: 'gemini-4-argon', label: 'Gemini 4 Argon (Efficient Frontier Reasoning)', tier: 'paid' },
      { id: 'gemini-4-neon', label: 'Gemini 4 Neon (Deepest Vedanta & Sanskrit Quality)', tier: 'paid' },
      { id: 'gemini-4-carbon', label: 'Gemini 4 Carbon (Frontier Scholarly & Sanskrit Depth)', tier: 'paid' },
      { id: 'gemini-3.1-flash-lite', label: 'Gemini 3.1 Flash-Lite (Lightweight High-Speed)', tier: 'free+paid' },
      { id: 'gemini-2.5-pro', label: 'Gemini 2.5 Pro', tier: 'free+paid' },
      { id: 'gemini-2.5-flash', label: 'Gemini 2.5 Flash', tier: 'free+paid' },
      { id: 'gemini-2.5-flash-lite', label: 'Gemini 2.5 Flash-Lite', tier: 'free+paid' },
      { id: 'gemini-2.0-flash', label: 'Gemini 2.0 Flash', tier: 'free+paid' },
    ],
  },
  {
    id: 'openai', label: 'OpenAI', kind: 'openai', tier: 'paid',
    baseUrl: 'https://api.openai.com/v1', keyUrl: 'https://platform.openai.com/api-keys', keyHint: 'sk-...',
    docsUrl: 'https://platform.openai.com/docs/models',
    models: [
      { id: 'gpt-5', label: 'GPT-5', tier: 'paid' },
      { id: 'gpt-5-mini', label: 'GPT-5 mini', tier: 'paid' },
      { id: 'gpt-5-nano', label: 'GPT-5 nano', tier: 'paid' },
      { id: 'gpt-4.1', label: 'GPT-4.1', tier: 'paid' },
      { id: 'gpt-4.1-mini', label: 'GPT-4.1 mini', tier: 'paid' },
      { id: 'gpt-4.1-nano', label: 'GPT-4.1 nano', tier: 'paid' },
      { id: 'gpt-4o', label: 'GPT-4o', tier: 'paid' },
      { id: 'gpt-4o-mini', label: 'GPT-4o mini', tier: 'paid' },
      { id: 'o3', label: 'o3 (reasoning)', tier: 'paid' },
      { id: 'o4-mini', label: 'o4-mini (reasoning)', tier: 'paid' },
    ],
  },
  {
    id: 'anthropic', label: 'Anthropic Claude', kind: 'anthropic', tier: 'paid',
    baseUrl: 'https://api.anthropic.com/v1', keyUrl: 'https://console.anthropic.com/settings/keys', keyHint: 'sk-ant-...',
    docsUrl: 'https://docs.anthropic.com/en/docs/about-claude/models',
    models: [
      { id: 'claude-opus-4-1', label: 'Claude Opus 4.1', tier: 'paid' },
      { id: 'claude-sonnet-4-5', label: 'Claude Sonnet 4.5', tier: 'paid' },
      { id: 'claude-sonnet-4-0', label: 'Claude Sonnet 4', tier: 'paid' },
      { id: 'claude-haiku-4-5', label: 'Claude Haiku 4.5', tier: 'paid' },
      { id: 'claude-3-5-haiku-latest', label: 'Claude 3.5 Haiku', tier: 'paid' },
    ],
  },
  {
    id: 'openrouter', label: 'OpenRouter (hundreds of models)', kind: 'openai', tier: 'free+paid',
    baseUrl: 'https://openrouter.ai/api/v1', keyUrl: 'https://openrouter.ai/keys', keyHint: 'sk-or-...',
    docsUrl: 'https://openrouter.ai/models?max_price=0',
    models: [
      { id: 'openrouter/auto', label: 'Auto Router (best model for the prompt)', tier: 'paid' },
      { id: 'deepseek/deepseek-r1:free', label: 'DeepSeek R1 (free)', tier: 'free' },
      { id: 'deepseek/deepseek-chat-v3.1:free', label: 'DeepSeek V3.1 (free)', tier: 'free' },
      { id: 'meta-llama/llama-3.3-70b-instruct:free', label: 'Llama 3.3 70B (free)', tier: 'free' },
      { id: 'qwen/qwen3-235b-a22b:free', label: 'Qwen3 235B (free)', tier: 'free' },
      { id: 'openai/gpt-oss-120b:free', label: 'GPT-OSS 120B (free)', tier: 'free' },
      { id: 'google/gemini-2.0-flash-exp:free', label: 'Gemini 2.0 Flash Exp (free)', tier: 'free' },
      { id: 'mistralai/mistral-small-3.2-24b-instruct:free', label: 'Mistral Small 3.2 (free)', tier: 'free' },
      { id: 'anthropic/claude-sonnet-4.5', label: 'Claude Sonnet 4.5', tier: 'paid' },
      { id: 'openai/gpt-5', label: 'GPT-5', tier: 'paid' },
      { id: 'google/gemini-2.5-pro', label: 'Gemini 2.5 Pro', tier: 'paid' },
      { id: 'x-ai/grok-4', label: 'Grok 4', tier: 'paid' },
    ],
  },
  {
    id: 'groq', label: 'Groq (very fast)', kind: 'openai', tier: 'free+paid',
    baseUrl: 'https://api.groq.com/openai/v1', keyUrl: 'https://console.groq.com/keys', keyHint: 'gsk_...',
    docsUrl: 'https://console.groq.com/docs/models',
    models: [
      { id: 'llama-3.3-70b-versatile', label: 'Llama 3.3 70B Versatile', tier: 'free+paid' },
      { id: 'llama-3.1-8b-instant', label: 'Llama 3.1 8B Instant', tier: 'free+paid' },
      { id: 'openai/gpt-oss-120b', label: 'GPT-OSS 120B', tier: 'free+paid' },
      { id: 'openai/gpt-oss-20b', label: 'GPT-OSS 20B', tier: 'free+paid' },
      { id: 'qwen/qwen3-32b', label: 'Qwen3 32B', tier: 'free+paid' },
      { id: 'moonshotai/kimi-k2-instruct', label: 'Kimi K2 Instruct', tier: 'free+paid' },
    ],
  },
  {
    id: 'cerebras', label: 'Cerebras', kind: 'openai', tier: 'free+paid',
    baseUrl: 'https://api.cerebras.ai/v1', keyUrl: 'https://cloud.cerebras.ai/platform', keyHint: 'csk-...',
    docsUrl: 'https://inference-docs.cerebras.ai/models/overview',
    models: [
      { id: 'gpt-oss-120b', label: 'GPT-OSS 120B', tier: 'free+paid' },
      { id: 'llama-3.3-70b', label: 'Llama 3.3 70B', tier: 'free+paid' },
      { id: 'qwen-3-32b', label: 'Qwen3 32B', tier: 'free+paid' },
      { id: 'llama3.1-8b', label: 'Llama 3.1 8B', tier: 'free+paid' },
    ],
  },
  {
    id: 'mistral', label: 'Mistral AI', kind: 'openai', tier: 'free+paid',
    baseUrl: 'https://api.mistral.ai/v1', keyUrl: 'https://console.mistral.ai/api-keys', keyHint: 'API key',
    docsUrl: 'https://docs.mistral.ai/getting-started/models/models_overview/',
    models: [
      { id: 'mistral-large-latest', label: 'Mistral Large', tier: 'free+paid' },
      { id: 'mistral-medium-latest', label: 'Mistral Medium', tier: 'free+paid' },
      { id: 'mistral-small-latest', label: 'Mistral Small', tier: 'free+paid' },
      { id: 'open-mistral-nemo', label: 'Mistral Nemo (open)', tier: 'free+paid' },
    ],
  },
  {
    id: 'deepseek', label: 'DeepSeek', kind: 'openai', tier: 'paid',
    baseUrl: 'https://api.deepseek.com/v1', keyUrl: 'https://platform.deepseek.com/api_keys', keyHint: 'sk-...',
    docsUrl: 'https://api-docs.deepseek.com/quick_start/pricing',
    models: [
      { id: 'deepseek-chat', label: 'DeepSeek V3 (chat)', tier: 'paid' },
      { id: 'deepseek-reasoner', label: 'DeepSeek R1 (reasoner)', tier: 'paid' },
    ],
  },
  {
    id: 'xai', label: 'xAI Grok', kind: 'openai', tier: 'paid',
    baseUrl: 'https://api.x.ai/v1', keyUrl: 'https://console.x.ai', keyHint: 'xai-...',
    docsUrl: 'https://docs.x.ai/docs/models',
    models: [
      { id: 'grok-4', label: 'Grok 4', tier: 'paid' },
      { id: 'grok-3', label: 'Grok 3', tier: 'paid' },
      { id: 'grok-3-mini', label: 'Grok 3 mini', tier: 'paid' },
    ],
  },
  {
    id: 'together', label: 'Together AI', kind: 'openai', tier: 'free+paid',
    baseUrl: 'https://api.together.xyz/v1', keyUrl: 'https://api.together.xyz/settings/api-keys', keyHint: 'API key',
    docsUrl: 'https://docs.together.ai/docs/serverless-models',
    models: [
      { id: 'meta-llama/Llama-3.3-70B-Instruct-Turbo-Free', label: 'Llama 3.3 70B Turbo (free)', tier: 'free' },
      { id: 'deepseek-ai/DeepSeek-R1', label: 'DeepSeek R1', tier: 'paid' },
      { id: 'deepseek-ai/DeepSeek-V3', label: 'DeepSeek V3', tier: 'paid' },
      { id: 'Qwen/Qwen3-235B-A22B-fp8-tput', label: 'Qwen3 235B', tier: 'paid' },
      { id: 'meta-llama/Llama-3.1-405B-Instruct-Turbo', label: 'Llama 3.1 405B Turbo', tier: 'paid' },
    ],
  },
  {
    id: 'nvidia', label: 'NVIDIA NIM', kind: 'openai', tier: 'free+paid',
    baseUrl: 'https://integrate.api.nvidia.com/v1', keyUrl: 'https://build.nvidia.com/settings/api-keys', keyHint: 'nvapi-...',
    docsUrl: 'https://build.nvidia.com/models',
    models: [
      { id: 'meta/llama-3.3-70b-instruct', label: 'Llama 3.3 70B', tier: 'free+paid' },
      { id: 'meta/llama-3.1-405b-instruct', label: 'Llama 3.1 405B', tier: 'free+paid' },
      { id: 'deepseek-ai/deepseek-r1', label: 'DeepSeek R1', tier: 'free+paid' },
      { id: 'nvidia/llama-3.1-nemotron-ultra-253b-v1', label: 'Nemotron Ultra 253B', tier: 'free+paid' },
    ],
  },
  {
    id: 'github', label: 'GitHub Models', kind: 'openai', tier: 'free+paid',
    baseUrl: 'https://models.github.ai/inference', keyUrl: 'https://github.com/settings/personal-access-tokens/new', keyHint: 'GitHub token (models:read)',
    docsUrl: 'https://github.com/marketplace/models',
    models: [
      { id: 'openai/gpt-4.1', label: 'GPT-4.1', tier: 'free+paid' },
      { id: 'openai/gpt-4o', label: 'GPT-4o', tier: 'free+paid' },
      { id: 'openai/gpt-4o-mini', label: 'GPT-4o mini', tier: 'free+paid' },
      { id: 'meta/Llama-3.3-70B-Instruct', label: 'Llama 3.3 70B', tier: 'free+paid' },
      { id: 'deepseek/DeepSeek-R1', label: 'DeepSeek R1', tier: 'free+paid' },
    ],
  },
  {
    id: 'ollama', label: 'Ollama (local, offline)', kind: 'openai', tier: 'local', noKey: true,
    baseUrl: 'http://localhost:11434/v1', keyUrl: 'https://ollama.com/download', keyHint: 'not needed',
    docsUrl: 'https://ollama.com/library',
    models: [
      { id: 'llama3.3', label: 'Llama 3.3 70B', tier: 'local' },
      { id: 'llama3.1:8b', label: 'Llama 3.1 8B', tier: 'local' },
      { id: 'qwen3:8b', label: 'Qwen3 8B', tier: 'local' },
      { id: 'gemma3:12b', label: 'Gemma 3 12B', tier: 'local' },
      { id: 'mistral', label: 'Mistral 7B', tier: 'local' },
      { id: 'deepseek-r1:8b', label: 'DeepSeek R1 8B', tier: 'local' },
    ],
  },
  {
    id: 'custom', label: 'Custom (OpenAI-compatible endpoint)', kind: 'openai', tier: 'custom', customBase: true,
    baseUrl: '', keyUrl: 'https://platform.openai.com/docs/api-reference/chat', keyHint: 'API key',
    docsUrl: '', models: [],
  },
];

const providerById = id => PROVIDERS.find(p => p.id === id) || PROVIDERS[0];

// Public metadata (never includes keys).
function publicProviders(keysSet = {}) {
  return PROVIDERS.map(p => ({
    id: p.id, label: p.label, tier: p.tier, keyUrl: p.keyUrl, docsUrl: p.docsUrl,
    keyHint: p.keyHint, noKey: Boolean(p.noKey), customBase: Boolean(p.customBase),
    baseUrl: p.baseUrl, models: p.models, hasKey: Boolean(keysSet[p.id]),
  }));
}

function extractErr(status, body) {
  let msg = body;
  try {
    const j = JSON.parse(body);
    msg = j?.error?.message || j?.message || body;
  } catch { /* keep raw */ }
  return new Error(`${status} ${String(msg).slice(0, 400)}`);
}

async function postJson(url, headers, payload) {
  const res = await fetch(url, {
    method: 'POST',
    headers: { 'content-type': 'application/json', ...headers },
    body: JSON.stringify(payload),
  });
  const text = await res.text();
  if (!res.ok) throw extractErr(res.status, text);
  return JSON.parse(text);
}

// Non-Gemini providers: returns the raw text of the model reply (JSON expected).
async function callExternal({ provider, apiKey, model, baseUrl, system, prompt, schema }) {
  const p = providerById(provider);
  const sys = `${system}\n\nReturn ONLY one valid JSON object (no markdown, no commentary) that conforms to this JSON schema:\n${JSON.stringify(schema)}`;
  const base = String(baseUrl || p.baseUrl || '').replace(/\/+$/, '');
  if (!base) throw new Error('No endpoint URL configured for this provider.');

  if (p.kind === 'anthropic') {
    const data = await postJson(`${base}/messages`, {
      'x-api-key': apiKey, 'anthropic-version': '2023-06-01',
    }, {
      model, max_tokens: 16000, system: sys,
      messages: [{ role: 'user', content: prompt }],
    });
    return (data.content || []).map(c => c.text || '').join('');
  }

  const headers = apiKey ? { authorization: `Bearer ${apiKey}` } : {};
  if (p.id === 'openrouter') { headers['x-title'] = 'AtmaDeepa Scripture Studio'; }
  const payload = {
    model,
    messages: [{ role: 'system', content: sys }, { role: 'user', content: prompt }],
    response_format: { type: 'json_object' },
  };
  let data;
  try {
    data = await postJson(`${base}/chat/completions`, headers, payload);
  } catch (err) {
    // Some providers/models reject response_format — retry plain.
    if (/^400|response_format|json_object/i.test(String(err.message))) {
      delete payload.response_format;
      data = await postJson(`${base}/chat/completions`, headers, payload);
    } else throw err;
  }
  return data?.choices?.[0]?.message?.content || '';
}

module.exports = { PROVIDERS, providerById, publicProviders, callExternal };
