# Geeta Vedanta — UI, UX, typography, and AI-credit research

Date: 24 October 2026  
Observed Android package: `ct.android.gitasevakotlin`  
Observed package version: `versionCode 178004`, `versionName 6.2`  
Version shown inside Settings: `3.5.0+52`  
Device: Vivo V2424, 1080 × 2400, Android density override 396  
Purpose: derive only the most useful Vedanta-focused patterns for AtmaDeepa Version 1

## 1. Research method and limits

The already-open, signed-in app was inspected through its normal UI. The session, account, reading history, language, theme, narration setting, bookmarks, and conversations were preserved. No AI question was submitted, no credit was spent, no purchase was attempted, no content was downloaded, and no account data was changed.

The following surfaces were inspected:

- Home and Daily Verse.
- Library, search/category controls, Continue Reading, list and grid layouts.
- Scripture detail, chapter list, chapter introduction, and verse list.
- Verse reader, notes, contextual AI entry, bookmark/share/audio affordances, and verse navigation.
- Bookmarks and its empty state.
- Calendar month and event detail sheet.
- VedaVaani landing page, past reflections, and a saved response.
- Settings, theme, translation selector, narration, data management, legal, account, and version information.
- Packaged APK resources for font identification.

The app renders most content in a custom React Native surface, so Android’s semantic layout dump exposed almost no application elements. Screen inspection was therefore the primary UI evidence. The credit balance was observed but not deliberately consumed; cost-per-request and the exhausted state are consequently not verified.

## 2. Product summary

Geeta Vedanta is a compact scripture reader with four recurring promises:

1. Give the user a daily verse and a short practical reflection.
2. Maintain reading continuity across a small library.
3. Provide a structured verse reader with text, notes, audio, and navigation.
4. Offer an AI spiritual mentor, VedaVaani, with daily credits and saved conversations.

Its information architecture is substantially calmer than Vedapath, but its scope is broader than philosophical Vedanta. The library contains Gita and Upanishads alongside Bhagavatam/lila titles, and the calendar contains a general Hindu observance layer. AtmaDeepa should borrow its compact reading mechanics, not its broader content boundary.

## 3. Navigation and application flow

The persistent navigation contains:

```text
Home | Library | Bookmarks | Calendar | VedaVaani orb
```

Core reading flow:

```text
Home Daily Verse or Library
  → Scripture detail
    → Chapter detail
      → Verse list
        → Verse reader
          → Note / bookmark / share / audio / Ask VedaVaani
```

AI flow:

```text
Home AI card or floating VedaVaani orb
  → VedaVaani landing
    → suggested intent or free question
    → saved response
    → Past Reflections / search
```

The hierarchy is easy to learn, but five bottom destinations are visually crowded. Bookmarks is a utility rather than a durable top-level goal, and the independent AI orb competes with the selected tab. Several top-level pages also show a back arrow, creating mixed mental models: are they tabs or pushed routes?

## 4. Page-by-page UI and UX audit

### 4.1 Home

Observed elements:

- Small centered open-book mark.
- Floating three-dot menu containing Settings.
- Large serif statement: “The ultimate source of spiritual wisdom.”
- Supporting text about purpose and existence.
- A prominent “How can I assist you?” VedaVaani card with an input field.
- Daily Verse card with date, scripture reference, translation excerpt, daily-life reflection, bookmark, share, Ask VedaVaani, and Read Verse.
- Must Read Books carousel and a short product description farther down.
- Persistent five-destination bottom navigation.

What works:

- The page communicates its purpose immediately.
- Daily Verse combines source material and a practical bridge to life.
- One-tap continuation to the verse is strong.
- The visual palette is warm without becoming temple-themed.
- The home content is finite, unlike an engagement feed.

What does not work:

- AI dominates before scripture, making the product initially resemble a spiritual chatbot.
- The hero copy is generic and promotional rather than specific and authored.
- Large cards and large vertical gaps reduce information efficiency.
- Strong blurred shadows appear on nearly every elevated element.
- The bottom bar covers the Daily Verse actions on the inspected device.
- The VedaVaani orb is both a fifth navigation item and a branded floating action button, which weakens navigation clarity.

AtmaDeepa decision: retain a compact source-authored Daily Sadhana card and Continue Reading, but do not place an AI composer at the top of Today.

