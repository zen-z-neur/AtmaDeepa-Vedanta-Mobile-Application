# Vedapath UI/UX field study and AtmaDeepa product direction

> Scope note: this is the broad research record. The narrower, approved Vedanta-only Version 1 plan—combining the useful lessons from Melooha and Vedapath and retaining moderated community discussion—is in [20_ATMADEEPA_V1_COMBINED_PRODUCT_PLAN.md](20_ATMADEEPA_V1_COMBINED_PRODUCT_PLAN.md). That plan supersedes the feature priorities in this research document.

Date: 24 October 2026  
Observed app: Vedapath 2.2.3 (`com.vedapath.app`) on a 1080 × 2400 Android device  
Comparison target: the current Flutter AtmaDeepa app in `atmadeepa/`

## Executive conclusion

Vedapath is strongest when it behaves like a daily spiritual companion rather than a content catalogue or an AI chatbot. Its best patterns are the daily wisdom loop, the six-step mantra journey, the scripture reader, Navarasa mood discovery, resume cards, widgets, and festival-aware personalization. These make the experience feel lived-in and human.

AtmaDeepa should not copy Vedapath’s home feed or monetization verbatim. It already has the more serious foundation: a structured Vedanta library, Sanskrit-first reader, word study, concepts, saved verses, multiple reading languages, offline content, and contextual AI Acharya. The opportunity is to surface that depth through a calmer daily practice layer and more native iOS interaction.

Recommended product statement:

> AtmaDeepa is a quiet daily Vedanta practice: read one authentic verse, hear it, understand it, contemplate it, and carry it into the day.

The product should lead with scripture, practice, and editorial trust. AI should remain a tool inside inquiry, not the visual identity of the app.

## Research method and limits

The installed application was navigated read-only over USB debugging. UI hierarchy dumps and screenshots were used together. All five primary tabs and representative child flows were inspected, including the reader, daily quiz, mantra setup and practice, shloka reel, mood flow, media series, profile utilities, notifications, widgets, subscription screen, and accessibility controls.

The existing signed-in state was preserved. Onboarding, account creation, destructive account actions, purchases, quiz submission, comments, and coin-spending actions were not completed. A representative page was inspected where a family contained many repeated items, such as one Upanishad detail and one comic series.

The installed APK was inspected only to identify packaged fonts. Bundled assets prove availability, but a bundled font is not necessarily rendered on every screen.

## Information architecture and observed flows

```text
Home
├── Quiz of the Day → 3-question quiz
├── Mantra of the Day → introduction → repetitions → breathing → practice
├── Shloka of the Day → verse reader / paid recitation
├── Story of the Day
├── Video of the Day
├── Continue Reading / Continue Comic
├── Trending Shloka Reels → immersive reel viewer
└── Explore Sacred Texts → book or Ask

Scriptures
├── Category chips and search
├── Continue Reading
├── My Books
├── Category → title grid
├── Scripture detail → overview / listening / continue
└── Reader → Sanskrit / IAST / translation / concept / audio / bookmark

Ask
├── Suggested questions grouped by topic
├── Answer-through path filter
├── Question composer
├── response model and Mudra cost
└── Drawer → new question / history / wallpaper / model

Watch
├── Comics / Micro Dramas filters
├── Series detail → episodes / discussion
├── episode unlocks and series subscription
└── immersive vertical comic reader

I’m Feeling
├── rotating Navarasa wheel
├── selected-rasa reflection screen
├── optional personal context
└── story response / paid AI mode

Profile
├── Gold membership
├── Sacred Journey / streak calendar / shields
├── language and transaction tools
├── referral and gift codes
├── accessibility
├── liked reels / conversations / bookmarks and notes
├── app icon and home-screen widgets
├── notification preferences and quiet hours
├── privacy, feedback, policy, about
└── sign out / delete account
```

## Section-by-section UI and UX study

### 1. Home — a retention dashboard

The home page opens with a personal greeting, balance, streak, and avatar. The first substantial block is “Today’s Wisdom,” containing a quiz, mantra, shloka, story, and short video. Resume cards and trending reels follow, then a large embedded scripture catalogue.

