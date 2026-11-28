# AtmaDeepa Multi-Tradition Database & Authoring Architecture (v2)

> **Core Principle:** AtmaDeepa remains **Vedanta-first**. All Eastern Vedic and cultural traditions (Vedas, Itihāsa, Purāṇas, Kathās, Stotras, Yoga/Darśana, Āgama/Pūjā, Nīti/Śāstras) scale cleanly in separate content-engine tables without diluting Core Vedanta or breaking existing features.

---

## 1. Two-Realm & 12-Category Taxonomy

### Realm 1: `CORE_VEDANTA` *(App Priority — Default View)*
| Code | English Title | Sanskrit | Stream |
|---|---|---|---|
| `UPANISHADS` | Major & Minor Upanishads | उपनिषदः | Śruti Prasthāna |
| `BHAGAVAD_GITA` | Bhagavad Gītā | भगवद्गीता | Smṛti Prasthāna |
| `BRAHMA_SUTRAS` | Brahma Sūtras | ब्रह्मसूत्राणि | Nyāya Prasthāna |
| `PRAKARANA_GRANTHAS` | Prakaraṇa Granthas | प्रकरणग्रन्थाः | Foundational Manuals |

### Realm 2: `SACRED_HERITAGE` *(India, Nepal & Himalayan Vedic Culture)*
| Code | English Title | Sanskrit | Examples |
|---|---|---|---|
| `VEDAS` | Vedas & Sūktas | वेदाः | *Rig/Yajur/Sama/Atharva*, *Purusha Sukta*, *Nasadiya Sukta*, *Rudram* |
| `ITIHASA` | Itihāsa (Epics) | इतिहासः | *Valmiki Ramayana*, *Sundarkand*, *Bhanubhakta Ramayana*, *Mahabharata*, *Yoga Vasistha* |
| `PURANAS` | Purāṇas & Māhātmyas | पुराणानि | *Devi Māhātmya (Durga Saptashati / Chandi Path)*, *Bhagavatam*, *Nepal Māhātmya*, *Pashupati Purana* |
| `KATHA` | Kathā (Sacred & Folk Stories) | कथाः | *Swasthani Vrata Katha*, *Satyanarayana Katha*, Nepali & Indian *Lok Kathās*, *Panchatantra*, *Bhakta Charitra* |
| `STOTRAS` | Stotras & Mantras | स्तोत्राणि | *Hanuman Chalisa*, *Sahasranamas*, *Pashupatyashtakam*, *Mahishasura Mardini*, *Kavachas*, *Aartis* |
| `DARSHANA_YOGA` | Darśana & Yoga | दर्शनं योगश्च | *Patanjali Yoga Sutras*, *Hatha Yoga Pradipika*, *Samkhya*, *Narada Bhakti Sutras* |
| `AGAMA_PUJA` | Āgama, Tantra & Pūjā | आगमः पूजा च | *Shiva Sutras*, *Vijnana Bhairava*, Dashain/Tihar/Swasthani/Nitya *Pūjā Vidhi* |
| `NITI_DHARMA` | Nīti, Dharma & Śāstras | नीतिः शास्त्रं च | *Chanakya Niti*, *Vidura Niti*, *Subhashitas*, *16 Samskaras*, *Ayurveda/Jyotisha/Vastu* |

---

## 2. Three Content Engines (Separate Tables by Structure)

Category (`KATHA`, `PURANAS`, etc.) and structure (`SHLOKA_STUDY` vs `DIRECT_READING`) are modeled independently so every tradition uses the right database table and reader UI:

| `contentEngine` | Primary Body Table | Intended Works |
|---|---|---|
| `SHLOKA_STUDY` | `verses` *(existing)* | Vedanta texts, Vedas, Sanskrit Purāṇas (*Durga Saptashati*), Stotras (*Hanuman Chalisa*), Yoga Sutras, Nīti shlokas |
| `DIRECT_READING` | `reading_blocks` *(new)* | *Swasthani Vrata Katha*, Nepali/Indian *Lok Kathā*, prose Purāṇas/Itihāsa, saint biographies, moral fables |
| `RITUAL_VIDHI` | `vidhi_steps` *(new)* | Dashain *Ghatasthapana*, Tihar *Laxmi Pūjā*, *Swasthani Pūjā Vidhi*, *Rudrābhiṣeka*, *Nitya Pūjā* |

---

## 3. Authenticity Tiers & Capability Metadata

Every record in `scriptures` carries explicit classification and capability flags:

- `realm`: `'CORE_VEDANTA'` | `'SACRED_HERITAGE'`
- `contentEngine`: `'SHLOKA_STUDY'` | `'DIRECT_READING'` | `'RITUAL_VIDHI'`
- `authenticityTier`:
  - `'CANONICAL_SHASTRIC'` — Primary Vedic, Upanishadic, Epic, Puranic, or Darśana canon.
  - `'TRADITIONAL_PARAMPARA'` — Revered Vrata, Stotra, or temple Paramparā (*Swasthani*, *Hanuman Chalisa*).
  - `'FOLK_CULTURAL'` — Regional *Lok Kathā*, oral legends, and cultural heritage stories (India & Nepal).
  - `'MORAL_WISDOM'` — Moral fables & didactic stories (*Panchatantra*, *Hitopadesha*, saint anecdotes).
