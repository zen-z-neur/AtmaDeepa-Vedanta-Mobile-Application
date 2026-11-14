# Recommended Flutter target architecture

**Decision update:** the current project is a separate Android + iOS UI-only prototype. See [approved two-stage direction](15_APPROVED_TWO_STAGE_DIRECTION.md). Database and server architecture in this document are prior proposals for later discussion.

This is a **proposal**, grounded in the one-module Android feature set; it is not implemented. Target an Android upgrade first. Add iOS only after native widget and migration scope is decided. For concrete module contracts, UX behavior, AI/audio flows and execution gates, continue with the [engineering blueprint](11_FLUTTER_ENGINEERING_BLUEPRINT.md), [UI/UX specification](12_MODERN_UI_UX_SPECIFICATION.md), [AI/speech design](13_AI_AND_SPEECH_DESIGN.md) and [implementation playbook](14_IMPLEMENTATION_PLAYBOOK.md).

## Structure and boundaries

```text
lib/
  app/                 app shell, router, theme, localization, startup
  core/                result/error types, IDs, logging, database, secure storage
  features/
    library/           scripture and chapter browse, immutable corpus
    reader/            verse navigation, layout, progress, sharing, audio
    search/            FTS queries and filters
    dictionary/        terms and related verse links
    concepts/          concept and mahavakya links
    saved/             bookmarks
    acharya/           authored FAQ and optional remote AI
    settings/          preferences, privacy and data controls
  platform/            Android widget bridge and legacy migration
```

Use typed immutable `Scripture`, `Chapter`, `Verse`, `DictionaryEntry`, `Bookmark`, `ReadingPosition`, `ReaderSettings`, `AiConfiguration` and explicit `AppFailure` variants. Repository interfaces should exist where they separate durable sources from presentation (`CorpusRepository`, `UserLibraryRepository`, `SettingsRepository`, `AiGateway`, `SpeechGateway`), not for every helper. Keep content and user tables separate. Feature controllers expose loading/data/empty/error states. Inject repositories and gateways through providers; screens receive IDs and read state, not giant object payloads. Use typed routes for scripture/chapter/verse and preserve Android back/deep-link restoration. Make widget intent handling an adapter into the same route parser.

## Package choices checked 18 October 2026

| Need | Recommendation and reason | Alternative / compatibility gate |
|---|---|---|
| State/DI | [flutter_riverpod](https://pub.dev/packages/flutter_riverpod) 3.4.3 for scoped async state and overrides in tests | `provider`/manual DI for a smaller team; verify selected Flutter/Dart SDK satisfies package constraints. |
| Routes | [go_router](https://pub.dev/packages/go_router) 18.1.0 for URL/typed-route-friendly restoration | Navigator 2.0 directly if simpler; test widget intent and Android back behavior. |
| SQLite | [drift](https://pub.dev/packages/drift) 2.35.2 plus [drift_flutter](https://pub.dev/packages/drift_flutter) 0.3.1 for typed SQL, migrations and FTS | `sqflite` with hand-written SQL if schema is kept small; benchmark cold start and database size. |
| Settings | [shared_preferences](https://pub.dev/packages/shared_preferences/versions) 2.5.6 for nonsecret small preferences | Prefer `SharedPreferencesAsync` API; do not assume it automatically reads the old named Android preference file. |
| Secrets | [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage) 11.2.0 was the checked candidate for user keys | Recheck the pinned release's Android SDK floor and backup/exclusion behavior; use a platform keystore bridge if plugin requirements do not fit. |
| Local speech | [flutter_tts](https://pub.dev/packages/flutter_tts) 4.2.5 as candidate | Verify Sanskrit/Hindi voice selection and pause/stop on target devices; custom channel if unsupported. |
| Launcher widgets | [home_widget](https://pub.dev/packages/home_widget) 0.10.0 can pass data/update requests | Its own documentation says launcher UI still needs native code; retaining six Kotlin receivers may be less risky. |

Packages are recommendations, not guarantees. Pin tested versions after creating a Flutter project; check current SDK, Android Gradle compatibility, license and transitive dependencies in CI. Flutter's [architecture guide](https://docs.flutter.dev/app-architecture/guide) supports explicit UI/data separation. Avoid adding a network client stack until remote AI policy is approved.

## Proposed storage and sync

Create a bundled, versioned SQLite corpus from reviewed source with `scriptures`, `chapters`, `verses`, `dictionary_entries`, and optional FTS5 virtual tables. Preserve original IDs, names and fields for migration, but normalize JSON arrays to related tables only where queries need it. Add foreign keys and unique (`scripture_id`,`chapter_number`,`verse_number`) where corpus audit proves uniqueness. User-owned database: `bookmarks(verse_id PK, created_at)`, `reading_positions(scripture_id PK, verse_id, updated_at)`, optional `notes(id,verse_id,text,updated_at)` only if the feature is approved. Keep small display settings in preferences and API keys in secure storage. Apply all schema/seed changes transactionally, store content version/hash, test upgrade from every released version. Offline data is authoritative for reference content. No sync is needed for parity; if added later, explicit user account/consent, per-record modified times, tombstones for deletions and conflict policy are required. Never silently merge provider keys into sync.

## Runtime policy and measurable targets

Cold start to first readable home/reader frame: target <1.5 s on a defined low-mid Android test device with prebuilt corpus DB; search first result <300 ms for 2-character query over full corpus; adjacent verse navigation <100 ms; background seed/update must not block UI and must be recoverable after process death. These are **proposed acceptance targets**; measure and revise with baselines. Test 200% system font scaling, TalkBack traversal, dark/light contrast, offline startup/search, 10k repeated verse navigation without memory growth, and database migration with existing bookmarks/progress. Use structured crash/error logging without prompt/key/verse text; product analytics only after a privacy decision. See [migration plan](09_KOTLIN_TO_FLUTTER_MIGRATION.md).
