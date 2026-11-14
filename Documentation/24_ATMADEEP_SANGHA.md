# AtmaDeep Vedanta Sangha

Implementation plan · 1 November 2026

## Product and visual contract

The dock's last destination becomes **Sangha**, always written in English,
with an outlined community icon. The full community name is **AtmaDeep Vedanta
Sangha**. Existing saved verses and their routes/data remain available in the
existing Profile and departure menus pending the user's placement decision.

Use the application's existing terracotta/copper and pale ivory theme tokens,
Mulish/Google Sans typography, glass components, sharp foreground menus and
short/reduced-motion transitions. Preserve the existing dock geometry. Use
spacious rows, one primary action per view, and progressive disclosure.

## Implementation sequence

1. Add typed community models, six curated circles and Sanskrit nickname
   suggestions. Show the nickname prominently, the real name below in smaller type, and the
   profile photo alongside (user correction). Keep email and private spiritual
   details out of the public community profile.
2. Add a Firebase repository with bounded, cursor-paged real-time discussions
   and replies. All writes require a real account. Membership, nickname,
   agreements, blocked seekers and saved discussions live in account-scoped
   documents. Never show a local simulation as an online success.
3. Enforce schemas, ownership, joined-circle requirements, server timestamps,
   write cooldowns, immutable authors/references and trusted moderation roles in
   Firestore rules. Preserve existing scripture/private-backup protections.
4. Build the Sangha landing page, circles, discussion reader/composer, replies,
   nickname setup/editor, native invitations with usable circle codes,
   guidelines, saved discussions and blocked-seeker management.
5. Add a quiet shared weekly contemplation, rotating from curated prompts with
   a stable UTC week key. Reflections can attach an existing scripture passage;
   community writing is always distinguished from canonical scripture.
6. Add gratitude without public scores, author editing/deletion, reporting,
   blocking, and a role-protected moderator queue with pin/lock/hide/dismiss
   actions. No direct messages or popularity-ranking feed.
7. Add English/Hindi/Nepali interface copy while preserving English Sangha
   branding and user-written text. Integrate the nickname into Profile.
8. Test the rules against the guarded demo emulator; test repository/service
   state, account switching and UI journeys; run formatting, static analysis and
   the existing Flutter suite; build Android and visually inspect screenshots in
   both appearances, narrow/large text and translated interfaces.

## Curated circles

Welcome & Introductions; Bhagavad Gita; Upanishads; Vedanta Questions;
Daily Sadhana; Weekly Contemplation. Each circle has one clear purpose and a
stable invitation code. Anyone can explore the circle descriptions; reading
community contributions requires signing in. Joining and accepting the simple
community agreement precedes participation.

## Research and verification boundaries

