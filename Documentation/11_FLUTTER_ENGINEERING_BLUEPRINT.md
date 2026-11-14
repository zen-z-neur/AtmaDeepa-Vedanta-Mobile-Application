# Atmadipa Flutter engineering blueprint

**Decision update:** [the approved two-stage direction](15_APPROVED_TWO_STAGE_DIRECTION.md) supersedes the Android-first upgrade, local database and backend timing assumptions here. Use this as background for Stage 2 discussion; Stage 1 is a UI-only preview in [atmadeepa](../atmadeepa/README.md).

Status: **recommended design, not implemented**. Prepared 18 October 2026 from the [Android audit](00_README_AND_COVERAGE.md). Android is the first release target; keep Dart code portable enough for iOS. This document is for study and for an implementation agent. Read [data facts](04_DATA_DATABASE_AND_BACKEND.md), [migration](09_KOTLIN_TO_FLUTTER_MIGRATION.md), and [AI/speech design](13_AI_AND_SPEECH_DESIGN.md) before coding.

## 1. Architecture decision in one page

Build one Flutter application using **feature-oriented UI, explicit view models, repositories as sources of truth, and narrow platform/network services**. Use Riverpod for dependency injection and reactive state; use go_router for ID-based navigation; use Drift/SQLite for the versioned offline corpus and user records. Add a domain service only for rules that span repositories or are reused across screens. This follows the responsibilities in Flutter's [architecture guide](https://docs.flutter.dev/app-architecture/guide) and [case study](https://docs.flutter.dev/app-architecture/case-study).

```mermaid
flowchart TD
  UI[Flutter views and design system] --> VM[Feature view models / Riverpod Notifiers]
  VM --> UC[Optional domain services: reader navigation, search ranking, AI grounding]
  VM --> CR[Corpus repository]
  VM --> UR[User library repository]
  VM --> SR[Settings repository]
  UC --> CR
  UC --> UR
  CR --> CDB[(Versioned bundled corpus SQLite + FTS)]
  UR --> UDB[(User SQLite)]
  SR --> PREF[Nonsecret preferences]
  VM --> AG[AI gateway]
  VM --> SG[Speech coordinator]
  AG --> NET[Optional remote provider / backend]
  SG --> TTS[OS TTS adapter]
  SG --> AUDIO[Generated-audio adapter]
  UI --> ROUTER[go_router]
  ROUTER --> WIDGET[Android widget/deep-link adapter]
```

**Dependency rule:** a view calls its view model; the view model asks repositories/gateways for data and returns immutable screen state. Repository implementations own SQL and migration details. No widget calls SQLite, HTTP, or secure storage directly. No repository imports Flutter widgets. Pass stable IDs across routes and widget intents, then resolve current content from the repository. This keeps a route correct after a content update or process death.

### Why this fit is deliberate

| Requirement observed in Kotlin | Design consequence |
|---|---|
| Hardcoded and Room-copied corpus; first-ID-wins dedup | Build one audited, versioned seed database; reject ambiguous IDs during export. |
| Bookmarks/progress in named Android SharedPreferences | Import once through a native bridge; use a transactional user database afterward. |
| Large single ViewModel | Split by user journey: home, library, reader, search, dictionary, saved, Acharya, settings. |
| Offline reading is core | No account, server, or network dependency on startup, reader, search, or saved items. |
| Six native launcher widgets | Keep Android-native receiver/layout layer; share stable IDs and user state through an adapter. |
| TTS and multiple AI providers | Hide external implementations behind capability-based gateways and explicit error states. |

## 2. Decision record and constraints

