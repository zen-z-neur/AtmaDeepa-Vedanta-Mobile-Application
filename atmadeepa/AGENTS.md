# Atmadipa implementation guidance

Home Explore correction (21 November 2026, revised): use the shared SectionLabel
heading and one highlighted AtmaFilledButton above Scripture Updates. It opens
ExploreScreen, a searchable feature directory with grouped drawer-style rows.
Include all main reading, practice, community and personal features. Use shared
AtmaGlass surfaces and scripture/copper/sage AtmaTone accents for contrast;
keep typography, navigation, access gates and large-text behavior consistent.
The previous neutral Home shortcut grid is superseded.

Dipa reward feedback (3 November 2026): every new positive wallet transaction
uses the shared check-in celebration above the current page. `DipaRewardHost`
lives above the root Navigator and consumes transient reward amounts from
`DiptiCreditService`. Reuse it for quiz, daily/streak awards, rewarded ads,
Sankalpa, referrals and offerings. Do not add page-specific duplicate overlays
or replay celebrations from restored balance/history. Keep only the Dipa and
localized earned amount; it fades out automatically and can be dismissed by tap.

Daily quiz correction (3 November 2026): questions, options, explanations,
review and AI follow-up use `uiLanguage`, including when `readingLanguage`
differs. References open the corresponding in-app Reader passage, with offline
source support; never launch external source URLs. Quiz AI context contains only
the question, selected answer with right/wrong status, correct answer and scripture
reference. Do not attach explanations, chat history or retrieved verse lists.
Keep Nepali wording complete and natural. Reader language remains independent.

Latest color preference (1 November 2026): use the **original Home button
colors and gradient** as the app-wide action style. The shared source of truth
is `AtmaColors.actionColors` (original Dark and Light variants) and
`AtmaColors.actionGradientPattern` (direction). Use
`AtmaColors.actionFill(context)` for primary action gradients, and
`AtmaColors.accent(context)` / `ColorScheme.primary` for accent text and icons.
Hover and tonal treatments derive from this palette. Reuse the shared filled,
icon and floating action components across Home, Vocabulary, Sangha, Reader
and all other pages. Keep subtle shadows and elegant container depth. The
user’s final reference is the previous Home buttons; this supersedes earlier
clay-only palettes and the interim bright-orange replacement. Preserve
semantic error/success colors, typography, logo and accessibility behavior.

Latest motion preference (2 November 2026): every scrollable page uses the
gentle rubber-band boundary through `AtmaScrollBehavior` and
`AtmaScrollPhysics.elastic`. Preserve this across platforms: it intentionally
removes Android's glow while retaining elastic overscroll, including short
pages. Do not introduce `ClampingScrollPhysics` for ordinary page lists.

Community update (1 November 2026): the fifth dock destination is now **Sangha**,
replacing Saved. Keep this short name in English in every locale. The full name
is **AtmaDeep Vedanta Sangha**. Keep saved-verse data and existing Profile/menu
access pending the user's placement decision. Community identity uses the
nickname prominently, the real name below in smaller type, and the profile photo
alongside. Email and private spiritual details are not community profile fields.
Use the shared orange/ivory tokens and components. Read
`../Documentation/24_ATMADEEP_SANGHA.md` for the implementation, tests and the
scoped live Firestore deployment contract; the live reader still uses legacy
direct corpus access, so do not deploy the stricter release-only rules over it
without a separate migration.

Latest typography correction (25 October 2026): the user supplied a Google Sans
Devanagari sample and requested that font for Hindi and Nepali application UI.
Use the bundled `GoogleSans` variable font for Devanagari interface/body text,
Mulish for English UI, and keep Noto Serif Devanagari for canonical Sanskrit
scripture and the Reader's explicit scripture-font choices. This supersedes
the older Noto Serif Devanagari UI/body instruction below.

UI scope update (24 October 2026): the user explicitly requested rounded, smooth
English typography from the Melooha research (bundled Mulish), Noto Serif
Devanagari for Devanagari UI/body text, research-led components, and a continuous
native-to-Flutter splash using the intact logo. This supersedes the Noto
Sans-only UI font recommendation below. Read
`../Documentation/22_RESEARCH_LED_UI_IMPLEMENTATION.md` for typography and launch.
The subsequent user-requested full-app dark glass redesign supersedes the
opaque-reading-card / compact-glass-only restriction: read
`../Documentation/23_DARK_GLASS_APP_REDESIGN.md` first. Use shared `AtmaGlass`
and `GlassCard` throughout. Compact menus, dropdowns and context popups must use
an opaque elevated surface without blurring the scene. Reserve scene blur for
large page-like dialogs, drawers and bottom sheets, while their controls stay
sharp. Dark is the new/reset default,
but honor stored Light/System choices. The dock is Home, Reader, raised AI Acharya,
Vocabulary, Saved. Preserve the original logo, content and existing workflows.
Latest palette correction (24 October): the user approved glass but requested
Geeta Vedanta-inspired terracotta/clay colors, not Melooha's plum/rose palette.
Use dark earth `#100B09`, smoked terracotta glass and warm orange/copper actions;
Light mode must be pale ivory `#FBF5EF`, not the previous muddy beige. Keep the
glass materials, popup blur, fonts, navigation and logo unchanged.
Latest navigation/motion correction (25 October): the user supplied a Melooha
screenshot and explicitly requested its dock geometry and interaction language.
The installed Melooha app was remeasured on the Vivo: use a 64dp capsule with
10dp outer and 6dp inner horizontal insets, five equal hit regions and a raised
58dp AI medallion. `ApplicationShell` must keep `extendBody: true` so pages run
behind the floating dock. Keep the dock visually glass-like without a continuously
sampled backdrop blur, use the transparent
AtmaDeepa mark only inside the center medallion, and preserve the intact original
logo everywhere else. Use shared press/hover/pointer-follow highlights, fired-clay
gradients, short page transitions and reduced-motion fallbacks. The splash keeps
the same 160dp original mark across native and Flutter frames and reveals the
asynchronous preparation doughnut only after the main reveal.

