# AtmaDeepa scripture corpus status

This is the launch inventory for the canonical fixture in
`atmadeepa/assets/content/ui_fixture.json`. “Present” means a canonical text unit
exists; it does **not** mean the legacy translation is approved. The strict
release gate is `node backend/scripts/audit_release.js`.

The separate generated editorial draft now contains all 4,321 pinned units
across the 23 scriptures. It is intentionally not the active fixture: missing
English, Hindi, and Nepali fields remain `draft`, and publication stays blocked
until the strict release audit reports zero errors. Rebuild it with
`node backend/scripts/build_corpus_draft.js`.

Legacy Hindi and Nepali rows are demoted to `draft` in that generated corpus
unless they belong to a previously re-edited set or an explicit curation overlay
marks them reviewed. Source metadata alone can therefore never promote legacy
machine-like wording into a publishable release.

| Scripture | Canonical unit / recension | Present | Target | Editorial state |
|---|---|---:|---:|---|
| Isha Upanishad | Madhyandina mantra | 18 | 18 | Re-edited EN/HI/NE; strict draft audit passes |
| Mandukya Upanishad | mantra | 12 | 12 | Exact 12-mantra Sanskrit revision pinned; re-edited EN/HI/NE; strict audit passes |
| Katha Upanishad | mantra, six vallis | 119 | 119 | Exact 119-unit Sanskrit witness pinned; two embedded-link artifacts in 3.2/3.11 corrected and regression-tested; vallis 1–4 (86/119) fully re-edited in EN/HI/NE; 132 strict locale-review errors remain in vallis 5–6 |
| Kena Upanishad | mantra/prose passage | 35 | 35 | Re-edited EN/HI/NE; strict draft audit passes |
| Mundaka Upanishad | mantra, six khandas | 64 | 64 | Exact 64-mantra Sanskrit witness pinned; English, Hindi, Nepali, commentary, and contemplation fully re-edited; strict draft audit passes |
| Chandogya Upanishad | 631 source-addressed khanda passages | 45 | 631 | Exact 631-passage Sanskrit staging pinned; fixture replacement and translations remain |
| Brihadaranyaka Upanishad | Kanva brahmana passage | 8 | 435 | Exact 435-passage Sanskrit staging pinned from the collated Kanva comparison witness; fixture replacement and translations remain |
| Taittiriya Upanishad | anuvaka, three vallis | 31 | 31 | Complete 31-anuvaka Sanskrit staging pinned, with all six internal sections of 3.10 restored from the Government of India Vedic Heritage witness; English, Hindi, Nepali, commentary, and contemplation fully re-edited; strict draft audit passes |
| Aitareya Upanishad | khanda passage | 33 | 33 | Exact three-adhyaya Sanskrit witness pinned; English, Hindi, Nepali, commentary, and contemplation fully re-edited; strict draft audit passes |
| Bhagavad Gita | standard 700-verse vulgate | 701 | 700 | Exact 700-unit Sanskrit witness pinned; fixture recension/address correction required |
| Brahma Sutras | Shankara/Advaita enumeration | 545 | 555 | Exact 555-sutra Sanskrit staging pinned from the Advaita Sutrapatha comparison witness; fixture replacement and translations remain |
| Vivekachudamani | received 580-verse text | 7 | 580 | Exact 580-verse Sanskrit staging pinned from the standard comparison witness; fixture replacement and translations remain |
| Tattvabodha | prose teaching section | 38 | 38 | Full-source 38-section staging pinned; duplicate/orthographic source defects documented against a comparison witness; misaligned legacy English plus Hindi, Nepali, commentary, and contemplation fully re-edited; strict draft audit passes |
| Prashna Upanishad | mantra/prose passage | 67 | 67 | Complete 67-unit Sanskrit text pinned, with damaged 2.4 and questions 3–6 collated against Government of India and Sringeri-derived witnesses; English, Hindi, Nepali, commentary, and contemplation fully re-edited; strict draft audit passes |
| Shvetashvatara Upanishad | mantra | 113 | 113 | Sanskrit collated against scholarly and Government of India witnesses; all 113 English, Hindi, Nepali, commentary, and contemplation records fully re-edited; strict draft audit passes |
| Kaivalya Upanishad | two-khanda Atharvaveda edition | 25 | 26 | Complete 26-unit draft, including corrected 25/26 split; re-edited EN/HI/NE; strict draft audit passes |
| Atmabodha | received 68-verse text | 26 | 68 | Missing 42 units; translations quarantined |
| Aparokshanubhuti | received 144-verse text | 5 | 144 | Missing 139 units; translations quarantined |
| Drig-Drishya-Viveka | received 46-verse text | 26 | 46 | Missing 20 units; translations quarantined |
| Nirvana Shatkam | six-verse text | 6 | 6 | Re-edited EN/HI/NE; strict audit passes |
| Bhaja Govindam | 31-verse popular edition | 31 | 31 | Sanskrit witness pinned with page paratext separated and two documented transcription slips normalized; English, Hindi, Nepali, commentary, and contemplation fully re-edited; strict draft audit passes |
| Ashtavakra Gita | twenty chapters | 9 | 298 | Missing 289 units; translations quarantined |
| Avadhuta Gita | 271-verse, eight-chapter edition | 7 | 271 | Missing 264 units; translations quarantined |