What works:

- The first screen answers “What can I do today?” instead of “What does this app contain?”
- Daily content uses different effort levels: a quick quiz, listening, reading, story, and video.
- “Pick up where you left off” combines reading and comics, creating continuity across content types.
- Share actions are close to shareable content.
- Content refresh gives the application an editorial voice.

Problems:

- The page is extremely long and repeats much of the Scriptures tab.
- Many simultaneous cards compete for attention; there is no single calm primary action.
- Visual artwork varies between painterly, comic, photo-like, and obviously generated styles. This can make the product feel AI-produced even when the content is strong.
- Streak, currency, subscription, and locks appear early, which can make practice feel transactional.

AtmaDeepa adaptation:

Create a compact “Today’s Sadhana” card with a single default sequence:

1. Read one verse.
2. Listen or chant.
3. Read one trusted explanation.
4. Sit with one contemplation prompt.
5. Optionally record one line in a private journal.

Below it, show only Continue Reading, Saved for Today, and a small Explore row. Keep the full catalogue in its own Library area.

### 2. Scriptures — a hybrid library

The landing page combines horizontal filters, search, continue-reading cards, a personal shelf, and thematic shelves. Category pages add counts, search, covers, verse totals, and estimated audio duration. Book details use a large illustration, strong Continue Reading action, recitation card, overview, and a floating Ask button.

What works:

- Search, categories, and resume are all available without forcing one browsing model.
- Book cards communicate scope using verse count and listening time.
- The detail page progressively reveals overview, audio, and reading.
- “Ask these texts” gives AI a source boundary.

Problems:

- Cover art carries too much product identity and is stylistically inconsistent.
- The same book surfaces appear on Home and Scriptures.
- A floating Ask button can compete with the primary reading action.

AtmaDeepa adaptation:

- Keep the existing Vedanta Darshanam → category → scripture description flow.
- Add Continue Reading and My Library at the top of Darshanam.
- Add editorial metadata: translator, commentary lineage, edition, source, reading length, and offline status.
- Use restrained covers built from a coherent AtmaDeepa art system: manuscript textures, line art, geometric yantra motifs, and a controlled palette.
- Rename source-bound AI entry to “Inquire into this text,” with the selected scripture shown as an explicit source chip.

### 3. Scripture detail and reader

The inspected Ishavasya page includes hero art, title and Veda, verse count, Continue Reading, Sanskrit recitation, listening modes, overview, and contextual Ask. The reader uses continuous verse cards. Each verse provides audio duration, verse number, progress/read state, bookmark, Devanagari, italic transliteration, translation, and a central concept.

Reader controls:

- Five Sanskrit text sizes.
- Light, dark, and system reading themes.
- Sanskrit-only audio selected by default.
- Translation-audio sequences are visible but locked.
- Per-verse play and bookmark actions.

What works:

- Sanskrit, transliteration, meaning, and concept form a clear hierarchy.
- Controls are reader-specific and easy to find.
- Audio cost/availability is explained before commitment.
- The reader remains visually calm despite multiple layers.

AtmaDeepa advantage:

The current AtmaDeepa reader is already deeper: original, IAST, meaning, anvaya, word study, commentary, contemplation, layout ordering, language separation, fullscreen navigation, and contextual Acharya. Do not flatten this into Vedapath’s simpler card.

Recommended changes:

- Add an optional continuous-reading mode alongside the current focused-verse mode.
- Add per-verse play, audio duration, and download state.
- Make section controls available from a compact `Aa`/reader toolbar on iOS, while keeping advanced layout editing in Settings.
- Add a one-line “essential insight” or concept chip generated editorially, not by AI by default.
- Show translator/commentator/source attribution directly below each editorial layer.
- Keep canonical Sanskrit visually primary and do not place decorative art behind reading text.

### 4. Ask — guided inquiry

Ask opens with example questions grouped as Stories, Wisdom, Upanishads, and Cosmos. A second filter chooses the answering path, such as Stories, Devotion, or Self-knowledge. The composer exposes a source/path selector and an “Agni Pro” model with a 50-Mudra cost. Its drawer contains history, wallpaper, and model controls.

