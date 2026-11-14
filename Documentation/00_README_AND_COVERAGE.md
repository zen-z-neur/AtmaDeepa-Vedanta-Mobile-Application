# Atmadipa Android → Flutter investigation

**25 October 2026 UI implementation update:** the latest full-app dark glass,
Vivo-measured Melooha-proportioned navigation, shared motion system, connected
splash/loading state and blurred pop-outs are recorded in
[dark glass app redesign](23_DARK_GLASS_APP_REDESIGN.md). Typography and the
connected splash are recorded in [research-led UI implementation](22_RESEARCH_LED_UI_IMPLEMENTATION.md). Use
[the combined V1 plan](20_ATMADEEPA_V1_COMBINED_PRODUCT_PLAN.md) for the current
product proposal and the new UI document for the implemented visual changes.

**Latest approved direction:** build a separate Android + iOS Flutter app in two stages. Stage 1 restores the original Kotlin workflow, page coverage, reader and settings with elegant, consistent system typography and the existing logos. Stage 2 will design the server-side content platform and databases after UI review. Read [the approved two-stage direction](15_APPROVED_TWO_STAGE_DIRECTION.md) and [source-flow parity and review](16_UI_FLOW_PARITY_AND_REVIEW.md) before following older migration recommendations. The new UI project is [atmadeepa](../atmadeepa/README.md).

Investigated 18 October 2026. Source (read only): `../../AtmaDeepa - Kotlin/`. This package is for a second coding agent implementing a Flutter replacement. **Observed** means the repository demonstrates it; **Inferred** means a reasoned interpretation; **Recommended** is a target design; **Unknown** requires a decision or runtime check. Paths below are relative to the Android repository unless prefixed `../`.

## Read in this order

1. [Product and features](01_PRODUCT_AND_FEATURES.md)
2. [Android architecture](02_ANDROID_ARCHITECTURE.md) and [implementation map](03_CODE_AND_IMPLEMENTATION_MAP.md)
3. [Data and backend](04_DATA_DATABASE_AND_BACKEND.md) and [UI audit](05_UI_UX_DESIGN_AUDIT.md)
4. [Security and quality](06_SECURITY_PRIVACY_AND_QUALITY.md), [issues and opportunities](07_ISSUES_AND_PRODUCT_OPPORTUNITIES.md)
5. [Flutter architecture](08_FLUTTER_TARGET_ARCHITECTURE.md), [migration plan](09_KOTLIN_TO_FLUTTER_MIGRATION.md), [agent handoff](10_AGENT_HANDOFF.md)
6. For implementation study: [engineering blueprint](11_FLUTTER_ENGINEERING_BLUEPRINT.md), [modern UI/UX specification](12_MODERN_UI_UX_SPECIFICATION.md), [AI and speech design](13_AI_AND_SPEECH_DESIGN.md), [agent implementation playbook](14_IMPLEMENTATION_PLAYBOOK.md)

## Identity and method

**Observed:** `settings.gradle.kts` declares one `:app` module named Vedanta; `app/build.gradle.kts` uses application ID `com.aistudio.vedanta.kptxrz`, version 1.0/code 1, min SDK 24 and target SDK 36. The code package is `com.example`. The UI brands itself Atmadipa/Vedanta. `README.md` is a generic AI Studio setup note and does not document the current product. The two root specifications are aspirational, so implementation takes priority. [Evidence: `settings.gradle.kts`, `app/build.gradle.kts`, `README.md`, `AI_ACHARYA_SOUL_SPEC.md`, `VEDANTA_MASTER_SPEC.md`.]

I enumerated main source, tests, resources, bundled data, build files and tools; traced the Activity, ViewModel, repositories, Room, preferences, AI/TTS, widgets and each route; structurally scanned the large generated corpus files and inspected representative records and aggregation code. JSON parse checks succeeded: `corpus/canonical_gita.json` 701 records, `canonical_non_gita.json` 820, `app/src/main/assets/corpus/all_verses.json` 1970, `bhagavad_gita.json` 701. These counts describe JSON files, **not** the actual deduplicated runtime corpus. The authoritative runtime assembly is in `VedantaDataRepository.kt:1049-1150` and `ScriptureDatabaseManager.kt:109-211`. The corpus needs a full semantic/source-license audit before publication.

