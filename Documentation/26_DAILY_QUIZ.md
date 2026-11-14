# Daily Vedanta quiz

Implemented 3 November 2026.

Home has one compact entry immediately after today's shloka. The same component
appears between the daily gift and Sankalpa in **Dipa Offerings → Rewards**.
Opening it starts the quiz directly: one question, four large options, no dock,
introductory screen or timer. Shared action gradients, Mulish/Google Sans,
ivory/dark surfaces and elastic scrolling follow the mobile app's design.

## Daily behavior

- Three unique questions each local calendar day, from a pool of exactly 200.
- A seeded shuffled deck distributes the entire pool before repeating. The
  date selects three consecutive entries; option positions are shuffled too.
  Reopening the page cannot reroll either questions or options.
- The first selection is final. The selected wrong option gets a cross; the
  correct option gets a check. Feedback never relies on color alone.
- Every selection reveals an original short explanation and a clickable
  scripture/passage reference. The viewport moves gently to feedback, with
  reduced-motion support. The next question requires an explicit tap.
- Wrong answers offer **Ask AI why**. This opens the existing Acharya page with
  four fields prefilled: question, selected answer with right/wrong status,
  correct answer and scripture reference. No explanation, external URL, retrieved
  passages or chat history is attached to the quiz AI request. The seeker sends it using the ordinary AI flow and its existing
  authentication, provider configuration, credit costs and retry behavior.
  Opening the follow-up itself sends no request and spends no Dipas.
- The result shows 0/3 through 3/3 and an expandable review of all three answers.
  A perfect first-attempt score awards **15 Dipas once per day**. Lower scores
  receive no quiz reward. The reward joins existing wallet activity and triggers
  the shared Dipa reward overlay above the result, using the check-in animation.
  It disappears after 2.6 seconds or a tap; reopening a saved result never replays it.
- Signed-out seekers can practice offline. Their entry and result say
  **Practice**. Rewards use the existing signed-in wallet contract; practice
  does not mint guest credits or transfer answers into another account.
- Answers, option order, current question, result state and reward receipt
  persist together inside `dipaData.dailyQuiz` / local `dipti.dailyQuiz`, using
  the existing per-account preference and backup flow. Explicit answer/next
  actions flush preferences. A late cloud read cannot overwrite intervening
  local wallet changes or another account's wallet.
- Midnight/resume invalidates an open previous-day attempt and offers today's
  quiz. Home/Rewards labels refresh at midnight and on resume. Old receipts
  survive ordinary date changes, so revisiting a completed day does not re-award.

The wallet remains the application's existing client-managed wallet. Daily
selection uses device-local dates. This implementation does not introduce a
server-authoritative quiz claim endpoint or independently reconcile simultaneous
offline claims from multiple devices. Strong anti-tamper guarantees require that
separate wallet migration; no backend rules or production data were deployed here.

## Question content and references

The pool is original study material in English, Hindi and Nepali. Question,
options, explanation, review and AI follow-up all follow `uiLanguage`. An English
interface therefore shows English questions even when `readingLanguage` is Nepali.
The Reader still honors its separate reading-language preference. All 200 Nepali
rows were rewritten as complete questions, choices and short explanations. Sanskrit terminology and source
addresses retain their meaning. Quiz paraphrases are never presented as canonical
Sanskrit or as a retrieved traditional commentary. Quiz follow-up uses one short system instruction and the four supplied fields,
with a 600-token output limit instead of the ordinary retrieval-based chat context.

| Scripture group | Questions |
| --- | ---: |
| Bhagavad Gita | 40 |
| Twelve Upanishads | 92 |
| Brahma Sutras | 8 |
| Vivekachudamani | 10 |
| Tattvabodha | 8 |
| Atmabodha | 8 |
| Aparokshanubhuti | 6 |
| Drik Drishya Viveka | 8 |
| Nirvana Shatkam | 6 |
| Bhaja Govindam | 6 |
| Ashtavakra Gita | 5 |
| Avadhuta Gita | 3 |
| **Total** | **200** |

