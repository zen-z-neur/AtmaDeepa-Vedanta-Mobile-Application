import os
import subprocess
import time
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
COVERS = ASSETS / "covers"
BRAIN = Path(r"C:\Users\CYBORG\.gemini\antigravity\brain\d85d794f-441f-49d0-a60d-cedcd7b37ed8")
EDGE_PATH = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"

def crop_art(src_path, output_path, crop_ratio=(0.04, 0.28, 0.96, 0.89)):
    im = Image.open(src_path)
    w, h = im.size
    box = (
        int(w * crop_ratio[0]),
        int(h * crop_ratio[1]),
        int(w * crop_ratio[2]),
        int(h * crop_ratio[3])
    )
    art = im.crop(box)
    art.save(output_path, format="PNG")
    return output_path

ITEMS = [
    {
        "id": "nirvana_shatkam",
        "title": "NIRVANA SHATKAM",
        "sanskrit": "निर्वाणषट्कम्",
        "subtitle": "I AM PURE CONSCIOUSNESS AND BLISS",
        "source_art": BRAIN / "shvetashvatara_upanishad_cover_png_1793053459066.jpg",
        "crop": (0.05, 0.30, 0.95, 0.89),
        "bg_gradient": "radial-gradient(circle at 50% 25%, #0f1c30 0%, #070d18 60%, #03060a 100%)",
    },
    {
        "id": "drik_drishya_viveka",
        "title": "DRIK DRISHYA VIVEKA",
        "sanskrit": "दृग्दृश्यविवेकः",
        "subtitle": "DISCRIMINATION OF SEER AND SEEN",
        "source_art": BRAIN / "aitareya_upanishad_cover_1793053399702.jpg",
        "crop": (0.05, 0.28, 0.95, 0.88),
        "bg_gradient": "radial-gradient(circle at 50% 25%, #182838 0%, #0c1520 60%, #04080e 100%)",
    },
    {
        "id": "aparokshanubhuti",
        "title": "APAROKSHANUBHUTI",
        "sanskrit": "अपरोक्षानुभूतिः",
        "subtitle": "DIRECT REALIZATION OF THE SELF",
        "source_art": COVERS / "taittiriya.png",
        "crop": (0.04, 0.30, 0.96, 0.88),
        "bg_gradient": "radial-gradient(circle at 50% 25%, #2a122e 0%, #150818 60%, #08030a 100%)",
    },
    {
        "id": "bhaja_govindam",
        "title": "BHAJA GOVINDAM",
        "sanskrit": "भज गोविन्दम्",
        "subtitle": "SEEK THE SUPREME LORD",
        "source_art": COVERS / "gita.png",
        "crop": (0.04, 0.30, 0.96, 0.88),
        "bg_gradient": "radial-gradient(circle at 50% 25%, #2c1a0e 0%, #160c06 60%, #0a0402 100%)",
    },
    {
        "id": "avadhuta_gita",
        "title": "AVADHUTA GITA",
        "sanskrit": "अवधूतगीता",
        "subtitle": "THE SONG OF THE EVER-FREE SAGE",
        "source_art": COVERS / "ashtavakra_gita.png",
        "crop": (0.04, 0.30, 0.96, 0.88),
        "bg_gradient": "radial-gradient(circle at 50% 25%, #2a1812 0%, #140b08 60%, #080403 100%)",
    },
    {
        "id": "category_upanishads",
        "title": "THE UPANISHADS",
        "sanskrit": "उपनिषदः",
        "subtitle": "REVELATIONS OF PURE CONSCIOUSNESS",
        "source_art": BRAIN / "isha_upanishad_cover_1793053310710.jpg",
        "crop": (0.05, 0.28, 0.95, 0.88),
        "bg_gradient": "radial-gradient(circle at 50% 25%, #18223c 0%, #0a1020 60%, #04060e 100%)",
    },
    {
        "id": "category_prakarana",
        "title": "PRAKARANA GRANTHAS",
        "sanskrit": "प्रकरणग्रन्थाः",
        "subtitle": "FOUNDATIONAL MANUALS OF VEDANTA",
        "source_art": BRAIN / "tattva_bodha_book_cover_1793053529553.jpg",
        "crop": (0.05, 0.28, 0.95, 0.88),
        "bg_gradient": "radial-gradient(circle at 50% 25%, #2a1018 0%, #16080d 60%, #0a0306 100%)",
    },
    {
        "id": "cover_default",
        "title": "VEDANTA DARSHANAM",
        "sanskrit": "वेदान्त दर्शनम्",
        "subtitle": "THE LAMP OF SELF-KNOWLEDGE",
        "source_art": BRAIN / "mandukya_upanishad_cover_1793053372902.jpg",
        "crop": (0.05, 0.28, 0.95, 0.88),
        "bg_gradient": "radial-gradient(circle at 50% 25%, #1f1830 0%, #0e0a18 60%, #05030a 100%)",
    },
]

