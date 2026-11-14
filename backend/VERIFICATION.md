# Backend verification record

Date: 19 October 2026, Asia/Kathmandu. These checks use repository content and the guarded `demo-atmadeepa` emulator, not the production project.

| Check | Confirmed result |
|---|---|
| Node schema and HTTP boundaries | 7 tests passed |
| Firestore security/transaction integration | All 6 scenarios passed, including concurrent edits and cursor/tombstone behavior |
| Flutter full unit/widget suite | 61 tests passed |
| Flutter static analysis | No issues found |
| Fixture/import dry run | 2,471 records; 0 structural errors; 174 warnings; no cloud credentials loaded or writes performed |
| Admin runtime dependency audit | 0 reported vulnerabilities with `npm audit --omit=dev` |
| Root development dependency audit | 3 high package findings in the Firebase CLI's braces/chokidar chain; recorded separately |
| Native Android debug build | `flutter build apk --debug --no-pub` succeeded; APK at `atmadeepa/build/app/outputs/flutter-apk/app-debug.apk` |

## Reproduction

```powershell
# Repository root (Node 22+, Java 21+ for emulator)
npm ci
npm ci --prefix admin_portal
npm test
npm run test:firestore
node backend/scripts/audit_fixture.js
node admin_portal/scripts/import_fixture.js
npm audit --omit=dev --prefix admin_portal

# Flutter project
cd atmadeepa
flutter pub get
dart format lib test integration_test test_driver
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --debug --no-pub
```

The Firestore suite refuses to run without `FIRESTORE_EMULATOR_HOST` and uses the explicit demo project. It tests owner/cross-owner/guest rules, stale revisions, parent/address uniqueness, recoverable deletion, audit history, draft privacy, immutable publication, hidden failed releases, rollback, publication locks, concurrent saves and cursor behavior across tombstones. The emulator does not prove production composite indexes exist; deploy and check them separately.

Flutter regression coverage includes no fabricated authentication when Firebase is absent, rejection of unknown identities, caller-supplied Google email isolation, failed-write reporting, deletion-aware bookmark merging, stale devices, account changes during a write, guest/account partitioning, dirty-field position/settings merges and release checksum rejection. Test doubles live under `test/helpers`; production code never imports them. The full suite also checks the existing reading/localization/theme workflows.

The database regression test was also rerun after adding assertions for nonempty seeded concept/FAQ text, retained Nepali answers and valid JSON bookmark tags; it passed. The Android build completed after approximately 23 minutes. It emitted upstream Kotlin Gradle Plugin migration and Android SDK XML-version warnings; the debug build succeeded despite them. Real Google OAuth sign-in still needs provider/platform verification, and the container image definition was not built here.

## Browser review

An isolated full fixture was loaded into the emulator. Through the actual admin UI:

- Signed in using the disposable local operator session.
- Confirmed the dashboard connected and displayed the corpus counts.
- Opened the database explorer and found `gita_2_47` after fetching all cursor pages.
- Opened its multilingual editor, verified the Sanskrit/IAST/word rows and translation-review controls, then saved through the revision-checked API; the UI confirmed the save.
- Ran Content health and confirmed 2,471 checked records, zero structural errors and 174 warnings.
- Found expensive unbounded rich verse rendering and added visible 25-card pagination.

![Admin corpus audit in the isolated preview](artifacts/admin_audit.png)

Browser publication confirmation automation did not complete reliably, so publication/rollback claims rely on the actual Firestore transaction tests, not an asserted successful UI publish. The disposable preview was shut down after review. No production records were changed.

## Scripture synchronization follow-up · 19 October 2026

- `flutter test --no-pub`: **72 passed**, one opt-in live test skipped in the default suite.
- `flutter analyze --no-pub`: **no issues**. Required formatting completed.
- `flutter build apk --debug --no-pub`: **passed** (394.2 seconds). Updated artifact: `atmadeepa/build/app/outputs/flutter-apk/app-debug.apk`. No device installation was performed in this follow-up.
- Eleven scripture delivery/UI tests cover first-open bundled access, persistent verified downloads, offline recovery/retry, concurrent checks, same-version no-download behavior, corruption rejection, interrupted replacement safety, 250-record pagination, rollback, manifest notifications/resume, absent releases, reader-safe activation, bookmark retention and a narrow-screen status card.
- The explicit read-only live check (`flutter test --no-pub --dart-define=VERIFY_LIVE_RELEASE=true test/live_scripture_release_test.dart`) **passed** against public release **1.0.1** in the configured project: **23 scriptures and 1,970 verses**. The same downloader verified the published counts and hashes and reopened its temporary disk cache offline. No account credentials, Admin SDK, or cloud writes were used by this check.
- Home and Settings expose one shared observable scripture-sync card. Settings includes current/downloaded edition and localized check/download times. Downloads can be applied from those pages or on the next launch; background downloads do not replace an open reader.
- During verification, existing profile edits extended the identity interface and sign-up fields. Their test fake was updated to the current interface, a brittle exact field-count assertion was replaced by required-field checks, and an unrelated invalid scroll-physics class name was corrected to keep the app buildable.
- These checks establish the release/cache logic and widget flow; they do not establish a new installation or a real-device foreground/reconnect test. Native iOS verification still requires macOS/Xcode.

## Parent-first admin editor follow-up · 19 October 2026

- `npm run test:ui` in `admin_portal` with the installed Edge test channel: **25 passed**. Coverage includes the four-category entry point, parent detail edits, scoped chapter/verse reads, blocked direct/out-of-context editing, immutable parent inputs, unsaved-change confirmation, revision handling, per-parent search/page restoration, child creation through empty parents, revealing newly added shlokas, translation review, reference CRUD/export, publisher permissions, and narrow layouts.
- Root `npm test`: **7 passed**. Modified browser JavaScript passed Node syntax checks.
- Read-only requests against the running local admin server returned **18 chapters for `gita`** and **72 verses for `gita`, chapter `2`**, both HTTP 200. The new static library asset also returned HTTP 200. No live editorial mutations or publications were made during this follow-up.
- Visual review artifacts: `admin_portal/artifacts/ui/library-categories-desktop.png`, `library-chapter-desktop.png`, and `library-chapter-mobile.png` (isolated fixture previews).
- Categories retain their existing schema codes. This change reorganizes editing navigation and browser guards; it does not introduce a new database taxonomy or replace server-side authorization.

## Limits

No live-project rules/IAM/provider audit, production import/publish, managed backup restore drill, real-device Google OAuth sign-in, or iOS build was performed. The retired SQL containment migration was not run against PostgreSQL. Static analysis, emulator tests and a debug APK cannot establish those deployment properties.