Read-only checks: `android info` succeeded. The first `adb devices -l` found no device; after the user connected a V2424 device, the installed `com.aistudio.vedanta.kptxrz` version 1.0/code 1 was launched without a rebuild. `android layout --flat` stalled at its instrumentation-server step, so UI inspection used `android screen capture` and visually guided taps. Current captures in this folder cover home, reader, dictionary, AI, search/results and settings. The installed APK was not proven byte-identical to this checkout. Gradle tests/build were not run because they would write into the read-only Android repository. Older repository screenshots, including `live_home_verified.png`, remain historical artifacts of unknown provenance. No source files were changed.

## Repository overview and coverage ledger

The table below lists each relevant file or a coherent family. **Detailed** means behavior or schema was traced; **structural** means declarations, data shape, references, and representative records were examined, without a line-by-line editorial audit; **inventory** means existence and purpose were established. The large content and historical tooling limitations are explicit.

| File or group | Role | Coverage / limit |
|---|---|---|
| `settings.gradle.kts`, root `build.gradle.kts`, `gradle/libs.versions.toml`, `app/build.gradle.kts`, `gradle.properties`, wrapper files, `.env.example`, `.gitignore`, `app/proguard-rules.pro` | Build and configuration | Detailed configuration scan; no build executed. Local properties and keystore values intentionally excluded. |
| `app/src/main/AndroidManifest.xml`, `res/xml/backup_rules.xml`, `data_extraction_rules.xml` | Entry points, permissions, backups | Detailed. |
| `MainActivity.kt`, `VedantaApplication.kt` | Startup, navigation, app init | Detailed. |
| `ui/viewmodel/VedantaViewModel.kt`, `BookmarkNotification.kt` | State, actions, navigation | Detailed behavioral paths. |
| `data/model/*.kt`, `data/preferences/UserPreferencesManager.kt` | Domain and durable settings | Detailed. |
| `data/db/VedantaDatabase.kt`, `ScriptureDatabaseManager.kt`, `data/db/dao/*.kt`, `data/db/entities/*.kt` | SQLite schema, reads, writes, seeding | Detailed. |
| `data/repository/VedantaDataRepository.kt`, `VedantaChaptersData.kt`, `VedantaDictionaryRepository.kt`, `VedantaFaqRepository.kt`, `Vedanta108UpanishadsRepository.kt`, `VedantaPrakaranaData.kt`, `VedantaPrakaranaMasterData.kt` | In-memory catalogs and lookup | Detailed aggregation and API; content records sampled. |
| `data/repository/Vedanta*Complete*.kt`, `VedantaAuthenticCorpusData.kt`, `VedantaVersesExtended.kt`, `VedantaIshaMandukyaData.kt`, `VedantaKenaKaivalyaData.kt` | Large hardcoded verse corpus and legacy sets | Structural; every file inventoried, assembly references checked, individual translations not independently authenticated. |
| `data/ai/VedantaAiEngine.kt`, `AcharyaMultilingualDiscourses.kt`, `ui/audio/*.kt` | Online/offline responses, TTS | Detailed control/network paths; discourse copy sampled. |
| `ui/screens/*.kt` (16 files), `ui/components/*.kt` (8 files), `ui/util/VerseShareFormatter.kt`, `ui/theme/*.kt` | Compose screens, dialogs, sharing, design tokens | Screen routes/interactions and shared components traced; large reader/settings visual details sampled. |
| `widget/*.kt` (7 files), `res/layout/widget_*.xml` (6), `res/xml/widget_*_info.xml` (6), widget `res/drawable/*.xml` | Six native home widgets | Providers and update/actions traced; XML structurally inventoried. Launcher rendering unverified. |
| `res/values/*.xml`, `res/font/*.ttf`, `res/drawable/*`, `res/mipmap-*/*`, `assets/branding/*` | Theme, strings, typography, images | Structural plus representative image inspection. Binary artwork and font license not audited. |
| `assets/corpus/*.json`, `corpus/*.json` | Bundled/external corpus copies | JSON parse and field/count inspection; runtime asset use not found. Content provenance unverified. |
| `app/src/test/**/*.kt` (6), `app/src/androidTest/**/*.kt` (1) | Unit/Robolectric/instrumentation checks | Test names/assertion topics inspected; tests not run. |
| `tools/*.py`, `tools/*.ps1`, `tools/*.java`, `tools/*.json`, `tools/cache_bs/*` | Corpus generation/audit history and cached source material | Inventory and representative scripts; not executed, not fully audited. Treat generated outputs as data needing provenance checks. |
| `AI_ACHARYA_SOUL_SPEC.md`, `VEDANTA_MASTER_SPEC.md`, `README.md`, root `*.png` and `*dump*.xml` | Plans and historical captures | Reviewed for context only; not proof of the connected installed build. |
| `.tmp-gita/`, `.tmp-gita-json/`, `.gradle/`, `.kotlin/`, `.idea/`, `build/`, `app/build/`, `tools/__pycache__/`, `.git/` | Third-party checkout, IDE caches, generated outputs | Excluded from handwritten application coverage; may contain dependency/build artifacts. |

