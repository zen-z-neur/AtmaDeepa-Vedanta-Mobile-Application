# Research-led UI implementation

Date: 24 October 2026

**Subsequent user override:** [Dark glass app redesign](23_DARK_GLASS_APP_REDESIGN.md)
is now authoritative for materials, palette, default theme and navigation.
Its full-app glass cards and blurred pop-outs supersede this document's earlier
opaque-reading-card / compact-glass-only direction. Typography and logo continuity
described here remain in effect.

The user's implementation direction supersedes the older Noto Sans-only UI
recommendation in documents 17, 19, and 20. It changes the visual presentation
and launch sequence while retaining the current reading and application flows.

## Typography

**25 October correction:** The user supplied a Google Sans Devanagari specimen.
Hindi and Nepali application interface/body text now uses the locally bundled
Google Sans variable font, licensed under OFL. English remains Mulish; canonical
Sanskrit and Reader font choices remain separate. This supersedes the prior
Noto Serif Devanagari UI/body choice below.

- English UI, body copy, navigation, and IAST use **Mulish**. The combined
  research plan identifies Mulish in the inspected Melooha package. Its smooth
  shapes suit the user's request for rounded, elegant English typography.
- Hindi and Nepali UI and body copy use **Noto Serif Devanagari**. Sanskrit
  continues to use Noto Serif Devanagari by default; explicit Reader scripture
  font choices remain available.
- Script-aware text follows the content itself. Hindi study copy in an English
  interface retains the Devanagari serif; Latin UI labels use Mulish.
- Both upright and italic Mulish variable fonts are bundled locally. There is
  no network dependency for these fonts. The source is the Google Fonts
  `ofl/mulish` directory; `assets/fonts/OFL-Mulish.txt` accompanies the assets.

## Components and materials

The surviving Melooha findings are recorded in document 20, especially section
2: controlled depth, occasional translucency, warm presentation, clear type
roles, and one primary action. Document 19 supplies the Vedapath findings:
rounded cards, pill filters, a floating dock, reading continuity, and restrained
elevation. These are the evidence for the following changes:

- A shared `AtmaGlass` material uses a clay-tinted fill, clipped background blur,
  a fine highlight border, and one soft shadow when appropriate.
- The bottom navigation dock, shared page headers, and Reader navigation tools
  use that material. It derives its tint from the existing light/dark palette.
- High contrast or accessible navigation replaces translucency with an opaque
  surface and disables blur.
- Scripture, meaning, commentary, and other long reading cards stay opaque.
- Main cards use 20–22 logical pixel corners; action buttons and filter chips
  use pill shapes. Existing bottom sheets retain their rounded, opaque surfaces.
- Light action text uses a deeper terracotta primary (`#AA4128`) for contrast;
  dark actions use the existing ochre (`#E88D5A`). The clay canvas and reading
  surface colors remain the existing theme tokens.
- Home retains Continue Reading and the six working portals. The broader V1
  practice/community roadmap is outside this visual implementation.

## Connected opening sequence

The concept is the light of the existing diya spreading into the application:

1. Native launch shows the existing logo, centered on the theme's clay canvas.
2. Flutter begins with the same 160 logical pixel mark at the physical screen
   center. There is no replacement artwork or separate icon morph.
3. A restrained wash and fine concentric light expand. The same logo glides
   upward while the title and invocation appear.
4. A short transition opens the existing language/onboarding or returning-user
   flow. The original logo assets are unchanged.

The background ordering was corrected so the animated wash is visible. The
ambient ticker stops when system Reduce Motion is active; stage and application
route transitions also respect that setting.

Android resources cover pre-Android-12 and Android-12+ launch themes. The iOS
storyboard uses the same 160-point logo size and an appearance-aware launch
canvas. iOS compilation and device review still require macOS/Xcode.

## Review and verification

`integration_test/research_ui_review_test.dart` captures the logo reveal,
language choice, onboarding, welcome, Home, Reader, Vocabulary, Acharya,
Settings, Hindi/Nepali text, dark mode, fullscreen, and accessible tools on the
connected Android device. Outputs use the `research_` prefix in
`atmadeepa/artifacts/ui_review/`.

Commands:

```text
flutter analyze --no-pub
flutter test --no-pub
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/research_ui_review_test.dart -d <device-id>
flutter build apk --debug --no-pub
```

Verified on the Vivo V2424 Android device:

- Static analysis: no issues.
- Full automated suite: 130 passed, three existing live/backend checks skipped.
- Research UI integration review: passed; 19 captured states, including all
  three interface languages, both themes, fullscreen, and accessible tool fill.
- Splash position checks: the first Flutter frame centers the intact 160-pixel
  mark; its subsequent movement only goes upward at normal and enlarged text.
- Android debug APK: built successfully.
- The normal application build was installed and launched on the connected
  phone after the integration review. The final dark/system language screen is
  captured as `research_installed_launch.png`.
- Light/dark native launch artwork was checked against the corresponding
  branding assets; the copies are byte-identical. Original assets were not edited.

The screenshot harness waits for theme interpolation before capture; an initial
dark Home image taken during the transition was replaced with the settled frame.
These debug-device checks establish layout and behavior, not release frame-time
performance. iOS runtime verification remains outstanding on macOS/Xcode.

Preview captures: [light Home](../atmadeepa/artifacts/ui_review/research_home_light.png),
[dark Home](../atmadeepa/artifacts/ui_review/research_home_dark.png),
[Reader](../atmadeepa/artifacts/ui_review/research_reader_light.png),
[Hindi](../atmadeepa/artifacts/ui_review/research_home_hi.png),
[Nepali](../atmadeepa/artifacts/ui_review/research_home_ne.png),
and [splash reveal](../atmadeepa/artifacts/ui_review/research_splash_reveal.png).
