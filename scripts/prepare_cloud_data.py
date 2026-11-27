import gzip
import hashlib
import json
import os
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ASSETS_DIR = ROOT / "atmadeepa" / "assets"
CLOUD_DIR = ROOT / "cloud_data"
MANIFEST_DART = ROOT / "atmadeepa" / "lib" / "services" / "cloud_asset_manifest.g.dart"

DEFAULT_REQUIRED_MUSIC = "classical_indian/raag_bhairav.mp3"


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def move_tree(src: Path, dst: Path) -> None:
    if not src.exists():
        return
    dst.mkdir(parents=True, exist_ok=True)
    for item in src.iterdir():
        target = dst / item.name
        if item.is_dir():
            move_tree(item, target)
        else:
            target.parent.mkdir(parents=True, exist_ok=True)
            if target.exists():
                target.unlink()
            shutil.move(str(item), str(target))
    if src.exists() and not any(src.iterdir()):
        src.rmdir()


def move_file(src: Path, dst: Path) -> None:
    if not src.exists():
        return
    dst.parent.mkdir(parents=True, exist_ok=True)
    if dst.exists():
        dst.unlink()
    shutil.move(str(src), str(dst))


def compress_json_move(src: Path, dst_gz: Path) -> None:
    if not src.exists():
        return
    dst_gz.parent.mkdir(parents=True, exist_ok=True)
    raw = src.read_bytes()
    compressed = gzip.compress(raw, compresslevel=9, mtime=0)
    dst_gz.write_bytes(compressed)
    src.unlink()


