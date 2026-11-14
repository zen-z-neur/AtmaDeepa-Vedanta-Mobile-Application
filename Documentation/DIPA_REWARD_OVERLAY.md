# Shared Dipa reward feedback

Implemented 3 November 2026.

Every newly earned wallet credit uses the existing check-in celebration:
a glowing Dipa, bounce/halo animation, and the localized earned amount. It floats
above the current page, including Navigator-pushed screens and dialogs, then
fades out after 2.6 seconds. A tap dismisses it without activating the page below.
Reduced-motion mode shows the static reward for the same brief duration.

`DipaRewardHost` is mounted in the root MaterialApp builder. The wallet accumulates
newly recorded positive amounts in a transient counter; the host consumes it
after the frame. A daily check-in plus synchronous streak bonuses appears as one
total. Further rewards arriving during a celebration queue for the next one.

Quiz, daily check-in, weekly/monthly milestones, Sankalpa, referral, rewarded-ad,
pack and replenishment transactions all share this path. Spending, balance resets/restoration, and failed or
repeated claims emit no reward. Fresh welcome gifts explicitly opt into feedback. Neither the counter nor the UI queue is saved in
preferences/cloud data. Loading wallet history clears pending feedback, and an
account change removes the old account's active and queued celebrations.

The old Offerings-only overlay and duplicate success messages were removed.
Wallet amounts, eligibility, persisted receipts and reward rules are unchanged.

Verification:

- Reward/quiz regression suite: 27 passed.
- Scoped static analysis: no issues found. The whole-app run reported one
  existing brace-style lint in `test/rewarded_ad_service_test.dart`.
- Full app suite: 310 passed, 6 skipped, 6 existing failures in shared glass,
  dock/motion, scrolling and Reader controls; reward tests passed.
- Tests cover every earning path, combined daily/milestone totals, quiz result
  appearance and automatic removal, queued rewards, taps blocked from reaching
  the underlying pushed route, localization, startup gating, account changes
  and restore/reopen without replay.
- Rendered review: `atmadeepa/artifacts/dipa_reward_quiz_preview.png`.
- Logs: `atmadeepa/artifacts/dipa_reward_overlay_*.log`.

Android packaging: the online build initially failed on Google Maven DNS and the
offline cache lacked updated native dependencies. Retrying after DNS recovered
succeeded. The final distributable is
`atmadeepa/artifacts/AtmaDeepa-DipaRewards-debug.apk`, with SHA-256 alongside it.
The phone disconnected before installation; no successful installation or live
reward claim is asserted for this update. The APK includes the final lifecycle
handling so rewards earned while an ad covers the app wait until app resume.
