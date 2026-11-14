# Kotlin → Flutter migration blueprint

**Decision update:** the user chose a new app, not an in-place replacement, and Stage 1 UI/UX precedes backend/data work. Read [the approved two-stage direction](15_APPROVED_TWO_STAGE_DIRECTION.md); upgrade/import steps below are historical options, not current tasks.

This is the implementation contract for the next agent. Source is `../../AtmaDeepa - Kotlin/`; status is static-review status, not device proof. Start with [coverage](00_README_AND_COVERAGE.md), [feature inventory](01_PRODUCT_AND_FEATURES.md) and [data model](04_DATA_DATABASE_AND_BACKEND.md). Preserve the Android application ID and signing only after owner confirmation; an in-place upgrade and automatic local-data migration depend on both.

## Screen-by-screen behavior and data contracts

| Android surface → Flutter route | Inputs / query | User action → state or navigation | Disposition |
|---|---|---|---|
| Splash `SplashScreen` → `/` | first-use flags | Continue to onboarding, welcome or home; pending widget destination after startup | Preserve route semantics; simplify timing. |
| Onboarding `OnboardingScreen` → `/onboarding` | local step | next/complete sets onboarding flag | Preserve, allow skip and revisit. |
| Welcome `WelcomeScreen` → `/welcome` | category list | category sets welcome flag, opens first scripture or home | Preserve with explicit category choice. |
| Home `HomeScreen` → `/home` | featured verse, bookmark IDs, resume ID | open verse, reader, library, saved, search, dictionary, concepts, AI, settings | Redesign hierarchy; relabel static “daily” or rotate. |
| Darshanam `VedantaDarshanamScreen` → `/library` | categories/counts | choose category → category detail | Preserve. |
| Category `CategoryDetailScreen` / browse `ScriptureBrowseScreen` → `/library/:category` | category and scripture list | select scripture → description | Consolidate duplicate list presentations after UI verification. |
| Description `ShastraDescriptionScreen` and legacy `ScriptureDetailScreen` composable → `/library/:scriptureId/about` | scripture metadata/chapter list | start reading or select chapter/verse | Preserve one route; verify whether legacy composable is unused. |
| Reader `BookReaderScreen` → `/read/:scriptureId/:chapter/:verse` | exact verse ID and user reader settings | previous/next, chapter/sidebar/jump, bookmark/share/chant, full screen, AI sheet | Preserve core; split view from controls; exact ID routing. |
| Verse detail `VerseDetailScreen` → `/verse/:id` or reader sheet | verse ID, bookmark/settings | open concept, bookmark, chant, layout | Investigate whether separate screen should remain; preserve actions. |
| Search `SearchScreen` → `/search` | query, category, scripture/chapter, number mode | submit/filter → deterministic results; open verse | Preserve and unify index. |
| Dictionary `DictionaryScreen` → `/dictionary` and `/:id` | query/category/entry ID | filter, select term, pronounce, open related verse | Preserve. |
| Concepts/detail `ConceptsScreen` → `/concepts`, `/:id` | concept and linked verse IDs | open concept/verse | Preserve. |
| Saved `SavedVersesScreen` → `/saved` | bookmark IDs → verses | open/remove/copy/share/explore | Preserve, remove seeded sample bookmarks for new installs only after owner decision. |
| AI `AiSeekerScreen` → `/acharya` | FAQ, session chat, provider settings | select authored FAQ, optional remote question, linked verse, clear chat | Redesign with authored/generated labels and consent. |
| Settings `SettingsScreen` → `/settings` | theme, font, layout, audio, AI, data | update preferences, clear saved, restart onboarding | Preserve grouped settings; add privacy/cache controls. |
| Dialogs/popups | selected verse, reader layout, AI config, jump target, bookmark event | validate, commit/dismiss and restore focus | Preserve function as Flutter sheets/dialogs. |

The Activity currently wires routes in `MainActivity.kt:375-663`; VM state/actions are in `VedantaViewModel.kt:45-1231`. `ScriptureDetailScreen` exists in `ScriptureBrowseScreen.kt:306` but was not found as an Activity route; treat it as unused until runtime/reference check. No URL deep link is implemented; new route URLs are internal target design.

## Component, data and integration mapping

| Existing Android | Flutter target | Treatment / check |
|---|---|---|
| `MainActivity`, `VedantaApp`, manual `AppDestination` list | `MaterialApp.router` + typed routes | Replace manual stack; test Android back and widget launch. |
| `VedantaViewModel` single StateFlow | feature-scoped Riverpod notifiers/controllers | Separate reader, search, saved, settings, AI/audio state; preserve action semantics. |
| `VedantaDataRepository`, `Vedanta*Complete*`, `VedantaChaptersData` | versioned corpus SQLite + `CorpusRepository` | Preserve stable IDs and vetted text; review duplicate/conflict rules and rights before conversion. |
| `ScriptureEntity`, `ChapterEntity`, `VerseEntity`, `DictionaryEntryEntity`, DAOs | typed Drift tables/queries | Recreate reference fields and indexes; add provenance and explicit migrations. |
| `UserPreferencesManager` | `SettingsRepository` + secure-key store + one-time Android bridge | Migrate bookmarks, progress, layout, theme, audio/AI choices. |
| `VedantaFaqRepository`, `AcharyaMultilingualDiscourses` | bundled authored FAQ/discourse dataset | Label authored content; preserve IDs/related verses. |
| `VedantaAiEngine`, `AiProvider` | optional `AiGateway` behind consent/config | Revalidate endpoints/models and costs; do not carry unrestricted persona instruction. |
| `SanskritSpeechManager`, `GeminiSpeechManager` | `SpeechGateway`: local TTS plus optional remote TTS/cache | Preserve stop/fallback/voice/speed; test real device and API contract. |
| `VerseShareFormatter`, Android chooser | pure Dart formatter + share plugin | Golden text-format tests; preserve citation/reference and editable footer policy. |
| Six `AppWidgetProvider`s, `RemoteViews`, XML info/layout | native Android receivers kept initially, Flutter data bridge if needed | Preserve receiver class identities for existing launcher widgets; test refresh and intents. |
| `INTERNET`, `ACCESS_NETWORK_STATE` | Android manifest permissions | Preserve only if AI/TTS remote enabled; no notification permission needed for in-app popup. |
| Backup rules | explicit Android backup/data-extraction rules | Exclude keys and clarify user data backup/restore. |

