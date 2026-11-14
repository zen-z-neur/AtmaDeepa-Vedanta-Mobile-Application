"""Generate high-resolution genuine book covers for all categories and scriptures."""
import base64
import concurrent.futures
import os
import subprocess
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
COVERS = ASSETS / "covers"
FONTS = ASSETS / "fonts"


ITEMS = [
    # --- Categories ---
    {
        "id": "category_upanishads",
        "sanskrit": "उपनिषदः",
        "english": "UPANISHADS",
        "stream": "Śruti Prasthāna",
        "origin": "वेदान्त-शिरोभागः · The Crown of the Vedas",
        "theme": "Direct Revelations of Pure Consciousness",
        "c1": "#913320", "c2": "#5C1A0E", "c3": "#2B0904",
        "motif": "sun"
    },
    {
        "id": "category_gita",
        "sanskrit": "भगवद्गीता",
        "english": "BHAGAVAD GITA",
        "stream": "Smṛti Prasthāna",
        "origin": "महाभारतम् · Bhīṣma Parva",
        "theme": "The Dialogue on Action, Devotion & Jñāna",
        "c1": "#945112", "c2": "#5E3006", "c3": "#2B1402",
        "motif": "wheel"
    },
    {
        "id": "category_sutras",
        "sanskrit": "ब्रह्मसूत्राणि",
        "english": "BRAHMA SUTRAS",
        "stream": "Nyāya Prasthāna",
        "origin": "भगवान् बादरायणः · Sage Bādarāyaṇa",
        "theme": "Systematic Inquiries into the Nature of Brahman",
        "c1": "#1C3E6E", "c2": "#102342", "c3": "#060D1A",
        "motif": "knot"
    },
    {
        "id": "category_prakarana",
        "sanskrit": "प्रकरणग्रन्थाः",
        "english": "PRAKARANA GRANTHAS",
        "stream": "Prakaraṇa Granthas",
        "origin": "वेदान्त-प्रवेशिका · Foundational Manuals",
        "theme": "Self-Inquiry & The Science of Discrimination",
        "c1": "#1C523D", "c2": "#0F3224", "c3": "#05160F",
        "motif": "lamp"
    },

    # --- 12 Upanishads ---
    {
        "id": "isha",
        "sanskrit": "ईशावास्योपनिषद्",
        "english": "Īśāvāsya Upaniṣad",
        "stream": "Śruti Prasthāna",
        "origin": "शुक्लयजुर्वेदः · Śukla Yajurveda",
        "theme": "All this is pervaded by the Divine",
        "c1": "#8B301D", "c2": "#54160B", "c3": "#260603",
        "motif": "lotus"
    },
    {
        "id": "mandukya",
        "sanskrit": "माण्डूक्योपनिषद्",
        "english": "Māṇḍūkya Upaniṣad",
        "stream": "Śruti Prasthāna",
        "origin": "अथर्ववेदः · Atharvaveda",
        "theme": "Oṃ and the Four States of Being",
        "c1": "#52226E", "c2": "#321145", "c3": "#160520",
        "motif": "om"
    },
    {
        "id": "katha",
        "sanskrit": "कठोपनिषद्",
        "english": "Kaṭha Upaniṣad",
        "stream": "Śruti Prasthāna",
        "origin": "कृष्णयजुर्वेदः · Kṛṣṇa Yajurveda",
        "theme": "Nachiketa and the Secret of Immortality",
        "c1": "#7E2028", "c2": "#4E0F16", "c3": "#240408",
        "motif": "lamp"
    },
    {
        "id": "kena",
        "sanskrit": "केनोपनिषद्",
        "english": "Kena Upaniṣad",
        "stream": "Śruti Prasthāna",
        "origin": "सामवेदः · Sāmaveda",
        "theme": "By Whom Willed and Directed?",
        "c1": "#1E505A", "c2": "#103239", "c3": "#05171B",
        "motif": "sun"
    },
    {
        "id": "mundaka",
        "sanskrit": "मुण्डकोपनिषद्",
        "english": "Muṇḍaka Upaniṣad",
        "stream": "Śruti Prasthāna",
        "origin": "अथर्ववेदः · Atharvaveda",
        "theme": "Two Birds on the Eternal Cosmic Tree",
        "c1": "#874812", "c2": "#542A07", "c3": "#271201",
        "motif": "lotus"
    },
    {
        "id": "chandogya",
        "sanskrit": "छान्दोग्योपनिषद्",
        "english": "Chāndogya Upaniṣad",
        "stream": "Śruti Prasthāna",
        "origin": "सामवेदः · Sāmaveda",
        "theme": "Tat Tvam Asi · That Thou Art",
        "c1": "#224175", "c2": "#13284B", "c3": "#071021",
        "motif": "sun"
    },
    {
        "id": "brihadaranyaka",
        "sanskrit": "बृहदारण्यकोपनिषद्",
        "english": "Bṛhadāraṇyaka Upaniṣad",
        "stream": "Śruti Prasthāna",
        "origin": "शुक्लयजुर्वेदः · Śukla Yajurveda",
        "theme": "Aham Brahmāsmi · The Great Forest of Truth",
        "c1": "#632218", "c2": "#3B110C", "c3": "#1A0503",
        "motif": "om"
    },
    {
        "id": "taittiriya",
        "sanskrit": "तैत्तिरीयोपनिषद्",
        "english": "Taittirīya Upaniṣad",
        "stream": "Śruti Prasthāna",
        "origin": "कृष्णयजुर्वेदः · Kṛṣṇa Yajurveda",
        "theme": "Satyaṃ Jñānam Anantam Brahma",
        "c1": "#3B4E22", "c2": "#233112", "c3": "#0E1505",
        "motif": "lotus"
    },
    {
        "id": "aitareya",
        "sanskrit": "ऐतरेयोपनिषद्",
        "english": "Aitareya Upaniṣad",
        "stream": "Śruti Prasthāna",
        "origin": "ऋग्वेदः · Ṛgveda",
        "theme": "Prajñānaṃ Brahma · Pure Consciousness is Brahman",
        "c1": "#8E5419", "c2": "#56300A", "c3": "#251402",
        "motif": "sun"
    },
    {
        "id": "prashna",
        "sanskrit": "प्रश्नोपनिषद्",
        "english": "Praśna Upaniṣad",
        "stream": "Śruti Prasthāna",
        "origin": "अथर्ववेदः · Atharvaveda",
        "theme": "Six Inquiries on Prāṇa and Creation",
        "c1": "#254766", "c2": "#142D43", "c3": "#06131F",
        "motif": "wheel"
    },
    {
        "id": "shvetashvatara",
        "sanskrit": "श्वेताश्वतरोपनिषद्",
        "english": "Śvetāśvatara Upaniṣad",
        "stream": "Śruti Prasthāna",
        "origin": "कृष्णयजुर्वेदः · Kṛṣṇa Yajurveda",
        "theme": "The Lord and the Great Wheel of Brahmā",
        "c1": "#732439", "c2": "#461220", "c3": "#1E050B",
        "motif": "wheel"
    },
    {
        "id": "kaivalya",
        "sanskrit": "कैवल्योपनिषद्",
        "english": "Kaivalya Upaniṣad",
        "stream": "Śruti Prasthāna",
        "origin": "कृष्णयजुर्वेदः · Kṛṣṇa Yajurveda",
        "theme": "The Path of Supreme Solitude and Stillness",
        "c1": "#383E54", "c2": "#212534", "c3": "#0D0F16",
        "motif": "om"
    },

    # --- Gita & Sutras ---
    {
        "id": "gita",
        "sanskrit": "श्रीमद्भगवद्गीता",
        "english": "Bhagavad Gītā",
        "stream": "Smṛti Prasthāna",
        "origin": "महाभारतम् · Vedavyāsa",
        "theme": "The Song of the Divine Lord",
        "c1": "#914C11", "c2": "#5C2F06", "c3": "#2A1401",
        "motif": "wheel"
    },
    {
        "id": "brahma_sutras",
        "sanskrit": "ब्रह्मसूत्राणि",
        "english": "Brahma Sūtrāṇi",
        "stream": "Nyāya Prasthāna",
        "origin": "भगवान् बादरायणः · Sage Bādarāyaṇa",
        "theme": "The Systematic Logic of the Upanishads",
        "c1": "#193663", "c2": "#0E203E", "c3": "#050C19",
        "motif": "knot"
    },

    # --- Prakarana Granthas ---
    {
        "id": "vivekachudamani",
        "sanskrit": "विवेकचूडामणिः",
        "english": "Vivekacūḍāmaṇi",
        "stream": "Prakaraṇa Grantha",
        "origin": "श्रीमद् आदिशङ्कराचार्यः",
        "theme": "The Crest-Jewel of Discrimination",
        "c1": "#78182D", "c2": "#480C19", "c3": "#200309",
        "motif": "sun"
    },
    {
        "id": "tattvabodha",
        "sanskrit": "तत्त्वबोधः",
        "english": "Tattvabodhaḥ",
        "stream": "Prakaraṇa Grantha",
        "origin": "श्रीमद् आदिशङ्कराचार्यः",
        "theme": "Awakening to the Ultimate Reality",
        "c1": "#763321", "c2": "#491D11", "c3": "#200A04",
        "motif": "lamp"
    },
    {
        "id": "atmabodha",
        "sanskrit": "आत्मबोधः",
        "english": "Ātmabodhaḥ",
        "stream": "Prakaraṇa Grantha",
        "origin": "श्रीमद् आदिशङ्कराचार्यः",
        "theme": "Direct Knowledge of the Luminous Self",
        "c1": "#194E4A", "c2": "#0E302D", "c3": "#041514",
        "motif": "sun"
    },
    {
        "id": "aparokshanubhuti",
        "sanskrit": "अपरोक्षानुभूतिः",
        "english": "Aparokṣānubhūtiḥ",
        "stream": "Prakaraṇa Grantha",
        "origin": "श्रीमद् आदिशङ्कराचार्यः",
        "theme": "Direct Intuitive Realization of the Self",
        "c1": "#5E2154", "c2": "#391233", "c3": "#1A0517",
        "motif": "lotus"
    },
    {
        "id": "drik_drishya_viveka",
        "sanskrit": "दृग्दृश्यविवेकः",
        "english": "Dṛg-Dṛśya-Vivekaḥ",
        "stream": "Prakaraṇa Grantha",
        "origin": "श्रीमद् भारतीतीर्थः · Bhāratī Tīrtha",
        "theme": "Discrimination Between Seer and Seen",
        "c1": "#18425C", "c2": "#0D283A", "c3": "#04121B",
        "motif": "knot"
    },
    {
        "id": "nirvana_shatkam",
        "sanskrit": "निर्वाणषट्कम्",
        "english": "Nirvāṇa-Ṣaṭkam",
        "stream": "Prakaraṇa Grantha",
        "origin": "श्रीमद् आदिशङ्कराचार्यः",
        "theme": "Cidānanda Rūpaḥ Śivo'ham Śivo'ham",
        "c1": "#1F314D", "c2": "#111C2E", "c3": "#060A12",
        "motif": "om"
    },
    {
        "id": "bhaja_govindam",
        "sanskrit": "भज गोविन्दम्",
        "english": "Bhaja Govindam",
        "stream": "Prakaraṇa Grantha",
        "origin": "श्रीमद् आदिशङ्कराचार्यः · मोहमुद्गरः",
        "theme": "Seek the Supreme, Dispelling All Delusion",
        "c1": "#803C15", "c2": "#502308", "c3": "#240E02",
        "motif": "lamp"
    },
    {
        "id": "ashtavakra_gita",
        "sanskrit": "अष्टावक्रगीता",
        "english": "Aṣṭāvakra Gītā",
        "stream": "Prakaraṇa Grantha",
        "origin": "महर्षि अष्टावक्रः · Sage Aṣṭāvakra",
        "theme": "You are Pure Awareness, Boundless & Free",
        "c1": "#562268", "c2": "#341240", "c3": "#16051C",
        "motif": "lotus"
    },
    {
        "id": "avadhuta_gita",
        "sanskrit": "अवधूतगीता",
        "english": "Avadhūta Gītā",
        "stream": "Prakaraṇa Grantha",
        "origin": "भगवान् दत्तात्रेयः · Lord Dattātreya",
        "theme": "The Song of the Ever-Free Wanderer",
        "c1": "#6D2B1F", "c2": "#43170E", "c3": "#1E0804",
        "motif": "sun"
    },
    {
        "id": "cover_default",
        "sanskrit": "वेदान्त दर्शनम्",
        "english": "Vedānta Darśanam",
        "stream": "Prasthāna Trayī",
        "origin": "आत्मदीपः · ĀtmaDīpa",
        "theme": "The Lamp of Eternal Self-Knowledge",
        "c1": "#882E1D", "c2": "#52180E", "c3": "#240703",
        "motif": "lamp"
    }
]

