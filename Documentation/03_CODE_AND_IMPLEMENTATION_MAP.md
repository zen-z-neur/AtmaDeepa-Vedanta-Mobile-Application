# Code and implementation map

All paths in this file start at `app/src/main/java/com/example/` unless stated otherwise.

| Responsibility | Entry / key symbols | Calls and noteworthy behavior |
|---|---|---|
| Process initialization | `VedantaApplication.onCreate` | `VedantaDataRepository.prewarm` then `VedantaDatabase.preloadIfEmpty`; asynchronous IO. |
| Activity shell | `MainActivity.onCreate`, `VedantaApp`, `handleWidgetIntent` | Compose theme, edge-to-edge, bottom bar, route switch, widget open actions. |
| App state/navigation | `ui/viewmodel/VedantaViewModel`, `AppDestination`, `VedantaUiState` | `navigateTo/back`, `openBookReader`, search, bookmark, audio and AI operations; manual stack. |
| Core catalog | `data/repository/VedantaDataRepository` | `RepositoryIndex` assembles lists with first-ID-wins, chapter sorting, adjacent verses; `getVerseById` has permissive ID fallback. |
| Seeded SQLite | `data/db/ScriptureDatabaseManager.initializeAndVerify` | Hardcoded corpus → Room entities, count/placeholder checks, batch inserts; cached verification fast path. |
| Data models | `data/model/VedantaModels.kt`, `VerseComponent.kt`, `AiProvider.kt`, `AcharyaLanguage.kt` | Scripture/verse/dictionary/chat types, layout controls and provider lists. |
| Preferences | `data/preferences/UserPreferencesManager` | Onboarding, bookmarks, last read, theme, font/layout, TTS, provider and raw API keys. |
| Search/dictionary | VM `searchVerses`, `updateDictionaryQuery`; `data/db/dao/VerseDao`, `DictionaryDao` | Debounced Room query then in-memory fallback; no FTS; SQLite LIKE and broader Kotlin match differ. |
| AI | `data/ai/VedantaAiEngine`, `AcharyaMultilingualDiscourses`; VM `sendAiInquiry`, `openVerseAiMode` | Online Gemini/OpenAI-compatible/Anthropic calls, local FAQ/discourse fallbacks, mode-specific explanations. |
| Speech | `ui/audio/GeminiSpeechManager`, `SanskritSpeechManager`, `SpeechEngine` | Remote WAV cache/playback or OS TTS; verse punctuation/number cleanup. |
| Share | `ui/util/VerseShareFormatter` | Builds text, Android `ACTION_SEND` for verse/contemplation. |
| Home widgets | `widget/VedantaWidgetDataHelper`, six `*Provider` classes | Native `RemoteViews`, `PendingIntent`, preferences to cycle content; declared in manifest. |
| Theme | `ui/theme/Color.kt`, `Theme.kt`, `Type.kt` | Light/dark parchment palettes, custom Sanskrit fonts. |

## Route and file map

`MainActivity.kt:375-663` binds these destinations to UI source. Splash: `ui/screens/SplashScreen.kt`; onboarding: `OnboardingScreen.kt`; welcome: `WelcomeScreen.kt`; home: `HomeScreen.kt`; Darshanam category hub: `VedantaDarshanamScreen.kt`; scriptures: `ScriptureBrowseScreen.kt`; scripture detail: `ShastraDescriptionScreen.kt` or `ScriptureDetailScreen` within `ScriptureBrowseScreen.kt` depending on route; reader: `BookReaderScreen.kt`; search: `SearchScreen.kt`; dictionary: `DictionaryScreen.kt`; concepts/detail: `ConceptsScreen.kt`; AI: `AiSeekerScreen.kt`; saved: `SavedVersesScreen.kt`; settings: `SettingsScreen.kt`; verse detail: `VerseDetailScreen.kt`. `CategoryDetailScreen.kt` is a category-specific presentation invoked from the Darshanam flow. Shared UI: `VerseCard`, `WordBreakdownView`, `VedantaFormattedText`, `VedantaTopBar`, `VerseLayoutDialog`, `ShlokaSizeDialog`, `AiSettingsDialog`, `BookmarkNotificationPopup` in `ui/components/`.

## Corpus map and extension points

`VedantaDataRepository.kt:1049-1090` and `ScriptureDatabaseManager.kt:109-143` explicitly enumerate authoritative lists: Gita, Brahma Sutras, major Upanishads and prakarana texts. `VedantaChaptersData` defines chapters; `VedantaDictionaryRepository` and `VedantaFaqRepository` hold word/FAQ content. `Vedanta108UpanishadsRepository` lists a wider catalog, but this is **not** evidence of 108 complete readable texts. `VedantaVersesExtended`, `VedantaIshaMandukyaData` and `VedantaKenaKaivalyaData` appear legacy/overlap sources; check active references before porting. `app/src/main/assets/corpus/*.json` parse, but app source has no `assets.open` call. **Recommended:** generate a versioned canonical data artifact from reviewed source and test IDs/counts; do not hand-port giant Kotlin literal files into Dart.

## Non-obvious algorithms and traps

* First duplicate verse ID wins in in-memory index (`VedantaDataRepository.kt:1075-1084`); Room also uses `distinctBy { id }` before insert (`ScriptureDatabaseManager.kt:109-143`). This can hide conflicting content.
* Per-chapter index deduplicates by verse number; global verse map can still hold another ID (`VedantaDataRepository.kt:1094-1106`).
* Missing ID fallback uses the last numeric segment and can select same-number verse from another chapter (`VedantaDataRepository.kt:1165-1183`).
* “Daily contemplation” is static (`VedantaDataRepository.kt:1235-1239`).
* `ScriptureDatabaseManager` verification trusts cached preference counts for matching DB version without re-querying tables (`:91-108`).
* AI engine offers an offline answer path, but VM blocks unconfigured freeform entry (`VedantaViewModel.kt:958-979`); preserve only after explicit product choice.

## Native Android APIs needing equivalents

| Android API | Flutter disposition |
|---|---|
| `AppWidgetProvider`, `RemoteViews`, `PendingIntent` | Retain Kotlin widget receivers/resources or use `home_widget` as bridge; widgets still require native UI. |
| `TextToSpeech`, `MediaPlayer`, `FLAG_KEEP_SCREEN_ON` | Flutter TTS/audio and a platform/system UI wrapper; confirm Sanskrit voices. |
| `SharedPreferences` | One-time migration bridge for existing install; Dart settings store thereafter. |
| Room SQLite | Native read-only migration bridge or direct same-file SQLite mapping, then Drift-owned schema. |
| `Intent.ACTION_SEND`, clipboard | Flutter sharing/clipboard plugins; verify text formatting. |
| `ConnectivityManager` | Connectivity signal plus actual request/error handling. |

Refer to [feature inventory](01_PRODUCT_AND_FEATURES.md) and [mapping](09_KOTLIN_TO_FLUTTER_MIGRATION.md).
