# AtmaDeepa Version 1 — combined product, UI/UX, and database plan

Date: 24 October 2026  
Status: proposed Version 1 product contract  
Scope: Vedanta philosophical scriptures only

**24 October UI override:** the user subsequently requested Mulish for rounded,
smooth English UI and Noto Serif Devanagari for Devanagari body/UI text, plus
research-based components and a connected logo launch sequence. This supersedes
the Noto Sans-only typography guidance below. See
[the typography/launch implementation record](22_RESEARCH_LED_UI_IMPLEMENTATION.md).
The subsequent full-app translucent dark glass request is implemented in
[the latest redesign record](23_DARK_GLASS_APP_REDESIGN.md), superseding earlier
opaque-card, light-default and four-tab visual recommendations.

## 1. Product decision

AtmaDeepa Version 1 will be a focused Vedanta study and sadhana application. It will not be a general Hindu content app, astrology app, mythology entertainment feed, social network, or generic AI assistant.

Its four purposes are:

1. Read authoritative Vedanta scriptures.
2. Understand verses through language, word study, concepts, and trusted commentary.
3. Turn study into a short daily contemplative practice.
4. Discuss scripture respectfully in a moderated Vedanta satsanga.

The product should feel calm, authored, and scholarly but never academic or intimidating. AI is supporting infrastructure, not the app’s personality.

## 2. What we take from each product

### From Melooha — presentation quality, not astrology features

Use:

- A polished, emotionally warm opening experience.
- Strong hierarchy with one primary action per screen.
- Controlled layering, depth, and occasional translucent surfaces.
- High-quality micro-interactions and tactile state changes.
- Personal continuity: greeting, resume state, and relevant next action.
- Deliberate typography roles rather than one font treatment everywhere.

Do not use:

- Astrology, horoscope, birth-chart, prediction, remedies, or zodiac features.
- Heavy glassmorphism across reading surfaces.
- Decorative motion that delays access.
- A visually impressive but information-dense dashboard.
- Personalization that pretends to know the seeker without real data.

Melooha’s verified packaged typography—Mulish, Bitter, Oooh Baby, and Devanagari Sangam MN—and its liquid-glass shaders explain part of its visual character. AtmaDeepa should learn from the role separation, not copy the font stack or effects.

### From Vedapath — flows that serve spiritual practice

Use:

- Today-focused entry instead of catalogue-first entry.
- Continue Reading and personal library.
- Scripture → book detail → reader hierarchy.
- A guided mantra/contemplation journey with preparation and a clear end.
- Source-linked short discovery cards that open the real verse.
- Threaded discussion attached to a scripture, verse, or concept.
- Granular notifications and quiet hours, when daily content is ready.

Adapt carefully:

- Daily content becomes one coherent Vedanta sadhana, not quiz + video + story + reel overload.
- Emotional discovery becomes a simple static “What is present?” practice entry later, not an animated rasa wheel in V1.
- Practice history becomes compassionate rhythm, not streak pressure.

Do not use:

- Mudras, coins, streak shields, or pay-per-verse interactions.
- General mythology comics and micro-dramas.
- Infinite reels.
- Model names or AI costs in the main experience.
- Auto-rotating selection controls.
- Multiple unrelated illustration styles.

### From Geeta Vedanta — compact reading continuity and transparent AI budgeting

Use:

- Daily Verse as the source for a finite Daily Sadhana.
- Continue Reading with exact chapter, verse, and last-read time.
- List/grid library preference.
- Chapter verse counts and estimated reading duration.
- Translation previews in verse lists.
- Private verse notes, audio, bookmark, share, and adjacent-verse navigation.
- Searchable Inquiry history.
- A visible daily AI allowance.

Adapt carefully:

- Its AI-first Home becomes source-first Today; Inquiry remains contextual.
- Its broad Vedic catalogue becomes the strict AtmaDeepa Vedanta taxonomy.
- Its unexplained “credits left today” pill becomes a documented Inquiry allowance with pre-send cost, reset time, and server-side refunds.
- Its general festival calendar becomes a later Practice Rhythm feature, not a V1 tab.
- Its soft elevated surfaces become a lower-shadow editorial system with guaranteed bottom safe-area insets.

Do not use:

