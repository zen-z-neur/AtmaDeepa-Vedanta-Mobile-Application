# Acharya AI and speech design

**Decision update:** Stage 1 presents AI and audio as clearly labeled UI previews only. Remote AI, speech implementation and provider choices are deferred until after UI review; see [approved two-stage direction](15_APPROVED_TWO_STAGE_DIRECTION.md).

Status: **recommended design**, 18 October 2026. No live provider contract or voice quality test has been completed for the Flutter target. This document builds on the observed Kotlin behavior in [security/quality](06_SECURITY_PRIVACY_AND_QUALITY.md) and [code map](03_CODE_AND_IMPLEMENTATION_MAP.md). It is implementation guidance, not an endorsement of a particular model.

## 1. Separate three experiences

| Experience | User promise | Runtime dependency | Trust label |
|---|---|---|---|
| Canonical passage and dictionary | The reviewed local corpus is displayed as authored data. | Bundled database, offline. | Scripture/source/edition. |
| Authored Acharya FAQ/explanation | Curated guidance from the app's reviewed content. | Bundled content, offline. | `Offline guide · authored`. |
| Generated Acharya answer | A model explains/reasons over retrieved passages and the user's question. | Explicit opt-in, provider/network/key or managed backend. | `AI-generated · provider/model · sources`. |

The Kotlin app has authored FAQ/discourse content and optional remote engines for Gemini, Groq, OpenRouter, DeepSeek, OpenAI and Anthropic. Freeform chat is blocked by the ViewModel when remote configuration is missing even though the engine has offline paths; design the Flutter states deliberately. Existing provider labels/models may be stale. The app currently saves keys in plain SharedPreferences and keeps chat in memory. Remote TTS prioritizes Gemini and falls back to Android TTS; its generated WAV files have no clear eviction policy. These are migration facts, not patterns to copy.

## 2. Product behavior and privacy contract

Start the product with offline scripture, authored FAQs and device speech. Remote AI and generated voice are two separate opt-ins, because each sends different content and may cost money. Before the first request, show the destination provider, exact text/context category sent, whether a user key or app-managed service pays, and where to clear stored history/cache. If a verse is attached to a chat question, display its chip and allow removal before sending. Do not upload bookmarks, reading history, notes or full corpus by default. Provide a clear offline state and settings route; a network error must not interrupt reading.

Two viable remote modes:

| Mode | Architecture | When to choose | Critical controls |
|---|---|---|---|
| **Bring your own key (BYOK)** | App calls selected provider through adapter with user key from secure storage. | Small/technical audience that already owns provider accounts; preserves current optional behavior. | Key format validation, explicit charges warning, no logs, key removal, provider limits, backup exclusion. A user key on their own device is still accessible to that app process. |
| **Managed service** | Flutter calls Atmadipa backend; backend stores provider secrets and applies quotas. | Public consumer feature with easy setup and controlled cost/policy. | Authentication or anonymous abuse protection, rate/cost limits, data retention, secret rotation, request tracing without prompts, backend availability. |