What works:

- Suggestions reduce blank-page anxiety.
- Question groupings teach users what the feature is for.
- “Answer through” is more meaningful than a generic model picker.
- History and new-question actions are predictable.

Problems:

- Exposing “AI Model” makes the experience feel like an AI wrapper.
- Currency and latency are presented before spiritual context.
- “Agni Pro” is a product tier, not a user goal.

AtmaDeepa adaptation:

- Keep AI Acharya, but lead with intent: Understand this verse, Compare viewpoints, Apply in daily life, Ask freely.
- Present source scope prominently: “Ishavasya Upanishad + published commentary.”
- Replace model branding in the primary UI with response depth: Brief, Guided, Scholarly. Provider/model remains in advanced settings.
- Every response should distinguish published text from generated guidance, show related verses, and state uncertainty.
- Add curated starter questions attached to the current verse and concept.

### 5. Watch — episodic sacred storytelling

The Watch tab presents a two-column series grid with Comic and Video badges. A series page contains hero art, language, share, status tags, description, episode count, primary CTA, source attribution, Episodes and Discussion tabs, a free first episode, per-episode Mudra price, and full-series unlock. Discussions support posting, sorting, voting, and comments. The comic reader is full-screen vertical art with minimal chrome and floating movement buttons.

What works:

- The free first episode samples the experience before monetization.
- Source attribution improves trust.
- Episode lists make long narratives manageable.
- Discussion adds visible human presence.
- The reader gives artwork full attention.

Problems:

- A community area creates moderation, safety, reporting, and operational cost.
- Mixed generated illustration styles can weaken authenticity.
- Per-episode currency introduces friction into a contemplative product.

AtmaDeepa adaptation:

Start smaller with “Illustrated Teachings”: short editorial sequences that explain an analogy, story, or concept already in the content model. Each card should cite its textual source and link into the relevant verse or concept. Defer open comments until moderation and community operations are ready.

### 6. I’m Feeling — Navarasa discovery

The page asks how the person feels and presents nine rasas around a diya: anger, happiness, courage, peace, fear, unease, curiosity, sadness, and connectedness. Selecting a rasa opens a full-background reflection page with a supportive sentence, optional context field, and “Tell me a Story.”

What works:

- It begins with a human state rather than a feature or a search term.
- Navarasa makes emotional discovery culturally grounded.
- Optional context respects users who do not want to type.
- Story is a gentler response format than a diagnostic chatbot.

Problems:

- The wheel auto-rotates, making precise selection difficult.
- Constant peripheral motion is an accessibility issue.
- The AI model and 50-Mudra cost appear too soon on a vulnerable-emotion screen.
- The full photographic/generated background reduces text consistency.

AtmaDeepa adaptation:

Build “What is present?” as a static, accessible 2 × 3 or 3 × 3 grid. Use states that map naturally to Vedantic practice: Restless, Heavy, Confused, Afraid, Grateful, Quiet, Seeking, Discouraged, and Clear. The first response must be free and non-AI: one short grounding practice, one relevant verse, and one editorial reflection. “Ask Acharya” comes after that as an optional deeper inquiry.

Respect the system Reduce Motion setting and provide the same meaning through labels, not color or animation alone.

### 7. Daily quiz

The quiz uses a simple 1/3 indicator, one large question, four large answer cards, the mascot, balance, and share. The bottom navigation remains visible.

What works:

- One decision per screen.
- Large answer targets.
- Three questions is a believable daily commitment.

Recommended adaptation:

Use “Daily Reflection” rather than trivia-first gamification. Mix one recall question, one interpretation question, and one practical application. After an answer, explain why and link to the source passage. Reward consistency with insight and progress, not only coins.

### 8. Mantra meditation journey

This was the strongest observed flow.

1. Introduction with a 1/6 progress bar, title, purpose, duration, tags, collapsible background, and preparation guide.
2. Repetition selection with traditional count and estimated duration.
3. “Settle” stage with an animated breathing form, audio waveform, 59-second timer, pause, and continue.
4. The remaining stages proceed toward practice and completion.

