# Notifications and daily scripture selection

Implemented 21 November 2026.

## What changed

- Today’s Shloka selects from every scripture with readable passages in the installed catalog (23 books in the current bundle). A shuffled, equally weighted book cycle prevents the Bhagavad Gita or any larger book from dominating. The verse remains stable for a local calendar day. Shuffle chooses another book whenever possible.
- The morning notification uses the same selection and opens that exact passage. Its default time is **06:30 local time**. Sanskrit appears in the collapsed notification; the expanded view includes the verse and an available reading-language meaning.
- Default quiet hours are **21:00–06:00**. The previous default 08:00 end migrates to 06:00; explicit newer preferences are preserved. Times are editable. Morning reminders inside quiet hours wait until silence ends; evening reminders inside silence are skipped.
- Enabled daily reminders run after an app visit: morning verse, 12:30 reflection and 18:30 practice. Optional reading/concept and quiz cues run around 10:15 and 16:15. Sunday’s 18:00 reflection replaces that evening’s practice cue. The 19:30 Dipa reminder uses current-day unclaimed state only.
- Calendar reminders at 09:30 cover the start of each month, New Year, Yoga Day (21 June), Peace Day (21 September) and Meditation Day (21 December). Lunar festivals are not guessed without a verified regional calendar.
- The inbox uses the same agenda and only exposes due entries. Reminder history and manual test entries survive restart; dismissed items stay dismissed. Device delivery can be paused while the in-app inbox remains available.
- Android uses a newly drawn, white-alpha diya status icon, retained by the existing resource-shrinker keep rule. The in-app bell remains distinct from the adjacent Dipa wallet icon.

## Delivery and recovery

`NotificationPlanner` produces stable date/category IDs, up to 60 pending notifications in a rolling 14-day plan. A Workmanager callback replenishes the plan without opening the app or requiring network/auth initialization. Android requests a 12-hour refresh; iOS uses BGAppRefresh with a 12-hour earliest-start hint and a launch-time registered handler. Both platforms control actual worker execution.

Foreground updates are serialized. A separate SQLite writer lock coordinates foreground and headless engines; a Dart file lock alone cannot do this on Android/iOS. Preferences and agenda are atomically persisted before OS scheduling. Failed replacements leave valid alarms intact and surface a repair state. Due inexact alarms receive a one-hour grace period during refreshes. Boot/package replacement receivers restore Android alarms. Current-day completion and streak data expire at midnight in background snapshots.

Settings display actual OS permission, blocked Android channels, pending count and Android background restriction when the public API exposes it. Public test actions support immediate and delayed delivery. A background-settings shortcut opens system app details, with Vivo-specific guidance.

## Platform limits and physical device finding

Android’s battery-aware alarms may arrive after the displayed time. No exact-alarm privilege or continuous foreground service is requested. Android Force stop suspends work until the app is opened again. OEM controls can also override Android’s normal behavior.

On the connected Vivo V2424, notification permission was granted and the updated app queued 60 alarms. After closing/killing the process, the Vivo alarm history recorded removal with `Reason=frozen`, while the package was not marked force-stopped. This is an additional device-side restriction, separate from the fixed scheduler bugs. The phone disconnected before its background settings could be changed; the user requested that remaining verification be completed on the emulator. Allow background activity/power consumption and auto-start for Atmadipa on that phone.

iOS source is configured, but an iOS build and physical delivery require macOS/Xcode. Background refresh can be withheld by iOS; the queued window remains available until it is exhausted or the app/worker replenishes it.

## Verification

- Notification, daily-shloka and Home-hero regression tests: 34 passed. Includes all-book coverage, stable day selection, early morning delivery, date-boundary IDs, quiet hours, permission/scheduler failures, cold-start routing, persistence and background completion-state expiry.
- Release APK builds for ARM64 and x86_64.
- Full workspace suite: 440 passed, 7 skipped, 49 failed in the run recorded at `atmadeepa/artifacts/notification_full_tests.txt`. This run was not clean; it includes failures in Acharya, rewards and other UI expectations in a concurrently edited workspace. It is not evidence of a passing whole-app suite.
- Device verification and final analyzer results are recorded with the notification artifacts.

## Primary references

- [Android alarm scheduling](https://developer.android.com/develop/background-work/services/alarms)
- [flutter_local_notifications setup and platform limitations](https://pub.dev/packages/flutter_local_notifications)
- [Workmanager platform setup](https://docs.page/fluttercommunity/flutter_workmanager/quickstart)
- [Dart file-lock process semantics](https://api.dart.dev/dart-io/RandomAccessFile/lock.html)
- [UN Yoga Day](https://www.un.org/en/observances/yoga-day), [Peace Day](https://www.un.org/observances/international-day-peace), [Meditation Day](https://www.un.org/en/observances/meditation-day)
- [Vivo background power consumption documentation](https://asia-exstatic-vivofs.vivo.com/PSee2l50xoirPK7y/1709715366998/f9532f1c8e2f58c1c7f9b8a7cfeba7bc.pdf)