def render_html(item, art_filename):
    return f"""<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<style>
  @font-face {{
    font-family: 'NotoSerifDevanagari';
    src: url('../fonts/NotoSerifDevanagari-Variable.ttf');
  }}
  @font-face {{
    font-family: 'Martel';
    src: url('../fonts/martel.ttf');
  }}
  * {{ box-sizing: border-box; margin: 0; padding: 0; }}
  body {{
    width: 768px;
    height: 1024px;
    background: #000;
    overflow: hidden;
    font-family: 'Martel', serif;
  }}
  .cover {{
    position: relative;
    width: 768px;
    height: 1024px;
    background: {item['bg_gradient']};
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: space-between;
    padding: 30px 32px 24px 32px;
    color: #f5dfa8;
  }}
  .outer-border {{
    position: absolute;
    top: 16px; left: 16px; right: 16px; bottom: 16px;
    border: 2.5px solid #d4af37;
    pointer-events: none;
  }}
  .inner-border {{
    position: absolute;
    top: 24px; left: 24px; right: 24px; bottom: 24px;
    border: 1px solid rgba(212, 175, 55, 0.5);
    pointer-events: none;
  }}
  .corner-ornament {{
    position: absolute;
    width: 44px;
    height: 44px;
    stroke: #d4af37;
    fill: none;
    stroke-width: 2.5;
  }}
  .c-tl {{ top: 18px; left: 18px; }}
  .c-tr {{ top: 18px; right: 18px; transform: scaleX(-1); }}
  .c-bl {{ bottom: 18px; left: 18px; transform: scaleY(-1); }}
  .c-br {{ bottom: 18px; right: 18px; transform: scale(-1); }}

  .header {{
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 16px;
    margin-top: 4px;
    font-family: 'Martel', serif;
    font-size: 19px;
    letter-spacing: 5px;
    color: #f7e7b4;
    text-shadow: 0 2px 4px rgba(0,0,0,0.9);
  }}
  .diya-icon {{
    width: 32px;
    height: 32px;
  }}
  .dev-header {{
    font-family: 'NotoSerifDevanagari', serif;
    font-size: 21px;
    letter-spacing: 2px;
  }}

  .title-group {{
    text-align: center;
    margin-top: 8px;
  }}
  .main-title {{
    font-family: 'Martel', serif;
    font-size: 40px;
    font-weight: 700;
    letter-spacing: 4px;
    text-transform: uppercase;
    background: linear-gradient(180deg, #fff9e6 0%, #ecd08c 45%, #b8860b 80%, #7d5700 100%);
    -webkit-background-clip: text;
    -webkit-text-fill-color: transparent;
    filter: drop-shadow(0 3px 6px rgba(0,0,0,0.95)) drop-shadow(0 0 12px rgba(212,175,55,0.4));
  }}
  .sanskrit-title {{
    font-family: 'NotoSerifDevanagari', serif;
    font-size: 36px;
    font-weight: 700;
    margin-top: 4px;
    background: linear-gradient(180deg, #fff5d6 0%, #ecd08c 50%, #c4962c 100%);
    -webkit-background-clip: text;
    -webkit-text-fill-color: transparent;
    filter: drop-shadow(0 3px 5px rgba(0,0,0,0.95));
  }}

  .art-container {{
    width: 680px;
    height: 600px;
    margin: 8px 0;
    border-radius: 8px;
    overflow: hidden;
    position: relative;
    border: 2px solid rgba(212, 175, 55, 0.45);
    box-shadow: 0 10px 30px rgba(0,0,0,0.9);
  }}
  .art-image {{
    width: 100%;
    height: 100%;
    object-fit: cover;
  }}

  .footer-subtitle {{
    margin-bottom: 8px;
    font-family: 'Martel', serif;
    font-size: 18px;
    font-weight: 600;
    letter-spacing: 5px;
    text-transform: uppercase;
    color: #ebd59b;
    text-shadow: 0 2px 4px rgba(0,0,0,0.9);
  }}
</style>
</head>
<body>
<div class="cover">
  <div class="outer-border"></div>
  <div class="inner-border"></div>

  <svg class="corner-ornament c-tl" viewBox="0 0 40 40">
    <path d="M2,38 L2,8 Q2,2 8,2 L38,2" />
    <path d="M8,38 L8,12 Q8,8 12,8 L38,8" stroke-width="1.2" stroke-dasharray="3,3" />
    <circle cx="16" cy="16" r="3.5" fill="#d4af37" />
  </svg>
  <svg class="corner-ornament c-tr" viewBox="0 0 40 40">
    <path d="M2,38 L2,8 Q2,2 8,2 L38,2" />
    <path d="M8,38 L8,12 Q8,8 12,8 L38,8" stroke-width="1.2" stroke-dasharray="3,3" />
    <circle cx="16" cy="16" r="3.5" fill="#d4af37" />
  </svg>
  <svg class="corner-ornament c-bl" viewBox="0 0 40 40">
    <path d="M2,38 L2,8 Q2,2 8,2 L38,2" />
    <path d="M8,38 L8,12 Q8,8 12,8 L38,8" stroke-width="1.2" stroke-dasharray="3,3" />
    <circle cx="16" cy="16" r="3.5" fill="#d4af37" />
  </svg>
  <svg class="corner-ornament c-br" viewBox="0 0 40 40">
    <path d="M2,38 L2,8 Q2,2 8,2 L38,2" />
    <path d="M8,38 L8,12 Q8,8 12,8 L38,8" stroke-width="1.2" stroke-dasharray="3,3" />
    <circle cx="16" cy="16" r="3.5" fill="#d4af37" />
  </svg>

  <div class="header">
    <span>ATMADEEP</span>
    <svg class="diya-icon" viewBox="0 0 40 40">
      <path d="M8,26 Q20,34 32,26 Q20,29 8,26 Z" fill="#d4af37" stroke="#b8860b" stroke-width="1"/>
      <circle cx="20" cy="16" r="10" fill="rgba(255, 215, 0, 0.25)"/>
      <path d="M20,6 Q25,14 23,19 Q20,24 17,19 Q15,14 20,6 Z" fill="#fff2a8"/>
      <circle cx="20" cy="19" r="2" fill="#b84d00"/>
    </svg>
    <span class="dev-header">आत्मदीपः</span>
  </div>

  <div class="title-group">
    <div class="main-title">{item['title']}</div>
    <div class="sanskrit-title">{item['sanskrit']}</div>
  </div>

  <div class="art-container">
    <img class="art-image" src="{art_filename}" />
  </div>

  <div class="footer-subtitle">{item['subtitle']}</div>
</div>
</body>
</html>"""

