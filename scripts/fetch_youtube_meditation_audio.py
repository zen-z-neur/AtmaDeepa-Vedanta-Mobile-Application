"""Fetch, excerpt, master, and catalog free/CC meditation music from YouTube.

Downloads audio-only excerpts into a temporary directory (deleted on exit),
masters them as 128 kbps stereo MP3s normalized to -24 LUFS with gentle fade-in
and fade-out, saves them into category folders under
cloud_data/audio/sadhana/music/, and writes sources.json.
"""

from __future__ import annotations

import hashlib
import json
import re
import subprocess
import sys
import tempfile
from dataclasses import dataclass
from pathlib import Path
from typing import Sequence

import imageio_ffmpeg

ROOT = Path(__file__).resolve().parent.parent
MUSIC_DIR = ROOT / "cloud_data" / "audio" / "sadhana" / "music"
SOURCES_JSON = MUSIC_DIR / "sources.json"

LEGACY_FILES = [
    "veena.mp3",
    "dikshitar.mp3",
    "tanpura.mp3",
    "himalayan_atmosphere.mp3",
    "meditation_impromptu.mp3",
    "first_light.mp3",
    "morning.mp3",
    "harp.mp3",
    "calmant.mp3",
]


@dataclass(frozen=True)
class TrackSpec:
    id: str
    category: str
    category_folder: str
    title: str
    artist: str
    youtube_id: str
    license: str
    license_url: str
    start: int
    duration: int

    @property
    def source_url(self) -> str:
        return f"https://www.youtube.com/watch?v={self.youtube_id}"

    @property
    def rel_asset(self) -> str:
        return f"{self.category_folder}/{self.id}.mp3"