## Source and review rules

- Sanskrit is checked against the exact edition listed in
  `scripture_inventory.json`; variant readings are recorded instead of silently
  mixing recensions.
- Hindi and Nepali are original AtmaDeepa translations from Sanskrit.
  Public-domain English editions are comparison witnesses, not input to an
  automatic translation service.
- Every reviewed locale must include meaning, Vedantic explanation,
  verse-specific nididhyasana, natural word order, localized word glosses, and
  source attribution.
- The retired Google Translate populator cannot run. A corpus with a missing
  unit, missing source, untranslated text, duplicated contemplation, or an
  unreviewed locale cannot be prepared for publication.
- Existing reviewed records are merged into the complete draft by canonical
  address, documented legacy alias, explicit shloka number, or unique Sanskrit
  match. Tattvabodha alone uses one-to-one source order because its chapters
  are application editorial groupings rather than textual divisions.

## Important edition decisions

- Bhagavad Gita uses the standard 700-verse enumeration. The separate Arjuna
  question printed as 13.1 in some editions must be represented without turning
  the corpus into an accidental 701-verse hybrid.
- Aitareya is retained as three adhyayas containing 23, 6, and 4 passages. The
  source page numbers passages locally inside khandas, so the extractor applies
  this documented chapter division instead of flattening all 33 records.
- Brahma Sutras uses the 555-sutra Shankara/Advaita enumeration, matching this
  application's stated Vedanta orientation. The licensed Wikisource witness
  combines ten aphorisms and numbers 545; the staged source aligns it with a
  public-domain Sanskrit Sutrapatha that explicitly addresses all 555. No
  modern translation or commentary from the comparison witness is copied.
- Vivekachudamani uses the standard 580-verse numbering. The Wikisource page
  contains duplicate and missing addresses, so the staged Sanskrit follows a
  complete 580-verse comparison witness; its modern headings, word meanings,
  translation, and commentary are excluded.
- Chandogya retains all 631 passages explicitly addressed by the cited
  eight-page witness. The frequently quoted 627-mantra total is a different
  grouping convention; 629- and 631-passage editions are also attested. The
  application uses the source-addressed 631-passage division so that no valid
  Sanskrit passage is dropped merely to reach a headline count.
- Brihadaranyaka uses the 435-passage Kanva division. The cited Wikisource
  witness repeats and separates material into 442 records and omits the printed
  address 3.9.28; the staged source follows a documented 435-passage Kanva
  collation while excluding all modern translations and commentary.
- Avadhuta Gita uses the cited Sanskrit Wikisource edition with chapter counts
  76, 40, 46, 25, 32, 27, 15, and 10 (271 total). Other editions have different
  eighth-chapter material and must not be merged into it silently.
