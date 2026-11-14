# Atmadipa modern UI and UX specification

> **Superseded navigation proposal:** the user subsequently required the original Kotlin workflow and all corresponding pages. The implemented shell is Home / Reader / Dictionary / AI Acharya. Use [the approved direction](15_APPROVED_TWO_STAGE_DIRECTION.md) and [source-flow parity matrix](16_UI_FLOW_PARITY_AND_REVIEW.md) for current implementation. The design principles below remain useful where compatible; the proposed route map and Home / Read / Explore / Saved shell are historical.

Status: **proposed product design**, 18 October 2026. This is a buildable design brief, not a claim that the Flutter app exists. Start with the [observed screen audit and device captures](05_UI_UX_DESIGN_AUDIT.md). The installed APK may differ from the source checkout. Engineering boundaries are in the [blueprint](11_FLUTTER_ENGINEERING_BLUEPRINT.md).

## 1. Product experience

The primary job is to **find a trustworthy passage, read it comfortably, understand it in context, and return later**. Design should make the scripture text the visual center. AI, audio, sharing and widgets help that reading journey; each should have an explicit entry point and a graceful unavailable state. Preserve recognizable saffron/parchment and Temple Night identity while raising readability and consistency.

Guiding rules:

1. **Reading first:** one clear primary action per screen; avoid stacked decorative cards around a verse.
2. **Trust by provenance:** show scripture, chapter, verse and edition/source where available. Mark authored explanation, dictionary entry and generated AI answer distinctly.
3. **User control:** layer visibility/order, text size, language, voice and theme are reversible with a live preview.
4. **Quiet continuity:** resume exact reading position; save and search work offline; never force onboarding or AI setup to begin reading.
5. **Accessible by design:** layout follows large type and narrow screens; actions have labels and logical focus order.

## 2. Information architecture and route map

Recommended main shell: **Home · Read · Explore · Saved**. Search is a persistent top-level action on Home/Read/Explore and has a dedicated route. Explore combines scripture browse, dictionary and concepts as clearly labeled tabs/sections. Acharya appears as a contextual `Ask about this verse` action in the reader and as a visible Home shortcut; its own route retains conversation/setup. This is a deliberate navigation proposal for user testing, since the current installed app has Home/Reader/Dictionary/AI in its bottom bar. If research shows users start with AI more often than saved content, test an AI destination without altering stable deep-link contracts.

```text
/
├─ /read/:scriptureId/:chapterId/:verseId  (canonical, restorable)
├─ /explore?section=texts|dictionary|concepts
│  ├─ /scriptures/:scriptureId
│  ├─ /dictionary/:entryId
│  └─ /concepts/:conceptId
├─ /search?q=...&scope=...&mode=text|reference
├─ /saved
├─ /acharya?verseId=...             (context is a valid corpus ID)
└─ /settings[/reading|audio|ai|privacy]
```

Routes are illustrative; finalize syntax before widgets/deep links. A reader can be reached from Home, Search, Saved, Dictionary and AI citations, so back should return to the invoking context; system back from a cold deep link goes to Home/Read safely. The bottom bar remains visible in top-level destinations and is hidden or simplified during distraction-free reading. Navigation state should survive process restoration without serializing full verse objects.

### Existing-to-proposed map

| Existing surface | Proposed location |
|---|---|
| Home, welcome, onboarding | Home; onboarding is skippable and only teaches reader controls. |
| Darshanam, category, scripture browse/description | Explore → Texts → Scripture. Consolidate duplicate detail views after action audit. |
| Reader and verse detail | One reader route with optional details sheet for related concepts/actions. |
| Search | Dedicated global route with scope chips and text/reference mode. |
| Dictionary and concepts | Explore sections; direct links from selected words and passages. |
| Saved verses | Top-level Saved with sort/filter and collection entry point. |
| AI Acharya | Contextual reader action and Home shortcut; dedicated conversation route. |
| Settings | Four groups: Reading, Audio, AI & privacy, Data & app. |
| Six launcher widgets | Native launcher surfaces with verified route IDs. |

## 3. Design system

The audited Kotlin theme provides brand colors and bundled fonts. The following are **candidate tokens**, not certified contrast values. Generate light/dark Material 3 color schemes, override only brand roles needed, then measure every foreground/background pair. Flutter's [theme guidance](https://docs.flutter.dev/cookbook/design/themes) and [Material 3 migration guidance](https://docs.flutter.dev/release/breaking-changes/material-3-migration) describe theme/color roles; the actual Material API/dependency must match the pinned Flutter SDK.