- AI as a fifth top-level orb/tab.
- Generic generated spiritual answers without retrievable citations.
- Client-controlled credit balances or invisible charging rules.
- A general Hindu observance calendar in V1.
- Broad lila/devotional catalogue content outside philosophical Vedanta.
- Large diffuse shadows, stock empty states, or persistent controls that cover content.

### Keep AtmaDeepa’s existing strengths

- Sanskrit source always in Devanagari.
- Separate interface and reading languages.
- IAST as an optional independent layer.
- Meaning, anvaya, word study, commentary, and contemplation.
- Vedanta dictionary and concepts.
- Offline-first verified scripture releases.
- Bookmarks, reading position, notes, and contextual inquiry.
- Published content kept separate from generated AI guidance.
- Existing Firebase editorial release and audit model.

## 3. Version 1 navigation

Use four stable top-level destinations:

1. **Today** — resume and today’s short Vedanta sadhana.
2. **Scriptures** — library, search, saved content, book details, and reading.
3. **Practice** — guided contemplation, chanting, silence, and history.
4. **Satsanga** — moderated Vedanta discussions.

AI Acharya is contextual rather than a primary tab. It appears as “Inquire” from a verse, scripture, concept, or Today card. Vocabulary appears inside the reader and Scriptures area. Profile and Settings open from the avatar.

Why this is the correct hierarchy:

- All four tabs represent durable user goals.
- AI does not define the product.
- The app remains unmistakably Vedanta-focused.
- Community has a clear home without displacing scripture.
- Four tabs work cleanly on iPhone; the same items can become an iPad sidebar.

## 4. Version 1 feature contract

### A. Startup and account

Essential:

- Brief branded splash.
- Language selection: English, Hindi, Nepali.
- Two concise onboarding pages: Study deeply; Practice daily.
- Continue as guest.
- Optional sign-in for sync and community participation.
- Community posting requires a verified account and accepted guidelines.

Not in V1:

- Long personality quiz.
- Horoscope-style personalization.
- Mandatory account before reading.

### B. Today

The page contains at most four blocks:

1. **Continue** — current scripture and exact verse.
2. **Today’s Sadhana** — one editorially selected verse and a 3–8 minute sequence.
3. **Saved for contemplation** — one user-selected passage, when available.
4. **Satsanga highlight** — one high-quality source-linked discussion.

Today’s Sadhana sequence:

```text
Read → Listen/Chant → Understand → Sit quietly → Optional note
```

Every daily selection must be an existing reviewed verse. No AI-generated “verse of the day.” AI may help produce a draft explanation for editorial review, but only reviewed published content reaches this surface.

### C. Scriptures

Essential:

- Vedanta-only categories:
  - Upanishads
  - Bhagavad Gita
  - Brahma Sutras
  - Prakarana Granthas
- Search by scripture, reference, Sanskrit/IAST word, translation term, and concept.
- Continue Reading.
- My Library: bookmarked scriptures and saved verses.
- Scripture detail with overview, lineage/edition, translator/commentator, verse and chapter count, offline status, and Start/Continue.
- Reader with source, IAST, translation, anvaya, word study, commentary, contemplation, bookmark, note, share, audio, and Inquire.
- Focused verse mode remains primary; optional continuous reading may follow after V1 stability.

### D. Practice

V1 contains one reusable guided journey, not many unrelated wellness tools.

Practice types:

- Verse contemplation.
- Mantra/mahavakya chanting where source and pronunciation have been reviewed.
- Silent nididhyasana.

Journey:

1. Arrive — posture, duration, intention.
2. Settle — optional 30–60 second breathing guide.
3. Listen/Read — source verse and accurate audio if available.
4. Practice — count or timed silence.
5. Reflect — one reviewed contemplation question.
6. Complete — private note and gentle practice history update.

No streak break, penalty, coin, shield, or public practice score.

### E. Contextual AI Acharya

Essential:

- Entry from a verse, scripture, concept, or Today’s Sadhana.
- Intent choices: Explain, Compare, Apply, Ask freely.
- Visible source scope.
- Response depth: Brief, Guided, Scholarly.
- Related verse links.
- Clear “generated guidance” label.
- Published commentary visually separate from generated text.
- Reading language controls the answer language.
- Visible Inquiry credit cost before send, remaining balance, and exact local reset time.
- Searchable Inquiry history with source badges and clear-delete controls.
- Failed, timed-out, blocked, or citation-invalid requests consume no credits.

Provider, API key, and model remain in Advanced Settings. They are never the first thing a normal user sees.

