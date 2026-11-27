"""Reusable, resumable batch audio generator for AtmaDeepa shlokas using Vagdhenu.

Generates 24 kHz WAVs via Vagdhenu on CUDA, converts them to Ogg/Opus (.ogg)
for minimal storage/bandwidth, deletes temporary WAVs, and updates
assets/audio/shlokas/manifest.json.

Usage:
  python tool/generate_shloka_audio.py --scripture gita
  python tool/generate_shloka_audio.py --scripture my_stotra --shard path/to/shard.json
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
import urllib.request
from pathlib import Path

import soundfile as sf

VAGDHENU_DIR = Path(r"c:\Users\CYBORG\Desktop\sanskrit chant\vagdhenu")
VAGDHENU_PY = VAGDHENU_DIR / ".venv" / "Scripts" / "python.exe"
ASSETS_SHLOKAS_DIR = Path(__file__).resolve().parent.parent / "assets" / "audio" / "shlokas"
MANIFEST_PATH = ASSETS_SHLOKAS_DIR / "manifest.json"

GITA_URL = "https://raw.githubusercontent.com/gita/gita/main/data/verse.json"
VERSE_NUM_RE = re.compile(r"[।|]{1,2}\s*\d+[\.\d]*\s*[।|]{0,2}")


def clean_gita_padas(text: str) -> list[str]:
    """Split Gita Devanagari verse text into clean padas without verse numbers."""
    cleaned = VERSE_NUM_RE.sub("", text)
    lines = [line.strip() for line in cleaned.splitlines() if line.strip()]
    return lines


def build_gita_items() -> list[dict]:
    """Fetch all Bhagavad Gita verses and format them for Vagdhenu."""
    print(f"Fetching Bhagavad Gita verses from {GITA_URL} ...")
    with urllib.request.urlopen(GITA_URL, timeout=30) as resp:
        verses = json.loads(resp.read().decode("utf-8"))

    items: list[dict] = []
    for v in verses:
        ch = int(v["chapter_number"])
        vs = int(v["verse_number"])
        stem = f"{ch:02d}_{vs:03d}"
        padas = clean_gita_padas(v["text"])
        if not padas:
            continue
        items.append({
            "id": f"gita_{stem}",
            "stem": stem,
            "meter": "anushtubh",
            "padas": padas,
            "seed": 60,
            "no_sandhi": True,
            "out": f"{stem}.wav",
        })
    return items


def load_manifest() -> dict:
    if MANIFEST_PATH.exists():
        return json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    return {}


def save_manifest(manifest: dict) -> None:
    MANIFEST_PATH.parent.mkdir(parents=True, exist_ok=True)
    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding="utf-8")


def render_batch(batch: list[dict], wav_dir: Path, out_dir: Path, scripture: str, manifest: dict) -> None:
    """Render one batch of verses to WAV, convert to Ogg/Opus, and update manifest."""
    wav_dir.mkdir(parents=True, exist_ok=True)
    shard_file = wav_dir / "batch_shard.json"
    results_file = wav_dir / "batch_results.json"

    shard_payload = [
        {k: v for k, v in item.items() if k != "stem"}
        for item in batch
    ]
    shard_file.write_text(json.dumps(shard_payload, ensure_ascii=False, indent=2), encoding="utf-8")

    env = os.environ.copy()
    env["PYTHONPATH"] = f"{VAGDHENU_DIR / 'src'};{VAGDHENU_DIR / 'BigVGAN'}"

    cmd = [
        str(VAGDHENU_PY),
        str(VAGDHENU_DIR / "src" / "render.py"),
        "--shard", str(shard_file),
        "--results", str(results_file),
        "--outdir", str(wav_dir),
    ]
    subprocess.run(cmd, cwd=str(VAGDHENU_DIR), env=env, check=True)

    scripture_manifest = manifest.setdefault(scripture, {})
    for item in batch:
        stem = item["stem"]
        wav_path = wav_dir / item["out"]
        if not wav_path.exists():
            print(f"[WARN] Missing WAV for {stem}")
            continue
        ogg_name = f"{stem}.ogg"
        ogg_path = out_dir / ogg_name
        data, sr = sf.read(str(wav_path))
        sf.write(str(ogg_path), data, sr, format="OGG", subtype="OPUS")
        wav_path.unlink(missing_ok=True)
        scripture_manifest[stem] = f"assets/audio/shlokas/{scripture}/{ogg_name}"

    save_manifest(manifest)


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate Ogg/Opus shloka audio for AtmaDeepa.")
    parser.add_argument("--scripture", required=True, help="Scripture folder name (e.g. gita)")
    parser.add_argument("--shard", help="Optional custom shard JSON path (for non-Gita scriptures)")
    parser.add_argument("--batch-size", type=int, default=25, help="Verses per render.py batch (default: 25)")
    args = parser.parse_args()

    out_dir = ASSETS_SHLOKAS_DIR / args.scripture
    out_dir.mkdir(parents=True, exist_ok=True)

    if args.shard:
        raw = json.loads(Path(args.shard).read_text(encoding="utf-8"))
        items = []
        for item in raw:
            stem = Path(item["out"]).stem
            items.append({**item, "stem": stem})
    elif args.scripture == "gita":
        items = build_gita_items()
    else:
        print(f"No built-in fetcher for '{args.scripture}'. Pass --shard <path>.", file=sys.stderr)
        return 1

    manifest = load_manifest()
    scripture_manifest = manifest.setdefault(args.scripture, {})

    pending = []
    for item in items:
        ogg_path = out_dir / f"{item['stem']}.ogg"
        if ogg_path.exists() and ogg_path.stat().st_size > 0:
            scripture_manifest.setdefault(
                item["stem"],
                f"assets/audio/shlokas/{args.scripture}/{item['stem']}.ogg",
            )
            continue
        pending.append(item)

    save_manifest(manifest)
    print(f"[{args.scripture}] Total: {len(items)}, Already done: {len(items) - len(pending)}, Pending: {len(pending)}")

    if not pending:
        print("All verses already generated!")
        return 0

    with tempfile.TemporaryDirectory(prefix=f"vagdhenu_{args.scripture}_") as tmp:
        wav_dir = Path(tmp)
        for i in range(0, len(pending), args.batch_size):
            batch = pending[i : i + args.batch_size]
            print(f"\n--- Batch {i // args.batch_size + 1} ({i + 1}..{i + len(batch)} of {len(pending)}) ---")
            render_batch(batch, wav_dir, out_dir, args.scripture, manifest)

    print(f"\nCompleted {args.scripture}! Saved to {out_dir}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