| ID | Decision | Reason and trigger to revisit |
|---|---|---|
| ADR-01 | Flutter, one application package, Android-first | User-requested target; reconsider iOS delivery only after native feature scope is known. |
| ADR-02 | Feature-first presentation, shared data/core modules | Allows independent screens while keeping corpus and preferences authoritative. Avoid a repository class per widget. |
| ADR-03 | Riverpod `Notifier`/`AsyncNotifier` for mutable UI state, `Provider`/stream providers for dependencies and reads | Scoped overrides make tests and previews practical. Revisit only if team already has a stronger state-stack standard. [Package](https://pub.dev/packages/flutter_riverpod). |
| ADR-04 | go_router with stable, validated path/query parameters | Deep links, browser-like URLs, Android widget intents and restoration need the same canonical route contract. [Package](https://pub.dev/packages/go_router). |
| ADR-05 | Drift with two storage roles: read-mostly corpus and writeable user state | Typed queries, migrations, watchable saved lists; FTS5 must be verified on target devices. [Drift](https://pub.dev/packages/drift), [Drift Flutter](https://pub.dev/packages/drift_flutter). |
| ADR-06 | `SharedPreferencesAsync` only for small nonsecret settings; secure storage only for user-supplied provider keys | Correct separation of durable settings and secrets. Existing Android named preferences require explicit migration. [shared_preferences](https://pub.dev/packages/shared_preferences), [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage). |
| ADR-07 | Local OS TTS baseline; optional remote voice | Reader remains useful offline and without a key. [flutter_tts](https://pub.dev/packages/flutter_tts). |
| ADR-08 | No managed AI backend for the offline MVP | The corpus does not need one. If the product funds managed AI, add a small proxy with authentication, quotas, observability and key custody; never ship a shared provider secret in the app. |

Package versions in [the earlier architecture overview](08_FLUTTER_TARGET_ARCHITECTURE.md) were checked on 18 October 2026. Resolve against the selected Flutter/Dart SDK and pin exact compatible versions in `pubspec.lock`; a package listing does not prove device behavior.

## 3. Suggested project layout

```text
lib/
  main.dart                        # minimal bootstrap, zone/error hooks
  app/
    app.dart                       # MaterialApp/router/themes/localizations
    bootstrap.dart                 # open DB, migration gate, load settings
    router.dart                    # canonical routes and deep-link parsing
    design_system/                 # tokens, type, shared controls
  core/
    ids.dart                       # stable IDs and validation
    failure.dart                   # typed failure and retry policy
    result.dart                    # success/failure contract
    database/                     # schema and migrations
    platform/                     # platform channels, lifecycle
    telemetry/                    # redacted logging interface
  features/
    home/{presentation,domain}/
    library/{presentation,domain,data}/
    reader/{presentation,domain,data}/
    search/{presentation,domain,data}/
    dictionary/{presentation,domain,data}/
    saved/{presentation,domain,data}/
    acharya/{presentation,domain,data}/
    settings/{presentation,data}/
  data/
    corpus/                        # corpus DB implementation, seed verification
    user/                          # user DB implementation
    ai/                            # optional provider adapters
    speech/                        # OS and remote audio adapters
android/app/src/main/kotlin/.../    # legacy import + launcher widget bridge
assets/corpus/                     # reviewed seed DB + manifest
test/                               # unit, repository and widget tests
integration_test/                   # upgrade and device journeys
tool/corpus/                        # deterministic export/validation utilities
```

This is an ownership map, not a requirement to create empty directories. Put a class where the behavior lives; move it to shared `core` only after two features truly need it. Keep generated Drift files next to their source and out of manual edits.

## 4. Core contracts and screen state

Use immutable IDs and models. An ID is opaque to UI; never derive a verse from the final numeric segment. The current Kotlin `getVerseById` fallback can return an unrelated verse, so migration must use an explicit alias map and fail closed for ambiguous IDs.

```dart
extension type VerseId(String value) {}
extension type ScriptureId(String value) {}

class Verse {
  final VerseId id;
  final ScriptureId scriptureId;
  final String chapterId;
  final int orderInChapter;
  final String original;
  final String? transliteration;
  final String? anvaya;
  final String? meaning;
  final String? commentary;
  final String? contemplation;
  final String sourceEditionId;
  // Immutable constructor and equality are implementation details.
}

abstract interface class CorpusRepository {
  Future<Verse?> verseById(VerseId id);
  Future<List<VerseSummary>> versesInChapter(String chapterId, {int offset, int limit});
  Future<List<SearchHit>> search(SearchQuery query);
  Future<CorpusManifest> manifest();
}

abstract interface class UserLibraryRepository {
  Stream<Set<VerseId>> watchBookmarkIds();
  Future<void> setBookmark(VerseId id, {required bool saved});
  Future<void> saveReadingPosition(ScriptureId scriptureId, VerseId id);
  Future<VerseId?> readingPosition(ScriptureId scriptureId);
}
```

These are **illustrative contracts**, not drop-in code. The real `Verse` schema must be generated from the audited corpus, including all layer fields and source attribution. Do not silently fill unknown translations. UI state should be explicit: `loading`, `ready`, `empty`, `recoverableError`, `fatalDataError`. A reader `ready` state contains the verse, enabled layer order, current bookmark state, adjacent IDs and speech state. Keep remote AI state separate so a failed request cannot blank the verse.

For writes, use commands with idempotent semantics (`setBookmark(id, saved: true)`) and optimistic UI only when rollback is visible. Give writes a result/error contract rather than swallowing SQLite failures. Flutter documents a [Result pattern](https://docs.flutter.dev/app-architecture/design-patterns/result); apply it consistently or use typed exceptions with one translation boundary, not a mixture.

### State ownership

| State | Owner | Durability |
|---|---|---|
| Current search text/filter | Search view model | Route query when shareable; otherwise session |
| Selected verse and reader layer controls | Route ID + settings repository | Route + preferences |
| Bookmark and reading position | User library repository | User database |
| AI in-flight request and current conversation | Acharya view model | Session by default; persistent history only with user-facing control |
| Audio playback/utterance | Speech coordinator | Session; generated audio cache is disposable |
| Theme, font scale, layer order, chosen local voice | Settings repository | Preferences |
| API key | Secret store | Encrypted platform storage; never route/log/backup |

## 5. Database and corpus contract

**Export first, then design the schema.** Reproduce the runtime assembly in `VedantaDataRepository.kt:1049-1150` and `ScriptureDatabaseManager.kt:109-211` in an offline export tool. Emit a manifest with source file, edition/license decision, counts, content hash, exact IDs, duplicate/conflict report, and alias decisions. Stop on two different texts sharing one ID. The JSON counts in the [index](00_README_AND_COVERAGE.md) are input counts, not final runtime counts.

Proposed physical storage:

```text
corpus.sqlite (bundled, immutable between content releases)
  corpus_meta(version, schema_version, sha256, generated_at, attribution_manifest)
  scriptures(id PK, title, sort_order, ...)
  chapters(id PK, scripture_id FK, number, title, sort_order, ...)
  verses(id PK, chapter_id FK, order_in_chapter, original, transliteration,
         anvaya, meaning, commentary, contemplation, source_edition_id, ...)
  verse_components(verse_id FK, kind, position, text) only if audited content needs it
  dictionary_entries(id PK, headword, normalized_headword, definition, ...)
  verse_fts(...) and dictionary_fts(...) with rebuild/version verification

user.sqlite (writeable, backed up only per explicit product policy)
  schema_meta(version, completed_legacy_import, corpus_version_seen)
  bookmarks(verse_id PK, created_at_utc)
  reading_positions(scripture_id PK, verse_id, updated_at_utc)
  [notes only if approved]
```

Do not introduce a foreign key from user DB to a separate attached corpus DB unless migration and device behavior are proven. Validate user IDs against the corpus in repository code and preserve unresolved IDs in an import report, rather than discarding user data. Prebuild FTS in the seed; inspect tokenization for Devanagari, IAST diacritics, Roman transliteration and common spelling variants. Define normalization fixtures for `शङ्कर`, `शंकर`, `Sankara`, `Śaṅkara` and for punctuation; do not promise semantic equivalence from a simple tokenizer. Search response includes matched field, highlight ranges mapped to original text, result ID and source label. Avoid running full-corpus Dart filtering on every keystroke.

For corpus upgrades: verify checksum, stage a new DB, open/read smoke queries, atomically switch the active version, retain a fallback until successful launch, and keep the user DB separate. For user schema upgrades: use explicit versioned migrations and fixture tests. A failed corpus update must not erase bookmarks. Android Room's `fallbackToDestructiveMigration` does not justify doing that in Flutter.

## 6. Android upgrade bridge

An in-place upgrade needs the **same application ID and compatible signing**. Confirm those before any UI work that assumes preservation. On first Flutter launch, a small Kotlin bridge reads the old named preferences and exports a typed snapshot of bookmark IDs, reading positions, reader settings, AI settings presence and widget settings. Flutter maps IDs through a reviewed alias manifest. Commit user SQLite writes in a transaction, then write new preferences and any key to secure storage, verify each store, and finally set an import-complete marker. SQLite, preferences and secure storage cannot share one transaction, so each stage must be idempotent and safe to repeat after process death. Move keys directly to secure storage, never through logs, analytics, crash reports or a JSON file. Test interruption after each stage. The exact old preference keys and types are in [data documentation](04_DATA_DATABASE_AND_BACKEND.md); implement from code, not from guessed names.

Widget receivers cannot be replaced by a Flutter widget tree. Keep the existing six Android `AppWidgetProvider`/RemoteViews identities if upgrade parity is required; expose only `verseId`, display text, theme variant and an update call through the bridge. Test each launch `PendingIntent` against the canonical route parser. The [home_widget package](https://pub.dev/packages/home_widget) may help data exchange, but its launcher UI still requires native implementation.

## 7. Reliability, security and performance

| Concern | Rule | Verification |
|---|---|---|
| Startup | Open last valid corpus and user store before rendering content; show a meaningful repair screen on checksum/schema failure. No network call on critical path. | Cold and warm launches, corrupted DB fixture, airplane mode. |
| Search | Debounce input, cancel or ignore stale results by query generation, page results; state the cap if one exists. | Rapid query changes, empty/no-result/error, large result set. |
| Reader | Query adjacent IDs by stable order; cache nearby pages; preserve scroll and selected layer state per route. | Chapter boundary, rotation, process recreation, large text. |
| Privacy | Never embed managed API secrets, log prompts/keys, or silently send verse/user text. Show provider and request scope before first remote use. | Network inspection and redaction tests. |
| Logging | Record event name, timing and typed failure only. Content, secret and full prompt are excluded. | Test captured logs and crash payload. |
| Accessibility | Semantic labels, focus order, text scaling, contrast, screen reader paths. | Flutter guideline tests and real TalkBack sweep. |
| Performance | Proposed targets: first readable frame <1.5 s, search first result <300 ms, adjacent verse <100 ms on a named low-mid device. | Measure in profile/release mode and revise after baseline. |

Use [Flutter performance guidance](https://docs.flutter.dev/perf/best-practices) to avoid heavy work in `build`, giant rebuilding widget trees and synchronous DB parsing on the UI isolate. Targets above are project acceptance goals, not framework guarantees.

## 8. Test pyramid and release gates

1. **Pure unit:** ID parsing, alias mapping, layer ordering, verse navigation, search normalization, citation allowlist, audio state transitions.
2. **Repository/database:** real SQLite fixtures; migration from each released user schema; FTS Devanagari/IAST fixtures; failed seed swap; duplicate ID rejection.
3. **Widget:** reader, search, settings, bookmark and remote-consent states; semantics and large-text screenshots. Use [Flutter accessibility guideline tests](https://docs.flutter.dev/ui/accessibility/accessibility-testing).
4. **Integration/device:** upgrade installed Kotlin build to same-ID Flutter build; compare bookmark/progress hashes; test all six widget intents, offline mode, TTS voice availability, audio interruption, Android back/deep links and process death.
5. **Release:** format/analyze/test, deterministic corpus hash, dependency/license review, min-SDK device, dark/light large-font screenshot set, reproducible signing/rollback plan.

Stop a release when an ID maps to a different verse, a saved item disappears, a remote request occurs without consent, or offline reader/search fails. Visual polish cannot compensate for those failures.

## 9. Questions to record as decisions

The next agent may build the offline shell while these are decided, but should not infer answers: approved corpus edition/rights; same package/signature; Android-only vs iOS release; required widget parity; managed AI vs user-supplied keys; whether chat history persists; daily content rotation; source attribution format. Record each answer as an ADR with owner, date, evidence and migration impact.