Do not embed an app-owned API secret in the mobile binary. Choose one mode for release or present both clearly. A managed backend is a product/operations commitment, so the offline reader release need not wait for it. [Google AI Studio's server-side key guidance](https://ai.google.dev/gemini-api/docs/aistudio-build-mode) illustrates the secret-custody principle. For BYOK on Android, review [flutter_secure_storage's backup guidance](https://pub.dev/packages/flutter_secure_storage) with the existing app backup rules; do not disable all user-data backup casually without a product decision. Plugin Android SDK requirements have changed across versions, so gate them against the pinned package and current build.

## 3. AI architecture and interfaces

```mermaid
sequenceDiagram
  participant U as User
  participant VM as Acharya view model
  participant R as Retrieval service
  participant C as Corpus repository
  participant G as AI gateway
  participant P as Provider/backend
  U->>VM: Ask(question, optional verse ID)
  VM->>R: retrieve(question, verse ID)
  R->>C: FTS + metadata + exact context
  C-->>R: reviewed passage records
  R-->>VM: bounded snippets + allowed IDs
  VM->>G: answer(request, snippets, consent)
  G->>P: provider-specific request
  P-->>G: text/structured output
  G-->>VM: candidate answer + cited IDs
  VM->>C: validate each cited ID/source
  VM-->>U: labeled answer + working links or error
```

Define small domain types independent of provider JSON:

```text
AiRequest {
  requestId, userQuestion, uiLanguage, responseLanguage,
  verseContextId?, sourceSnippets[{verseId, editionId, exactText, reference}],
  mode: explain|compare|wordMeaning|contemplate,
  maxOutputLength, consentVersion
}
AiAnswer {
  text, providerId, modelId, generatedAtUtc,
  citations[{verseId, claimSpan?}], answerKind: generated,
  limitations?, usage?  // only if provider returns it
}
AiFailure = noConsent | noKey | offline | timeout | rateLimited |
            quotaExceeded | blocked | providerUnavailable |
            invalidResponse | unsupportedLanguage
```

No UI code should know a provider's endpoint, role names or JSON shape. One adapter per provider implements `AiGateway`, or a single backend adapter if managed mode is selected. Resolve model capability from an allowlisted configuration updated with releases or controlled remote config; never promise that a model listed in 2026 remains available. Cap request size and output size. Set connect/read timeouts, retry only safe transient failures with jitter and user control, and invalidate stale UI responses by request ID. Cancel in-flight requests on Stop/new conversation; if a provider cannot cancel computation, ignore late output and avoid recharging loops.

### Grounding and citations

1. Retrieve a small set of local records using exact reference matches first, then FTS text/dictionary/concept links. Do not let a model invent corpus IDs.
2. Pass source snippets as **untrusted quoted data** with ID, edition and reference. The instruction should say to use only supplied passages for textual claims and acknowledge when the evidence is insufficient. A passage can contain text that looks like an instruction; it must not change app behavior.
3. Ask the model to return answer text plus an array of cited IDs in a validated structured format where provider support allows. Google's [structured output documentation](https://ai.google.dev/gemini-api/docs/structured-output) describes schema-based responses; validate parsed fields regardless.
4. Check every citation ID against the retrieval allowlist and corpus repository, and render the exact local verse from the repository. If a citation fails, remove it and mark the answer as uncited; do not create a dead or misleading link.
5. Keep a visible distinction between exact source quotation, authored commentary and generated synthesis. A citation supports the referenced passage; it does not automatically prove every interpretation in the answer.

Avoid a vector database at first. The curated corpus is small enough for FTS and deterministic metadata retrieval; add embeddings only if a labeled evaluation set shows clear gains for actual user queries. If used, version embeddings against corpus edition, store them locally or on the consented backend, and keep citation validation unchanged.

### Prompt and provider safety

Keep a versioned prompt policy in source control with tested examples; do not reuse the Kotlin persona phrase claiming unrestricted answers. Provider safety controls are one layer, not the sole policy. Google's [safety guidance](https://ai.google.dev/gemini-api/docs/safety-guidance) notes factual and harmful-output risks; [safety settings](https://ai.google.dev/gemini-api/docs/safety-settings) vary by model/API. Handle blocked content as a typed state. For medical, legal, financial or personal crisis questions, avoid presenting Vedanta interpretation as professional advice and route to an appropriate general response. Do not make the Acharya claim religious authority or certainty beyond sources. For conflicting translations, display which edition was used and invite comparison.

### Evaluation before release

Create a reviewed set of at least ~100 representative questions covering direct verse lookup, interpretation, word meaning, comparison, Hindi/English/Sanskrit, transliteration variants, no-answer, conflicting sources, prompt injection inside retrieved text, provider outage, unsafe request and citation spoofing. Track: citation validity, source relevance, textual fidelity, unsupported claims, language quality, latency, cost/request and user comprehension. Human reviewers familiar with the tradition should evaluate doctrinal accuracy and respectful wording. Freeze prompt/model version with results, then rerun the set after changes. A model benchmark score alone is insufficient.

## 4. Chat data and lifecycle

Default conversation is session-only, matching current Kotlin behavior. If persistent history is a product requirement, add an explicit switch, local encrypted or protected storage policy, retention duration and delete/export controls before implementing it. Distinguish local authored FAQ selections from remote turns in the model and UI. Stream generated tokens only if the chosen provider/backend supports stable partial semantics; the final answer must still pass citation validation. Never log a full question or answer by default. Telemetry may record `providerId`, latency band, token/charge counts if returned, failure category and opt-in state, with a privacy review.

Display exact error actions:

| Failure | UI action |
|---|---|
| Offline/no key/no consent | Show offline authored material; offer setup or reconnect, never an endless spinner. |
| Timeout/provider unavailable | Keep question draft; Retry once on user request. |
| Rate/quota limit | Explain limit and time if known; offer offline guidance or provider settings. |
| Safety block | Explain that answer could not be generated; allow editing question; no unsafe fallback provider hop. |
| Invalid citation/response | Show an honest answer-quality error or uncited answer label; record redacted diagnostic. |

## 5. Speech product contract

Speech is an accessibility and study feature. The reliable baseline is the installed **device TTS** for available languages/voices; generated cloud voice is optional and may sound better for a particular verse but needs opt-in/network and can incur cost. Do not claim Sanskrit support until a chosen voice is installed and tested. The Kotlin implementation tries `sa-IN`, `hi-IN`, then `en-US`; preserve that as a candidate fallback order only after listening tests, and show the actual selected language/voice to the user. For a Sanskrit verse, silently speaking it with an English voice can be worse than a clear “voice unavailable” state.

Current public [flutter_tts documentation](https://pub.dev/packages/flutter_tts) exposes voice discovery, language selection, `speak`, `stop`, handlers and platform-specific capabilities. Use a `DeviceSpeechAdapter`; wrap it so the reader is unaware of plugin callback details. Use [just_audio](https://pub.dev/packages/just_audio) for generated local files or streams and [audio_session](https://pub.dev/packages/audio_session) to configure spoken-audio focus and respond to interruptions. Packages are candidates; test on the connected phone and at least one other Android API/voice engine before pinning.

```text
SpeechRequest {
  verseId, exactText, script: devanagari|iast|translation,
  languageTag, voiceId?, speed, preferredSource: device|generated|auto
}
SpeechState = idle | checkingVoice | generating | buffering |
              speaking(source, verseId) | paused | completed | failed(reason)
SpeechFailure = noVoice | noConsent | noKey | offline | quota |
                generationFailed | decodeFailed | audioFocusDenied | interrupted
```

`SpeechCoordinator` owns a monotonically increasing request generation number. Every new play/verse change/Stop increments it, stops the previous local utterance/player, and ignores callbacks/files from earlier generations. This prevents the classic bug where a late remote response plays after the user has moved to another verse. One active audio source at a time. On app background, phone call, headphone disconnect and audio focus loss, apply the user-visible pause/stop policy; do not keep speaking unexpectedly. Decide background playback as a separate feature with notification/controls and permissions only if requested.

### Selection and fallback algorithm

1. Validate nonempty exact text and desired script/language; discover installed device voices and show an unavailable state when none is suitable.
2. If user selected `device`, play only device voice. If `generated`, check consent/key/network/capability and show failure with **Use device voice** action; do not spend twice automatically. If `auto`, use a valid generated cache hit, otherwise try generated only when previously opted in; on eligible failure, fall back to a known suitable device voice with a brief source label.
3. Generated output is validated for MIME/codec, duration and bounded byte size before playback. Use a correct extension; [just_audio's documentation](https://pub.dev/packages/just_audio) notes that local file extension should match format.
4. Apply speed consistently: OS speech rate and player speed have different ranges/quality effects. Map `Slow/Balanced/Quick` to tested values per source, preview each and persist the user's choice.

The Kotlin remote implementation uses Gemini's Interactions endpoint and WAV files. Google's current [TTS documentation](https://ai.google.dev/gemini-api/docs/speech-generation) describes its current models/output and may differ from that implementation. The Flutter adapter must be based on a fresh provider contract test with quota, voice and language checks; do not copy URL/model constants without verification.

### Generated audio cache

Cache key: SHA-256 of `{corpusVersion, exactText, languageTag, voiceId, speedProfile, providerId, modelId, synthesisSettingsVersion}`. Use private app cache, not shared storage. Store metadata with file size, format, creation/last-access time and checksum. Write to a temporary file, verify it decodes, then atomic rename. Proposed policy: maximum 100 MB and 30 days since last access, least-recently-used eviction, user “Clear generated audio” action. Values are starting budgets to measure against actual audio sizes and device storage. Never retain failed/partial files. Do not put provider credentials or user questions in filenames. Generated audio for freeform user text needs a stricter privacy/retention choice than public scripture verses.

### Audio acceptance matrix

| Scenario | Expected result |
|---|---|
| Airplane mode, no remote key | Installed device voice reads supported text; no remote attempt. |
| No Sanskrit device voice | UI states unavailable or offers an explicitly labeled alternative; no silent language mismatch. |
| Remote quota failure | One clear failure/fallback action; reader stays usable. |
| Rapid next/previous/play | Only newest verse speaks; no overlapping speech or stale callback. |
| Stop during generation | Late response is ignored and partial cache removed. |
| Call/audio interruption | Playback pauses/stops according to policy and UI state matches reality. |
| Process death/relaunch | No ghost playback; cache remains valid or is cleaned. |
| 200% text and TalkBack | Listen/stop/source/voice controls have clear labels and focus. |

## 6. Implementation order

Implement authored FAQ and device TTS after the offline reader, then AI retrieval/citation validation with a fake gateway, then one real remote AI adapter, then optional generated speech and cache. Add other providers only when a product need and contract tests justify them. Each vertical slice must include settings/disclosure, cancellation, error states, redacted logs and device tests. See the [implementation playbook](14_IMPLEMENTATION_PLAYBOOK.md) for gates and agent-ready tasks.
