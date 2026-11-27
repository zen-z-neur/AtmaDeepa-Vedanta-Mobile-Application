# AtmaDeepa Cloud Data (`cloud_data/`)

This folder holds all large media, scripture corpora, and audio assets externalized from the Android APK bundle so the app binary stays small while remaining 100% offline-capable once synced into App Data (`atmadeepa_assets/`).

## Layout
- `content/ui_fixture.json.gz` — Gzip-compressed scripture corpus (downloaded on first launch)
- `content/quiz_references.json.gz` — Gzip-compressed daily quiz passage references (downloaded on first launch)
- `covers/` — Scripture cover artwork (downloaded on first launch)
- `concepts/` — Vedantic concept illustrations (downloaded on first launch)
- `inner_states/` — Inner state guidance artwork (downloaded on first launch)
- `audio/tanpura_chant_bg.mp3` & `audio/sadhana/music/veena.mp3` — Core chanting tanpura & default Sadhana track (downloaded on first launch)
- `audio/sadhana/music/*.mp3` — Additional Sadhana tracks (downloaded on-demand when selected)
- `audio/shlokas/` & `Scriptures/` — Cloud archive / supplemental assets
- `manifest.json` — Byte sizes and SHA-256 checksums for all cloud assets

## Totals
- Required first-launch download: **64.27 MB** (72 files)
- On-demand Sadhana music: **33.20 MB** (8 files)

## Publishing to GitHub
Push `cloud_data/` to the `main` branch of `zen-z-neur/AtmaDeepa-Vedanta-Mobile-Application` so raw URLs resolve at:
`https://raw.githubusercontent.com/zen-z-neur/AtmaDeepa-Vedanta-Mobile-Application/main/cloud_data/<path>`
