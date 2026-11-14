# Product and feature inventory

**Observed purpose:** an offline-first Advaita Vedanta study reader for scripture, word study and contemplation, with optional remote AI explanations and chanting. **Inferred users:** readers who want Sanskrit, transliteration, meaning and commentary together, including English/Hindi/Nepali speakers. This is inferred from `data/model/VedantaModels.kt:3-174`, `ui/screens/BookReaderScreen.kt`, and `data/model/AcharyaLanguage.kt`; no user research was found. Status means implemented in code, not device-verified.

## Entry and navigation

Launcher → splash → first-use onboarding → welcome/interest selection → home or selected reader. Flags persist in `UserPreferencesManager.kt:43-55`; `VedantaViewModel.kt:217-246` routes these steps. Four bottom tabs are Home, Reader, Dictionary and AI Acharya (`MainActivity.kt:198-352`). Home links to Darshanam/category browsing, search, saved verses, concepts, settings and AI (`MainActivity.kt:395-419`). Back uses an in-memory destination stack (`VedantaViewModel.kt:256-289`). Six launcher widget receivers can open a verse or named destination via `MainActivity.kt:124-151`.

## Feature table

| Feature / user-visible result | Status and implementation | Data / rules / caveat |
|---|---|---|
| Onboarding and interest selection | Implemented: `OnboardingScreen.kt`, `WelcomeScreen.kt`, VM `finishSplash`, `completeWelcome` | First chosen category opens its first scripture. No account creation. |
| Home and featured verse | Implemented: `HomeScreen.kt`, `VedantaDataRepository.kt:1235-1239` | “Daily” verse is a constant first Isha verse, not a date rotation. |
| Category and scripture browse | Implemented: `VedantaDarshanamScreen.kt`, `CategoryDetailScreen.kt`, `ScriptureBrowseScreen.kt`, `ShastraDescriptionScreen.kt` | Categories from `ScriptureCategory`, metadata from in-memory repository; browse screens vary in route. |
| Reader | Implemented: `BookReaderScreen.kt`, VM `openBookReader`, chapter/verse selection, adjacent lookup | Sanskrit, transliteration, anvaya, word breakdown, meanings, explanation, concepts and contemplation; per-scripture progress saved. Some missing selections fall back to first or featured verse. |
| Verse detail | Implemented: `VerseDetailScreen.kt`, `MainActivity.kt:630-663` | Bookmark, font, transliteration, chant and concept tap. |
| Search | Implemented with partial parity: `SearchScreen.kt`, VM `searchVerses`, `VerseDao.kt:23-31` | Debounce 250 ms; number/filters; Room `LIKE` capped at 150 results and in-memory fallback uses broader fields, so results can differ while DB seeds. |
| Dictionary | Implemented: `DictionaryScreen.kt`, VM `updateDictionaryQuery`, `DictionaryDao.kt` | Search/category, detail selection and pronunciation; Room versus in-memory fallback also differs. |
| Concepts, mahavakyas | Implemented: `ConceptsScreen.kt`, repository `concepts`/`mahavakyas`, reader badges/links | In-memory curated links; unresolved IDs may fall into search. |
| Save, copy, share | Implemented: `SavedVersesScreen.kt`, `VerseShareFormatter.kt`, VM `toggleBookmark` | Bookmark IDs in SharedPreferences; four default bookmarks on a fresh install. Sharing invokes Android chooser. |
| Reading personalization | Implemented: `SettingsScreen.kt`, `VerseLayoutDialog.kt`, `ShlokaSizeDialog.kt`, VM `setFontSizeMultiplier`, component order/visibility | Original verse cannot be hidden; theme system/light/dark; reader full screen; keep-screen-on. |
| Chanting | Implemented, external path uncertain: `SanskritSpeechManager.kt`, `GeminiSpeechManager.kt`, VM `playChant` | Android TTS fallback language Sanskrit→Hindi→US; Gemini requests remote WAV, caches under app files, can fall back based on failure. Device/audio/API not tested. |
| AI Acharya chat, FAQ and verse modes | Partial: `AiSeekerScreen.kt`, `VedantaAiEngine.kt`, `AcharyaMultilingualDiscourses.kt`, VM `sendAiInquiry`/`openVerseAiMode` | FAQ/local discourses work without a key; freeform chat UI refuses without a configured key (`VedantaViewModel.kt:958-979`) despite engine offline capability. Remote provider behavior untested. Chat is session memory only. |
| Six launcher widgets | Implemented in native code: `widget/*Provider.kt`, `VedantaWidgetDataHelper.kt`, manifest and `res/layout/widget_*.xml` | Nididhyasana, random shloka, mahavakya, dictionary, dashboard, minimalist sutra. Some cycle or refresh via broadcast, most open app. Launcher appearance/updates unverified. |

## Cross-cutting behavior

**Permissions:** manifest declares `INTERNET` and `ACCESS_NETWORK_STATE` only (`AndroidManifest.xml:5-6`). No notification runtime permission or push implementation was found; bookmark “notification” is an in-app Compose popup (`BookmarkNotificationPopup.kt`). No public URL deep-link filter; widget explicit intents are entry points. No login/logout, account deletion, cloud sync or user profile path exists in app source. Firebase dependencies are declared but no Firebase service invocation was found (`app/build.gradle.kts`; source search). Core reading works from hardcoded Kotlin data and Room fallback even without connectivity; remote AI and Gemini speech need connectivity/key. Widget updates are native receiver work; no WorkManager service appears in the manifest. Strings mix `strings.xml` and hardcoded English/Sanskrit UI copy; no `values-hi`/`values-ne` resource directories were found. Dark theme exists (`ui/theme/Theme.kt`), but full accessibility was not device tested.

## Edge cases to preserve or repair

Invalid bookmark IDs remain stored and may have no card (`SavedVersesScreen.kt`, `UserPreferencesManager.kt:174-182`). Reader ID lookup has a permissive last-number fallback that can choose the wrong chapter (`VedantaDataRepository.kt:1165-1183`). Search before Room seeding falls back to a differently scoped in-memory search. No visible account lifecycle or deletion/export flow. For a screen contract and Flutter disposition, see [migration blueprint](09_KOTLIN_TO_FLUTTER_MIGRATION.md); for status risks see [issues](07_ISSUES_AND_PRODUCT_OPPORTUNITIES.md).