All 23 scriptures in the application are represented. The focus is the Self,
discernment, ethical preparation, karma yoga, devotion, witnessing, the three
states, sheaths, meditation and liberation. Distinctive Advaita formulations are
framed as such rather than attributed indiscriminately to every Vedanta school.

Every visible reference opens the exact passage inside the existing Reader. There
is no external URL launch. `assets/content/quiz_references.json` maps all 200
question IDs to 196 unique passages from the app's existing corpus, including
source text and existing translations for offline gaps in older fixtures.
`scripts/build_quiz_references.py` checks source text against the pinned Sanskrit
inventory for the canonical address before packaging it. It performs no database
writes, downloads or content publication.

`QuizReferences.resolve` validates the question/address pair, then matches actual
Sanskrit before reusing a legacy Reader ID. Otherwise the bundled source passage
is merged into the local catalog and opened through the ordinary Reader route.
This handles flattened Katha/Mundaka chapters, Aitareya's khanda offsets,
Chandogya's three-part addresses, Brahma Sutra's 555-sutra numbering and named
Tattvabodha prose sections. It does not guess a passage from the address alone.
Returning from the Reader preserves the attempt and result review.

`QuizBank.sources` retains editorial comparison URLs only; neither reference
navigation nor AI sends or opens them. The exported question review records the
internal passage ID for each question. Quiz paraphrases do not replace canonical
Sanskrit text or its editorial provenance.

Keep the `vedanta_001`–`vedanta_200` row order stable: persisted attempts refer
to these IDs. Edit a row in place and keep all three language rows aligned.
Add a migration before changing identity, answer indexing or the pool's size.

## Verification

`flutter test --no-pub test/daily_quiz_test.dart` covers the full bank, all three
languages, all 23 scripture IDs, distinct options, deterministic daily coverage,
shuffled answer positions, locking, restoration, detached snapshots, malformed
data, midnight rollover, rewards, account isolation, Home/Rewards placement,
AI context, full-screen routing and 320dp layouts at 180% text size in both themes.

`integration_test/daily_quiz_review_test.dart` exercises Home → quiz → wrong
answer → Acharya → back → completion, Dipa Rewards, a perfect rewarded run,
reopening, and English/Hindi/Nepali appearances on Android. It uses disposable
in-memory identity and wallet state, never real account credits.

Execution results and screenshots are recorded under `atmadeepa/artifacts/`.

### Revision checks, 3 November 2026

- Quiz, bundled-font rendering and existing Acharya regression suites: **53 passed**.
- Static analysis: **no issues found**. Required formatting made no changes.
- All 200 canonical reference mappings passed source-text validation.
- Regression coverage now deliberately sets UI and reading languages differently,
  opens references from feedback and result review, returns to the same saved
  attempt, and inspects the actual mocked provider request for minimal context.
- Updated previews: `artifacts/quiz_revision_preview/`, including English UI with
  Nepali reading language and Nepali UI with English reading language.
- Full app suite: **300 passed, 6 skipped, 6 failed**. The failures concern existing
  glass text, dock geometry, shared scrolling and Reader study controls, outside
  this quiz revision. Log: `artifacts/daily_quiz_revision_full_test.log`.
- Updated APK installed successfully on the connected Vivo. The normal app was
  launched, Home → Daily quiz opened, and the English question plus all four
  English options verified from the native UI hierarchy and screenshot:
  `artifacts/quiz_revision_native_english.png`. No real-account answers were
  submitted during this check. Full native reference/AI interaction was covered
  by widget regression tests rather than submitting a daily answer on that account.
- Live provider responses are not claimed; transport was verified with a mock.

The updated normal-app debug APK is `artifacts/AtmaDeepa-DailyQuiz-v2-debug.apk`,
with its SHA-256 alongside it. Build/install results are recorded in the revision
artifact logs.