def main():
    print(f"Rendering {len(ITEMS)} remaining covers into {COVERS}...")
    for item in ITEMS:
        item_id = item["id"]
        source_art = item["source_art"]
        if not source_art.exists():
            print(f"  [ERROR] Source art missing for {item_id}: {source_art}")
            continue

        art_png = COVERS / f"_art_{item_id}.png"
        crop_art(source_art, art_png, item["crop"])

        html_content = render_html(item, f"_art_{item_id}.png")
        html_file = COVERS / f"_tmp_{item_id}.html"
        tmp_target_png = COVERS / f"_out_{item_id}.png"
        target_png = COVERS / f"{item_id}.png"

        if tmp_target_png.exists():
            tmp_target_png.unlink()

        with open(html_file, "w", encoding="utf-8") as f:
            f.write(html_content)

        cmd = [
            EDGE_PATH,
            "--headless",
            "--disable-gpu",
            "--no-first-run",
            "--no-default-browser-check",
            "--run-all-compositor-stages-before-draw",
            f"--screenshot={tmp_target_png.resolve()}",
            "--window-size=768,1024",
            f"file:///{html_file.resolve()}"
        ]
        proc = subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        start_time = time.time()
        while time.time() - start_time < 8.0:
            if tmp_target_png.exists() and tmp_target_png.stat().st_size > 10000:
                time.sleep(0.3)
                try:
                    proc.kill()
                except OSError:
                    pass
                break
            time.sleep(0.1)
        try:
            proc.kill()
        except OSError:
            pass

        if tmp_target_png.exists():
            if target_png.exists():
                target_png.unlink()
            tmp_target_png.rename(target_png)

        # Cleanup temp files
        try:
            art_png.unlink(missing_ok=True)
            html_file.unlink(missing_ok=True)
        except OSError:
            pass

        size_kb = target_png.stat().st_size // 1024 if target_png.exists() else 0
        print(f"  [{'OK' if target_png.exists() else 'FAIL'}] {item_id}.png ({size_kb} KB)")

    print("\nAll remaining covers rendered successfully!")

if __name__ == "__main__":
    main()