### 4.2 Library

Observed elements:

- Search field: “Search scriptures, topics…”
- Category chips: All Books, Gita, Bhagwatam, Upanishads.
- Continue Reading card with exact chapter/verse, last-read timestamp, share, and Continue.
- “Your Library” count.
- List/grid layout toggle.
- Cards show cover, title, progress state, last-read timestamp, and share.

Observed catalogue:

1. Isopanishad.
2. Kena Upanishad.
3. Siva Viraha Krodhartham.
4. Upadeśāmṛta / Essence of Instruction.
5. Srimad Bhagwad Gita.
6. Śrī Kṛṣṇa Janma Līlā.
7. Narasimha Leela Amritam.
8. Kapila Updesha Samhita.

What works:

- Continue Reading is specific and genuinely useful.
- The exact timestamp makes continuity trustworthy.
- List/grid choice supports both scanning and visual browsing.
- Search and categories are visible before the catalogue.
- “Not started” and exact progress are clearer than an ambiguous progress ring.

What does not work:

- The catalogue is not strictly Vedanta-only.
- Book covers vary sharply in style and several feel synthetically illustrated.
- Grid covers are so large that metadata collides with the bottom bar.
- Share controls are repeated on every book card, adding noise.
- The Library tab root has a back arrow.
- Category labels mix text types rather than a clean philosophical taxonomy.

AtmaDeepa decision: use Continue Reading, search, explicit progress, and an optional list/grid switch. Replace the categories with Upanishads, Bhagavad Gita, Brahma Sutras, and Prakarana Granthas. Put share inside scripture detail.

### 4.3 Scripture detail

Observed elements:

- Back and share controls.
- Large cover art.
- Scripture title and a generic category label, “Ancient Vedic Texts.”
- Chapter count and estimated total reading time.
- Last Read card with exact chapter/verse and Continue Reading.
- Chapter rows with number, title, verse count, estimated duration, and chevron.

What works:

- Total scope and time commitment are legible at a glance.
- Resume is placed before the chapter catalogue.
- Chapter rows communicate title, size, and expected time without opening them.
- The screen supports both returning and first-time readers.

What is missing:

- Edition, translator, commentator, lineage/institution, publication year, source, rights, and review status.
- A meaningful scripture overview and why it belongs in the catalogue.
- Offline/download status.
- Alternative translation or commentary availability.

AtmaDeepa decision: adopt scope, duration, resume, and chapter-row mechanics, but make provenance a first-class section above the chapter list.

### 4.4 Chapter detail and verse list

Observed elements:

- Scripture chip and total verse count.
- English title and Devanagari title.
- Chapter metadata.
- Introductory description in a tinted card with Read More.
- Verse cards containing number and an English translation preview.

What works:

- A translation preview makes verse selection easier than showing references alone.
- Bilingual chapter identity feels scholarly without becoming dense.
- The introduction gives narrative orientation before verse-by-verse study.

What does not work:

- Every verse is placed in a large elevated card; long chapters become visually heavy.
- The title, metadata, and description occupy much of the first viewport.
- Translation previews do not identify edition/translator.

AtmaDeepa decision: use compact rows with a two-line translation preview, optional verse audio state, and a persistent edition indicator. Reserve cards for chapter introduction and meaningful grouped content.

### 4.5 Verse reader

Observed elements:

- Header with verse reference, back, share, and bookmark.
- Original Devanagari.
- Transliteration.
- Translation in italic styling.
- My Notes card with edit affordance.
- Contextual Ask VedaVaani card and prompt.
- Commentary section.
- Previous and Next controls.
- Floating audio control.

What works:

- The text order is correct for serious reading: source → transliteration → translation → study layers.
- Notes are private and attached to the verse.
- Contextual AI is more useful here than on Home.
- Bookmark, share, audio, and sequential navigation cover the expected study utilities.
- Clear section labels help scanning.

What does not work:

- Fixed Previous/Next and audio controls overlap the AI card and commentary.
- The translation’s italics and centered transliteration reduce long-form readability.
- The reader lacks visible edition and contributor provenance in the inspected viewport.
- The AI prompt precedes the commentary, which can displace authoritative content.
- Strong shadows and oversized cards interrupt the feeling of a continuous text.
- Font-size, line-height, text-width, and visible-layer controls are absent from the reader.

