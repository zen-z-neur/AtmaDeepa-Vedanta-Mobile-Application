# Flutter implementation playbook for the next coding agent

**Decision update:** the user approved a separate Android + iOS app, with Stage 1 UI/UX only and Stage 2 backend/database discussion. Follow [the current two-stage direction](15_APPROVED_TWO_STAGE_DIRECTION.md); the upgrade/import packages below are historical recommendations and are not Stage 1 tasks.

Status: **execution plan**, 18 October 2026. This is written so a new agent can act without rereading the Kotlin repository blindly. The repository audit remains the factual baseline; all Flutter architecture and UI details in [11](11_FLUTTER_ENGINEERING_BLUEPRINT.md), [12](12_MODERN_UI_UX_SPECIFICATION.md), and [13](13_AI_AND_SPEECH_DESIGN.md) are proposals until implemented and tested.

## 1. Start here

Read [index/coverage](00_README_AND_COVERAGE.md), [features](01_PRODUCT_AND_FEATURES.md), [data/database](04_DATA_DATABASE_AND_BACKEND.md), [UI audit](05_UI_UX_DESIGN_AUDIT.md), [quality risks](06_SECURITY_PRIVACY_AND_QUALITY.md), [migration phases](09_KOTLIN_TO_FLUTTER_MIGRATION.md), then the three new design documents. The Android source path is `../../AtmaDeepa - Kotlin/` relative to this documentation folder. During this documentation task it was read-only; a future coding task must honor its own workspace authorization. Do not assume existing JSON files equal the runtime corpus.

**Working objective:** preserve a trusted, offline Vedanta reader and existing user state while improving navigation, reading, search, speech and optional Acharya AI. The connected V2424 device was inspected in dark mode for a subset of screens; no Flutter build exists yet, and the installed Kotlin APK was not proven to match the checkout byte for byte.

## 2. Minimum decisions to record before app migration

Create `docs/decisions/ADR-*.md` in the implementation project with owner/date and evidence. Record:

1. Package/application ID and signing continuity. If the Flutter build cannot upgrade the old app in place, the migration mechanism changes fundamentally.
2. Corpus edition, translation and font/artwork licensing, source attribution and canonical ID policy.
3. Required Android launcher widgets (all six for parity unless product owner explicitly changes scope).
4. Android-only first release versus simultaneous iOS, with iOS-specific audio/widget scope.
5. Remote AI product model: disabled, BYOK, managed backend or both; consent, cost, retention and key policy.
6. Whether daily content truly rotates and whether example bookmarks must be removed/migrated.

Do not block independent offline corpus audit and UI shell work while a decision is pending. Label unresolved choices and avoid hardcoding a guess into durable IDs or keys.

## 3. Phase-by-phase work packages

### P0 — Reproducible baseline and corpus export

**Inputs:** Kotlin runtime assembly in `data/repository/VedantaDataRepository.kt:1049-1150`, Room population in `data/db/ScriptureDatabaseManager.kt:109-211`, JSON files under `corpus/` and `app/src/main/assets/corpus/`.

**Tasks:** capture Git revision and installed APK metadata; build a read-only export utility that instantiates or faithfully replays runtime assembly; output `corpus_manifest.json`, normalized passage records and duplicate/conflict report. Audit exact verse IDs, chapter ordering, all seven verse layers, dictionary links, authored FAQ references and missing values. Record edition/source/license per content source. Compare export against existing JSON counts without substituting those files as authority. Reject conflicting duplicate IDs; author an explicit alias table for renamed IDs. Run deterministic export twice and compare hashes.

**Done when:** manifest has stable count/hash, zero unresolved ID conflicts, source attribution status for every corpus family and a small golden fixture (one short/long passage per family, Sanskrit/IAST/missing layers). A reviewer can answer why any excluded passage is excluded. Do not start UI data import before this gate.

### P1 — Flutter skeleton, storage and routing

