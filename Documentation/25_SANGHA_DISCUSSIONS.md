# Sangha discussion refinement — 3 November 2026

## Plan

1. Keep one `sanghaPosts` record for a conversation, optionally linked by the
   stable canonical `verseId`. Open the same record from a separate verse discussion sheet and in the
   community discovery feed; general conversations have no verse reference.
2. Add global, cursor-paged word search over title, contribution, nickname and
   verse reference. Keep Unicode combining marks for Hindi/Nepali. Index old
   records with a guarded, resumable maintenance script.
3. Store comments in the existing flat replies subcollection. First-level
   comments have an empty `parentReplyId`; second-level replies point to a
   first-level comment. `replyToId` preserves who a response addresses even
   when responding within level two. Firestore rules enforce both relations.
4. Suggest @mentions only from the discussion author and loaded, visible
   contributors. Store up to three participant references with evidence of
   participation. Validate recipients in rules and atomically create private
   activity items for the author, replied-to seeker and mentioned seekers.
5. Retain author edit/remove, private saves/gratitude, report contribution,
   report seeker, blocking, moderator hide/close/pin and private report review.
6. Reuse app action gradients, glass, elastic scrolling and localized UI.
   Verify nested replies, deep-reply flattening, mentions, search, verse
   entry points, moderation and phone layouts with real Flutter screens and
   isolated Firebase emulator tests. Build and restore the normal phone app.

The verse Reader ends with a button, never an inline community feed. The button
opens a separate sheet for this verse. First participation always prompts for a
public identity preview and agreement; a blank nickname uses the profile name,
with that preference persisted and synchronized after profile-name changes.

## Backend contract

No duplicated verse threads, recursive subcollections, public contact fields,
unbounded listeners or client-assigned moderator roles. Existing comments
without hierarchy metadata remain first-level comments. All writes retain
membership, real authentication, server timestamps, transactional cooldowns,
idempotent draft IDs and account-change protection. Search pages contain at
most 20 posts and reply pages at most 30 comments. Additional query terms and
feed filters are applied to fetched candidates; the UI explicitly offers more
pages. Search is Unicode word matching, not fuzzy or semantic search.

The scoped live rules retain the existing non-community compatibility boundary;
do not replace them with the release-only corpus rules. Index maintenance must
touch only derived search metadata, with no contribution or scripture rewrites.

Three mentions per contribution keep the reply, membership cooldown receipt and
all recipient activity records within Firestore's evaluated rule budget. The
maximum-recipient atomic write has an adversarial emulator test. An in-app inbox
holds notifications; there is no claim of operating-system push delivery.

The exact-word index is derived from the root discussion, including its title,
body, nickname and verse reference. Replies are read inside their discussion;
they are not a separate global full-text search corpus. The first search term is
an indexed server query, and subsequent terms filter each page of candidates.
Older pages remain explicitly available when a filter has no current matches.

## Deployment and maintenance

The live configuration is `backend/firebase.sangha-live.json`. Three new
composite indexes cover verse feeds, word search and scoped verse search. Before
deployment, `verify_sangha_release.js --phase=before` saves the live rules and
indexes and refuses a mismatch outside the Sangha rule section. Afterward,
`--phase=after` verifies the source, index states and guest-read denial.

`node backend/scripts/index_sangha_search.js --project=atmadipa-1b2a1 --firebase-cli`
is a read-only dry run. Add `--apply` to write only `searchTokens` with an update
time precondition. A second dry run confirms no remaining changes. Application
Default Credentials and the guarded `demo-atmadeepa` emulator are also supported.
Credentials are never written to artifacts. Existing legacy comments need no
hierarchy migration; missing fields mean first-level comments.