Latest performance and overlay correction (25 October 2026): preserve the visual
hierarchy and animation language, but animations must remain transform/opacity
based and short. Avoid per-frame global controller rebuilds, live blur on ordinary
cards/navigation, repeated full-resolution image decoding and synchronous JSON or
preference work on the UI isolate. Overlay foregrounds are opaque/high-contrast.
Reorderable verse layers leave a visible gap, reflow neighboring rows while the
pointer moves and use an unclipped elevated proxy during drag.

Latest translucency and Acharya correction (25 October 2026): the floating bottom
dock is the sole ordinary surface allowed a clipped, low-strength live blur
(`sigma: 3`) so its translucent material remains visible. Keep compact menus,
combo lists, source-size controls and Settings pop-outs opaque. Large page-like
overlays may use one restrained scene blur, capped near `sigma: 3.5`; the Reader
drawer currently uses `sigma: 4` over its content. The center Aum medallion is an
independent action, never a selected tab: it expands slightly on press and opens
AI Acharya bottom-up as a full page with a back button and no bottom dock. Keep
Acharya's rounded floating composer and the “Namaskaram Sadhak!” greeting.
Keep setup guidance in the highlighted status banner; the composer placeholder
must remain the short localized “Your question for Acharya…” prompt.

AI scope update (19 October 2026): the user explicitly authorized live AI Acharya provider settings, verse commentary, Nididhyasana and contextual chat. This supersedes the historical Stage 1 AI-network deferral for those features. Read `../Documentation/18_AI_ACHARYA_IMPLEMENTATION.md`. Generated verse study must follow `readingLanguage`, independently of the interface locale, and must stay separate from published scripture. Provider keys stay in platform secure storage and never enter Firebase backup or ordinary preferences.

Backend scope update (19 October 2026): the user's database audit and implementation request explicitly authorizes Stage 2 backend work. The earlier Stage 1-only backend prohibition below is superseded for this work. Follow `../backend/README.md`, `../backend/SCHEMA.md`, and `../backend/DATABASE_AUDIT.md` for the current Firestore/Auth/release contract. Preserve the UI/localization requirements and the read-only boundary around the Kotlin repository. Use the guarded demo emulator for backend tests; do not assume local rules have been deployed to a cloud project.

This is a **new** Flutter app with Android and iOS runners. It does not replace the Kotlin app. The current approved scope is Stage 1 UI/UX only. Read `../Documentation/15_APPROVED_TWO_STAGE_DIRECTION.md` and `README.md` before making changes.

Latest user direction: restore the Kotlin application's workflow while keeping the UI light, minimal, premium and authentically Vedantic. Use the same Home/Reader/Dictionary/AI Acharya tabs, six Home portals, startup sequence, Darshanam/category/description path, reading controls and comprehensive settings. Use the bundled Noto typography consistently (Noto Sans/Noto Sans Devanagari for UI and Noto Serif Devanagari for scripture) and the actual logos in `assets/branding`. Menus and navigation use one concise label in the selected language; explanatory copy belongs inside the opened page. The prior Home/Read/Explore/Saved redesign is superseded.

The UI supports English (default), Hindi and Nepali. `uiLanguage` and `readingLanguage` are separate persisted settings. Sanskrit originals and IAST do not change with the reading language. Locale-specific study text belongs under each passage's optional `translations` map; never present an English fallback as a reviewed Hindi/Nepali translation. Read `../Documentation/17_LOCALIZATION_AND_VISUAL_SYSTEM.md` for the contract and visual tokens.

Reader correction: canonical verses and Sanskrit word forms must always stay in Devanagari, including an English interface. Never substitute IAST for the original or apply the interface's script filter to content. IAST is a separate optional layer in every locale. Match the Kotlin word-study rows (Sanskrit/IAST left, meaning/grammar right) with all meanings immediately visible. Use shared `AtmaTone` colors for scripture, meaning, word study, commentary and contemplation, and compact reader leading (1.45 Sanskrit, 1.5 prose).

Verse navigation appears once, fixed at the top, never repeated at the end of the reading content. Fullscreen hides the bottom app tabs and keeps Previous/Next plus Exit Fullscreen fixed at the top while the verse content scrolls.

Stage 1 uses the `ContentCatalog` interface and `LocalCatalog` fixture in `lib/content_catalog.dart`, with `AppController` for navigation and reading preferences. The fixture comes from the old bundled JSON and Kotlin metadata, not a verified production corpus export. Local preferences, native sharing, screen-awake control and generated launcher icon resources are allowed UI functionality. Do not add a server, production content database, account, AI network call or speech provider before Stage 2. The reader's original verse is required, section order/visibility is shared with Settings, and font-size controls affect original Sanskrit only.

Run `dart format lib test integration_test test_driver`, `flutter analyze --no-pub`, and `flutter test --no-pub` for screen changes. `integration_test/ui_review_test.dart` exercises the original flow and captures Android UI review images through `test_driver/integration_test.dart`. On Windows, use an Android device/emulator; iOS needs macOS/Xcode for a real build. The source Kotlin repository is `D:/As a Developer/AtmaDeepa - Kotlin` and is read-only for this assignment.