What works:

- The app prepares the person before playback.
- Duration and purpose set expectations.
- Repetition count is framed as a choice, not a test.
- The breathing stage creates a transition from ordinary use into practice.
- Progress is visible without feeling like a checkout flow.

AtmaDeepa adaptation:

Create a reusable `PracticeJourney` framework:

- Arrive: posture, environment, intention.
- Settle: 30–60 seconds of optional guided breathing.
- Listen: one accurate recitation.
- Chant: selectable count or duration.
- Silence: configurable quiet interval.
- Reflect: one verse-linked contemplation and optional private note.

Allow Skip and Exit at every stage, persist incomplete progress locally, and provide a static visual when Reduce Motion is active.

### 9. Shloka reels

The reel viewer is full-screen artwork with scripture name/reference, Sanskrit verse, meaning, audio, like/share/comment, open-book, more actions, and a strong Vedapath watermark. Vertical navigation is implied.

What works:

- The reel links short-form discovery back to a real book.
- Original text and reference remain visible.
- Open Book converts passive consumption into study.

Problems:

- It can encourage infinite-scroll behavior that conflicts with contemplative intent.
- Dense overlays compete with detailed art.
- Like counts and social mechanics can dominate scripture.

AtmaDeepa adaptation:

Use a finite “Three Lamps” daily deck, never an infinite feed. Each card contains a source reference and ends with Read in Context. Hide popularity counts. Make Save, Share, and Open Verse primary; comments are unnecessary initially.

### 10. Sacred Journey, streaks, and rewards

The profile shows streak, days practiced, books read, a seven-day progress row, calendar, streak shields, Sankalpa challenge, and share. A shield costs 30 Mudras and protects a missed day.

What works:

- The calendar makes practice history tangible.
- “Days practiced” is more meaningful than app-open count.
- A Sankalpa can support an intentional commitment.

Problems:

- A streak can create guilt or compulsive return.
- Paying to protect a streak weakens the spiritual tone.

AtmaDeepa adaptation:

Use “Practice Rhythm,” not a punitive streak. Show days practiced, verses contemplated, minutes listened, and books explored. Missing a day should not break identity. A Sankalpa may be private, flexible, and restartable without loss language.

### 11. Profile, languages, notifications, and personalization

Observed profile utilities include:

- English, Hindi, Hinglish, Sanskrit, Bengali, Tamil, Telugu, Marathi, Gujarati, Kannada, Malayalam, Oriya, Punjabi, and Assamese.
- Accessibility text size and light/dark/system theme.
- Festival-specific alternate app icons.
- Home-screen widgets for Shloka, Verse Art, Mantra, Streak, Quiz, and Continue Reading.
- Notification controls for each daily content type, new episode alerts, streak reminders, meditation reminders, and quiet hours.
- Privacy toggle, feedback, rating, policies, sign out, and delete account.

What works:

- Native-script language names reduce ambiguity.
- Notifications are granular and include quiet hours.
- Widgets and seasonal icons make the app feel cared for.
- Account deletion and privacy are not buried.

Gaps:

- Accessibility lacks Reduce Motion, Reduce Transparency, high contrast, and screen-reader-specific testing controls.
- Global reader controls duplicate some reader-local controls.

AtmaDeepa adaptation:

- Retain independent interface and reading languages.
- Add native-script labels for English, Hindi, and Nepali.
- Add notification categories and quiet hours only after meaningful daily content exists.
- Add iOS widgets for Verse of the Day, Continue Reading, and Begin Practice first.
- Add one alternate festival icon only after a coherent seasonal art system is ready; do not ship many inconsistent icons.
- Respect platform accessibility settings automatically before adding duplicate app toggles.

### 12. Subscription and currency

Vedapath Gold promotes translation audio in ten languages, all episodes, 100 weekly Mudras, a monthly streak shield, and HD image downloads. The inspected plans were yearly with a seven-day trial and a weekly option. Restore purchase, code redemption, account identity, terms, privacy, and renewal language are present.

AtmaDeepa direction:

- Prefer one transparent subscription over a dual subscription-plus-coin economy.
- Keep core Sanskrit text, translations already published, bookmarks, and basic study free.
- Good premium candidates: high-quality human recitation, offline audio packs, advanced commentary editions with rights, cross-device sync, and longer guided practice collections.
- Do not put a payment gate between a distressed user and the first calming practice.

## Visual system and “morphism” analysis

Vedapath is not primarily glassmorphism. Its dominant style is soft-card or “neumorphism-lite”:

- Warm ivory background.
- White or cream cards with fine neutral outlines.
- Large 18–28 px corner radii.
- Very soft shadows and little elevation.
- Coral-to-apricot gradients for primary actions.
- Pill filters and inset selectors.
- Occasional dimmed-sheet overlays and full-bleed image surfaces.
- A floating rounded bottom dock with an orange outline.

The approach feels friendly because of shape, spacing, illustration, and copy — not because of heavy blur. AtmaDeepa should avoid universal glass panels. Blur behind long text harms legibility, battery, and performance. Use translucency only for compact navigation/tool surfaces where the background remains controlled. Reading cards should stay opaque.

Recommended AtmaDeepa material recipe:

- Canvas: warm ivory/clay, already present in `AtmaColors`.
- Reading surfaces: opaque, near-white or deep brown in dark mode.
- Corners: 18–22 px for major cards, 12–16 px for compact controls.
- Borders: 1 px warm neutral, with accent only for selected/primary states.
- Shadows: one subtle ambient shadow; no stacked inner/outer neumorphic shadow.
- Primary action: solid terracotta by default; reserve gradients for a ritual start or completion moment.
- Texture: extremely subtle paper grain or line-art watermark, never behind scripture body text.
- Motion: 180–280 ms purposeful transitions; no auto-rotating selection controls.

## Verified Vedapath fonts

The installed APK contains these font files:

- Amaranth: Regular, Italic, Bold.
- Cinzel: SemiBold, Bold.
- IBM Plex Sans Devanagari: Regular, Medium, SemiBold, Bold.
- Lora: Regular, Italic.
- Noto Sans families for Devanagari, Bengali, Gujarati, Gurmukhi, Kannada, Malayalam, Oriya, Tamil, Telugu, Arabic, Khmer, Lao, Myanmar, and Thai.
- Oswald Medium.
- Roboto: Regular, Italic, Medium, Medium Italic, SemiBold, Bold.
- Rubik Distressed Regular.

The Flutter `FontManifest.json` explicitly registers Roboto, IBM Plex Sans Devanagari, Rubik Distressed, and the Noto Sans script families. Amaranth, Cinzel, Lora, and Oswald are bundled as assets and may be loaded selectively.

Probable visual roles, based on the rendered UI and the packaged assets:

- Friendly rounded display headings: Amaranth Bold.
- General UI/body: Roboto.
- Devanagari scripture and controls: IBM Plex Sans Devanagari or Noto Sans Devanagari.
- Classical uppercase labels: Cinzel or Oswald.
- Italic transliteration: Lora Italic or Roboto Italic.
- Distressed title/art treatment: Rubik Distressed.

AtmaDeepa should not copy this font stack. Its current Noto Sans + Noto Sans Devanagari + Noto Serif Devanagari system is more coherent for a serious reader and already supports offline typography. Recommended refinement:

- Keep Noto Sans for UI.
- Keep Noto Serif Devanagari for canonical scripture.
- Use one restrained display face only for short ritual titles or covers; Martel already exists in the project and can fill this role.
- Remove casual decorative faces from functional UI.
- On iOS, consider the system San Francisco font for platform chrome while retaining AtmaDeepa’s bundled fonts for scripture and branded editorial content.

## AtmaDeepa gap and opportunity matrix

