# Localization and visual system

Updated 18 October 2026 after the light, minimal UI revision.

**24 October typography update:** the user requested bundled Mulish for English
and Noto Serif Devanagari for Devanagari UI/body text. This supersedes the older
font roles below. Independent interface and study language behavior is retained.
See [the typography/launch implementation](22_RESEARCH_LED_UI_IMPLEMENTATION.md)
and [the latest dark glass override](23_DARK_GLASS_APP_REDESIGN.md) for materials,
palette, five-tab navigation and blurred pop-outs. Older opaque-card rules below
are superseded by that explicit user direction.
The latest approved palette is dark terracotta/clay with a pale ivory Light
variant, adapting Geeta Vedanta's warmth while retaining glassmorphism.

## Language model

The application has two independent language choices:

1. **Interface language** — English (default), Hindi, or Nepali. This changes navigation, actions, settings, headings and supporting UI copy.
2. **Reading language** — English, Hindi, or Nepali, selected inside the Reader. This changes meaning, word explanations, commentary and contemplation without changing the interface language.

The Sanskrit source always stays in Devanagari, independently of both language selectors. IAST transliteration is a separate optional layer available in every interface language. English uses concise IAST for principal Vedantic terms; navigation, actions, settings and supporting interface copy use English. Hindi and Nepali use Sanskrit terms for principal destinations and section names, with natural Hindi or Nepali for explanatory copy. Canonical words, Anvaya and original verse text retain their Sanskrit script.

For production, use Flutter's generated localization workflow with one ARB bundle per interface locale (`app_en.arb`, `app_hi.arb`, and `app_ne.arb`). Keep editorial scripture translations out of ARB files. They belong to the versioned content model because they require source attribution, review, and independent publishing.

The Stage 1 app separates these concerns in `AppController`: `uiLanguage` and `readingLanguage` are persisted independently. UI copy is centralized in `UiCopy`, Material localizations are enabled for all three locales, and the reader consumes optional locale-specific content fields. `AtmaText(translate: false)` and `displayText` without translation preserve content verbatim; the English interface script filter must never apply to canonical or translated study content. The original verse is rendered directly with Sanskrit locale and the bundled scripture font.

## Localized scripture contract

Each passage may add reviewed translations without changing the reader widgets:

```json
{
  "sanskritVerse": "…",
  "transliteration": "…",
  "translations": {
    "hi": {
      "meaning": "…",
      "commentary": "…",
      "contemplation": "…",
      "words": [{ "directMeaning": "…", "grammaticalRole": "…" }]
    },
    "ne": {
      "meaning": "…",
      "commentary": "…",
      "contemplation": "…",
      "words": [{ "directMeaning": "…", "grammaticalRole": "…" }]
    }
  }
}
```

The current fixture contains Sanskrit originals and English study copy, but not a verified Hindi or Nepali edition. When the user chooses a missing edition, the Reader keeps the Sanskrit unchanged, shows the English study fallback, and states that clearly. It never labels unreviewed or absent copy as a Hindi/Nepali translation.

## Visual direction

- **Primary appearance:** warm ivory canvas, white reading surfaces, deep vermilion actions, and restrained antique-gold accents.
- **Structure:** one concise label in navigation; explanations appear inside the opened page. Bilingual stacked menu labels are intentionally removed.
- **Typography:** bundled Noto Sans for Latin/IAST UI, Noto Sans Devanagari for Hindi and Nepali controls, and Noto Serif Devanagari for Sanskrit scripture. All are local assets under the SIL Open Font License so the reading experience is stable offline.
- **Surfaces:** fine outlines, very low or no elevation, 12–22 dp radii, generous whitespace, and a single visual primary action per page.
- **Reader:** Sanskrit remains the visual center. Meaning-language control is visible before the verse cards; optional layers keep the existing reorder/visibility behavior.
- **Density:** Sanskrit uses 1.45 line height and study prose uses 1.5, with 16 dp card padding and 12 dp section gaps. Devanagari marks retain font ascent/descent space. Accessible text scaling remains enabled; word rows stack vertically at large scale.
- **Section colors:** `AtmaTone` provides gold for scripture, teal for meanings, blue for word study/Anvaya, plum for commentary and sage for contemplation. Use the same subtle surfaces, borders and heading colors in saved verses, vocabulary, concepts and Acharya.
- **Word study:** match the Kotlin two-column 42/58 layout: Sanskrit plus IAST on the left, meaning plus grammar on the right. Meanings are immediately visible; tapping a row toggles an inspected-word card above the complete list.
- **Dark theme:** retained as a secondary Temple Night option. New installations default to the light theme.

The selected Noto Devanagari family covers Devanagari, Vedic extensions, and the Hindi/Nepali/Sanskrit use cases in this application. The repository includes its OFL license in `assets/fonts/OFL-Noto.txt`.