def main() -> None:
    CLOUD_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Move heavy folders out of atmadeepa/assets/ into cloud_data/
    for folder in ["Scriptures", "covers", "concepts", "inner_states"]:
        move_tree(ASSETS_DIR / folder, CLOUD_DIR / folder)

    # 2. Move heavy audio out of atmadeepa/assets/audio/ into cloud_data/audio/
    move_file(
        ASSETS_DIR / "audio" / "tanpura_chant_bg.mp3",
        CLOUD_DIR / "audio" / "tanpura_chant_bg.mp3",
    )
    move_tree(
        ASSETS_DIR / "audio" / "sadhana" / "music",
        CLOUD_DIR / "audio" / "sadhana" / "music",
    )
    move_tree(
        ASSETS_DIR / "audio" / "shlokas",
        CLOUD_DIR / "audio" / "shlokas",
    )

    # 3. Compress large JSON corpora and remove raw copies from atmadeepa/assets/content/
    compress_json_move(
        ASSETS_DIR / "content" / "ui_fixture.json",
        CLOUD_DIR / "content" / "ui_fixture.json.gz",
    )
    compress_json_move(
        ASSETS_DIR / "content" / "quiz_references.json",
        CLOUD_DIR / "content" / "quiz_references.json.gz",
    )

    # 4. Build manifest entries
    required_entries = []
    on_demand_entries = []

    def add_entry(bucket: list, key: str, cloud_rel: str) -> None:
        file_path = CLOUD_DIR / cloud_rel
        if not file_path.exists():
            raise FileNotFoundError(f"Missing cloud asset: {file_path}")
        bucket.append(
            {
                "key": key,
                "cloudPath": cloud_rel.replace("\\", "/"),
                "bytes": file_path.stat().st_size,
                "sha256": sha256_file(file_path),
            }
        )

    # Compressed content corpora
    add_entry(
        required_entries,
        "assets/content/ui_fixture.json.gz",
        "content/ui_fixture.json.gz",
    )
    add_entry(
        required_entries,
        "assets/content/quiz_references.json.gz",
        "content/quiz_references.json.gz",
    )

    # Covers (.jpg canonical covers), concepts, inner_states (sorted deterministically)
    for folder in ["covers", "concepts", "inner_states"]:
        folder_path = CLOUD_DIR / folder
        allowed_exts = {".jpg", ".jpeg"} if folder == "covers" else {".jpg", ".jpeg", ".png", ".webp"}
        for f in sorted(folder_path.iterdir(), key=lambda p: p.name.lower()):
            if f.is_file() and f.suffix.lower() in allowed_exts:
                add_entry(
                    required_entries,
                    f"assets/{folder}/{f.name}",
                    f"{folder}/{f.name}",
                )

    # Required audio: tanpura background, music sources.json, default classical Indian track
    add_entry(
        required_entries,
        "assets/audio/tanpura_chant_bg.mp3",
        "audio/tanpura_chant_bg.mp3",
    )
    add_entry(
        required_entries,
        "assets/audio/sadhana/music/sources.json",
        "audio/sadhana/music/sources.json",
    )
    add_entry(
        required_entries,
        f"assets/audio/sadhana/music/{DEFAULT_REQUIRED_MUSIC}",
        f"audio/sadhana/music/{DEFAULT_REQUIRED_MUSIC}",
    )

    # On-demand Sadhana music tracks (grouped in category folders)
    music_dir = CLOUD_DIR / "audio" / "sadhana" / "music"
    for f in sorted(music_dir.rglob("*.mp3"), key=lambda p: p.relative_to(music_dir).as_posix().lower()):
        rel = f.relative_to(music_dir).as_posix()
        if rel == DEFAULT_REQUIRED_MUSIC:
            continue
        add_entry(
            on_demand_entries,
            f"assets/audio/sadhana/music/{rel}",
            f"audio/sadhana/music/{rel}",
        )

    total_required_bytes = sum(e["bytes"] for e in required_entries)
    total_on_demand_bytes = sum(e["bytes"] for e in on_demand_entries)

    manifest = {
        "version": "2.0.0",
        "totalRequiredBytes": total_required_bytes,
        "totalOnDemandBytes": total_on_demand_bytes,
        "requiredAssets": required_entries,
        "onDemandAssets": on_demand_entries,
    }
    (CLOUD_DIR / "manifest.json").write_text(
        json.dumps(manifest, indent=2) + "\n", encoding="utf-8"
    )

    # 5. Generate Dart constants
    lines = [
        "// GENERATED CODE - DO NOT MODIFY BY HAND.",
        "// Run `python scripts/prepare_cloud_data.py` after updating cloud_data/.",
        "",
        f"const String kCloudManifestVersion = '2.0.0';",
        f"const int kTotalRequiredCloudBytes = {total_required_bytes};",
        "",
        "const List<String> kRequiredCloudAssets = <String>[",
    ]
    for e in required_entries:
        lines.append(f"  '{e['key']}',")
    lines.append("];")
    lines.append("")
    lines.append("const List<String> kOnDemandCloudAssets = <String>[")
    for e in on_demand_entries:
        lines.append(f"  '{e['key']}',")
    lines.append("];")
    lines.append("")
    lines.append("const Map<String, int> kCloudAssetByteSizes = <String, int>{")
    for e in [*required_entries, *on_demand_entries]:
        lines.append(f"  '{e['key']}': {e['bytes']},")
    lines.append("};")
    lines.append("")

    MANIFEST_DART.write_text("\n".join(lines), encoding="utf-8")

    # 6. Write README.md
    readme = f"""# AtmaDeepa Cloud Data (`cloud_data/`)

This folder holds all large media, scripture corpora, and audio assets externalized from the Android APK bundle so the app binary stays small while remaining 100% offline-capable once synced into App Data (`atmadeepa_assets/`).

## Layout
- `content/ui_fixture.json.gz` — Gzip-compressed scripture corpus (downloaded on first launch)
- `content/quiz_references.json.gz` — Gzip-compressed daily quiz passage references (downloaded on first launch)
- `covers/` — Scripture cover artwork (downloaded on first launch)
- `concepts/` — Vedantic concept illustrations (downloaded on first launch)
- `inner_states/` — Inner state guidance artwork (downloaded on first launch)
- `audio/tanpura_chant_bg.mp3` & `audio/sadhana/music/{DEFAULT_REQUIRED_MUSIC}` — Core chanting tanpura & default Sadhana track (downloaded on first launch)
- `audio/sadhana/music/<category>/*.mp3` — Additional Sadhana tracks organized by category (downloaded on-demand when selected)
- `audio/shlokas/` & `Scriptures/` — Cloud archive / supplemental assets
- `manifest.json` — Byte sizes and SHA-256 checksums for all cloud assets

## Totals
- Required first-launch download: **{total_required_bytes / (1024 * 1024):.2f} MB** ({len(required_entries)} files)
- On-demand Sadhana music: **{total_on_demand_bytes / (1024 * 1024):.2f} MB** ({len(on_demand_entries)} files)

## Publishing to GitHub
Push `cloud_data/` to the `main` branch of `zen-z-neur/AtmaDeepa-Vedanta-Mobile-Application` so raw URLs resolve at:
`https://raw.githubusercontent.com/zen-z-neur/AtmaDeepa-Vedanta-Mobile-Application/main/cloud_data/<path>`
"""
    (CLOUD_DIR / "README.md").write_text(readme, encoding="utf-8")

    print(
        f"Prepared cloud_data/: required={len(required_entries)} files "
        f"({total_required_bytes / (1024 * 1024):.2f} MB), "
        f"onDemand={len(on_demand_entries)} files "
        f"({total_on_demand_bytes / (1024 * 1024):.2f} MB)."
    )


if __name__ == "__main__":
    main()