AtmaDeepa decision: keep source → optional IAST → translation → anvaya → word study → published commentary → contemplation. Place contextual Inquiry after authoritative layers or in a toolbar/sheet. Use a safe-area-aware bottom toolbar that reserves content inset.

### 4.6 Bookmarks

Observed empty state:

- Page title and back button.
- Large generic folder illustration.
- “No data found.”

What works:

- The state is unmistakable.

What does not work:

- “No data found” is database language, not humane product copy.
- It gives no explanation or next action.
- A generic stock illustration is visually unrelated to scripture study.
- Bookmarks does not justify a permanent top-level tab.

AtmaDeepa decision: Saved belongs inside Scriptures. Use: “No saved passages yet. Tap the bookmark on any verse to keep it here,” with a Browse Scriptures action.

### 4.7 Calendar

Observed elements:

- Month navigation.
- Seven-column calendar.
- Colored event chips for Ekadashi, Navratri, Vijaya Dashami, Sharad Purnima, and month transitions.
- Selected current date.
- Event detail bottom sheet showing Gregorian date, lunar month/fortnight/tithi, and event name.

What works:

- Month structure is familiar.
- A bottom sheet is appropriate for short event detail.
- Lunar context is presented compactly.

What does not work:

- Long labels truncate or collide inside narrow day cells.
- The feature broadens the product into a Hindu calendar rather than Vedanta study.
- Events do not visibly connect to a passage, practice, or editorial explanation.
- Calendar is too sparse to merit a V1 top-level tab for AtmaDeepa.

AtmaDeepa decision: do not copy the general religious calendar. A later Practice Rhythm/calendar may show completed practices and a few editorial Vedanta observances, each source-linked.

### 4.8 VedaVaani landing

Observed elements:

- Large emblem and “How can I assist you?” heading.
- Description: spiritual mentor for Gita and Vedic scriptures.
- Horizontally scrolling suggestion chips such as Essence of Gita and Finding inner peace.
- Past Conversations section and View All.
- A saved conversation card.
- “30 credits left today” pill.
- “VedaVaani is AI and can make mistakes” disclaimer.
- Persistent composer and Home control.
- History button in the header.

What works:

- The daily allowance is visible before asking.
- Prompt suggestions help users begin.
- History is named more reflectively as Past Reflections in the history screen.
- The AI disclaimer is persistent and plain.
- Saved responses can be searched.

What does not work:

- The balance pill gives no cost, reset time, refill rule, or explanation when tapped.
- There is no visible citation contract or source scope before sending.
- Suggestion chips clip at the right edge.
- “Spiritual mentor” risks overstating AI authority.
- A long saved answer appears as one oversized card; its beginning can slide under the header.
- The inspected answer contains no visible citations or links to exact verses.
- Credits introduce a currency mechanic without explaining why it exists.

AtmaDeepa decision: call the tool “Inquiry” or “Acharya guidance,” not an omniscient mentor. The composer must show source scope, expected credit cost, remaining balance, and reset time before submission. Every response must cite retrievable source passages.

### 4.9 Past Reflections and saved response

Observed elements:

- Search field.
- Card grid with date, title, summary, and card menu.
- Saved conversation titled “What is Dharma?”
- Long generated response, daily balance, disclaimer, and composer.

What works:

- Searchable history is better than an endless chronological chat.
- A generated title and summary make retrieval easier.
- “Reflection” is more compatible with spiritual study than “chat.”

What does not work:

- A one-column text document is presented inside another card, producing excessive margins.
- No citations or source chips are visible.
- Delete/export/retention semantics are not explained at the collection level.
- The composer on a saved response can blur whether the user is continuing or starting a new inquiry.

AtmaDeepa decision: use thread history with source badges, cited verse references, last updated time, and explicit Continue/New Inquiry. Store locally by default and give the user clear delete/export controls.

### 4.10 Settings

Observed sections and controls:

- Appearance: System, Light, Dark.
- Translation selector.
- Available translations: English, Bengali, Gujarati, Hindi, Kannada, Malayalam, Marathi, Odia, Tamil, Telugu, Urdu.
- Voice Narration toggle.
- Voice choice: Male or Female.
- Data Management: Fetch All Data / download all books.
- Terms & Conditions, Privacy Policy, and support email.
- Signed-in email, Logout, and Delete Account.
- App version / store update check.

What works:

- Theme selection is obvious and visual.
- Language selection uses a compact bottom sheet.
- Offline bulk download is discoverable.
- Account deletion is present.
- Legal and support destinations are plainly grouped.

What is missing or unclear:

- Interface and reading language are not separated.
- There is no reader font-size/line-height/text-width control.
- No notification categories or quiet hours.
- No Reduce Motion or accessibility section.
- Voice labels are gender-only rather than sample, language, narrator, or recitation style.
- “On the next fetch” exposes implementation language.
- In-app and package versions disagree.

AtmaDeepa decision: separate interface language, scripture translation, transliteration visibility, and audio voice. Provide reader controls in the reader, not only in Settings. Show one canonical version string generated from build metadata.

## 5. Visual system and “morphism” analysis

### 5.1 Palette

The app uses a warm ivory canvas, white/cream surfaces, charcoal text, medium gray secondary text, and vivid saffron-orange for selection and action. Green appears for enabled settings; muted coral and teal distinguish calendar events.

This produces warmth and calm. The problem is not the palette but the amount of elevation and the lack of surface hierarchy.

### 5.2 Shape language

- Primary cards: very large rounded rectangles.
- Controls: pill-shaped fields, chips, and segmented selectors.
- Back/menu/bookmark controls: circular floating surfaces.
- Bottom navigation: large floating capsule plus separate circular AI orb.

The approach is a soft, neumorphic-adjacent material style rather than true glassmorphism. Surfaces are mostly opaque, with diffuse gray shadows and occasional low-contrast tinted fills. AtmaDeepa should adapt the softness but reduce shadow blur and reserve elevation for overlays, selected actions, and navigation.

### 5.3 Hierarchy

The strongest repeated hierarchy is:

```text
Editorial serif headline
  → neutral sans explanatory copy
    → white rounded action surface
      → orange action or selection
```

This works well when there is one focal card. It becomes visually mushy when every row becomes a shadowed card.

### 5.4 Recommended AtmaDeepa interpretation

- Warm paper canvas, opaque reading sheet, fine hairline borders.
- One low shadow token for floating navigation and bottom sheets only.
- No blur behind scripture text.
- 18–22 px main-card radius; 12–16 px compact controls.
- One terracotta primary and one antique-gold accent.
- Serif only for scripture/editorial titles; sans for controls and explanatory text.
- Cards only for meaningful grouped objects, never every paragraph.
- Content must reserve bottom inset equal to persistent controls plus safe area.

## 6. Font identification

Direct APK inspection found these bundled font files:

| Packaged file | Internal family | Likely role |
|---|---|---|
| `assets/fonts/NotoSans-Regular.ttf` | Noto Sans | Primary UI/body sans |
| `assets/fonts/NotoSans-Bold.ttf` | Noto Sans | UI headings and emphasis |
| `assets/fonts/ChanakyaUni*.otf/.ttf` | ChanakyaUni | Scripture/editorial serif and Indic text styles |
| `res/font/optimistic_vf.ttf` | Optimistic VF App | Bundled dependency/SDK resource; deliberate use is not proven |
| `res/font/roboto_medium_numbers.ttf` | Roboto Medium | Numeric/system dependency; deliberate brand use is not proven |

The ChanakyaUni package contains regular, italic, bold, and bold-italic variants. The rendered UI visibly uses a high-contrast serif for hero/scripture titles and a neutral sans for controls/body copy, consistent with ChanakyaUni plus Noto Sans. Optimistic VF and Roboto Medium appear under Android resources and should not be treated as confirmed design-system choices without source-level evidence.

AtmaDeepa should not copy this font stack. Its existing Noto Sans, Noto Sans Devanagari, and Noto Serif Devanagari family is clearer across Android and iOS. A short editorial serif such as Martel can remain optional, but no screen should mix more than two type families.

## 7. AI credit system — observed behavior

Verified:

