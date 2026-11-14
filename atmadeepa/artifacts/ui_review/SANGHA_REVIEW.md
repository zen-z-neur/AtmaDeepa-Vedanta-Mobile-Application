# Sangha visual review · 1 November 2026

The Vivo V2424 native journey passed with 19 captures at the device’s 115% text
scale. Test identities and conversations are fixture data, not live members.
A Hindi dock-label overflow found on the device was corrected by measuring the
actual font, locale, text scale and available label width. The journey then
passed across English, Hindi, Nepali, Dark and Light appearances.

20 additional Flutter-rendered screens use bundled Mulish/Google Sans and
Material icons, including dedicated Hindi/Nepali checks at 115% and an English
200% text review.

The separate Android Firebase-client journey also passed on this Vivo against
the isolated `demo-atmadeepa` Auth/Firestore emulators. Two seekers exercised
posts/replies, retry safety, edits, private saves/gratitude, block/report writes,
member privacy, reply inbox, nickname updates and removal. This backend check
uses real native Firebase SDKs; the screenshots below use fixture conversations.

## Native Vivo review

The normal app APK was reinstalled after the test targets. Its signed-out Sangha
landing page was opened and visually checked separately:
[Installed normal app](./sangha_normal_installed.png).

![Native Sangha review](sangha_native_contact_sheet.png)

- [01_hub_dark](./sangha_01_hub_dark.png)
- [02_nickname](./sangha_02_nickname.png)
- [03_circle_empty](./sangha_03_circle_empty.png)
- [04_composer](./sangha_04_composer.png)
- [05_verse_picker](./sangha_05_verse_picker.png)
- [06_discussion](./sangha_06_discussion.png)
- [07_reply](./sangha_07_reply.png)
- [08_circle_active](./sangha_08_circle_active.png)
- [09_invitation](./sangha_09_invitation.png)
- [10_saved](./sangha_10_saved.png)
- [11_failed_write](./sangha_11_failed_write.png)
- [12_hub_light](./sangha_12_hub_light.png)
- [13_circle_light](./sangha_13_circle_light.png)
- [14_discussion_light](./sangha_14_discussion_light.png)
- [15_profile_nickname](./sangha_15_profile_nickname.png)
- [16_hub_hindi](./sangha_16_hub_hindi.png)
- [17_hub_nepali](./sangha_17_hub_nepali.png)
- [18_moderation](./sangha_18_moderation.png)
- [19_guidelines](./sangha_19_guidelines.png)

## Rendered review

![Rendered Sangha review](sangha_review_contact_sheet.png)

- [01_hub_dark](./sangha_render_01_hub_dark.png)
- [02_nickname](./sangha_render_02_nickname.png)
- [03_circle_dark](./sangha_render_03_circle_dark.png)
- [04_invitation](./sangha_render_04_invitation.png)
- [05_thread_dark](./sangha_render_05_thread_dark.png)
- [06_reply](./sangha_render_06_reply.png)
- [07_report](./sangha_render_07_report.png)
- [08_compose](./sangha_render_08_compose.png)
- [09_hub_light](./sangha_render_09_hub_light.png)
- [10_circle_light](./sangha_render_10_circle_light.png)
- [11_thread_light](./sangha_render_11_thread_light.png)
- [12_hindi](./sangha_render_12_hindi.png)
- [13_nepali](./sangha_render_13_nepali.png)
- [14_large_text](./sangha_render_14_large_text.png)
- [15_profile](./sangha_render_15_profile.png)
- [16_replies](./sangha_render_16_replies.png)
- [17_moderation](./sangha_render_17_moderation.png)
- [18_contemplation](./sangha_render_18_contemplation.png)
- [19_hindi_115](./sangha_render_19_hindi_115.png)
- [20_nepali_115](./sangha_render_20_nepali_115.png)
