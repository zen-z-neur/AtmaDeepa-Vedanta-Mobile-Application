# App check — 3 November 2026

## Findings and corrections

- Reproduced a physical-device startup crash on the Vivo V2424: Android could
  not instantiate `dev.fluttercommunity.plus.share.ShareFileProvider`.
  The old debug APK also lacked `FlutterFirebaseCoreRegistrar`.
- Enabled the app's Kotlin Android plugin to match the build's explicit
  `android.builtInKotlin=false` configuration. Native packaging must be
  reverified before the replacement APK is considered ready.
- Restored shared elastic scrolling, including short pages, and the documented
  low-strength dock blur.
- Fixed sign-out navigation to reset the route stack rather than assign to a
  getter.
- Deferred Sangha's initial connectivity refresh until after the first frame,
  resolving notifications during widget construction.
- Corrected outdated tests: Home's card is below the fold, Reader scrolling
  must select its vertical list rather than the horizontal verse pager, and
  bookmark tests must use a signed-in test identity.

## Verification

- Reward, streak and native ad-callback checks passed in the initial targeted run.
- The final scroll, glass, motion and workflow run passed 27 checks. Its one
  guest-bookmark fixture failure was corrected and passed separately.
- Analysis found no compile errors; it reported fourteen brace-style lints.
- `scripts/check_apk_native_classes.py` detects the missing sharing/Firebase
  classes in the original debug APK and is available for checking replacements.

## Device verification status

The original debug APK **fails cold launch**. Replacement native compilation
and physical-device revalidation are pending. No successful launch or live ad
verification is claimed by this report yet.

Logs: `verification.log`, `bookmark-final.log`, `analysis.log`,
`original-apk-class-check.log` and `native-build.log` in this directory.