- `hasSanskrit`: `bool` (`false` for vernacular-only stories like Nepali/Hindi *Lok Kathā*)
- `hasShlokas`: `bool` (allows `DIRECT_READING` Kathās to embed optional invocation/phalashruti shlokas)
- `hasChapters`: `bool` (`false` for single standalone stories/stotras that open directly into reading)
- `isLocalized`: `bool`
- `regionOrigin`: `'UNIVERSAL'` | `'NEPAL'` | `'INDIA'` | `'HIMALAYAN'` | `'MITHILA'` | `'NEWAR'`
- `primaryLanguage`: `'sa'` | `'ne'` | `'hi'` | `'en'`
- `availableLanguages`: `List<String>` (e.g. `["ne"]`, `["en","hi","ne"]`)
- `enabledLayers`: JSON map controlling optional study layers (`meaning`, `words`, `anvaya`, `contemplation`, `commentary`)
- `titles`: localized title map (`{"en": "...", "ne": "...", "hi": "...", "sa": "..."}`)

---

## 4. Database Tables Summary (Drift v2 & Firestore)

1. **`scriptures`** *(extended)* — Master catalog with `realm`, `contentEngine`, `authenticityTier`, capability flags, and `titlesJson`.
2. **`chapters`** *(extended)* — Chapter metadata plus `titlesJson`, `vedanticReflectionJson` *(optional chapter-end Vedantic perspective for Kathās & stories)*, and `audioAssetUrl`.
3. **`verses`** *(unchanged)* — Shloka-level study for `SHLOKA_STUDY` scriptures.
4. **`reading_blocks`** *(new)* — Ordered narrative blocks (`PROSE`, `HEADING`, `DIALOGUE`, `EMBEDDED_SHLOKA`, `PHALASHRUTI`, `MORAL`) with `primaryText`, optional `sanskritText`/`transliteration`, `contentTranslationsJson`, and optional `vedanticExplanationJson`.
5. **`vidhi_steps`** *(new)* — Ordered ritual steps (`SAMAGRI`, `SANKALPA`, `PUJA_STEP`, `MANTRA`, `AARTI`, `VISARJANA`) with localized instructions, optional mantra, and optional `vedanticSymbolismJson`.
6. **`user_library_bookmarks` & `user_library_positions`** *(new)* — Non-breaking bookmarks and reading resume positions for `reading_blocks` and `vidhi_steps`, leaving `user_bookmarks`, `user_reading_positions`, and `user_reflections` untouched for `verses`.

---

## 5. Vedantic Priority Guardrails

- **Home, Daily Shloka, Daily Quiz, Concepts, Sadhana:** Scoped strictly to `CORE_VEDANTA` (`isCoreVedanta`).
- **Library (`DarshanamScreen`):** Defaults to `Vedanta` tab; `Sacred Heritage` lives in its own top switcher tab with user-togglable checkboxes for Authenticity Tiers, Format, and Region.
- **Optional Vedantic Explanation on Non-Vedantic Texts:**
  - `SHLOKA_STUDY` non-Vedantic texts (`!isCoreVedanta`): `ReaderScreen` hides empty/disabled grammar layers and shows `Vedantic Explanation` as a **collapsed-by-default expandable card**.
  - `DIRECT_READING` & `RITUAL_VIDHI` texts: `DirectReaderScreen` gives an uninterrupted reading/ritual flow and offers an optional collapsed **Vedantic Explanation** card at the end of each chapter/story.

---

## 6. Authoring Guide (`AtmaDeepa Scripture Studio` v2)

1. Launch Studio (`Start_Scripture_Studio.bat` / `node admin_portal/studio/server.js`).
2. Click **+ Scripture**, choose **Realm** (`Core Vedanta` or `Sacred Heritage`), **Category**, **Content Format** (`SHLOKA_STUDY` / `DIRECT_READING` / `RITUAL_VIDHI`), **Authenticity Tier**, **Region**, and **Capability Checkboxes** (e.g., uncheck `Has Original Sanskrit` for a Nepali folk story).
3. Inside a chapter:
   - **Shloka texts:** Use the Verse Writing Desk or Bulk Paste Shlokas.
   - **Kathā / Prose texts:** Use **+ Add Reading Block** or **Bulk Paste Story** (Nepali/Hindi/English paragraphs—no Sanskrit required), and optionally fill **Chapter Vedantic Reflection**.
   - **Pūjā / Vidhi texts:** Add numbered steps (`SAMAGRI`, `SANKALPA`, `PUJA_STEP`, `MANTRA`, `AARTI`).
4. Run **✓ Health** (automatically applies Sanskrit checks *only* to `SHLOKA_STUDY` with `hasSanskrit: true`) and publish via **☁ Sync & Publish**.