The implementation follows Firebase's documented
[atomic-write authorization limits](https://firebase.google.com/docs/firestore/manage-data/transactions)
and [indexed query model](https://firebase.google.com/docs/firestore/query-data/index-overview).

## Stored data

| Path | Purpose and new fields |
| --- | --- |
| `sanghaPosts/{postId}` | One question/reflection; optional canonical `verseId` and `verseReference`; derived `searchTokens`. |
| `sanghaPosts/{postId}/replies/{replyId}` | Existing comments plus `parentReplyId`, `replyToId`, `replyToNickname` and up to three `mentions` with `{uid, nickname, replyId}` participation evidence. |
| `sanghaMembers/{uid}` | Private preferences and cooldown receipts; `usesProfileName` preserves the explicit identity choice. The effective community name remains available as `nickname`. |
| `sanghaProfiles/{uid}` | Public community name, real name and permitted thumbnail. No email or private spiritual fields. |
| `sanghaActivity/{uid}/items/{replyId}` | Private, idempotent, server-timestamped reply/mention notification. Recipients are deduplicated; self-notifications are omitted. |
| `sanghaReports/{reportId}` | Private moderation queue with verified target author and throttled reports. New reasons: harassment/hate, unsafe advice and off-topic. |

`backend/test/run_sangha_apk.ps1` runs a separately saved integration APK and
connects to its current VM through device-shell logs. This avoids host logcat
discovery problems and prevents a parallel build from replacing the APK being
installed. `-DemoBackend` additionally enforces the demo emulator hosts. The
runner restores the phone's awake setting and removes only its own ADB mappings.
Phone tests must be serialized when multiple chats share the same device.

## Verification — 3 November 2026

- **19 focused Flutter tests passed**, including identity consent/fallback,
  profile-name synchronization, reports, nested mentions, discovery search,
  existing reader notes/navigation, and a long-thread pagination regression.
  Sending a reply beyond the live first page does not advance the history cursor
  past intervening comments. Newly confirmed replies appear immediately.
- **14 rendered screens passed and were visually inspected**, using bundled
  Mulish/Google Sans fonts at 390×844 and 115% text. Coverage includes the verse
  button, identity preview, separate verse sheet, nested comments, report
  reasons, mention selection, replies, verse/general search, Light/Dark and
  English/Hindi/Nepali. Contributions retain their authored language.
- **16 demo backend rule tests passed**, including depth overflow, wrong-branch
  targets, spoofed labels, non-participant mentions, recipient privacy, three
  simultaneous mentions with notifications, fallback identity and reporting.
  The scoped live-compatibility suite also passed all **10 tests**.
- The **real Android Firebase SDK journey passed on the Vivo V2424** against
  guarded demo Auth/Firestore emulators. It verifies persisted replies/mentions,
  private notifications, indexed search, per-verse discovery and fallback
  preference, as well as the existing ownership/edit/save/report operations.
- Core UI flows were also exercised on the physical phone and screenshots
  reviewed through verse search. The complete native visual journey did not
  finish: another chat used the same device, and the phone subsequently became
  unavailable for automation. Remaining search/theme/locale views were verified
  with the rendered journey above. Do not treat that as a full native UI pass.
- Full Flutter analysis was clean. The final screen and pagination regression
  also have focused static-analysis checks. The wider app suite remains
  non-green in unrelated AI, credits, theme and motion checks; this change does
  not claim a clean full-app suite. The pre-existing Node corpus test also
  expects 1,970 verses while the edited fixture contains 1,971. The new Unicode
  search/backfill unit test passes.
- Scoped rules/indexes were deployed to `atmadipa-1b2a1`, and a fresh cloud read
  confirmed exact source equality and **all six community indexes READY**.
  Search metadata was backfilled for three existing posts; a repeat dry run
  found zero changes. Guest requests to post/member/profile paths return 403.
  Non-community rules and their original expiry remain unchanged.

The normal debug build is
`atmadeepa/artifacts/AtmaDeepa-Sangha-refined-debug.apk`. Test binaries use
separate filenames. The review did not use production test accounts or publish
fixture conversations. Demo mappings were removed and the phone's original
awake setting (`0`) restored.

[Rendered review contact sheet](../atmadeepa/artifacts/ui_review/sangha_refinement_contact_sheet.png)

Evidence logs: `sangha-refinement-focused.log`, `sangha-refinement-render.log`,
`sangha-refinement-analysis.log` under `atmadeepa/artifacts`; rule/deployment
results, native Firebase verification and cloud source/index state under
`backend/artifacts/sangha-refinement-*`.
