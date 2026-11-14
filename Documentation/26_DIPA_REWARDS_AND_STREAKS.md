# Dipa rewards and opening streaks

Implemented 3 November 2026 in the Flutter application.

## Experience

The Dipa Offerings page has one centered lamp, the balance below it, then
“Dipas Available” and the existing Rewards / Shop & Offer tabs. Reward entries
share the Daily quiz design. Amounts use the existing painted Dipa icon on the
right; the quiz subtitle contains only “3 questions”. Sankalpa choices reveal
their individual amounts. The check-in uses a Material calendar icon, avoiding
the platform calendar emoji's fixed July 17 date.

The unboxed flame summary and Daily Check-in row open **Your streak**. This page
contains the current streak, personal best, reward progress, month calendar,
rules and permanently recorded achievement cards. The month calendar supports
previous months; opened days have small colored marks and today has a thin ring.
Milestones export as PNGs through the native share sheet, including a concise
AtmaDeepa invitation. `APP_INVITE_URL` can add a verified download/invitation URL
to the accompanying share text. No unverified store listing is hardcoded.

English uses bundled Mulish; Hindi/Nepali use Google Sans. Interface language
remains independent of scripture language. Shared palette and elastic page
scrolling are preserved.

## Exact reward rules

Only authenticated users earn wallet rewards. Launch, resume and a foreground
midnight check record an opening automatically, once per device calendar date.
The initial seven-day ramp is **15, 20, 25, 30, 35, 40, 45**. The following
weekly ramps are **5, 10, 15, 20, 25, 30, 35**. After a missed calendar date,
the consecutive streak resets to one on the next visit, starting again at 5.
Completing a weekly ramp does not reset the consecutive-day count.

Every seven consecutive days adds **50** bonus Dipas; every thirty adds **200**.
“One month” explicitly means thirty consecutive days, irrespective of month
length. Both bonuses pay when the periods coincide. The award date, consecutive
day count, reward and unique milestone ID remain saved when a streak breaks.

`DailyStreak` uses civil-date arithmetic through UTC date-only values, so a
23/25-hour DST day still counts as one calendar day. Backward clock changes do
not grant additional rewards. Previous check-in dates migrate without
retrospective bonuses; their historical wallet balance is preserved.

Streak data is serialized in `streakV2` within the existing owner-specific
wallet preferences and cloud backup. Owner changes reset all streak state before
loading the next wallet. Transaction history retains the latest fifty entries;
calendar and milestones have their own persisted records and are not discarded
with older transactions.

## Rewarded ads and publisher setup

“Watch an ad” offers **20** Dipas. The implementation loads a real Google Mobile
Ads rewarded unit, obtains UMP consent, handles no-fill/load/show failures,
prevents concurrent requests and disposes the native ad after dismissal.
Only `onUserEarnedReward` credits the wallet, once per presented ad. Early
dismissal pays nothing. Account identity is checked again before crediting.
Privacy choices appear when UMP requires an entry point.

Development uses Google's sample app IDs and rewarded test units. Release unit
IDs intentionally default to empty, so missing configuration cannot serve test
ads as a production earning feature. Before publishing:

1. Set Android Gradle property `ADMOB_APP_ID` to the publisher app ID.
2. Replace iOS `GADApplicationIdentifier` with the publisher iOS app ID.
3. Build with `--dart-define=ADMOB_ANDROID_REWARDED_UNIT=...` and/or
   `--dart-define=ADMOB_IOS_REWARDED_UNIT=...`.
4. Configure UMP privacy messages in AdMob. Configure the iOS ad-network list
   for the actual mediation partners, when selected.
5. Enable **High-engagement ads** in AdMob for reward times up to sixty seconds.
   The SDK cannot force a particular creative or guarantee an exact duration.

The existing wallet is client-managed, backed up to Firestore; it is not a
server-authoritative currency ledger. This work does not claim to make device
time or restored wallet JSON tamper-proof, or simultaneous multi-device rewards
atomic. The ad sets the user ID for SSV, but signed SSV verification and a
server-owned wallet must be deployed before treating ad rewards or purchased
Dipas as fraud-resistant production currency. Do not independently credit a
future SSV callback on top of this immediate client credit without deduplication.

## Research used

- [Duolingo: streaks and habits](https://blog.duolingo.com/how-duolingo-streak-builds-habit/):
  make consecutive progress visible and celebrate milestones. This design uses
  a restrained calendar and permanent awards without adding streak freezes.
- [Google: Flutter rewarded ads](https://developers.google.com/admob/flutter/rewarded):
  explicit opt-in, earned-reward callback, test units and disposal lifecycle.
- [Google: UMP for Flutter](https://developers.google.com/admob/flutter/privacy):
  current consent information, request permission and privacy choices.
- [Google: high-engagement ads](https://support.google.com/admob/answer/15525707?hl=en):
  rewarded skip/reward times up to sixty seconds when enabled.

## Verification

`test/daily_streak_test.dart` covers reward ramps, repeated opens, weekly/monthly
overlap, month/leap-day boundaries, missed days, backwards time, legacy migration
and restoration. `test/streak_rewards_visual_test.dart` exercises the page entry,
calendar, milestone cards, light/dark modes, Nepali and larger text, saving PNGs
to `artifacts/streak_rewards` for visual review.

Final checks: `flutter analyze --no-pub` passed; formatting checked all 136 Dart
files without changes. The 58 existing reward/quiz/date targeted tests passed,
and the final fourteen streak, native ad-callback, reward-overlay and rendered
screen tests passed. A debug APK was built successfully. The connected Vivo was
disconnected before installation, so this session did not verify the new APK on
the physical phone. No live ad inventory or iOS build was tested.

The full suite completed with 311 passes, six skips and seven failures. One was
a concurrently edited reward-overlay test compiling against an earlier service
signature; its four tests passed on the final rerun. The other six involve
existing glass, motion, scroll-physics and Reader expectations outside this
rewards change. See `artifacts/streak_rewards/full-tests.log` and the targeted
logs for the exact failures and successful checks.