| Token | Light proposal | Dark proposal | Use |
|---|---|---|---|
| `canvas` | `#FAF6F0` | `#120B06` | Reader/app background |
| `surface` | `#FFFFFF` | `#1E130B` | Sheets/cards |
| `primary` | `#C2410C` | Tune from saffron seed | Primary actions, active navigation |
| `ink` | `#26140A` | `#FDF6EE` | Main passage and labels |
| `mutedInk` | `#6B584E` | Contrast-tested warm gray | Metadata; never for tiny essential text without contrast check |
| `outline` | `#E6DACB` | Contrast-tested warm outline | Dividers and inputs |
| `highlight` | Warm gold tint | Low-glare gold tint | Selected word/citation only |

**Typography:** maintain two distinct script roles. Sanskrit in Devanagari needs a tested font with correct conjunct rendering and generous line height; current Kotlin bundles `martel.ttf`. Latin/IAST and UI text need clear diacritics and distinct weights; verify `rozha_one.ttf` for display only, and use a highly legible body family for controls/translation. Audit font licenses before reuse. Build a type scale via semantic roles, not raw sizes in each widget:

| Role | Starting size/line height | Notes |
|---|---:|---|
| Scripture verse | 22sp / ~1.7 | User adjustable; avoid clipped vowel marks and conjuncts. |
| Transliteration | 17sp / ~1.55 | Preserve combining marks; copy plain Unicode text. |
| Meaning/commentary | 17sp / ~1.55 | Comfortable long-form reading width. |
| Screen title | 24sp / ~1.25 | Wrap gracefully; no forced one-line ellipsis for chapter names. |
| Label/action | 14–16sp / ~1.3 | Scale with OS setting. |
| Metadata/reference | 13–14sp / ~1.4 | Must remain readable at contrast target. |