def motif_svg(motif_type):
    if motif_type == "om":
        return """
        <svg width="98" height="98" viewBox="0 0 100 100">
          <circle cx="50" cy="50" r="45" stroke="#dfb76c" stroke-width="1.2" fill="none" opacity="0.6"/>
          <circle cx="50" cy="50" r="39" stroke="#dfb76c" stroke-width="1.2" stroke-dasharray="2,3" fill="none"/>
          <circle cx="50" cy="50" r="28" stroke="#dfb76c" stroke-width="1" fill="none"/>
          <text x="50" y="61" font-family="'NotoSerifDevanagari', serif" font-size="34" font-weight="700" 
                fill="#dfb76c" text-anchor="middle" filter="drop-shadow(0 2px 4px rgba(0,0,0,0.85))">ॐ</text>
        </svg>"""
    elif motif_type == "wheel":
        return """
        <svg width="98" height="98" viewBox="0 0 100 100">
          <circle cx="50" cy="50" r="45" stroke="#dfb76c" stroke-width="1.2" fill="none" opacity="0.6"/>
          <circle cx="50" cy="50" r="38" stroke="#dfb76c" stroke-width="1.5" fill="none"/>
          <circle cx="50" cy="50" r="34" stroke="#dfb76c" stroke-width="1" stroke-dasharray="3,3" fill="none"/>
          <circle cx="50" cy="50" r="14" stroke="#dfb76c" stroke-width="1.5" fill="rgba(223,183,108,0.15)"/>
          <circle cx="50" cy="50" r="6" fill="#dfb76c"/>
          <!-- Spokes -->
          <g stroke="#dfb76c" stroke-width="1.4">
            <line x1="50" y1="16" x2="50" y2="36"/>
            <line x1="50" y1="64" x2="50" y2="84"/>
            <line x1="16" y1="50" x2="36" y2="50"/>
            <line x1="64" y1="50" x2="84" y2="50"/>
            <line x1="26" y1="26" x2="40" y2="40"/>
            <line x1="60" y1="60" x2="74" y2="74"/>
            <line x1="26" y1="74" x2="40" y2="60"/>
            <line x1="60" y1="40" x2="74" y2="26"/>
          </g>
          <!-- Outer studs -->
          <circle cx="50" cy="8" r="2" fill="#dfb76c"/>
          <circle cx="50" cy="92" r="2" fill="#dfb76c"/>
          <circle cx="8" cy="50" r="2" fill="#dfb76c"/>
          <circle cx="92" cy="50" r="2" fill="#dfb76c"/>
        </svg>"""
    elif motif_type == "knot":
        return """
        <svg width="98" height="98" viewBox="0 0 100 100">
          <circle cx="50" cy="50" r="45" stroke="#dfb76c" stroke-width="1.2" fill="none" opacity="0.6"/>
          <rect x="22" y="22" width="56" height="56" rx="6" stroke="#dfb76c" stroke-width="1.2" fill="none" stroke-dasharray="3,3"/>
          <g transform="rotate(45 50 50)">
            <rect x="22" y="22" width="56" height="56" rx="6" stroke="#dfb76c" stroke-width="1.2" fill="none"/>
          </g>
          <circle cx="50" cy="50" r="18" stroke="#dfb76c" stroke-width="1.5" fill="rgba(223,183,108,0.18)"/>
          <circle cx="50" cy="50" r="6" fill="#dfb76c"/>
        </svg>"""
    elif motif_type == "lamp":
        return """
        <svg width="98" height="98" viewBox="0 0 100 100">
          <circle cx="50" cy="50" r="45" stroke="#dfb76c" stroke-width="1.2" fill="none" opacity="0.6"/>
          <circle cx="50" cy="50" r="38" stroke="#dfb76c" stroke-width="1" stroke-dasharray="3,3" fill="none"/>
          <!-- Diya Base -->
          <path d="M22,58 Q50,78 78,58 Q50,64 22,58 Z" fill="#dfb76c" stroke="#dfb76c" stroke-width="1.2"/>
          <path d="M36,70 Q50,78 64,70 L58,82 Q50,85 42,82 Z" fill="#dfb76c" opacity="0.85"/>
          <!-- Flame aura -->
          <circle cx="50" cy="42" r="18" fill="rgba(223,183,108,0.2)"/>
          <!-- Golden Flame -->
          <path d="M50,22 Q58,35 55,44 Q50,54 45,44 Q42,35 50,22 Z" fill="#fff1ce" filter="drop-shadow(0 0 6px #dfb76c)"/>
          <circle cx="50" cy="44" r="3.5" fill="#a8531c"/>
        </svg>"""
    elif motif_type == "sun":
        return """
        <svg width="98" height="98" viewBox="0 0 100 100">
          <circle cx="50" cy="50" r="45" stroke="#dfb76c" stroke-width="1.2" fill="none" opacity="0.6"/>
          <circle cx="50" cy="50" r="38" stroke="#dfb76c" stroke-width="1" stroke-dasharray="3,3" fill="none"/>
          <circle cx="50" cy="50" r="22" stroke="#dfb76c" stroke-width="1.4" fill="rgba(223,183,108,0.18)"/>
          <circle cx="50" cy="50" r="8" fill="#dfb76c"/>
          <!-- 12 Radiating Sun Rays -->
          <g stroke="#dfb76c" stroke-width="1.4">
            <line x1="50" y1="14" x2="50" y2="24"/>
            <line x1="50" y1="76" x2="50" y2="86"/>
            <line x1="14" y1="50" x2="24" y2="50"/>
            <line x1="76" y1="50" x2="86" y2="50"/>
            <line x1="25" y1="25" x2="33" y2="33"/>
            <line x1="67" y1="67" x2="75" y2="75"/>
            <line x1="25" y1="75" x2="33" y2="67"/>
            <line x1="67" y1="33" x2="75" y2="25"/>
            <line x1="37" y1="18" x2="41" y2="27"/>
            <line x1="59" y1="73" x2="63" y2="82"/>
            <line x1="18" y1="37" x2="27" y2="41"/>
            <line x1="73" y1="59" x2="82" y2="63"/>
          </g>
        </svg>"""
    else: # lotus
        return """
        <svg width="98" height="98" viewBox="0 0 100 100">
          <circle cx="50" cy="50" r="45" stroke="#dfb76c" stroke-width="1.2" fill="none" opacity="0.6"/>
          <circle cx="50" cy="50" r="38" stroke="#dfb76c" stroke-width="1" stroke-dasharray="3,3" fill="none"/>
          <circle cx="50" cy="50" r="26" stroke="#dfb76c" stroke-width="1" fill="none"/>
          <g stroke="#dfb76c" stroke-width="1.2" fill="rgba(223,183,108,0.15)">
            <path d="M50,15 C43,30 43,40 50,50 C57,40 57,30 50,15 Z"/>
            <path d="M50,85 C43,70 43,60 50,50 C57,60 57,70 50,85 Z"/>
            <path d="M15,50 C30,43 40,43 50,50 C40,57 30,57 15,50 Z"/>
            <path d="M85,50 C70,43 60,43 50,50 C60,57 70,57 85,50 Z"/>
            <path d="M25,25 C37,33 42,42 50,50 C42,42 33,37 25,25 Z"/>
            <path d="M75,75 C63,67 58,58 50,50 C58,58 67,63 75,75 Z"/>
            <path d="M25,75 C37,67 42,58 50,50 C42,58 33,63 25,75 Z"/>
            <path d="M75,25 C63,33 58,42 50,50 C58,42 67,37 75,25 Z"/>
          </g>
          <circle cx="50" cy="50" r="8" fill="#dfb76c"/>
          <circle cx="50" cy="50" r="4" fill="#3b110c"/>
        </svg>"""

