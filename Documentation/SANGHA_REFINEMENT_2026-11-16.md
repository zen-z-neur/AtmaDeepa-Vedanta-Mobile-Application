# Sangha refinement — 16 November 2026

Sangha keeps its six Vedanta circles, scripture references, weekly contemplation,
nickname/name/photo identity, private gratitude, saved discussions, reporting,
blocking and moderation. It uses AtmaDeepa's existing typography, glass surfaces,
Home action gradient and elastic scrolling.

## Experience changes

- A quieter landing page with My Sangha and Discover. Circle search opens when
  needed and clears both the visible input and results correctly. Six circles
  do not need another row of category filters.
- One circle conversation view. Circle information is in the menu; the weekly
  prompt belongs to Weekly Contemplation. Removed the inferred “Active Seekers”
  count, repetitive room tabs, unsupported private-circle promotion and implied
  message read receipts.
- A simple plus / writing / share composer. Verse attachment and titled
  discussions share one menu. New titled contributions can be questions or
  reflections. Empty submissions are disabled.
- Reply opens the original discussion. It no longer publishes a quoted reply as
  a separate top-level post. Existing nested replies and mentions remain.
- Clear post previews with public author identity, dates, verse references,
  pinned/closed states, and comfortably sized actions. Menus are no longer
  accidentally constrained to the size of their trigger icon.
- Circle and inline reply drafts survive navigation during the current app
  session, retaining their retry IDs. Drafts clear on account changes. They are
  intentionally held in memory rather than persisted to disk.
- Write errors appear above the composer so they cannot cover the retry button.
  A failed follow-up read after a confirmed reply does not leave an already-sent
  draft available for another submission.
- Length validation preserves the full submitted writing. Unicode character
  limits follow the server rules; Hindi/Nepali are no longer unnecessarily cut
  to an equivalent UTF-8 byte allowance. Generated preview titles end on whole
  grapheme boundaries.
- Added Hindi/Nepali copy and checked translated/narrow layouts, including 200%
  text. Ordinary lists continue using the shared elastic scroll behavior.

## References

Kayleo's installed Community and circle chat screens were inspected directly on
the user's Vivo. The useful patterns were its spacious circle cards and simple
composer, adapted to AtmaDeepa's purpose and existing visual system.

[Insight Timer's public-group flow](https://help.insighttimer.com/support/solutions/articles/67000664772-what-are-public-groups-and-how-do-they-work-)
informed the distinction between discovering and joining a community.
[Firebase's string reference](https://firebase.google.com/docs/reference/rules/rules.String#size)
documents character-based string sizes; a dedicated emulator test verifies the
actual Sangha rules accept 120-character Devanagari titles, 4,000-character posts
and 2,000-character replies and reject over-limit submissions.

## Verification

- Focused Sangha tests: **19 passed**. Covers the existing community journeys,
  nested mentions, search, reply pagination, older pinned posts, failed writes,
  draft recovery, identity changes, confirmed-write/read-failure handling and
  multilingual/narrow layouts.
- Render review: **15 screenshots**, with bundled fonts, both themes, all three
  interface languages and 320dp / 200% text. Output:
  `atmadeepa/artifacts/sangha_polish/`.
- Demo Firestore Unicode allow/deny test: **passed**, using the scoped live-rule
  source against `demo-atmadeepa`. No cloud rules deployment was needed.
- Full Flutter suite: **327 passed, 6 skipped, 28 failed**. The failing tests are
  outside Sangha, including rewards, quiz, private-data persistence and Reader
  flows. Full output is `artifacts/sangha_polish/full_suite.log`.
- Full analysis reports one unrelated unused import in
  `test/acharya_dock_navigation_test.dart`; no Sangha analysis issues.
- Normal Android debug build succeeded. Deliverable:
  `atmadeepa/artifacts/AtmaDeepa-Sangha-polished-debug.apk`.
- The regular debug APK was reinstalled successfully on the Vivo after testing.
  The final native journey could not complete: the phone was locked, and the
  fallback emulator failed during APK installation because Android's package
  service was unavailable. These are not recorded as passed native tests.
  The emulator was stopped and temporary phone test settings/mappings restored.

Native test accounts use injected fixtures, never production community writes.
iOS runtime verification requires macOS/Xcode.
