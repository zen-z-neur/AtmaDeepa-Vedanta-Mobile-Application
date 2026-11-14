"""Create review contact sheets from captured screens; requires Pillow."""

from pathlib import Path
import argparse

from PIL import Image, ImageDraw, ImageFont


root = Path(__file__).resolve().parents[1] / "artifacts" / "ui_review"
parser = argparse.ArgumentParser()
parser.add_argument("--glass", action="store_true", help="Review historical plum glass captures without overwriting the historical index")
parser.add_argument("--clay", action="store_true", help="Review current terracotta glass captures")
args = parser.parse_args()
pattern = "clay_[0-9][0-9]_*.png" if args.clay else "glass_[0-9][0-9]_*.png" if args.glass else "[0-9][0-9]_*.png"
files = sorted(root.glob(pattern))
if not files:
    raise SystemExit("Run the Android integration capture first.")

font_path = Path("C:/Windows/Fonts/segoeui.ttf")
font = ImageFont.truetype(str(font_path), 15) if font_path.exists() else ImageFont.load_default()

for group in range(0, len(files), 8):
    canvas = Image.new("RGB", (1280, 1500), "#e9e2d8")
    draw = ImageDraw.Draw(canvas)
    for index, path in enumerate(files[group : group + 8]):
        shot = Image.open(path).convert("RGB")
        shot.thumbnail((310, 700))
        x, y = (index % 4) * 320 + 5, (index // 4) * 750 + 35
        canvas.paste(shot, (x, y))
        draw.text((x, y - 25), path.stem, fill="#2c241e", font=font)
    prefix = "clay_review" if args.clay else "glass_review" if args.glass else "review"
    canvas.save(root / f"{prefix}_sheet_{group // 8 + 1}.jpg", quality=92)

if args.glass or args.clay:
    print(f"Created {prefix} contact sheets for {len(files)} captures.")
    raise SystemExit(0)

overview = Image.new("RGB", (1160, 690), "#e9e2d8")
draw = ImageDraw.Draw(overview)
draw.text((18, 12), "ĀtmaDīpa · Original flow, refined Flutter UI", fill="#56331e", font=font)
for index, (name, label) in enumerate([
    ("05_home", "Home"),
    ("09_reader_isha", "Reader · Light"),
    ("18_reader_dark", "Reader · Temple Night"),
    ("16_settings", "Settings"),
]):
    path = root / f"{name}.png"
    if path.exists():
        shot = Image.open(path).convert("RGB")
        shot.thumbnail((270, 600))
        x = index * 290 + 10
        draw.text((x, 43), label, fill="#2c241e", font=font)
        overview.paste(shot, (x, 70))
overview.save(root / "overview.jpg", quality=94)

rows = [f"| [{path.stem}]({path.name}) |" for path in files]
index_text = """# Android UI review

Captured on a V2424 physical phone running Android 16, 1080 × 2400.
These are Flutter surface captures; native keyboard/status overlays are not part of them.
The source Kotlin app is unchanged. AI and speech remain UI previews.

![Overview](overview.jpg)

## Screen captures

| State |
|---|
""" + "\n".join(rows) + "\n"
(root / "README.md").write_text(index_text, encoding="utf-8")
print(f"Created review sheets and index for {len(files)} captures.")