V1 credit policy:

- Begin with 12 complimentary credits per server day, adjustable through Remote Config.
- Brief costs 1, Guided costs 2, and Scholarly/Compare costs 3.
- Reading, published commentary, notes, Practice, and Satsanga never cost credits.
- No carry-over, streak multiplier, coin animation, or paid credit packs in V1.
- Quota is reserved and committed only by a trusted server transaction; usable-answer failure releases the reservation.

### F. Satsanga community

Community stays in V1, but it is deliberately narrow.

Allowed discussion types:

- Question on a verse or passage.
- Reflection on a Vedanta concept.
- Study-group discussion attached to a scripture/chapter.
- Practice reflection attached to a published practice.

Essential pages:

- Satsanga feed with Following/Recent/Unanswered filters.
- Topic page scoped to a scripture, verse, concept, or practice.
- Thread detail with replies.
- Create thread.
- Report, block, mute, and delete own contribution.
- Moderator review queue in the admin portal.

V1 safety/product constraints:

- Guests can read; authenticated users can post.
- No direct messages.
- No image, audio, or video uploads.
- No follower counts or popularity leaderboard.
- No anonymous posting.
- No discussion of astrology, predictions, miracle claims, political campaigning, sectarian attacks, or medical/legal advice presented as Vedanta.
- Scripture quotations should attach a structured source reference when possible.
- New or flagged accounts can enter a pending moderation state.
- Rate limits, report reasons, moderator notes, and audit logs are mandatory.

Simple reactions may be limited to “Helpful” and “Contemplative.” Avoid competitive upvote/downvote mechanics in V1.

### G. Profile, settings, and accessibility

Essential:

- Profile name and curated avatar/emblem.
- Reading and interface language separately.
- Light, dark, and system theme.
- Reader typography and layout.
- Notification categories and quiet hours.
- Privacy, data export request, account deletion, blocked users.
- Reduce Motion and platform accessibility settings honored automatically.
- VoiceOver/TalkBack semantics and 200% text-scale support.

Home-screen widgets, alternate festival icons, mood discovery, quizzes, and illustrated teaching series are post-V1 candidates.

## 5. Pages required for Version 1

```text
Startup
├── Splash
├── Language
├── Onboarding (2 pages)
└── Guest / Sign in

Today
├── Today overview
├── Daily Sadhana
└── Sadhana completion / private note

Scriptures
├── Library
├── Search/results
├── Scripture detail
├── Reader
├── Word detail
├── Concept detail
└── Saved / notes

Practice
├── Practice library
├── Practice introduction
├── Active practice
└── Practice history

Satsanga
├── Feed
├── Scoped topic
├── Thread
├── Composer
└── Report/block flow

Inquiry
├── Contextual Acharya
└── Conversation history

Account
├── Profile
├── Settings
├── Privacy/account
└── Notification preferences
```

This is the complete V1 surface. New ideas must replace or improve one of these flows, not append another home card.

## 6. Expert UI direction

### Design principle

Quiet confidence. The interface should feel like a carefully edited contemporary book with subtle sacred warmth—not a temple-themed game and not an AI-generated mood board.

### Visual rules

- One warm canvas, one opaque reading surface, one terracotta primary, one restrained antique-gold accent.
- Use the existing Noto Sans, Noto Sans Devanagari, and Noto Serif Devanagari families.
- Martel may be used sparingly for short editorial titles; never for dense UI.
- Maximum two font families on one screen.
- Eight-point spacing grid.
- 18–22 px radius for primary cards; 12–16 px for compact controls.
- Fine 1 px borders; very low elevation.
- One primary CTA per screen.
- Use gradients only for a practice start/completion moment or subtle hero wash.
- Use translucency only for compact navigation/tool surfaces. Reading surfaces remain opaque.
- Use original line art, manuscript-inspired texture, or a coherent commissioned illustration family.
- No random generated deity portraits, mismatched art styles, excessive glows, or decorative Sanskrit used without meaning.
- Every screen must have a natural visual resting point.

### Component behavior

- Tabs preserve their navigation stack and scroll position.
- Cards are used only for grouped meaning or an actionable object, not every line.
- Bottom sheets handle short choices; full pages handle reading and composition.
- Loading uses skeletons or a small adaptive indicator, not full-screen animation.
- Motion lasts about 180–280 ms and communicates hierarchy or completion.
- Reduced Motion replaces movement with fades and state changes.
- Haptics are limited to selection, bookmark, practice start, and practice completion.