These are initial design values. Test Devanagari, IAST, English and Hindi at 100%, 150% and 200% system text scale. Use semantic text styles and `TextScaler`, never disable system scaling. Flutter documents [typography](https://docs.flutter.dev/ui/design/text/typography) and [internationalization](https://docs.flutter.dev/ui/internationalization).

**Layout/motion tokens:** 4dp base grid; gaps 8/12/16/24/32dp; screen horizontal padding 16dp compact, 24dp medium, 32dp expanded; comfortable reading measure around 55–75 Latin characters and a visually tested Devanagari width; corners 12dp inputs, 16dp cards, 24dp sheets; minimum 48dp touch targets as a project rule; restrained 150–250ms transitions, disabled/reduced when OS reduce-motion setting is active. Do not bake decorative shadows into every content card.

**Responsive proposal:** compact `<600dp`: bottom bar and one column; medium `600–839dp`: NavigationRail, content width cap, optional verse side panel; expanded `≥840dp`: rail plus two-column browse/reader or contextual notes. These widths are team breakpoints to test, not Flutter requirements. Base branching on available constraints, not device names; [Flutter adaptive guidance](https://docs.flutter.dev/ui/adaptive-responsive) covers this distinction. Respect safe areas, IME, rotation and split-screen.

## 4. Key screen blueprints

### Home: resume and discovery

```text
Atmadipa                 Search  Settings
Good [time of day]
[Resume reading: scripture · chapter · verse]   PRIMARY
[Featured passage: source + short excerpt]     SECONDARY
Explore: Texts | Dictionary | Concepts
Ask Acharya: example questions (clearly labeled)
Bottom: Home | Read | Explore | Saved
```

Use “Featured passage” until daily rotation is implemented and tested; the current Kotlin “daily” selection is fixed. If no progress exists, primary becomes “Start reading” and offers a short curated path. Do not show a random bookmark as if it were user-saved. On low-height screens, place the resume action before artwork.

### Explore and scripture browse

Header: global search; segmented Texts/Dictionary/Concepts. Texts show category, authentic scripture title, count of *available* chapters/verses and last-opened state. Scripture detail includes description, attribution/source, chapter list and “Continue/Start”. Empty catalog and missing-content states explain what is available. Long bilingual titles wrap. Dictionary query handles Devanagari/IAST and spelling variants; detail separates definition, pronunciation, related verses and source.

### Reader: highest priority surface

```text
< Back       Scripture · Chapter         [Search] [More]
Chapter title (wraps)
Reference + optional source/edition
ORIGINAL SANSKRIT VERSE                         always visible
Transliteration                                  optional
Anvaya                                           optional
Word breakdown                                   optional, tappable term links
Meaning                                          optional
Commentary                                       optional
Contemplation                                    optional
[Previous]    12 / 28    [Next]
Bottom action row: Save · Listen · Ask · Share
```

Use a stable original-verse heading. Preserve Kotlin's seven component types and user-defined order; `ORIGINAL_VERSE` stays required. A lightweight bottom sheet contains text-size, visible layers, layer order, full-screen and voice controls with a live verse preview. Avoid a long modal settings form during reading. For a long commentary, offer a collapse affordance while preserving the user's chosen layer visibility. An audio action shows `preparing`, `speaking`, `paused`, `error` and voice source (device/generated). When opening a linked dictionary or AI answer, keep the reader route and scroll anchor recoverable.

### Search

Search field is focused on entry; mode is Text or Reference; scopes are All/Text/Dictionary or specific scripture. Results show match context, scripture reference, matched field and source. Highlight with ranges computed against original Unicode text, not reconstituted normalized text. Show query count or “more results” pagination instead of silently truncating at 150. State model: initial suggestions, typing, loading, results, no matches, invalid reference, data error. Empty state offers relevant examples. On keyboard submit, dismiss IME but preserve query/filter and scroll position on return from reader.

### Saved

List user bookmarks with scripture/title/reference, short verse preview, optional recent/oldest/scripture grouping; tap returns to reader. Swipe removal needs undo; offer multi-select only after evidence of demand. Empty state explains Save in the reader and offers Explore. If legacy import has unresolved IDs, show a repair/export route and keep the raw records; do not silently drop them.

### Acharya

Top states: Authored answer (`Offline guide`), Remote answer (`Generated by [provider/model]`) and unavailable. A verse context chip shows exactly which passage will be sent; user can remove it. Generated answer citations resolve to in-app verse IDs and open reader. Source passages remain visually separated from generated interpretation. Provide a clear “New conversation”, Stop, retry and provider/settings entry. Do not infer that a provider's text is an authoritative scripture translation. [AI design](13_AI_AND_SPEECH_DESIGN.md) specifies trust and failure behavior.

### Settings

Reading: light/dark/system, verse type scale, transliteration, layer visibility/order with preview. Audio: local voice availability, language/voice, speed, generated voice opt-in/cache. AI & privacy: provider mode, key status, disclosure, clear chat, network and retention policy. Data & app: corpus edition/version, attribution, export bookmarks, clear local user data with review. Keep destructive actions behind explicit confirmation and show what they affect.

## 5. Component and interaction standards

| Component | Contract |
|---|---|
| `VerseText` | Correct script/font and line height, selectable text, Unicode-safe copy, heading semantics. |
| `SourceChip` | Exact scripture/chapter/verse; opens canonical reader route. |
| `ActionButton` | Icon + visible label where room permits; disabled reason conveyed to screen reader. |
| `AsyncPanel` | Distinct loading/empty/retry/fatal slots, no infinite spinner for known failure. |
| `SearchResultTile` | Reference, excerpt, match highlight, field badge, accessible combined label. |
| `LayerControl` | Required original locked/announced; reorder gesture has up/down accessible alternatives. |
| `VoicePicker` | Lists installed/capable voices; preview and failure path; no fake Sanskrit voice promise. |
| `AIResponseCard` | Authored/generated label, provider, source links, copy/share controls and uncertainty wording where evidence is thin. |

Use one toast/snackbar style for reversible events (saved, removed, copy), one inline error style for a failed section and one blocking error only when the whole app cannot access corpus. A long-press or tooltip reveals secondary actions; primary functionality must be visible without gesture discovery.

## 6. Accessibility, localization and visual QA

Build Semantics labels from meaning: “Save verse Bhagavad Gita 2.47”, “Play Sanskrit verse”, “Open commentary”; avoid reading a raw icon name or duplicate entire card text. Set headings and traversal order; test TalkBack focus after opening sheets and returning from reader. Add accessible alternatives to swipe/reorder gestures, visible focus indicators and text zoom. Test contrast, tap sizes and labels with Flutter's [accessibility guideline API](https://docs.flutter.dev/ui/accessibility/accessibility-testing) plus manual TalkBack inspection. Screenshots alone do not establish accessibility.

Localize UI strings through ARB/resources from the beginning. Scripture content retains its original language and verified translations; UI language choice does not machine-translate canonical text. Test locale-specific numerals, long translations, Devanagari line breaks, IAST accents and RTL shell mirroring if an RTL locale is added. Keep search normalization separate from displayed spelling. The user may choose one UI language while reading content in another.

Visual review matrix: compact 360dp and 412dp phones, 600–839dp tablet/foldable, expanded tablet; light/dark; 100/150/200% text; portrait/landscape; offline/online; keyboard up; TalkBack; all screen states. Compare with the [device captures](05_UI_UX_DESIGN_AUDIT.md) for feature coverage while judging the new design on its own. Key acceptance: first-time user reaches a verse in at most three deliberate taps, returns to the exact verse, finds a known passage by reference, saves/unsaves with feedback, and understands when an answer or voice uses a remote provider.

## 7. Design handoff artifacts to produce during implementation

For each screen, keep a short spec with route, data dependencies, loading/empty/error states, primary action, accessibility label map and 100/200% text screenshots. Store tokens in one design-system file and source colors/font licenses alongside it. Record usability test observations for navigation and AI discoverability before freezing the shell. Avoid redesigning the migration semantics while drawing screens: stable IDs, legacy saved content and source attribution are product behavior.