## Local data migration and compatibility

1. Snapshot old `vedanta_preferences` keys and Room version 25 schema from the installed release. `UserPreferencesManager.kt:18-190` is the key contract; Room entities are in `data/db/entities/`.
2. On first Flutter launch, a small Kotlin platform bridge reads the *old named preference file* and optionally opens Room read-only for validation. Flutter `shared_preferences` is not presumed to see the named file automatically. Preserve the same application ID/signature or this step cannot access existing app-private storage.
3. Build a normalized migration payload: bookmark IDs; global/per-scripture progress; theme/font/layout/transliteration; TTS engine/voice/speed; onboarding/welcome flags; AI provider/model/language. Move provider keys only after consent to secure storage. Treat initial default bookmarks as default data, not proof the user saved them.
4. Check every ID against new canonical corpus and maintain an explicit old→new alias table. Do not use `getVerseById`'s last-number heuristic. Preserve unresolved IDs in a recovery report rather than dropping them.
5. Write user tables in one transaction and set a versioned migration marker after validation. Re-running must be idempotent. Keep old preferences/Room untouched until a successful release; have a rollback path via the previous APK/build and retained data.

There is no app-owned API or authentication session to carry forward. Online AI provider behavior is client-side; model IDs and endpoint contracts require fresh verification. No cloud synchronization is present, so add none for parity. For widget compatibility, test pinned widgets across upgrade with class names, provider metadata and `PendingIntent` action strings unchanged until a deliberate replacement plan exists.

## Implementation phases

| Phase | Inputs → deliverables | Verification / definition of done |
|---|---|---|
| 0. Freeze evidence and decisions | This package, source snapshot, owner decisions on ID/signing, corpus rights, AI and six widgets → approved scope | All unresolved questions in [handoff](10_AGENT_HANDOFF.md) answered or explicitly deferred; corpus/source hashes recorded. |
| 1. Canonical data | Kotlin aggregation and JSON copies → reviewed export, schema, ID alias report | Compare IDs/counts/text fields by scripture, detect duplicates/empty fields, license/source attribution, representative manual editorial check. |
| 2. Flutter shell and library | Theme, fonts, routes, corpus → runnable home, library, browse, reader | Cold/offline launch; exact verse route and back behavior; screenshots and accessibility checks on phone/tablet sizes. |
| 3. Search, saved and settings | Room queries, preference keys → FTS search, bookmarks/progress, personalization | Exact search fixtures, empty/loading/error, migration from real v25 data and fresh install, no lost user IDs. |
| 4. Speech, share and widgets | TTS managers, formatter, six providers → parity integration | Native voice fallback/stop, cached audio, chooser formatting, all widget tap/cycle paths on device. |
| 5. AI and hardening | FAQ/discourse and optional network policy → authored FAQ, consented AI gateway | Mocked provider contract tests, live sandbox smoke with test keys, privacy copy, no key logs, citation validation. |
| 6. Release | Full Android candidate → staged build and rollback package | Signed upgrade from existing app, migration pass, existing pinned widgets, accessibility/performance baselines, crash monitoring, owner sign-off. |

## Required tests and acceptance

Unit: exact ID parser/aliases, corpus uniqueness, verse formatting, search ranking/filtering, reading-position rules, preference migration, failure mapping. Widget: every route's data/empty/error state, Devanagari and IAST at 200% text scale, dark/light, keyboard/TalkBack semantics. Integration: cold first launch, offline browse/search, upgrade from old app with bookmarks/progress, AI opt-in/out, local/remote TTS, all widget actions and `onNewIntent`. Visual: golden captures for reader, search, dictionary and settings at compact/large widths. Performance: targets in [Flutter architecture](08_FLUTTER_TARGET_ARCHITECTURE.md), measured on named hardware. Security: no key in logs/backups, deletion/rotation. **Feature parity gate:** every implemented row in [feature inventory](01_PRODUCT_AND_FEATURES.md) has a tested Flutter disposition; no persistent record silently disappears; read/search/share/audio and widget paths work without regressions. **UX gate:** reader is accessible at 200% text scale, all secondary actions reachable, empty/error/loading states clear. Roll back release by stopping rollout; retain old storage until migration validation, and do not depend on downgrading a mutated schema.

## Risks and decisions

Highest risks: corpus provenance and ID conflicts, signing/ID continuity, unknown live AI/TTS contracts, widget host compatibility and no current device-run proof. See [issues](07_ISSUES_AND_PRODUCT_OPPORTUNITIES.md) and [security](06_SECURITY_PRIVACY_AND_QUALITY.md). Do not publish on static review alone.