## Glossary

*Corpus* = scripture, chapter, verse and dictionary content. *Prakarana grantha* = explanatory Vedanta text. *Mahavakya* = prominent philosophical statement. *Anvaya* = Sanskrit prose word order. *Nididhyasana* = contemplation. *Acharya* = the app's guide persona. *Widget* = Android launcher home widget, distinct from a Flutter UI widget.

## Questions affecting migration

1. Which exact corpus edition, translation rights and source attribution are approved? Affects bundled content and release review.
2. Is Android only the release target, and must all six launcher widgets retain stable identities? Affects native scope.
3. Should the Flutter app retain the existing application ID/signing identity to upgrade in place? Affects migration feasibility.
4. Should user supplied AI provider keys be supported, and under which privacy/consent policy? Affects security and AI architecture.
5. Should “daily” content rotate by date? Current app fixes it to the first Isha verse (`VedantaDataRepository.kt:1235-1239`).
6. Does the installed APK match this exact source checkout, and how do all unvisited flows/widgets behave? Current device captures establish only the inspected screens.

## Per-file Kotlin source ledger

All files below were included in the source inventory. Coverage level describes this investigation, not code quality. Large corpus files were structurally inspected and sampled, without independently authenticating each verse.

| Source file (relative to app/src/) | Lines | Coverage |
|---|---:|---|
| `androidTest/java/com/example/ExampleInstrumentedTest.kt` | 22 | Test declarations/assertions reviewed; not run |
| `main/java/com/example/data/ai/AcharyaMultilingualDiscourses.kt` | 1467 | Behavioral review; discourse text sampled |
| `main/java/com/example/data/ai/VedantaAiEngine.kt` | 1507 | Detailed control/schema review |
| `main/java/com/example/data/db/dao/ChapterDao.kt` | 26 | Detailed control/schema review |
| `main/java/com/example/data/db/dao/DictionaryDao.kt` | 29 | Detailed control/schema review |
| `main/java/com/example/data/db/dao/ScriptureDao.kt` | 29 | Detailed control/schema review |
| `main/java/com/example/data/db/dao/VerseDao.kt` | 47 | Detailed control/schema review |
| `main/java/com/example/data/db/entities/ChapterEntity.kt` | 51 | Detailed control/schema review |
| `main/java/com/example/data/db/entities/DictionaryEntryEntity.kt` | 74 | Detailed control/schema review |
| `main/java/com/example/data/db/entities/ScriptureEntity.kt` | 68 | Detailed control/schema review |
| `main/java/com/example/data/db/entities/VerseEntity.kt` | 144 | Detailed control/schema review |
| `main/java/com/example/data/db/ScriptureDatabaseManager.kt` | 279 | Detailed control/schema review |
| `main/java/com/example/data/db/VedantaDatabase.kt` | 79 | Detailed control/schema review |
| `main/java/com/example/data/model/AcharyaLanguage.kt` | 45 | Detailed control/schema review |
| `main/java/com/example/data/model/AiProvider.kt` | 144 | Detailed control/schema review |
| `main/java/com/example/data/model/VedantaModels.kt` | 294 | Detailed control/schema review |
| `main/java/com/example/data/model/VerseComponent.kt` | 82 | Detailed control/schema review |
| `main/java/com/example/data/preferences/UserPreferencesManager.kt` | 192 | Detailed control/schema review |
| `main/java/com/example/data/repository/Vedanta108UpanishadsRepository.kt` | 135 | Detailed control/schema review |
| `main/java/com/example/data/repository/VedantaAitareyaCompleteData.kt` | 861 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaAshtavakraCompleteData.kt` | 313 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaAuthenticCorpusData.kt` | 1934 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaAvadhutaCompleteData.kt` | 241 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaBrahmaSutrasComplete.kt` | 10465 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaBrihadaranyakaCompleteData.kt` | 233 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaChandogyaCompleteData.kt` | 874 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaChaptersData.kt` | 807 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaCompleteCorpus.kt` | 6397 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaDataRepository.kt` | 1276 | Detailed control/schema review |
| `main/java/com/example/data/repository/VedantaDictionaryRepository.kt` | 2348 | Detailed control/schema review |
| `main/java/com/example/data/repository/VedantaFaqRepository.kt` | 523 | Detailed control/schema review |
| `main/java/com/example/data/repository/VedantaGitaComplete.kt` | 13442 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaIshaCompleteData.kt` | 530 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaIshaMandukyaData.kt` | 16 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaKaivalyaCompleteData.kt` | 765 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaKathaCompleteData.kt` | 2857 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaKenaCompleteData.kt` | 873 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaKenaKaivalyaData.kt` | 527 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaMandukyaCompleteData.kt` | 345 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaMundakaCompleteData.kt` | 1670 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaPrakaranaData.kt` | 1104 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaPrakaranaMasterData.kt` | 175 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaPrashnaCompleteData.kt` | 1706 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaShvetashvataraCompleteData.kt` | 2698 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaTaittiriyaCompleteData.kt` | 897 | Structural + representative content |
| `main/java/com/example/data/repository/VedantaVersesExtended.kt` | 333 | Structural + representative content |
| `main/java/com/example/MainActivity.kt` | 684 | Detailed control/schema review |
| `main/java/com/example/ui/audio/GeminiSpeechManager.kt` | 347 | Detailed control/schema review |
| `main/java/com/example/ui/audio/SanskritSpeechManager.kt` | 111 | Detailed control/schema review |
| `main/java/com/example/ui/audio/SpeechEngine.kt` | 27 | Detailed control/schema review |
| `main/java/com/example/ui/components/AiSettingsDialog.kt` | 548 | Route/interaction structural review |
| `main/java/com/example/ui/components/BookmarkNotificationPopup.kt` | 164 | Route/interaction structural review |
| `main/java/com/example/ui/components/ShlokaSizeDialog.kt` | 228 | Route/interaction structural review |
| `main/java/com/example/ui/components/VedantaFormattedText.kt` | 290 | Route/interaction structural review |
| `main/java/com/example/ui/components/VedantaTopBar.kt` | 162 | Route/interaction structural review |
| `main/java/com/example/ui/components/VerseCard.kt` | 292 | Route/interaction structural review |
| `main/java/com/example/ui/components/VerseLayoutDialog.kt` | 359 | Route/interaction structural review |
| `main/java/com/example/ui/components/WordBreakdownView.kt` | 271 | Route/interaction structural review |
| `main/java/com/example/ui/screens/AiSeekerScreen.kt` | 920 | Route/interaction structural review |
| `main/java/com/example/ui/screens/BookReaderScreen.kt` | 2531 | Route/interaction structural review |
| `main/java/com/example/ui/screens/CategoryDetailScreen.kt` | 479 | Route/interaction structural review |
| `main/java/com/example/ui/screens/ConceptsScreen.kt` | 472 | Route/interaction structural review |
| `main/java/com/example/ui/screens/DictionaryScreen.kt` | 406 | Route/interaction structural review |
| `main/java/com/example/ui/screens/HomeScreen.kt` | 317 | Route/interaction structural review |
| `main/java/com/example/ui/screens/OnboardingScreen.kt` | 272 | Route/interaction structural review |
| `main/java/com/example/ui/screens/SavedVersesScreen.kt` | 644 | Route/interaction structural review |
| `main/java/com/example/ui/screens/ScriptureBrowseScreen.kt` | 421 | Route/interaction structural review |
| `main/java/com/example/ui/screens/SearchScreen.kt` | 674 | Route/interaction structural review |
| `main/java/com/example/ui/screens/SettingsScreen.kt` | 1551 | Route/interaction structural review |
| `main/java/com/example/ui/screens/ShastraDescriptionScreen.kt` | 467 | Route/interaction structural review |
| `main/java/com/example/ui/screens/SplashScreen.kt` | 217 | Route/interaction structural review |
| `main/java/com/example/ui/screens/VedantaDarshanamScreen.kt` | 474 | Route/interaction structural review |
| `main/java/com/example/ui/screens/VerseDetailScreen.kt` | 1046 | Route/interaction structural review |
| `main/java/com/example/ui/screens/WelcomeScreen.kt` | 307 | Route/interaction structural review |
| `main/java/com/example/ui/theme/Color.kt` | 37 | Detailed control/schema review |
| `main/java/com/example/ui/theme/Theme.kt` | 73 | Detailed control/schema review |
| `main/java/com/example/ui/theme/Type.kt` | 113 | Detailed control/schema review |
| `main/java/com/example/ui/util/VerseShareFormatter.kt` | 195 | Detailed control/schema review |
| `main/java/com/example/ui/viewmodel/BookmarkNotification.kt` | 10 | Detailed control/schema review |
| `main/java/com/example/ui/viewmodel/VedantaViewModel.kt` | 1231 | Detailed control/schema review |
| `main/java/com/example/VedantaApplication.kt` | 47 | Detailed control/schema review |
| `main/java/com/example/widget/MahavakyaWidgetProvider.kt` | 89 | Detailed control/schema review |
| `main/java/com/example/widget/MinimalistSutraWidgetProvider.kt` | 83 | Detailed control/schema review |
| `main/java/com/example/widget/NididhyasanaWidgetProvider.kt` | 85 | Detailed control/schema review |
| `main/java/com/example/widget/RandomShlokaWidgetProvider.kt` | 90 | Detailed control/schema review |
| `main/java/com/example/widget/VedantaDashboardWidgetProvider.kt` | 108 | Detailed control/schema review |
| `main/java/com/example/widget/VedantaDictionaryWidgetProvider.kt` | 92 | Detailed control/schema review |
| `main/java/com/example/widget/VedantaWidgetDataHelper.kt` | 254 | Detailed control/schema review |
| `test/java/com/example/BookmarkNotificationTest.kt` | 41 | Test declarations/assertions reviewed; not run |
| `test/java/com/example/ChantingAudioPreparationTest.kt` | 178 | Test declarations/assertions reviewed; not run |
| `test/java/com/example/ExampleRobolectricTest.kt` | 836 | Test declarations/assertions reviewed; not run |
| `test/java/com/example/ExampleUnitTest.kt` | 16 | Test declarations/assertions reviewed; not run |
| `test/java/com/example/VedantaAiEngineTest.kt` | 423 | Test declarations/assertions reviewed; not run |
| `test/java/com/example/VerseShareFormatterTest.kt` | 123 | Test declarations/assertions reviewed; not run |