**Tasks:** create Flutter project in its approved location; pin a compatible Flutter/Dart SDK and package lock; establish formatting/lint/CI; add theme/light/dark/text styles, localization scaffolding, route parser, typed IDs and error/result types. Build reviewed corpus SQLite seed and FTS. Add user SQLite, preferences repository and secure-store adapter. Keep native bridge stubs for legacy import/widgets. Add a bootstrap screen with recoverable corpus-failure state. Implement repository fixtures with real SQLite.

**Done when:** airplane-mode launch opens a known passage from the bundled DB; a chapter's order and ID list exactly match manifest; search fixtures cover Devanagari, IAST and reference lookup; invalid ID displays a clear missing-content state; a corrupted seed does not overwrite user data. The implementation follows [dependency boundaries](11_FLUTTER_ENGINEERING_BLUEPRINT.md).

### P2 — Core product vertical slices

Implement each slice from route → view model → repository → UI state → tests. Prioritize:

1. Home resume/start and Explore scripture/chapter list.
2. Reader text layers, next/previous/jump and source metadata.
3. Saved/bookmarks and reading progress.
4. Search, dictionary and concept links.
5. Reading settings, share formatting and onboarding.

Use the [UI states and components](12_MODERN_UI_UX_SPECIFICATION.md). Keep the original verse required while reordering/hiding other layers. Build one chapter/verse route and reuse it from search, saved and concept links. Avoid creating a giant global controller again.

**Done when:** all core journeys work offline, bookmarks and reading position survive process death, every visible action has a label, and light/dark/200% text screenshots have been reviewed. Search must distinguish no results from load/error and disclose/paginate beyond any result cap.

### P3 — In-place Android import and widgets

**Tasks:** with confirmed ID/signing, create an upgrade fixture from the released Kotlin app containing bookmarks, positions, custom layer order, theme/audio settings, provider key presence and widgets. Read the old named SharedPreferences through Kotlin and map all IDs using the approved alias manifest. Write new user data transactionally; mark the import complete only after verification. Preserve unresolved IDs in an import report visible to users/support. Move any user key straight into secure storage under the approved policy. Reuse or reimplement six widget receivers/layouts with stable provider identities and route intents; test all six sizes/actions.

**Done when:** upgrade in place retains every known valid bookmark/position; repeated or interrupted import is idempotent; old saved items do not silently change verse; widget taps open correct Flutter route after cold start. Compare before/after exported ID lists as an automated fixture. Read [migration traps](10_AGENT_HANDOFF.md).

### P4 — Speech, authored Acharya, remote AI

**Tasks:** add authored offline FAQ and local TTS first. Build `SpeechCoordinator` state/cancellation and voice picker; test actual Sanskrit/Hindi engine availability. Add retrieval/citation validation with a fake AI gateway and adversarial fixtures. Only then add one selected provider/backend adapter with consent, key/secret custody, errors, timeout, quota and model capability checks. Add generated speech only after local speech is reliable; implement bounded cache and interruption handling.

**Done when:** all [AI and audio matrix](13_AI_AND_SPEECH_DESIGN.md) cases pass on devices; remote text cannot be sent before opt-in; no key or prompt appears in logs/backups; every rendered AI citation resolves to the audited corpus; fast verse changes never play stale audio. Other providers are additional work packages, not implicit parity.

### P5 — Release hardening

**Tasks:** profile cold/warm launch, search and next/previous on a named lower-tier phone; run accessibility scanner, TalkBack, 200% type, localization and contrast checks; review licenses, dependency advisories, backup/data deletion and network disclosures. Run full upgrade/rollback on a copy of a real Kotlin installation and manual widget sweep. Document differences from Kotlin behavior and feature flags.

**Done when:** no P0/P1 issue remains in [issue ledger](07_ISSUES_AND_PRODUCT_OPPORTUNITIES.md); performance targets are measured or revised with evidence; signed release artifact and rollback plan are reviewed. Do not infer success from emulator-only tests.

## 4. Agent task template

Use this template for each coding assignment:

```text
Objective: [one observable user journey]
Source evidence: [audit doc + exact Kotlin paths/lines]
Target contract: [route, view model state, repository method, data IDs]
UI states: [ready, loading, empty, error, offline, large text]
Data/security constraints: [migration, provenance, consent, redaction]
Acceptance: [device/fixture assertions with expected IDs/text]
Out of scope: [explicitly deferred dependency]
Evidence to return: [changed paths, test results, screenshots, unresolved risks]
```

