# Operational handoff for the Flutter coding agent

**Update, 18 October 2026:** the user chose a separate Android + iOS app with Stage 1 UI-only work and Stage 2 backend discussion. The upgrade-in-place and Android-first mission below is historical audit guidance, not the current build instruction. Follow [the approved two-stage direction](15_APPROVED_TWO_STAGE_DIRECTION.md) and the [new Flutter project](../atmadeepa/README.md).

## Mission

Rebuild the Android `:app` Vedanta/Atmadipa reader in Flutter without losing scripture text, saved verse IDs or reading progress. The source is `../../AtmaDeepa - Kotlin/`, read only during this documentation assignment. A Flutter implementation should begin in its own approved project/workspace. The Android app has Compose UI, one giant ViewModel, in-memory Kotlin corpus plus Room v25 copies, SharedPreferences user state, six native launcher widgets, local/remote speech and optional AI. See [index and coverage](00_README_AND_COVERAGE.md).

For a concrete implementation reference, use the [engineering blueprint](11_FLUTTER_ENGINEERING_BLUEPRINT.md), [modern UI/UX specification](12_MODERN_UI_UX_SPECIFICATION.md), [AI and speech design](13_AI_AND_SPEECH_DESIGN.md), and [phase-by-phase implementation playbook](14_IMPLEMENTATION_PLAYBOOK.md). These are recommendations, not implemented features.

## Non-negotiable behavior to preserve

* Exact scripture/chapter/verse identity, readable Sanskrit/transliteration/anvaya/word meaning/explanation layers and reader next/previous/jump (`VedantaModels.kt`, `BookReaderScreen.kt`, `VedantaDataRepository.kt`).
* Bookmarks and per-scripture reading positions from the old named preferences (`UserPreferencesManager.kt:174-190`).
* Offline browsing/search of bundled content, dictionary, concepts and authored FAQs; local TTS fallback (`VedantaViewModel.kt`, `SanskritSpeechManager.kt`).
* Theme/font/verse-layer choices, sharing format and saved-verse actions (`SettingsScreen.kt`, `VerseShareFormatter.kt`).
* Six Android widgets and their launch actions if Android upgrade parity is required (`AndroidManifest.xml:29-112`, `widget/*.kt`).

## First concrete task

Create a **read-only corpus audit/export** from `VedantaDataRepository.kt:1049-1150` and `ScriptureDatabaseManager.kt:109-143`: enumerate final runtime verse IDs by scripture, compare with `assets/corpus/all_verses.json` and `corpus/canonical_*.json`, report duplicate/conflicting IDs and missing fields, record content hashes and source attribution status. Do not start by converting giant Kotlin literal files into Dart. The export must become the versioned seed input for [phase 1](09_KOTLIN_TO_FLUTTER_MIGRATION.md).

## Suggested order and target structure

1. Confirm application ID/signing and approved target platforms; freeze baseline and corpus rights.
2. Build reviewed corpus/ID alias manifest and migration fixtures.
3. Implement `lib/app`, `lib/core`, `lib/features/{library,reader,search,dictionary,concepts,saved,acharya,settings}`, plus Android `platform/` bridge as in [target architecture](08_FLUTTER_TARGET_ARCHITECTURE.md).
4. Ship offline reader/search/saved/settings first; speech/share/widgets next; optional AI last.
5. Run in-place upgrade, device, accessibility, performance and rollback gates before release.

## Migration traps

Room is disposable reference data and has destructive migration (`VedantaDatabase.kt:24-77`); bookmarks/progress are elsewhere. `getVerseById` can silently resolve the wrong verse by last number (`VedantaDataRepository.kt:1165-1183`). Corpus first-ID-wins deduplication can mask conflicts. Search results differ between Room and in-memory fallback; a connected-device preset search returned the 150-result cap. The “daily” verse is fixed. API keys are stored in plain preferences, while backup is enabled. AI model/provider labels may be stale and no live contract was tested. `ScriptureDetailScreen` in browse source appears unused by Activity routing. A device was later connected, and current dark-mode captures of key screens are linked from [UI audit](05_UI_UX_DESIGN_AUDIT.md); other flows and exact APK/source equivalence remain unverified.

## Decisions still needed

Owner: Android-only versus iOS; same package/signature; which six widgets must survive; canonical corpus edition/rights; authored versus remote AI scope, provider/consent/cost policy; whether daily rotation and seeded example bookmarks remain. These decisions control phases 0, 1, 4 and 5 in [migration plan](09_KOTLIN_TO_FLUTTER_MIGRATION.md). Do not invent an account or cloud sync.

## Checklist

- [ ] Read [features](01_PRODUCT_AND_FEATURES.md), [architecture](02_ANDROID_ARCHITECTURE.md) and [code map](03_CODE_AND_IMPLEMENTATION_MAP.md).
- [ ] Validate [data dictionary and storage](04_DATA_DATABASE_AND_BACKEND.md), then design migration fixtures.
- [ ] Review [UI audit](05_UI_UX_DESIGN_AUDIT.md) and [quality/security findings](06_SECURITY_PRIVACY_AND_QUALITY.md).
- [ ] Resolve P0/P1 items in [issues and opportunities](07_ISSUES_AND_PRODUCT_OPPORTUNITIES.md).
- [ ] Implement [Flutter target architecture](08_FLUTTER_TARGET_ARCHITECTURE.md) by [phases and acceptance gates](09_KOTLIN_TO_FLUTTER_MIGRATION.md).
- [ ] Complete real-device flows for onboarding, browse, saved, speech, widgets and accessibility; the captured screen subset does not prove release parity.
- [ ] Follow the [implementation playbook](14_IMPLEMENTATION_PLAYBOOK.md) and record decisions, contracts, tests and evidence for each vertical slice.
