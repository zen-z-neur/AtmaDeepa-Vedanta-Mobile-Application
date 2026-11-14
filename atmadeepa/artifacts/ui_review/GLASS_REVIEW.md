# Dark glass Android review — 24 October 2026

Historical plum palette. The current user-approved terracotta/clay review is
[here](CLAY_REVIEW.md); the glass/navigation structure is retained.

Physical Vivo V2424, 1080 × 2400. The current capture journey is
`integration_test/glass_app_review_test.dart`; all 47 page/overlay states use
the `glass_` prefix. Fixture content and fake account/store adapters are used;
no real profile is submitted or cloud data changed.

Contact sheets (eight states each):

1. [Startup and authentication](glass_review_sheet_1.jpg)
2. [Home, Library, Reader and menu](glass_review_sheet_2.jpg)
3. [Reader overlays, Saved and Vocabulary](glass_review_sheet_3.jpg)
4. [Search, Concepts, Acharya and Settings](glass_review_sheet_4.jpg)
5. [Settings and Profiles](glass_review_sheet_5.jpg)
6. [Hindi, Nepali and Light mode](glass_review_sheet_6.jpg)

Key full-resolution captures:

- [Home and floating dock](glass_08_home.png)
- [Reader](glass_13_reader.png)
- [Sharp options over blurred page](glass_15_reader_options_blur.png)
- [Glass size sheet](glass_16_size_sheet_blur.png)
- [Glass layout sheet](glass_17_layout_sheet_blur.png)
- [Jump dialog](glass_18_jump_dialog_blur.png)
- [Settings appearance](glass_29_settings_appearance.png)
- [Profile edit pop-out](glass_32_profile_edit_blur.png)

These are Flutter-surface screenshots, not native keyboard/system-overlay
captures or a release-performance benchmark. iOS runtime remains unverified.
The historical unprefixed and `research_` images are preserved separately.
