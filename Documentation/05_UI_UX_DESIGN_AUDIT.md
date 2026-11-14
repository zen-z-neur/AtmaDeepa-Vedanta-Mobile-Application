# UI and UX audit

## Observed design and evidence limits

Compose Material 3 uses a saffron/parchment light palette and dark temple palette (`ui/theme/Color.kt`, `Theme.kt`), Sanskrit `martel.ttf` and display `rozha_one.ttf` (`ui/theme/Type.kt`, `res/font/`). Typography tokens include 20sp page title, 17sp section, 16sp body, 14sp support and 12sp metadata (`Type.kt:24-35`). `MainActivity.kt:218-354` draws a floating rounded bottom bar with bilingual labels and four destinations. Native widgets use separate XML resources/colors (`res/values/colors.xml`, `res/layout/widget_*.xml`). The connected device displayed the installed version 1.0 in dark mode: [home](device_audit.png), [reader](device_audit_reader.png), [dictionary](device_audit_dictionary.png), [AI](device_audit_ai.png), [search](device_audit_search.png), [search results](device_audit_search_results.png), [settings](device_audit_settings.png). These are direct observations of the installed APK, whose exact source revision was not verified. The older source-repository `live_home_verified.png` shows a light reader but has unknown provenance.

## Screen and interaction inventory

| Surface | Observed interactions/state | Recommended Flutter disposition |
|---|---|---|
| Splash, onboarding, welcome | Timed introduction, step advancement, category choice; persisted first-use flags (`SplashScreen.kt`, `OnboardingScreen.kt`, `WelcomeScreen.kt`, VM `finishSplash`) | Keep a short branded startup and skippable onboarding; expose the reading path immediately. |
| Home | Featured verse and links to reading, saved, concepts, dictionary, search, AI, settings (`HomeScreen.kt`) | Make resume and search primary; label fixed featured verse accurately until rotation exists. |
| Darshanam/category hub | Category cards/selection and onward scripture list (`VedantaDarshanamScreen.kt`, `CategoryDetailScreen.kt`) | One consistent hierarchy with a clear breadcrumb and count of actually available texts. |
| Scripture browse/description/detail | Category filter, scripture cards, description, start reading and verse list (`ScriptureBrowseScreen.kt`, `ShastraDescriptionScreen.kt`) | Merge duplicate detail presentations after mapping actions and preserve metadata. |
| Reader | Chapter/scripture picker, sidebar, verse next/previous/jump, bookmark, share, chant, full screen, AI, layout and font controls (`BookReaderScreen.kt:272-315`) | Keep reading focus; put secondary actions in an accessible toolbar/sheet; restore precise reading position. |
| Verse detail | Same text layers with actions and concept links (`VerseDetailScreen.kt:110-130`) | Decide whether a separate route adds value or reuse a reader detail sheet. |
| Search | Text or verse-number mode, scripture/chapter/category selection, results and empty state (`SearchScreen.kt:77-140`) | One search index; show filters and highlight matches; distinguish no match from database loading. |
| Dictionary | Search/category, word cards, selected definition, audio (`DictionaryScreen.kt:73-245`) | Stable detail route and related-verse links; mark pronunciation availability. |
| Concepts/detail | Concept list/detail with linked verses (`ConceptsScreen.kt`) | Preserve contextual learning cards and explicit source links. |
| AI Acharya | FAQ/preset prompts, chat, provider setup, language, linked verses, clear chat (`AiSeekerScreen.kt`) | State clearly which content is authored vs generated, provider/cost/consent, and error/offline state. |
| Saved verses | Bookmarked list, remove, copy/share, explore empty state (`SavedVersesScreen.kt`) | Separate user-saved items from seeded examples; offer sorting/search. |
| Settings | Theme, font, transliteration, verse order/visibility, AI, speech, keep screen on, clear saved and restart onboarding (`SettingsScreen.kt`) | Group reading, audio, AI/privacy and data controls; preview verse changes. |
| Dialogs/popups | `AiSettingsDialog`, `VerseLayoutDialog`, `ShlokaSizeDialog`, reader jump dialog, `BookmarkNotificationPopup` | Use reachable sheets/dialogs with explicit dismiss/validation and TalkBack semantics. |
| Six home widgets | Dashboard, nididhyasana, random shloka, mahavakya, dictionary, minimalist sutra | Retain native launcher surfaces if Android parity is required; test small/large launchers and tap targets. |

## Usability and accessibility findings

**Observed risk:** fixed “daily” verse may violate the label expectation (`VedantaDataRepository.kt:1235-1239`). The connected-device search for preset “Brahman” displayed exactly 150 verses, matching the Room query cap (`VerseDao.kt:29-30`); this does not prove whether more matches exist. The device showed a long subtitle truncated on Dictionary and a long chapter title truncated on Reader, motivating adaptive text/layout review. Multiple browse/detail presentations and manual stack can produce inconsistent back paths (`MainActivity.kt:375-663`). Many strings are inline and multilingual only in select content (`res/values/strings.xml`, `ui/screens/*.kt`); complete localization and RTL behavior have not been demonstrated. **Unknown:** contrast ratios, screen reader order, font scaling/clipping, tablet layouts, widget rendering and keyboard navigation need further device checks. `MainActivity.kt:186-204` handles landscape/fullscreen but does not prove full adaptive layout.

## Recommended design direction

Use a calm reading surface with high-contrast ink, saffron for actions, gold only for semantic highlights. Candidate tokens based on current colors: background `#FAF6F0`, surface `#FFFFFF`, primary `#C2410C`, ink `#26140A`, muted ink `#6B584E`, border `#E6DACB`; dark background `#120B06`, dark surface `#1E130B`, on-dark text `#FDF6EE` (`ui/theme/Color.kt:6-27`). **Proposal**, not an audited accessible palette: validate WCAG contrast for text and controls. Use 8dp spacing steps, minimum 48dp touch targets, system text scaling, semantic labels, focus order and explicit loading/error/empty components. Test Devanagari line height and IAST combining marks with the bundled fonts. Preserve a readable verse hierarchy: reference → Sanskrit → transliteration → word/anvaya → meaning → commentary → contemplation. Collapse optional layers based on saved preference, never hide the original verse. See [target architecture](08_FLUTTER_TARGET_ARCHITECTURE.md) and [screen contracts](09_KOTLIN_TO_FLUTTER_MIGRATION.md).