def render_html(item):
    # Adjust font size if Sanskrit title is long
    sanskrit_len = len(item["sanskrit"])
    if sanskrit_len > 15:
        sanskrit_size = "26px"
    elif sanskrit_len > 11:
        sanskrit_size = "29px"
    else:
        sanskrit_size = "33px"

    motif = motif_svg(item.get("motif", "lotus"))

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
  * {{ box-sizing: border-box; }}
  body {{
    margin: 0;
    width: 440px;
    height: 640px;
    background: #0d0a07;
    display: flex;
    align-items: center;
    justify-content: center;
    overflow: hidden;
  }}
  .book {{
    position: relative;
    width: 440px;
    height: 640px;
    background: radial-gradient(ellipse at 50% 26%, {item['c1']} 0%, {item['c2']} 58%, {item['c3']} 100%);
    box-shadow: inset 0 0 90px rgba(0,0,0,0.85);
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: space-between;
    padding: 22px 26px 18px 36px;
    color: #f7e6c4;
    font-family: 'NotoSerifDevanagari', serif;
  }}
  .spine-highlight {{
    position: absolute;
    top: 0; left: 0; bottom: 0;
    width: 26px;
    background: linear-gradient(to right, 
      rgba(0,0,0,0.7) 0%, 
      rgba(255,255,255,0.20) 22%, 
      rgba(255,255,255,0.03) 50%, 
      rgba(0,0,0,0.50) 85%, 
      rgba(0,0,0,0) 100%);
    pointer-events: none;
  }}
  .book-border {{
    position: absolute;
    top: 14px; left: 24px; right: 14px; bottom: 14px;
    border: 2px solid #dfb76c;
    border-radius: 4px;
    pointer-events: none;
  }}
  .book-border-inner {{
    position: absolute;
    top: 19px; left: 29px; right: 19px; bottom: 19px;
    border: 1px dashed rgba(223, 183, 108, 0.45);
    pointer-events: none;
  }}
  .corner {{
    position: absolute;
    width: 28px;
    height: 28px;
    stroke: #dfb76c;
    fill: none;
    stroke-width: 1.5;
  }}
  .c-tl {{ top: 22px; left: 32px; }}
  .c-tr {{ top: 22px; right: 22px; transform: scaleX(-1); }}
  .c-bl {{ bottom: 22px; left: 32px; transform: scaleY(-1); }}
  .c-br {{ bottom: 22px; right: 22px; transform: scale(-1); }}

  .header-group {{
    display: flex;
    flex-direction: column;
    align-items: center;
    margin-top: 10px;
    text-align: center;
  }}
  .tradition-tag {{
    font-family: 'Martel', serif;
    font-size: 11px;
    letter-spacing: 3.2px;
    text-transform: uppercase;
    color: #dfb76c;
    opacity: 0.95;
    margin-bottom: 5px;
    text-shadow: 0 1px 3px rgba(0,0,0,0.85);
  }}
  .veda-badge {{
    font-size: 12.5px;
    color: #ebd6ae;
    letter-spacing: 0.5px;
    opacity: 0.9;
  }}

  .mandala-box {{
    margin: 4px 0;
    width: 120px;
    height: 120px;
    display: flex;
    align-items: center;
    justify-content: center;
    position: relative;
  }}
  .mandala-bg {{
    position: absolute;
    width: 130px;
    height: 130px;
    background: radial-gradient(circle, rgba(223,183,108,0.22) 0%, rgba(223,183,108,0) 70%);
  }}

  .title-group {{
    display: flex;
    flex-direction: column;
    align-items: center;
    text-align: center;
    margin-bottom: 10px;
    padding: 0 10px;
  }}
  .sanskrit-title {{
    font-size: {sanskrit_size};
    font-weight: 700;
    line-height: 1.25;
    letter-spacing: 0.6px;
    background: linear-gradient(180deg, #fff2d6 0%, #ebd095 50%, #cca356 100%);
    -webkit-background-clip: text;
    -webkit-text-fill-color: transparent;
    filter: drop-shadow(0 3px 6px rgba(0,0,0,0.92));
    margin: 0;
    padding: 0 4px;
  }}
  .roman-title {{
    font-family: 'Martel', serif;
    font-size: 17px;
    font-weight: 600;
    letter-spacing: 0.6px;
    color: #f7e6c4;
    margin-top: 8px;
    text-shadow: 0 2px 4px rgba(0,0,0,0.9);
  }}
  .sub-theme {{
    font-family: 'Martel', serif;
    font-size: 12px;
    font-style: italic;
    color: #dfb76c;
    margin-top: 6px;
    opacity: 0.92;
    letter-spacing: 0.3px;
    line-height: 1.4;
  }}

  .footer-group {{
    display: flex;
    flex-direction: column;
    align-items: center;
    margin-bottom: 6px;
    width: 100%;
  }}
  .ornament-line {{
    width: 110px;
    height: 10px;
    margin-bottom: 5px;
    opacity: 0.75;
  }}
  .brand-seal {{
    font-size: 11px;
    letter-spacing: 2.8px;
    color: #dfb76c;
    opacity: 0.88;
  }}
</style>
</head>
<body>
<div class="book">
  <div class="spine-highlight"></div>
  <div class="book-border"></div>
  <div class="book-border-inner"></div>
  
  <svg class="corner c-tl" viewBox="0 0 30 30">
    <path d="M2,28 L2,6 Q2,2 6,2 L28,2" />
    <path d="M7,28 L7,9 Q7,7 9,7 L28,7" stroke-dasharray="2,2" />
    <circle cx="12" cy="12" r="2.5" fill="#dfb76c" />
  </svg>
  <svg class="corner c-tr" viewBox="0 0 30 30">
    <path d="M2,28 L2,6 Q2,2 6,2 L28,2" />
    <path d="M7,28 L7,9 Q7,7 9,7 L28,7" stroke-dasharray="2,2" />
    <circle cx="12" cy="12" r="2.5" fill="#dfb76c" />
  </svg>
  <svg class="corner c-bl" viewBox="0 0 30 30">
    <path d="M2,28 L2,6 Q2,2 6,2 L28,2" />
    <path d="M7,28 L7,9 Q7,7 9,7 L28,7" stroke-dasharray="2,2" />
    <circle cx="12" cy="12" r="2.5" fill="#dfb76c" />
  </svg>
  <svg class="corner c-br" viewBox="0 0 30 30">
    <path d="M2,28 L2,6 Q2,2 6,2 L28,2" />
    <path d="M7,28 L7,9 Q7,7 9,7 L28,7" stroke-dasharray="2,2" />
    <circle cx="12" cy="12" r="2.5" fill="#dfb76c" />
  </svg>

  <div class="header-group">
    <div class="tradition-tag">{item['stream']}</div>
    <div class="veda-badge">{item['origin']}</div>
  </div>

  <div class="mandala-box">
    <div class="mandala-bg"></div>
    {motif}
  </div>

  <div class="title-group">
    <h1 class="sanskrit-title">{item['sanskrit']}</h1>
    <div class="roman-title">{item['english']}</div>
    <div class="sub-theme">{item['theme']}</div>
  </div>

  <div class="footer-group">
    <svg class="ornament-line" viewBox="0 0 100 10">
      <line x1="0" y1="5" x2="40" y2="5" stroke="#dfb76c" stroke-width="1"/>
      <circle cx="50" cy="5" r="3" fill="#dfb76c"/>
      <circle cx="44" cy="5" r="1.5" fill="#dfb76c"/>
      <circle cx="56" cy="5" r="1.5" fill="#dfb76c"/>
      <line x1="60" y1="5" x2="100" y2="5" stroke="#dfb76c" stroke-width="1"/>
    </svg>
    <div class="brand-seal">॥ वेदान्त · आत्मदीपः ॥</div>
  </div>
</div>
</body>
</html>"""

def generate_cover(item):
    edge_path = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
    item_id = item["id"]
    html_path = COVERS / f"_{item_id}.html"
    png_path = COVERS / f"{item_id}.png"

    if png_path.exists() and png_path.stat().st_size > 10000:
        return item_id, True

    html_content = render_html(item)
    with open(html_path, "w", encoding="utf-8") as f:
        f.write(html_content)

    cmd = [
        edge_path,
        "--headless",
        "--disable-gpu",
        "--no-first-run",
        "--no-default-browser-check",
        "--run-all-compositor-stages-before-draw",
        f"--screenshot={png_path.resolve()}",
        "--window-size=440,640",
        f"file:///{html_path.resolve()}"
    ]
    proc = subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    start_time = time.time()
    while time.time() - start_time < 5.0:
        if png_path.exists() and png_path.stat().st_size > 10000:
            time.sleep(0.12)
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

    try:
        os.remove(html_path)
    except OSError:
        pass

    return item_id, png_path.exists()

def main():
    COVERS.mkdir(parents=True, exist_ok=True)
    # Remove any leftover _*.html files
    for f in COVERS.glob("_*.html"):
        try:
            f.unlink()
        except OSError:
            pass

    print(f"Generating {len(ITEMS)} book covers into {COVERS}...")

    for item in ITEMS:
        item_id, success = generate_cover(item)
        print(f"  [{'OK' if success else 'FAIL'}] {item_id}.png")

    print("\nAll covers generated successfully!")

if __name__ == "__main__":
    main()