### iOS treatment

- Cupertino-style tab bar, push transitions, edge-swipe back, sheets, switches, pickers, and alerts.
- SF Symbols for platform chrome; AtmaDeepa symbols for branded concepts.
- Respect safe areas, Dynamic Island, keyboard, landscape, iPad resize, and status-bar tap-to-top.
- System San Francisco may be used for iOS chrome; branded/editorial scripture typography remains bundled.
- Validate on real iPhone and iPad through Xcode before release.

## 7. Database architecture

Keep Firebase Authentication + Firestore + Cloud Storage. Preserve the existing private drafts → reviewed immutable release → verified offline cache architecture. Extend it rather than replacing it.

```mermaid
flowchart TB
  Portal[Admin + moderation portal]
  API[Trusted API / Cloud Functions]
  Drafts[Private editorial drafts]
  Releases[Immutable published releases]
  Mobile[Flutter app + offline cache]
  Private[Owner-scoped private data]
  Community[Moderated community data]
  Media[Cloud Storage: audio and approved art]

  Portal --> API
  API --> Drafts
  Drafts --> Releases
  Releases --> Mobile
  Media --> Mobile
  Mobile --> Private
  Mobile --> API
  API --> Community
```

### 7.1 Published Vedanta content

Retain:

- `scriptures`
- `chapters`
- `verses`
- `dictionary`
- `concepts`
- `faqs`
- `canon`

Add to the immutable content release:

#### `editions/{editionId}`

- `scriptureId`
- `title`
- `publisher`
- `publicationYear`
- `languages[]`
- `translatorIds[]`
- `commentatorIds[]`
- `sourceUrl`
- `licenseType`
- `rightsStatus`
- `editorialStatus`

#### `contributors/{contributorId}`

- `displayName`
- `role`
- `bio`
- `lineageOrInstitution`
- `website`
- `sortOrder`

#### `practice_guides/{practiceId}`

- `title`
- `type`: `verse_contemplation | chanting | nididhyasana`
- `verseIds[]`
- `durationSeconds`
- `localeContent`
- `steps[]`
- `audioTrackIds[]`
- `sourceNotes`
- `reviewStatus`
- `sortOrder`

Each step contains a typed instruction, duration/count bounds, skippable flag, and optional audio reference. Do not store executable scripts.

#### `daily_guides/{yyyy-MM-dd}`

- `date`
- `verseId`
- `practiceId`
- `editorialTitle`
- `shortReflection`
- `localeContent`
- `discussionThreadId` optional
- `status`

#### `audio_tracks/{audioTrackId}`

- `verseId` or `practiceId`
- `kind`: `sanskrit_recitation | guided_practice`
- `locale`
- `narratorId`
- `storagePath`
- `durationMs`
- `sha256`
- `rightsStatus`
- `license`
- `reviewStatus`

Cloud Storage holds the binary audio/art; Firestore holds metadata, rights, checksum, and linkage. The app never trusts an arbitrary remote URL without published metadata.

### 7.2 Verse and translation additions

Add or normalize:

- `editionId` on scripture/verse study layers.
- `translation.sourceEditionId` per locale.
- `translation.translatorIds[]`.
- `translation.reviewedBy`, `reviewedAt`, and `reviewStatus` server metadata.
- `commentaryType`: `published | editorial | generated` in the rendering model. Only published/editorial data enters content releases.
- `audioTrackIds[]` instead of one untyped audio URL when multiple recordings exist.

### 7.3 Private user data

Keep the existing bounded sync document for bookmarks, positions, and settings:

```text
users/{uid}/userData/sync
```

Add owner-only subcollections where an unbounded list is natural:

```text
users/{uid}/notes/{noteId}
  verseId, text, createdAt, updatedAt, deletedAt?

users/{uid}/practiceSessions/{sessionId}
  practiceId, startedAt, completedAt?, durationSeconds,
  completedStepIds[], privateReflectionNoteId?

users/{uid}/communityState/preferences
  mutedThreadIds[], blockedUserIds[], acceptedGuidelinesVersion
```

Notes remain private. They must never be copied into a community post without an explicit user action.

### 7.4 Public profile

```text
public_profiles/{uid}
  displayName
  avatarKey
  roleBadge?          # only server-assigned moderator/editor badges
  joinedAt
  status              # active/restricted/suspended
```