- The VedaVaani landing and saved-response screen display `30 credits left today`.
- The wording implies a daily refill rather than a purchased lifetime balance.
- The balance is visible before the user sends a question.
- Tapping the balance produced no explanatory sheet or route.
- Existing conversations are stored as Past Reflections.
- A persistent AI-error disclaimer is shown.
- No subscription or credit-purchase control was found in Settings or the inspected AI surfaces.

Not verified because no credit was consumed:

- Whether every question costs exactly one credit.
- Whether follow-ups have a different cost.
- Whether failed, cancelled, moderated, or cached responses consume credits.
- The exact reset time/time zone.
- The zero-credit screen.
- Carry-over, paid refill, subscription, or refund behavior.
- Whether limits are enforced on-device or server-side.

The visible implementation is good at communicating scarcity but poor at explaining the contract. AtmaDeepa should implement the budget transparently and transactionally.

## 8. Proper AtmaDeepa V1 Inquiry Credit design

### 8.1 Product rules

Use the term **Inquiry credits**, not coins, gems, energy, blessings, or karma.

Recommended V1 allowance:

- Signed-in or Firebase-anonymous user: 12 complimentary credits per server day.
- Brief explanation: 1 credit.
- Guided explanation/application: 2 credits.
- Scholarly comparison across texts/commentaries: 3 credits.
- Opening a cited source, reading history, retrying a failed request, and local follow-up drafting: 0 credits.
- No carry-over and no streak/reward multiplier.
- Reading, published commentary, dictionary, notes, Practice, and Satsanga never consume AI credits.

Twelve is a starting budget, not a sacred product number. It should be controlled by Remote Config and adjusted from measured model cost, answer quality, and abuse—not copied from another app’s 30-credit display.

### 8.2 Required UI contract

Before send:

```text
Guided inquiry · 2 credits
12 remaining · resets at 5:45 AM tomorrow
```

After a successful answer:

```text
2 credits used · 10 remaining
```

At zero:

```text
Today’s complimentary inquiries are complete.
Your 12 credits renew at 5:45 AM. Scripture, commentary,
notes, practice, and community remain fully available.
```

The balance pill must open a sheet explaining:

- Current balance.
- Exact reset timestamp in the user’s local time.
- Costs by response depth.
- What never costs credits.
- Failed-request/refund rule.
- Data and AI disclaimer.

The send button must never deduct a credit merely for tapping. It should reserve credits on the server, generate the answer, and commit usage only when a usable answer is persisted.

### 8.3 Server-side transaction model

Do not store an editable `creditsRemaining` field that the client can write. Use a server-owned daily quota document plus an immutable ledger.

```text
ai_quotas/{uid_yyyyMMdd}
  userId
  periodKey              # server-defined date bucket
  allowance
  consumed
  reserved
  resetAt
  updatedAt

users/{uid}/ai_inquiries/{inquiryId}
  sourceScope[]
  intent                 # explain/compare/apply/free
  depth                  # brief/guided/scholarly
  estimatedCost
  chargedCost
  status                 # reserved/running/succeeded/failed/refunded/blocked
  idempotencyKey
  questionCiphertext?    # only if cloud history is enabled
  responseCiphertext?
  citationRefs[]
  modelClass              # server/internal; not needed in primary UI
  promptTokens?
  completionTokens?
  createdAt
  completedAt?

ai_credit_ledger/{ledgerId}
  userId
  inquiryId
  periodKey
  delta                  # negative charge, positive refund/admin grant
  reason
  idempotencyKey
  createdAt
```

Recommended request flow:

```text
Client requests quote
  → server authenticates + verifies App Check
  → server validates source scope and intent
  → transaction reserves estimated credits
  → generation runs with timeout and safety checks
  → citations are validated against published release
  → success commits charge and inquiry
  → failure releases reservation and writes refund event
  → client receives signed balance/reset/cost result
```

Properties required for correctness:

- All timestamps and period keys come from the server.
- Reservation and consumption update in Firestore transactions.
- A client-generated idempotency key prevents double charging on retry.
- The final response contains the charged amount and new balance.
- Model/provider failure, timeout, empty output, or citation-validation failure costs zero.
- Moderated/blocked prompts cost zero unless meaningful safe guidance is returned.
- Clients cannot grant, refund, or alter quota fields.
- Ledger entries are append-only and retained long enough for support/audit.

