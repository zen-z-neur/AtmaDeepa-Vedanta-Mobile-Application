# Journey: installed terracotta/clay appearance and Settings pop-out

25 October 2026. Physical Vivo V2424, serial `10AE9M1LH1000HF`.
The Samsung was not used. Layouts were read before actions and every native
screenshot was immediately opened for visual inspection.

## Results

### Action: Install and launch the normal app ✅

- **Command**: `android run --apks="build/app/outputs/flutter-apk/app-debug.apk" --device=10AE9M1LH1000HF --activity=com.atmadeep.atmadeep.MainActivity`
- **Comment**: Normal `lib/main.dart` APK built and installed successfully after
  the integration harness. English startup was completed and Continue without
  login used; no real account was submitted.

### Action: Verify dark terracotta Home and the glass dock ✅

- **Commands**: `android layout --device=10AE9M1LH1000HF --flat --no-idle`,
  `android screen capture --device=10AE9M1LH1000HF -o clay_final_home_dark.png`
- **Screenshot**: [Dark Home](clay_final_home_dark.png)
- **Comment**: Warm dark earth background, copper/clay actions, translucent cards,
  selected full-tab capsule and intact raised logo are visible.

### Action: Select Light and verify a settled pale ivory Home ✅

- **Commands**: `adb -s 10AE9M1LH1000HF shell input tap 1005 178` (Settings),
  `adb -s 10AE9M1LH1000HF shell input tap 236 1638` (Light),
  `adb -s 10AE9M1LH1000HF shell input keyevent 4` (Home).
- **Screenshot**: [Light Home](clay_final_home_light.png)
- **Comment**: Layout confirmed Light selected. Native capture shows pale ivory,
  legible dark text and loaded original logos, without the theme-transition
  raster artifact present in the integration capture.

### Action: Return to Dark and open Settings Verse Layout ✅

- **Commands**: `adb -s 10AE9M1LH1000HF shell input tap 1005 178` (Settings),
  `adb -s 10AE9M1LH1000HF shell input tap 540 1638` (Dark),
  `adb -s 10AE9M1LH1000HF shell input tap 540 1986` (Verse Layout).
- **Screenshot**: [Settings pop-out](clay_final_settings_popout.png)
- **Comment**: Foreground text and switches are sharp; Settings behind the glass
  sheet is blurred. No section order/visibility or reset control was changed.

### Action: Dismiss the pop-out and leave Home in Dark mode ✅

- **Commands**: `adb -s 10AE9M1LH1000HF shell input tap 796 2252` (Done),
  `adb -s 10AE9M1LH1000HF shell input keyevent 4` (Home).
- **Screenshot**: [Final Dark Home](clay_final_home_dark.png)
- **Comment**: Settings layout confirmed Dark selected before returning Home.

The task-owned layout inspector was stopped with
`adb -s 10AE9M1LH1000HF shell am force-stop com.android.cli.interact.instrumentation`
before native visual captures, so its UI Automation connection did not trigger
the app's intentional accessible-navigation opaque/no-blur fallback. No user
accessibility setting was altered. The normal app's public scripture updater
ran automatically; no real account or private cloud data was changed.

## 25 October navigation and motion follow-up

### Action: Reopen and measure the installed Melooha dock ✅

- **Commands**: launch `com.melooha.app/.MainActivity`, then
  `android layout --device=10AE9M1LH1000HF --flat --no-idle`.
- **Observed bounds**: five equal hit regions x=40–1040 and y=2183–2331 on the
  1080 × 2400 display; Android density override 396dpi.
- **Screenshot**: [Melooha re-check](melooha_navigation_recheck.png)
- **Comment**: These measurements set AtmaDeepa's 10dp outer inset, 6dp inner
  inset, 64dp capsule and 58dp raised medallion. No Melooha content was changed.

### Action: Install and inspect the normal motion build ✅

- **Commands**: build the normal debug APK, install it with `android run`, read
  the layout, stop the task-owned inspector, and capture the settled screen.
- **Observed AtmaDeepa hit bounds**: x=40–1040 across five equal destinations.
- **Screenshot**: [Final Dark Home](motion_final_home_dark.png)
- **Comment**: The content continues behind the blurred dock, the center mark has
  no embedded square/disc background, and the dock retains the earth/clay palette.
  Dark was explicitly selected again after verification and left active.

### Action: Verify splash motion and asynchronous state ✅

- **Coverage**: the physical-device integration captured centered, glow, glide
  and fully revealed frames. Center and upward-only motion assertions passed;
  the revealed frame shows the labelled circular preparation indicator. Unit
  coverage confirms compact layouts and 200% text. The Android 12+ launch icon
  now uses an adaptive background layer so the OEM cannot independently enlarge
  the bitmap foreground. A Vivo cold-start comparison measured the native mark
  at 314 physical pixels and the following Flutter mark at 313 pixels—a one-pixel
  antialiasing difference. Screenshots: [native](splash_native_size_corrected.png)
  and [Flutter animation](splash_logo_size_corrected.png). A stale first-use
  expectation in the device test was corrected from onboarding to the current
  Language Selection route.