Never expose email, provider IDs, birth data, AI keys, private reading history, bookmarks, or practice history.

### 7.5 Satsanga collections

```text
satsanga_threads/{threadId}
  authorId
  type                 # question/reflection/study/practice
  scopeType            # verse/scripture/chapter/concept/practice
  scopeId
  title
  body
  language             # en/hi/ne
  sourceRefs[]
  status               # pending/visible/hidden/locked/deleted
  helpfulCount
  contemplativeCount
  replyCount
  lastActivityAt
  createdAt
  updatedAt

satsanga_threads/{threadId}/replies/{replyId}
  authorId
  parentReplyId?
  body
  sourceRefs[]
  status
  helpfulCount
  contemplativeCount
  createdAt
  updatedAt

satsanga_threads/{threadId}/reactions/{uid_type}
  userId
  targetType           # thread/reply
  targetId
  reaction             # helpful/contemplative
  createdAt

moderation_reports/{reportId}
  reporterId
  targetType
  targetId
  reason
  details?
  status               # open/reviewing/actioned/dismissed
  assignedTo?
  resolution?
  createdAt
  resolvedAt?

moderation_actions/{actionId}
  moderatorId
  targetType
  targetId
  action
  reason
  previousStatus
  newStatus
  createdAt
```

Client writes should go through a trusted API/Cloud Function, not unrestricted direct Firestore writes. The server must validate scope IDs against the published release, sanitize length/structure, enforce rate limits, assign timestamps/status, update counts transactionally, and create moderation audit events.

Public clients may read only visible threads/replies and minimal public profiles. Moderators use role-protected portal/API routes. Firestore composite indexes should cover `status + lastActivityAt`, `scopeType + scopeId + status + lastActivityAt`, `authorId + status + createdAt`, and moderation `status + createdAt`.

### 7.6 AI conversation data

V1 should keep ordinary AI conversation history local by default. If cloud sync is added:

- Store it owner-only.
- Encrypt sensitive local content where practical.
- Never place provider API keys in Firestore.
- Keep source verse IDs and generated output labels.
- Provide clear-delete and retention controls.

No generated response enters `verses`, `translations`, or `commentary` automatically. Promotion to published content requires an editor, review status, attribution, and a normal release.

### 7.7 AI quota and credit ledger

The client must never write its own balance. Use a server-owned daily quota plus an append-only ledger:

```text
ai_quotas/{uid_yyyyMMdd}
  userId, periodKey, allowance, consumed, reserved, resetAt, updatedAt

users/{uid}/ai_inquiries/{inquiryId}
  sourceScope[], intent, depth, estimatedCost, chargedCost,
  status, idempotencyKey, citationRefs[], createdAt, completedAt?

ai_credit_ledger/{ledgerId}
  userId, inquiryId, periodKey, delta, reason, idempotencyKey, createdAt
```

The trusted request path must:

1. Authenticate the user and verify App Check.
2. Quote a deterministic cost from intent/depth.
3. Reserve credits in a Firestore transaction using an idempotency key.
4. Generate within bounded context and validate citations against the published release.
5. Commit the charge only after a usable response is persisted.
6. Release/refund the reservation on provider failure, timeout, empty output, moderation block, or citation-validation failure.

All dates, reset timestamps, balances, grants, and refunds come from the server. Firestore rules deny direct client mutation of quota and ledger collections.

## 8. Backend and admin portal work required

1. Upgrade the content schema version and release builder for editions, contributors, practices, daily guides, and audio metadata.
2. Add admin forms and review states for those collections.
3. Add provenance and rights validation; block publication when required source/rights data is missing.
4. Add a moderator role and moderation queue.
5. Add trusted thread/reply/reaction/report endpoints with App Check, authentication, rate limits, length limits, and audit logging.
6. Add Firestore rules and emulator tests for community read boundaries, owner data, blocking, moderator roles, and denied direct counter/status mutation.
7. Add account deletion workflow covering private data, public profile anonymization, and authored community content policy.
8. Extend offline mobile models/migrations for practices, daily guides, editions, contributors, and audio metadata.
9. Keep scripture release download separate from live community queries. Community failure must never prevent offline reading.

## 9. V1 delivery phases

### Phase 0 — lock the product and visual language