| Capability | Vedapath | Current AtmaDeepa | Direction |
|---|---|---|---|
| Daily ritual | Strong, varied | Minimal | Build a focused Today’s Sadhana |
| Scripture depth | Good | Stronger | Preserve AtmaDeepa’s advantage |
| Word study | Limited | Strong | Make it more discoverable |
| AI inquiry | Discoverable, commercial | Deep provider/model system | Hide provider mechanics in normal use |
| Emotional entry | Strong Navarasa idea | Absent | Add static, practice-first “What is present?” |
| Guided practice | Excellent mantra journey | Basic Nididhyasana entry | Build reusable PracticeJourney |
| Short-form discovery | Reels | Absent | Add finite Three Lamps, not infinite feed |
| Illustrated stories | Strong | Absent | Start with sourced illustrated teachings |
| Widgets | Broad | Not implemented | Ship 2–3 high-value iOS widgets |
| Streaks | Strong but game-like | Absent | Use compassionate Practice Rhythm |
| Languages | Broad | English/Hindi/Nepali with proper separation | Preserve quality over breadth |
| Community | Discussion/comments | Absent | Defer until moderation is funded |
| Monetization | Gold + Mudras | Not established | Prefer simple subscription |
| iOS adaptation | Unknown from Android audit | Flutter iOS runner exists | Add adaptive shell and native extensions |

## Recommended AtmaDeepa navigation

Keep four stable top-level destinations with one-word labels:

1. Today
2. Library
3. Practice
4. Inquiry

Vocabulary, Saved, Search, Concepts, Profile, and Settings remain reachable from contextual actions and Library/Account, rather than all becoming tabs. On iPad, the same destinations can adapt to a sidebar.

This is a future product direction, not an instruction to remove current routes immediately. The first implementation can preserve existing routing and change only the visible grouping.

## iOS-quality requirements

Apple’s current guidance treats a tab bar as navigation between stable top-level sections, recommends visible single-word labels, and advises against hiding or disabling tabs unpredictably. Flutter supports platform-specific navigation bars and automatic iOS navigation gestures and scrolling behavior.

Implementation requirements:

- Use `CupertinoTabBar` or an equivalently adaptive shell on iOS; keep Material `NavigationBar` on Android.
- Preserve each tab’s navigation stack and scroll position.
- Use iOS-style back affordances and ensure edge-swipe back works on pushed pages.
- Use `Switch.adaptive`, `Slider.adaptive`, adaptive progress indicators, and adaptive dialogs.
- Use SF Symbols or platform-adaptive icons for iOS chrome; branded icons remain cross-platform.
- Respect safe areas, Dynamic Island, keyboard insets, landscape, iPad resizing, and status-bar tap-to-scroll-top.
- Support at least 200% text sizing without clipped cards or fixed-height controls.
- Test VoiceOver reading order and rotor navigation through scripture sections.
- Detect Reduce Motion and replace breathing/diya/reel animations with static or fade-only alternatives.
- Detect Reduce Transparency and keep navigation surfaces opaque enough for legibility.
- Use light haptics only for meaningful selection, bookmark, practice start, and completion.
- Use WidgetKit via an iOS app extension for Verse, Continue Reading, and Begin Practice. Every widget deep-links to the exact destination.
- Consider App Intents for “Continue reading” and “Begin today’s practice.”
- Do not use Live Activities for passive streaks; reserve them for a genuinely active timed chant or meditation session.
- Validate the real iOS build on macOS/Xcode before calling any feature complete.

Primary references:

- [Apple Human Interface Guidelines — Tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars)
- [Apple Human Interface Guidelines — Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)
- [Apple Human Interface Guidelines — Motion](https://developer.apple.com/design/human-interface-guidelines/motion)
- [Apple Human Interface Guidelines — Layout](https://developer.apple.com/design/human-interface-guidelines/layout)
- [Apple Human Interface Guidelines — Widgets](https://developer.apple.com/design/human-interface-guidelines/widgets)
- [Flutter — Automatic platform adaptations](https://docs.flutter.dev/ui/adaptive-responsive/platform-adaptations)
- [Flutter — Accessibility](https://docs.flutter.dev/ui/accessibility)
- [Flutter — Adding iOS app extensions](https://docs.flutter.dev/platform-integration/ios/app-extensions)

## Prioritized implementation roadmap

### P0 — identity and daily usefulness

1. Rename/recompose Home into Today’s Sadhana with one primary sequence.
2. Add a small daily editorial data model: verse, explanation, contemplation, audio, source, and date.
3. Add PracticeJourney with Arrive, Settle, Listen, Chant, Silence, Reflect.
4. Add per-verse source/edition attribution and a compact reader toolbar.
5. Reframe AI Acharya UI around intent and source; move provider/model selection to advanced settings.
6. Add adaptive iOS navigation, controls, back gestures, safe-area behavior, and reduced-motion handling.

### P1 — retention without compulsion

1. Add Practice Rhythm and a calendar with no broken-streak punishment.
2. Add “What is present?” with free verse/practice-first outcomes.
3. Add notification categories and quiet hours.
4. Add Verse, Continue Reading, and Begin Practice widgets with deep links.
5. Add a finite Three Lamps daily deck.
6. Add private practice notes linked to verses, with existing secure sync boundaries.

### P2 — richer editorial experiences

1. Add sourced Illustrated Teachings and audio practice collections.
2. Add one coherent festival/seasonal icon and artwork system.
3. Add premium human-recited audio and offline audio packs.
4. Consider moderated discussion only after reporting, moderation, community rules, and staffing exist.

### Avoid for now

- Infinite reels.
- Public comments without moderation.
- Coins for core spiritual access.
- Paying to protect streaks.
- Auto-rotating selection wheels.
- Model names and provider mechanics in the primary experience.
- Generated art from unrelated styles.
- Glass/blur behind reading text.
- Duplicating the full library on Home.

## Proposed component inventory

Reuse and extend the current `Panel`, `PageHeader`, `BookCard`, `ScriptureTile`, and reader components with:

- `DailySadhanaCard`
- `PracticeJourneyScaffold`
- `PracticeStepHeader`
- `BreathingGuide`
- `RasaStateGrid`
- `SourceAttribution`
- `EditorialBadge`
- `PracticeRhythmCalendar`
- `ThreeLampsDeck`
- `AdaptiveAppShell`
- `AdaptiveReaderToolbar`
- `WidgetDeepLink`

These should use the existing `AtmaColors`, `AtmaTone`, `AtmaType`, localization separation, content catalogue, and route controller. No parallel design system is needed.

## Editorial rules that prevent an AI-ish product

1. Every teaching surface names its source, translator, edition, or editorial author.
2. Generated guidance never visually impersonates scripture or published commentary.
3. Use a coherent commissioned/curated art language; fewer excellent images are better than many inconsistent ones.
4. Prefer specific human copy over generic inspiration: “Sit for one minute and notice the next thought” is better than “Unlock profound wisdom.”
5. Keep AI optional and contextual; opening the app should never look like a chatbot.
6. Avoid fake personalization. Use real reading history, saved passages, chosen language, and practice preferences.
7. Let silence and whitespace be part of the experience.
8. Provide a natural endpoint to every session.

## Success criteria

- A returning user can begin a meaningful practice in two taps.
- The primary daily path has a clear end within 3–8 minutes.
- Every scripture-derived surface links to its source context.
- No core screen requires understanding AI models, providers, or currencies.
- VoiceOver and TalkBack can identify every control and read scripture in logical order.
- All primary flows work at 200% text scale.
- Reduce Motion removes continuous rotation, zooming, and nonessential animation.
- iOS tabs, back gestures, sheets, switches, pickers, typography scaling, and widgets feel native.
- The Home/Today page contains no duplicate full catalogue.
- Visual art passes a consistency review before release.

## Final recommendation

Do not redesign AtmaDeepa into Vedapath. Use Vedapath as evidence that daily ritual, emotional entry, widgets, and guided practice improve approachability. Combine those patterns with AtmaDeepa’s stronger reader, vocabulary, concepts, localization discipline, offline content, and transparent AI boundaries.

The first build to pursue is therefore not Watch, coins, or a reel feed. It is:

> Today’s Sadhana + PracticeJourney + adaptive iOS shell + source-first Inquiry.

That combination will make AtmaDeepa feel intentional, authored, and spiritually useful instead of AI-generated.
