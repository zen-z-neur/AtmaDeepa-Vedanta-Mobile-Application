# UI flow parity and review

Latest user direction, 18 October 2026: retain the original Kotlin app's flow, page coverage, reading experience and settings. Improve elegance with consistent system typography, restrained saffron/parchment and Temple Night palettes, actual logos, and Flutter Material components. The separate Android/iOS app and two-stage scope remain unchanged.

## Source → Flutter mapping

| Source workflow / screen | Kotlin evidence | Flutter implementation |
|---|---|---|
| Splash with logo, brand and invocation | `SplashScreen.kt` | `screens/startup_screens.dart` → `SplashScreen` |
| Three onboarding pages, Skip, next and progress | `OnboardingScreen.kt` | `OnboardingScreen`, swipeable `PageView` |
| Welcome, Shanti mantra, Gita/Upanishads/Sutras/General intention | `WelcomeScreen.kt`, VM `completeWelcome` | `WelcomeScreen`; a chosen stream opens its first scripture, General opens Home |
| Six Home portals: Vedanta, Reader, Dictionary, AI, Saved, Nididhyasana | `HomeScreen.kt` | `screens/home_screen.dart` |
| Home / Reader / Dictionary / AI Acharya tabs | `MainActivity.kt:198-354` | `main.dart` → `ApplicationShell`; hidden for secondary pages, keyboard and reader fullscreen |
| Prasthana Trayi matrix and Prakarana section | `VedantaDarshanamScreen.kt` | `library_screens.dart` → `DarshanamScreen` |
| Category explanation, available scriptures, 108 canon and Veda filters | `CategoryDetailScreen.kt` | `CategoryScreen`; canon-only entries clearly identify unavailable reading content |
| Scripture overview, origin, stats, central theme, chapter outline, Start Reading | `ShastraDescriptionScreen.kt` | `ScriptureDescriptionScreen` |
| Reader menu/drawer, scripture picker, previous/jump/next, bookmark, fullscreen | `BookReaderScreen.kt:272-1320` | `reader_screen.dart` |
| Seven layers, original required, reordering and visibility | `VerseComponent.kt`, `VerseLayoutDialog.kt` | `content_catalog.dart` → `VerseLayer`; shared `showLayerEditor` |
| Original-size dialog; other text unaffected | `ShlokaSizeDialog.kt`, `ShlokaFontSize` | Shared `showSizePicker` and `AppController.fontScale` |
| Word-by-word selection, grammar and meaning | `WordBreakdownView.kt`, reader | Reader word chips and detail panel |
| Commentary, contemplation, AI modes and lengths, copy/share | Reader, `VerseShareFormatter.kt` | Reader panels, local AI-mode preview, clipboard/native share |
| Keyword/reference search with scripture and chapter filters | `SearchScreen.kt` | `study_screens.dart` → `SearchScreen`; keeps state on reader return |
| Dictionary filters and expanded roots/grammar/meaning/analogy | `DictionaryScreen.kt` | `DictionaryScreen`; local pronunciation preview |
| Saved search/filter, verse text and read-in-context actions | `SavedVersesScreen.kt` | `SavedScreen`; copy/share/remove and undo |
| Concepts, classical analogies and linked verses | `ConceptsScreen.kt` | `ConceptsScreen` list/detail |
| Acharya setup, languages, FAQs, authored replies, linked passages, clear chat | `AiSeekerScreen.kt`, `VedantaFaqRepository.kt` | `acharya_screen.dart`; no live provider request |
| Appearance, reading, audio, AI, privacy, defaults, replay and About | `SettingsScreen.kt` | `settings_screen.dart`; shared reader controls |
| Departure | No standalone departure route was found in Kotlin | Small Home-back sheet: continue reading, saved, settings, stay, Android close. iOS keeps platform exit conventions. |

## Content and architecture boundaries

The local UI fixture contains 23 scripture descriptors, 1,970 bundled verse records, 192 dictionary entries, seven concepts, 33 authored FAQs and the 108 Upanishad canon list. Metadata is parsed from the old Kotlin sources; verses come from its bundled `all_verses.json`. This is **not proof of exact runtime corpus equivalence**, source edition accuracy, or publication rights. It exists to exercise all reading and navigation states without a backend. `tool/export_ui_fixtures.py` reproduces it while reading the Kotlin repository only.

`ContentCatalog` hides the fixture implementation. `AppController` owns the route stack, bookmarks, per-scripture positions, layer layout and UI choices. Small preferences use local platform preferences; the API key form draft stays in memory. AI and recitation remain honest previews. Native sharing, clipboard and screen-awake control work locally. The server-side editorial platform and production databases remain Stage 2 decisions.

## Verification

Automated checks cover fixture relations, startup routing, per-scripture reading restoration, required-original rules, source browse flow, collapsed drawer selection, bookmarks, reader options, search return state, and Home/reader at 200% system text scale. `integration_test/ui_review_test.dart` captures the main pages, reader sheets and dark theme on Android; captures are written under `atmadeepa/artifacts/ui_review` by the driver.

On 18 October 2026, static analysis reported no issues and all seven data/widget tests passed. The physical Android integration journey passed on a V2424 running Android 16 and captured 37 UI states. Review included both themes, all settings groups, the reader's word study/commentary/contemplation, the 108 canon, and system Back from the drawer/fullscreen. Large-text checks caught and corrected reader-header and layout-sheet overflow.

See [the capture index and overview](../atmadeepa/artifacts/ui_review/README.md) and [the app README](../atmadeepa/README.md). Flutter surface captures exclude native keyboard/status overlays. These checks do not certify release performance or exact source content parity. iOS source and icon resources are present; compilation and physical iOS verification require macOS/Xcode. Native home-screen widget UI belongs to a later platform stage and is not implemented in this in-app UI assignment.

The project disables Kotlin incremental compilation because its Pub cache and checkout occupy different Windows drives. Gradle uses two workers and a 4 GB heap to keep builds usable on this development machine. These settings affect build tooling, not the application workflow.