- Approve this feature contract and navigation.
- Produce low-fidelity flows for all V1 pages.
- Produce one high-fidelity Today, Library, Reader, Practice, and Satsanga screen in light and dark mode.
- Define the art direction, icon family, type scale, spacing, radii, and motion tokens.
- Test the five screens at 200% text and iPhone SE/iPhone Pro Max/iPad widths before coding the redesign.

Exit gate: the five screens look like one authored product and contain no extra V1 feature.

### Phase 1 — scripture core and adaptive shell

- Implement the four-tab adaptive shell.
- Recompose Today and Scriptures using existing routes and content.
- Preserve and refine the current reader, dictionary, concepts, saved items, and search.
- Add provenance UI and required database fields.
- Verify Android and iOS navigation behavior.

Exit gate: guest can read offline, resume, search, save, and inspect sources without AI or community.

### Phase 2 — practice and daily editorial content

- Implement PracticeJourney.
- Add daily/practice schema, admin editing, release publication, offline cache, and audio metadata.
- Add compassionate practice history and private notes.
- Add notifications and quiet hours only after the daily pipeline is reliable.

Exit gate: a reviewed daily guide publishes through staging and completes offline on a phone.

### Phase 3 — contextual Acharya

- Reframe current AI screens around intent, source scope, and response depth.
- Hide provider/model controls in Advanced Settings.
- Verify language behavior and strict separation from published commentary.
- Add server-owned Inquiry quota, reservation/refund transactions, idempotency, App Check, and the immutable credit ledger.
- Show cost, balance, and exact reset time before send; show charged amount after success.

Exit gate: generated guidance always shows source context and cannot appear as canonical content; retries cannot double-charge and failed requests consume zero credits.

### Phase 4 — Satsanga and moderation

- Implement public profiles, threads, replies, reactions, reports, blocks, and moderation portal.
- Add rules, server validation, rate limiting, abuse tests, and account deletion behavior.
- Seed the community with editorially authored source-linked questions before opening posting.

Exit gate: moderators can review, hide, lock, restore, and audit content; abuse paths are tested.

### Phase 5 — release quality

- VoiceOver/TalkBack pass.
- 200% text-scale and localization pass.
- Reduced Motion/Transparency pass.
- Offline/poor-network pass.
- Real iPhone/iPad build and review.
- Content provenance, translation review, and rights audit.
- Firestore rules, indexes, backup/restore, budgets, alerts, and deletion/export review.

## 10. Explicitly excluded from Version 1

- Astrology, horoscope, kundli, panchang, predictions, and remedies.
- General devotional/mythology entertainment catalogue.
- Comics, micro-dramas, and user-uploaded media.
- Infinite reels or algorithmic engagement feed.
- Coins, rewards, streak shields, leaderboards, and referral economy.
- Direct messages, groups, live rooms, following graph, and public user metrics.
- Animated mood wheel.
- Multiple paid AI tiers in the primary UI.
- Paid credit packs or gamified AI currency.
- Home-screen widgets and alternate icons.
- Broad language expansion beyond reviewed English/Hindi/Nepali.
- Automatic publishing of AI-generated content.

## 11. Acceptance criteria

- Every public content page is Vedanta-related and source-linked.
- A new user can reach a scripture in two taps after onboarding.
- A returning user can resume reading or begin Sadhana in one tap from Today.
- The primary reader works completely offline.
- No primary screen displays AI model/provider names.
- Inquiry shows its cost, current allowance, and reset time before sending.
- AI quotas are server-enforced; duplicate retries do not double-charge and unusable failures consume zero credits.
- The app has four and only four top-level destinations.
- Community threads must be scoped to a verse, scripture, concept, practice, or approved Vedanta topic.
- Guests cannot write community content.
- Report/block/delete-own-content works before community launch.
- Published scripture and generated guidance cannot share the same visual/content status.
- The UI passes expert design review for hierarchy, typography, spacing, consistency, and artwork provenance.
- Core flows pass on Android and real iOS hardware, at 200% text scale and with screen readers.

## 12. Recommended first implementation slice

Build this vertical slice before any expansion:

```text
Today
  → Today’s Sadhana
    → Ishavasya verse
      → Reader layers
        → 3-minute PracticeJourney
          → Private reflection
            → Source-linked Satsanga thread
```

This slice proves the entire product promise: authentic scripture, understanding, practice, private reflection, and respectful community. It also exercises the most important database boundaries without introducing unnecessary media or gamification.