TRACKS: Sequence[TrackSpec] = [
    # Classical Indian
    TrackSpec(
        id="raag_bhairav",
        category="Classical Indian",
        category_folder="classical_indian",
        title="Raag Bhairav",
        artist="Madhuvanti Pal",
        youtube_id="lOWlToiC2QA",
        license="CC BY 3.0",
        license_url="https://creativecommons.org/licenses/by/3.0/",
        start=30,
        duration=180,
    ),
    TrackSpec(
        id="bansuri_peace",
        category="Classical Indian",
        category_folder="classical_indian",
        title="Free Flute Background Music (Bansuri)",
        artist="Hits Nepal",
        youtube_id="5TStK8S_zFQ",
        license="CC BY 3.0",
        license_url="https://creativecommons.org/licenses/by/3.0/",
        start=10,
        duration=180,
    ),
    TrackSpec(
        id="sitar_jaijaiwanti",
        category="Classical Indian",
        category_folder="classical_indian",
        title="Raag Jaijaiwanti (Sitar Recital)",
        artist="Ustad Ashraf Sharif Khan / Classic Instrumentals",
        youtube_id="vzXYv3TpcyA",
        license="CC BY 3.0",
        license_url="https://creativecommons.org/licenses/by/3.0/",
        start=15,
        duration=180,
    ),
    TrackSpec(
        id="santoor_bairagi",
        category="Classical Indian",
        category_folder="classical_indian",
        title="Raag Bairagi on Santoor",
        artist="Ninad Daithankar (Raaggiri)",
        youtube_id="2DKEQxhTLfk",
        license="CC BY 3.0",
        license_url="https://creativecommons.org/licenses/by/3.0/",
        start=20,
        duration=180,
    ),
    TrackSpec(
        id="raag_bhoopali",
        category="Classical Indian",
        category_folder="classical_indian",
        title="Raag Bhoopali",
        artist="Madhuvanti Pal",
        youtube_id="MMraLrmKz1g",
        license="CC BY 3.0",
        license_url="https://creativecommons.org/licenses/by/3.0/",
        start=30,
        duration=180,
    ),
    TrackSpec(
        id="tanpura_drone",
        category="Classical Indian",
        category_folder="classical_indian",
        title="C Scale Tanpura Drone",
        artist="Priyanka Bhattacharjee",
        youtube_id="OIYoGETRLeE",
        license="CC BY 3.0",
        license_url="https://creativecommons.org/licenses/by/3.0/",
        start=15,
        duration=120,
    ),
    # Modern Ambient
    TrackSpec(
        id="tibetan_bowls",
        category="Modern ambient",
        category_folder="modern_ambient",
        title="Tibetan Bowls Meditation",
        artist="Liborio Conti",
        youtube_id="Y-TJ9USyqi4",
        license="Free Commercial License",
        license_url="https://www.no-copyright-music.com/",
        start=10,
        duration=180,
    ),
    TrackSpec(
        id="ambient_432hz",
        category="Modern ambient",
        category_folder="modern_ambient",
        title="Relaxing Music 432 Hz",
        artist="Liborio Conti",
        youtube_id="8Xw5f8CuQ5c",
        license="Free Commercial License",
        license_url="https://www.no-copyright-music.com/",
        start=20,
        duration=180,
    ),
    TrackSpec(
        id="tranquil_reflections",
        category="Modern ambient",
        category_folder="modern_ambient",
        title="Tranquil Reflections",
        artist="Liborio Conti",
        youtube_id="ltL4gf3faqM",
        license="Free Commercial License",
        license_url="https://www.no-copyright-music.com/",
        start=10,
        duration=180,
    ),
    # Modern Piano & Strings
    TrackSpec(
        id="solace",
        category="Modern piano & strings",
        category_folder="modern_instrumental",
        title="Solace",
        artist="Scott Buckley",
        youtube_id="nTtln5hekqw",
        license="CC BY 4.0",
        license_url="https://creativecommons.org/licenses/by/4.0/",
        start=5,
        duration=180,
    ),
    TrackSpec(
        id="moonlight",
        category="Modern piano & strings",
        category_folder="modern_instrumental",
        title="Moonlight",
        artist="Scott Buckley",
        youtube_id="mHrZcb_mfWo",
        license="CC BY 4.0",
        license_url="https://creativecommons.org/licenses/by/4.0/",
        start=5,
        duration=180,
    ),
    TrackSpec(
        id="search_of_solitude",
        category="Modern piano & strings",
        category_folder="modern_instrumental",
        title="In Search Of Solitude",
        artist="Scott Buckley",
        youtube_id="XifoyWDCzB0",
        license="CC BY 4.0",
        license_url="https://creativecommons.org/licenses/by/4.0/",
        start=10,
        duration=180,
    ),
]


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def measure_duration_seconds(ffmpeg_exe: str, audio_path: Path) -> int:
    proc = subprocess.run(
        [ffmpeg_exe, "-hide_banner", "-i", str(audio_path)],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    match = re.search(r"Duration:\s*(\d+):(\d+):(\d+(?:\.\d+)?)", proc.stderr)
    if not match:
        raise RuntimeError(f"Could not parse duration from {audio_path}: {proc.stderr[-400:]}")
    hours, minutes, seconds = int(match.group(1)), int(match.group(2)), float(match.group(3))
    return round(hours * 3600 + minutes * 60 + seconds)


def download_audio(
    spec: TrackSpec, tmp_dir: Path, ffmpeg_exe: str
) -> tuple[Path, bool]:
    """Download audio-only excerpt (or full audio if section download fails).

    Returns (downloaded_path, already_trimmed).
    """
    end = spec.start + spec.duration
    out_template = str(tmp_dir / f"{spec.id}_section.%(ext)s")
    base_cmd = [
        sys.executable,
        "-m",
        "yt_dlp",
        "--no-playlist",
        "-f",
        "bestaudio/best",
        "--ffmpeg-location",
        ffmpeg_exe,
        "--no-warnings",
        "--quiet",
    ]

    attempts = [
        (
            base_cmd
            + ["--download-sections", f"*{spec.start}-{end}", "-o", out_template, spec.source_url],
            True,
            f"{spec.id}_section.",
        ),
        (
            base_cmd
            + [
                "--extractor-args",
                "youtube:player_client=android,tv,web",
                "--download-sections",
                f"*{spec.start}-{end}",
                "-o",
                out_template,
                spec.source_url,
            ],
            True,
            f"{spec.id}_section.",
        ),
        (
            base_cmd
            + [
                "--extractor-args",
                "youtube:player_client=android,tv,web",
                "-o",
                str(tmp_dir / f"{spec.id}_full.%(ext)s"),
                spec.source_url,
            ],
            False,
            f"{spec.id}_full.",
        ),
    ]

    last_err = ""
    for cmd, trimmed, prefix in attempts:
        # Clean partial matches for this prefix
        for existing in tmp_dir.glob(f"{prefix}*"):
            if existing.is_file():
                existing.unlink()
        proc = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
        matches = [
            p
            for p in tmp_dir.glob(f"{prefix}*")
            if p.is_file() and not p.name.endswith(".part") and not p.name.endswith(".ytdl")
        ]
        if proc.returncode == 0 and matches and matches[0].stat().st_size > 0:
            return matches[0], trimmed
        last_err = (proc.stderr or proc.stdout or f"exit {proc.returncode}").strip()

    raise RuntimeError(f"yt-dlp failed for {spec.id} ({spec.source_url}): {last_err[-500:]}")


def master_audio(
    spec: TrackSpec,
    raw_path: Path,
    already_trimmed: bool,
    out_path: Path,
    ffmpeg_exe: str,
) -> None:
    out_path.parent.mkdir(parents=True, exist_ok=True)
    fade_out_start = max(1, spec.duration - 4)
    af = (
        f"highpass=f=35,"
        f"loudnorm=I=-24:TP=-2:LRA=11,"
        f"afade=t=in:st=0:d=3,"
        f"afade=t=out:st={fade_out_start}:d=4"
    )
    cmd = [ffmpeg_exe, "-y", "-hide_banner", "-loglevel", "error"]
    if not already_trimmed:
        cmd += ["-ss", str(spec.start), "-t", str(spec.duration)]
    cmd += [
        "-i",
        str(raw_path),
        "-t",
        str(spec.duration),
        "-vn",
        "-af",
        af,
        "-c:a",
        "libmp3lame",
        "-b:a",
        "128k",
        "-ar",
        "44100",
        "-ac",
        "2",
        str(out_path),
    ]
    proc = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if proc.returncode != 0:
        raise RuntimeError(f"ffmpeg failed for {spec.id}: {proc.stderr}")


def main() -> None:
    ffmpeg_exe = imageio_ffmpeg.get_ffmpeg_exe()
    MUSIC_DIR.mkdir(parents=True, exist_ok=True)

    # Remove legacy flat MP3 files if present
    for legacy_name in LEGACY_FILES:
        legacy_path = MUSIC_DIR / legacy_name
        if legacy_path.exists():
            legacy_path.unlink()
            print(f"Removed legacy track: {legacy_name}")

    entries = []
    seen_hashes: set[str] = set()

    with tempfile.TemporaryDirectory(prefix="atmadeepa_yt_audio_") as tmp:
        tmp_dir = Path(tmp)
        for idx, spec in enumerate(TRACKS, start=1):
            out_path = MUSIC_DIR / spec.rel_asset
            print(f"[{idx}/{len(TRACKS)}] Downloading audio-only: {spec.id} ({spec.source_url})...")
            raw_path, already_trimmed = download_audio(spec, tmp_dir, ffmpeg_exe)
            print(f"    Mastering -> {spec.rel_asset}")
            master_audio(spec, raw_path, already_trimmed, out_path, ffmpeg_exe)
            if raw_path.exists():
                raw_path.unlink()

            size = out_path.stat().st_size
            if size <= 500_000:
                raise RuntimeError(
                    f"Output file {out_path} is unexpectedly small ({size} bytes)."
                )
            duration_sec = measure_duration_seconds(ffmpeg_exe, out_path)
            sha = sha256_file(out_path)
            if sha in seen_hashes:
                raise RuntimeError(f"Duplicate audio SHA-256 detected for {spec.id}")
            seen_hashes.add(sha)

            entries.append(
                {
                    "id": spec.id,
                    "category": spec.category,
                    "categoryFolder": spec.category_folder,
                    "title": spec.title,
                    "artist": spec.artist,
                    "youtubeId": spec.youtube_id,
                    "source": spec.source_url,
                    "license": spec.license,
                    "licenseUrl": spec.license_url,
                    "start": spec.start,
                    "seconds": duration_sec,
                    "asset": spec.rel_asset,
                    "assetSha256": sha,
                    "modifications": (
                        "Audio-only excerpted from YouTube, high-pass filtered (35 Hz), "
                        "loudnorm -24 LUFS, 3s fade-in and 4s fade-out, encoded as 128 kbps "
                        "stereo MP3, and crossfaded during playback."
                    ),
                }
            )
            print(f"    Done: {duration_sec}s, {size / (1024 * 1024):.2f} MB, sha256={sha[:12]}...")

    SOURCES_JSON.write_text(
        json.dumps(entries, indent=2, ensure_ascii=False) + "\n",
        encoding="utf-8",
    )
    print(f"Wrote {SOURCES_JSON} with {len(entries)} tracks.")


if __name__ == "__main__":
    main()
