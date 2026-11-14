# Issues and product opportunities

Priority: P0 blocks a safe in-place release; P1 materially affects user trust or parity; P2 improves maintainability/experience. Confidence is static-review confidence, not a reproduced bug rate.

| Priority | Finding and evidence | User impact / confidence | Action |
|---|---|---|---|
| P0 | API keys are plain SharedPreferences strings; backup is enabled with template rules (`UserPreferencesManager.kt:108-125`, manifest, backup XML) | Possible key exposure; high | Secure storage, migration, key deletion, explicit backup policy. |
| P0 | An in-place Flutter upgrade depends on retaining application ID/signing, but release key continuity is unknown (`app/build.gradle.kts:18-60`) | Lost upgrade path/user data; high configuration, unknown credential continuity | Confirm signing identity before implementation/release. |
| P1 | DB v25 has destructive migration; no exported schema (`VedantaDatabase.kt:24-77`) | Reference data rebuild and future user data risk; high | Versioned seed and user-schema migration tests. |
| P1 | Search falls back only when Room result is empty, although Room searches fewer fields and caps 150 (`VerseDao.kt:29-30`, VM `searchVerses`). Connected-device “Brahman” preset displayed 150 results. | Inconsistent/possibly hidden results; high for cap, unknown additional match count | Unified FTS index and explicit ranking/pagination. |
| P1 | “Daily” home verse is fixed (`VedantaDataRepository.kt:1235-1239`) | Misleading daily expectation; high | Rename to featured or implement deterministic date rotation. |
| P1 | Freeform chat requires key even though engine has offline answer logic (`VedantaViewModel.kt:958-979`, `VedantaAiEngine.kt:919-...`) | Offline expectations conflict; high | Decide whether to expose curated offline answers, label them as authored, and keep freeform remote only. |
| P1 | AI persona directs unrestricted answers and provider model list makes free/available claims in code (`VedantaAiEngine.kt:61-...`, `AiProvider.kt:10-133`) | Trust, safety, cost and stale-model risk; high code evidence, live compatibility unknown | Remove absolute promises, check availability at runtime, ground citations and set safety boundaries. |
| P1 | `getVerseById` last-number fallback and duplicate-ID first-wins assembly (`VedantaDataRepository.kt:1075-1084,1165-1183`) | Wrong verse can open silently; high | Canonical ID map, exact aliases, duplicate conflict audit. |
| P1 | Corpus is split among many giant Kotlin lists plus JSON copies; provenance/rights not established (`data/repository/Vedanta*`, `assets/corpus/*.json`, `corpus/*.json`) | Content and release trust; high structure, unknown rights | Establish canonical reviewed dataset with source, edition, license and hashes. |
| P2 | Giant ViewModel and reader/settings screens couple many features (`VedantaViewModel.kt`, `BookReaderScreen.kt`, `SettingsScreen.kt`) | High change cost and regression risk; high | Split by feature with small testable controllers. |
| P2 | Gemini speech cache has no apparent eviction (`GeminiSpeechManager.kt:41,247-252`) | Storage growth; medium/high | Quota and clear-cache action. |
| P2 | UI strings are mainly hardcoded; language modes apply mostly to AI (`ui/screens/*.kt`, `res/values/strings.xml`) | Uneven Hindi/Nepali experience; high | Externalize strings and test language coverage. |

## Product direction

**Recommended essential vision:** a trustworthy, calm, offline Vedanta study companion. Its defensible strength is layered study of the same verse—original text, transliteration, anvaya, word meaning, contextual explanation and linked concepts—rather than a generic chatbot. Make text provenance and editorial status visible, preserve precise reading state, enable dependable cross-corpus search, and offer a readable, accessible reader. These follow directly from the existing model and screens (`VedantaModels.kt:45-174`, `BookReaderScreen.kt`, `DictionaryScreen.kt`).

**Optional ideas:** user annotations linked to stable verse IDs, a study path through concepts, multiple source editions with clear attribution, spaced reflection prompts, shareable study cards, and optional non-tracking reading streaks. Do not add account/cloud sync until user demand and data ownership are decided. A date-rotating contemplation needs editorial curation and deterministic offline behavior.

## Limited comparison, verified 18 October 2026

The publisher's [ISKCON Gita narration app page](https://apps.iskcondesiretree.com/bhagavad-gita-as-it-is-narration-in-english/) describes fully offline, bundled high-quality narration. Its [Gita Daily page](https://apps.iskcondesiretree.com/gita-daily/) describes fresh daily insights that remain readable after sync, with streaming for audio/video. These are adjacent Gita experiences, not direct Advaita multi-text equivalents; neither page proves current app-store behavior. The comparison suggests two opportunities: clearly distinguish bundled offline audio from generated TTS, and make “daily” content truly time-based if the label is retained. Atmadipa already exposes deeper word-by-word and multi-text reading in source; avoid copying another tradition's editorial content or UX blindly.

## AI decisions by user problem

| Use case | Inputs → outputs and placement | Benefit / cost / latency / privacy | Checks, fallback and simpler alternative |
|---|---|---|---|
| Explain a hard verse | Selected verse ID/text plus user question → concise sourced explanation; remote model only after opt-in | Potentially useful; variable provider cost and seconds of latency; verse/question leave device | Verify every citation against corpus IDs, label generation/uncertainty; offline authored explanation and dictionary link are simpler and primary. |
| Natural-language retrieval | Query → ranked verse IDs, local index first; optional model for query reformulation | May help vague queries; remote query exposure/cost only if opted in | Never invent verse IDs; FTS and synonyms may be sufficient without AI. |
| Chanting | Sanskrit text/voice/speed → audio via remote TTS, cached locally | Quality may improve; generation cost/latency and text sent to provider | Validate pronunciation with experts, show provider/cost, offer Android TTS and pre-recorded licensed audio where available. |
| Open-ended spiritual advice | Personal prompt/history → generated guidance | High privacy/safety burden, unreliable authority | **Reject as a default feature.** If retained, clear boundaries, no claim of enlightened authority, no unrestricted-answer instruction, escalation for high-stakes distress, privacy consent; curated FAQ is simpler. |

See [security](06_SECURITY_PRIVACY_AND_QUALITY.md) and [migration phases](09_KOTLIN_TO_FLUTTER_MIGRATION.md).
