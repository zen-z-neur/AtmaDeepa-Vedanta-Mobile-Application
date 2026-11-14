# Terracotta, clay glass and motion review — 25 October 2026

The 25 October motion pass remeasured the installed Melooha dock on the same
Vivo and added matching responsive geometry, full-page underlay, a transparent
Acharya mark, pointer-follow press feedback, gradient primary actions, page
transitions, restrained twinkles and the splash preparation doughnut.

Current user-approved direction: retain glassmorphism, use darker terracotta /
clay instead of plum / rose, and make Light mode pale ivory rather than beige.

The 47-state integration journey passed on the physical Vivo V2424. All six
contact sheets were visually reviewed. The journey uses local fixture content
and fake identity/store adapters; no real account is edited or cloud data changed.

## Current captures

Settled native screenshots from the installed normal build:

- [Dark Home](clay_final_home_dark.png)
- [Light Home](clay_final_home_light.png)
- [Settings pop-out with blurred background](clay_final_settings_popout.png)
- [Measured Melooha navigation reference](melooha_navigation_recheck.png)
- [Final animated-dock Dark Home](motion_final_home_dark.png)
- [Dark theme selection](motion_settings_dark_selected.png)
- [Device verification record](CLAY_DEVICE_VERIFICATION.md)

1. [Startup and authentication](clay_review_sheet_1.jpg)
2. [Home, Library, Reader and options](clay_review_sheet_2.jpg)
3. [Reader overlays, Saved and Vocabulary](clay_review_sheet_3.jpg)
4. [Search, Concepts, Acharya and Settings](clay_review_sheet_4.jpg)
5. [Settings and Profiles](clay_review_sheet_5.jpg)
6. [Hindi, Nepali and Light mode](clay_review_sheet_6.jpg)

Full-resolution examples:

- [Dark Home](clay_08_home.png)
- [Dark Reader](clay_13_reader.png)
- [Sharp Reader options over blurred content](clay_15_reader_options_blur.png)
- [Layout pop-out](clay_17_layout_sheet_blur.png)
- [Settings appearance](clay_29_settings_appearance.png)
- [Profile edit pop-out](clay_32_profile_edit_blur.png)
- [Light Reader](clay_36_reader_light.png)

The first Home capture immediately following the theme switch contains a
transitional raster/image-loading artifact. Use settled native captures from
the installed normal build linked above for the final Light Home comparison,
not that frame. Normal-build verification confirms dark text and loaded logos.
These integration images capture the Flutter surface rather than system bars.
Debug screenshot work is not a release-performance benchmark. iOS runtime is
not verified on Windows. Historical `glass_` images record the superseded plum
palette; they are preserved rather than overwritten.

## Automated checks

- Formatting and static analysis passed.
- 140 tests passed; 3 environment-dependent tests skipped.
- Text/action contrast against backing tints passes 4.5:1 in both themes.
- Nested overlays retain scene blur until the final pop, foreground controls
  remain outside that filter, and all five tabs work at 200% text scale.
- Motion regressions verify pointer-down compression/release, a 64dp dock,
  sub-0.3 glass tint, 28px blur, full-page `extendBody`, the transparent center
  mark and the asynchronous splash doughnut.