- [Google Play UGC policy](https://support.google.com/googleplay/android-developer/answer/9876937?hl=en)
  informs agreement, report-content/report-user and block-user flows.
- [Firebase query security](https://firebase.google.com/docs/firestore/security/rules-query)
  informs bounded queries and explicit read/write authorization.
- [Firebase emulator verification](https://firebase.google.com/docs/firestore/security/test-rules-emulator)
  informs adversarial allow/deny tests using `demo-atmadeepa` only.

Deploying the reviewed Firestore rules/indexes to the intended Firebase project
is required for live service availability. Emulator tests do not prove cloud
deployment. No fake members, fabricated activity, scheduled event promises or
unimplemented push-notification settings appear in the product.

## Implemented behavior

- Six curated circles, persistent joins/leaves, invitation codes and native
  invitation sharing. Circle discovery/search stays quiet; secondary actions
  live in menus. No fabricated activity or member counts.
- Sanskrit nickname suggestions with meanings, manual Sanskrit/IAST input,
  validated profile editing and the requested nickname/name/photo hierarchy.
- Questions/reflections, optional canonical verse links, a shared weekly prompt,
  editable contributions, retained drafts after a failed write and stable draft
  IDs that make retries idempotent.
- Cursor-paged conversations, source-reader navigation, private saves and
  gratitude, a private recent-reply inbox with an unread indicator, reporting,
  blocking/unblocking and trusted moderator controls.
- Separate queries for older pinned discussions; loaded timeline items remain
  present when a fresh first-page snapshot arrives. Historical reply edits are
  refreshed after confirmation.
- English/Hindi/Nepali interface copy; user contributions and names retain their
  original script. Shared surfaces/overlays and the existing dock geometry are
  preserved. Accessibility sizes expand the dock as needed, and its center
  label remains tappable alongside the raised medallion.

## Verification results

- `flutter analyze --no-pub`: no issues.
- `flutter test --no-pub`: **261 passed, 4 skipped** (three existing gated checks
  and the opt-in screenshot-export test).
- `flutter test --no-pub --dart-define=CAPTURE_SANGHA_REVIEW=true test/sangha_visual_review_test.dart`:
  passed, **20 rendered screens**, using bundled fonts and actual Flutter UI.
- Demo Firestore suite: **14 passed**, covering both existing rules and Sangha.
  The same **8 Sangha allow/deny tests** also pass against the scoped live
  compatibility rules, including protection against the legacy wildcard.
- Root Node unit suite: **7 passed**.
- Android normal debug APK built, copied to
  `atmadeepa/artifacts/AtmaDeepa-Sangha-debug.apk`, installed successfully on the
  connected Vivo after both native journeys, and the normal Sangha landing page
  was opened and visually verified. Emulator reverse mappings were removed and
  the original phone awake setting was restored.
- Native UI journey `integration_test/sangha_review_test.dart`: **passed on the
  Vivo V2424 with 19 screenshots**, covering nickname setup, join, compose,
  verse attachment, reply, invitation, save, retained failed-write draft,
  Profile, moderation, guidelines, Dark/Light and English/Hindi/Nepali.
  The device's 115% system text exposed a Hindi dock-label overflow. The dock
  now measures the actual bundled font, locale, text scale and slot width;
  the repeated journey and dedicated Hindi/Nepali renders passed.
- Native Firebase-client journey `integration_test/sangha_backend_test.dart`:
  **passed on the Vivo against isolated demo Auth/Firestore emulators**. It
  covers two seekers, public identity, joining, server-confirmed posts/replies,
  idempotent retries, editing, gratitude, saves, block/report writes, private
  member authorization, reply inbox/read state, nickname updates and removal.
  It uses a separate named Firebase app and does not change the normal login.
  Logs are `atmadeepa/artifacts/sangha-device-results.log` and
  `backend/sangha-native-backend-results.log`.
- iOS runtime/build verification still requires macOS/Xcode.

[Native Vivo contact sheet](../atmadeepa/artifacts/ui_review/sangha_native_contact_sheet.png)
and [rendered contact sheet](../atmadeepa/artifacts/ui_review/sangha_review_contact_sheet.png)
were visually reviewed. Rendered coverage additionally includes 200% text,
reporting, reply inbox and weekly contemplation. These use test fixtures rather
than production accounts or live conversations. The native Firebase journey
separately verifies the real Android SDK and repository against emulator rules.

### Repeating the native Firebase journey

From the repository root, with Java and Android tooling available:

```powershell
.\node_modules\.bin\firebase.cmd emulators:exec --project demo-atmadeepa --config backend/firebase.json --only 'firestore,auth' 'powershell -NoProfile -ExecutionPolicy Bypass -File backend/test/run_sangha_android.ps1 -DeviceId YOUR_DEVICE_SERIAL'
```

Keep the phone unlocked during the run. The runner refuses a non-demo project
or unexpected emulator hosts, adds only missing ADB reverse mappings and removes
its mappings afterward. Debug-only network configuration allows HTTP for
`127.0.0.1`, `localhost` and Android emulator host `10.0.2.2`; all other cleartext
traffic remains disabled. Release networking is unchanged. Reinstall the normal
APK after running an integration-test target.

## Live deployment

The configured project `atmadipa-1b2a1` used a temporary wildcard rule, and the
current reader queries legacy top-level corpus collections. Replacing it with
this repository's stricter release-only rules would disrupt that data flow.

The reviewed scoped deployment uses `backend/firebase.sangha-live.json`,
`firestore.sangha-live.rules` and `firestore.sangha-live.indexes.json`. It preserves
non-community behavior and the original expiry date while explicitly excluding
`sanghaMembers`, `sanghaProfiles`, `sanghaPosts`, `sanghaReports` and
`sanghaActivity` from legacy access. The same adversarial tests passed against
this exact rules file. All three community composite indexes were deployed and verified **READY**.

Before deployment the active rules/indexes were backed up under
`backend/artifacts/firestore-live-before-sangha*`; a fresh read verified the rules
had not changed during implementation. After deployment a source comparison
confirmed that the released rules match the reviewed source. Live unauthenticated
reads of community member, profile and post paths are denied. The verification
record is `backend/artifacts/sangha-deployed-verification.json`.

**Remaining pre-existing boundary:** non-community live test access still expires
on **18 November 2026**. It needs a separate reader/backend migration. Sangha's
new rules do not inherit that permissive access. Moderator powers require an
existing trusted admin account or a server-issued `sanghaModerator` claim; no
client-side role assignment or artificial moderator account was added.

