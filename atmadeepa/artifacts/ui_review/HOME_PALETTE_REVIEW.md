# Shared Home action palette review

Date: 1 November 2026.

The original Home button gradients are the shared action reference: Dark #E9783D → #B94728; Light #E86A35 → #C84926.
The palette lives in `AtmaColors.actionColors`; direction lives in `actionGradientPattern`. Primary buttons, icon buttons, selected custom filters, chant controls and the Sangha floating action use `actionFill(context)`. Accent text and icons derive from that palette, with a deeper derived shade for Light-mode reading contrast.

Verified: static analysis clean; 8 palette and hover tests passed; 7 Sangha scenarios passed; final 34-screen rendered review passed in both themes.
The sweep also fixed a Settings expansion/scroll storage collision when revisiting after a theme change.

## Captures

- [orange_dark_acharya.png](orange_dark_acharya.png)
- [orange_dark_concepts.png](orange_dark_concepts.png)
- [orange_dark_darshanam.png](orange_dark_darshanam.png)
- [orange_dark_dictionary.png](orange_dark_dictionary.png)
- [orange_dark_dipaHub.png](orange_dark_dipaHub.png)
- [orange_dark_home.png](orange_dark_home.png)
- [orange_dark_profile.png](orange_dark_profile.png)
- [orange_dark_reader.png](orange_dark_reader.png)
- [orange_dark_sangha.png](orange_dark_sangha.png)
- [orange_dark_sanghaCircle.png](orange_dark_sanghaCircle.png)
- [orange_dark_sanghaSaved.png](orange_dark_sanghaSaved.png)
- [orange_dark_sanghaThread.png](orange_dark_sanghaThread.png)
- [orange_dark_saved.png](orange_dark_saved.png)
- [orange_dark_scripture.png](orange_dark_scripture.png)
- [orange_dark_search.png](orange_dark_search.png)
- [orange_dark_settings.png](orange_dark_settings.png)
- [orange_dark_wordDetail.png](orange_dark_wordDetail.png)
- [orange_light_acharya.png](orange_light_acharya.png)
- [orange_light_concepts.png](orange_light_concepts.png)
- [orange_light_darshanam.png](orange_light_darshanam.png)
- [orange_light_dictionary.png](orange_light_dictionary.png)
- [orange_light_dipaHub.png](orange_light_dipaHub.png)
- [orange_light_home.png](orange_light_home.png)
- [orange_light_profile.png](orange_light_profile.png)
- [orange_light_reader.png](orange_light_reader.png)
- [orange_light_sangha.png](orange_light_sangha.png)
- [orange_light_sanghaCircle.png](orange_light_sanghaCircle.png)
- [orange_light_sanghaSaved.png](orange_light_sanghaSaved.png)
- [orange_light_sanghaThread.png](orange_light_sanghaThread.png)
- [orange_light_saved.png](orange_light_saved.png)
- [orange_light_scripture.png](orange_light_scripture.png)
- [orange_light_search.png](orange_light_search.png)
- [orange_light_settings.png](orange_light_settings.png)
- [orange_light_wordDetail.png](orange_light_wordDetail.png)