### 8.4 Cost and abuse controls

- Firebase App Check plus authenticated anonymous/user identity.
- Per-user, per-device-install, and coarse network rate limits.
- Maximum prompt length and bounded conversation context.
- Retrieve only from approved Vedanta corpus releases.
- Cache identical common source questions where privacy permits.
- Limit output by response depth.
- Daily account budget plus a global project kill switch/budget cap.
- Alerting for unusual success rate, cost per answer, repeated retries, and account farms.
- Never trust device time or a locally stored balance.

### 8.5 Monetization boundary

V1 should launch with complimentary daily Inquiry credits and no pack marketplace. This validates usefulness and actual cost before introducing paid complexity.

If paid access is added later:

- Prefer a clear membership entitlement with a larger daily/monthly allowance over casino-like packs.
- Keep all scripture and published study material outside the paywall.
- Use Apple/Google platform billing for digital entitlements in their respective apps.
- Verify receipts server-side and write entitlement events to an auditable ledger.
- Define restoration, refund, expiration, and family/account behavior before sale.

## 9. Adopt, adapt, and avoid for AtmaDeepa V1

### Adopt

- Daily Verse as the source of a finite Daily Sadhana.
- Exact Continue Reading chapter/verse and timestamp.
- List/grid library preference.
- Chapter verse counts and estimated duration.
- Translation previews in verse lists.
- Source → IAST → translation → study-layer reader ordering.
- Private verse notes, bookmark, share, audio, and adjacent verse navigation.
- Theme selector, explicit account deletion, and offline data controls.
- Searchable Inquiry history.
- Visible AI allowance and persistent generated-guidance disclaimer.

### Adapt

- VedaVaani becomes contextual Inquiry/Acharya guidance, not a dominant Home composer.
- Daily Verse becomes a reviewed 3–8 minute sadhana sequence.
- Book categories become a strict Vedanta taxonomy.
- Calendar becomes optional Practice Rhythm after V1, not a general festival calendar.
- Large cards become compact editorial sections with borders and minimal elevation.
- AI credits become a documented allowance with pre-send costs and server ledger.
- Past Reflections gain citation badges, source scope, retention controls, and local-first history.

### Avoid

- Broad “Vedic” content that dilutes the Vedanta boundary.
- Generic or mismatched generated covers.
- AI as a fifth tab/orb competing with core navigation.
- Top-level tab pages that also show back arrows.
- Heavy diffuse shadows on every card.
- Persistent controls that overlap content.
- General Hindu festival calendar in V1.
- “No data found” and other implementation-centric copy.
- Invisible credit rules or client-side quota enforcement.
- AI answers without exact source citations.

## 10. Revised AtmaDeepa V1 impact

Geeta Vedanta reinforces the existing four-tab decision:

```text
Today | Scriptures | Practice | Satsanga
```

It does not justify adding Bookmarks, Calendar, or AI as top-level destinations. Instead:

- Saved appears inside Scriptures.
- Practice history/calendar appears inside Practice.
- Inquiry opens from verse, concept, Daily Sadhana, and a small history entry in Profile/Scriptures.
- The Today page contains Daily Sadhana and Continue Reading, not a generic AI prompt.

The most valuable new V1 details are:

1. Exact reading timestamps and chapter-duration estimates.
2. Compact translation previews in the verse list.
3. Searchable Inquiry history.
4. Transparent Inquiry credits with server reservation/refund semantics.
5. Safe-area-aware navigation and reader controls as explicit acceptance criteria.

## 11. Final assessment

Geeta Vedanta is strongest when it behaves like a small, warm scripture reader. Its Daily Verse, continuity, chapter metadata, translation previews, private notes, and contextual inquiry are directly relevant to AtmaDeepa. It is weakest when AI dominates Home, broad Vedic content weakens the product boundary, provenance disappears, and large soft surfaces collide with persistent navigation.

AtmaDeepa should combine Geeta Vedanta’s compact continuity with Vedapath’s guided practice and community patterns, while preserving AtmaDeepa’s stricter Vedanta canon, source provenance, offline releases, localization discipline, and authoritative reader. The resulting product should feel like a carefully edited Vedanta companion that happens to contain AI—not an AI app decorated with scripture.