Example first coding ticket: **“Export canonical runtime corpus”**. Output a deterministic manifest and exact-ID fixture; compare `VedantaDataRepository` runtime list with JSON assets; report duplicates and unlicensed/unknown sources. Do not generate Dart literals or screens as part of that ticket. Example reader ticket: **“Open `/read/:scriptureId/:chapterId/:verseId` offline from a SearchHit, render required original and user-selected layers, save bookmark, return to search at same scroll offset.”** Include process-death and 200% text checks.

## 5. Contracts and review checklist for every pull request

- Data moves in one direction: view → view model command → repository/service → immutable state → view. External API/SQL stays outside widgets.
- Every navigation target uses an exact stable ID; no guessed suffix or translated title used as identity.
- Every async operation has a cancellation/stale-result rule, typed failure, visible retry/action and no endless spinner.
- Every visible scripture quotation has a source/reference; generated AI copy has a generated label and validated links.
- User data is preserved across schema/content updates; import has fixture proof and does not swallow unknown IDs.
- Device/network permission, remote consent, secret handling and logs match the documented policy.
- Screen is tested in light/dark, narrow/large text and TalkBack where interaction changed.
- Tests prove behavior at a boundary (ID mapping, SQLite migration, audio cancellation, citation validation), not merely that a widget constructor runs.

## 6. Suggested CI and verification commands

Run from the **new Flutter project**, adapting paths/SDK versions to the actual setup:

```text
flutter --version
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
flutter test integration_test -d <device-id>
flutter build apk --release
```

Add project scripts for deterministic corpus export and hash validation, Drift migration tests, secret/log scanning and screenshot comparison. Run integration tests on a physical Android device with the migration fixture; a fresh install cannot prove upgrade preservation. Use Flutter DevTools profile mode for frame/startup evidence and inspect `adb logcat` for redaction. Official [Flutter architecture](https://docs.flutter.dev/app-architecture/guide), [performance](https://docs.flutter.dev/perf/best-practices), [internationalization](https://docs.flutter.dev/ui/internationalization) and [accessibility testing](https://docs.flutter.dev/ui/accessibility/accessibility-testing) are the primary implementation references.

## 7. Traceability matrix

| User-visible promise | Kotlin evidence | Flutter owner | Critical acceptance |
|---|---|---|---|
| Browse/read scripture offline | `VedantaDataRepository`, `BookReaderScreen`, Room schema | Corpus repo + library/reader features | Exact ID/text/order fixture, airplane mode. |
| Keep saved reading | `UserPreferencesManager`, `SavedVersesScreen` | User repo + legacy import | Before/after ID and position comparison. |
| Search and dictionary | `SearchScreen`, `VerseDao`, `VedantaDictionaryRepository` | FTS + search/dictionary features | Unicode fixtures, no hidden truncation. |
| Layer/font/theme control | `VerseComponent`, `SettingsScreen`, theme files | Settings repo + design system | Required original, 200% scale, dark/light. |
| Share and deep link | `VerseShareFormatter`, Activity routes | Share service + router | Exact source reference, reopen correct verse. |
| Listen to verse | `SanskritSpeechManager`, `GeminiSpeechManager` | Speech coordinator/adapters | Local fallback, source label, interruption/cancel. |
| Ask Acharya | `VedantaAiEngine`, `AiSeekerScreen` | Authored FAQ + optional AI gateway | Consent, citation validity, failure states. |
| Launcher glance | `widget/*.kt`, manifest/XML | Native widget bridge | Six receiver identities and cold-start intents. |

## 8. Known limits of this package

The audit did not run Gradle tests or verify source/APK byte equivalence. Content accuracy, translation rights, font licenses, all widget layouts, voice quality and provider contracts remain to be validated. The proposed navigation and colors need usability/contrast testing. Treat package versions and provider capabilities as time-sensitive and recheck official docs when implementation starts. Record any changed conclusion in an ADR and update these docs rather than silently diverging.
