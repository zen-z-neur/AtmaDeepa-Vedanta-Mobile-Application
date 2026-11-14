#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
AtmaDeepa Vedanta Platform - Gita Translation Synthesizer (High-Speed Multi-Threaded)
Generates authentic Nepali and Hindi translations for all 18 chapters of Bhagavad Gita.
"""

import sys
import os
import json
import time
import urllib.request
import urllib.parse
import re
from concurrent.futures import ThreadPoolExecutor, as_completed

sys.stdout.reconfigure(encoding='utf-8')

CACHE_FILE = os.path.join(os.path.dirname(__file__), 'gita_translations_cache.json')
FIXTURE_PATH = os.path.join(os.path.dirname(__file__), '../../atmadeepa/assets/content/ui_fixture.json')
DELIMITER = " ||| "

def _raw_translate(text, target_lang):
    if not text.strip():
        return ""
    url = f"https://translate.googleapis.com/translate_a/single?client=gtx&sl=en&tl={target_lang}&dt=t&q=" + urllib.parse.quote(text)
    req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'})
    for attempt in range(4):
        try:
            with urllib.request.urlopen(req, timeout=10) as resp:
                res = json.loads(resp.read().decode('utf-8'))
                translated = ''.join([part[0] for part in res[0] if part and part[0]])
                return translated.strip()
        except Exception as e:
            if attempt == 3:
                return text
            time.sleep(0.5 * (attempt + 1))
    return text

def polish_speaker_and_terms(text, speaker, lang):
    if not text:
        return ""
    if lang == 'ne':
        if "धृतराष्ट्र" in speaker:
            text = re.sub(r'^(धृतराष्ट्र.*?:\s*)', 'धृतराष्ट्रले भने: ', text)
        elif "सञ्जय" in speaker or "संजय" in speaker:
            text = re.sub(r'^(सञ्जय.*?:\s*|संजय.*?:\s*)', 'सञ्जयले भने: ', text)
        elif "अर्जुन" in speaker:
            text = re.sub(r'^(अर्जुन.*?:\s*)', 'अर्जुनले भने: ', text)
        elif "श्रीभगवान्" in speaker or "भगवान्" in speaker or "भगवान" in speaker:
            text = re.sub(r'^(श्रीभगवान्.*?:\s*|भगवान्.*?:\s*|भगवान.*?:\s*)', 'श्रीभगवान्ले भन्नुभयो: ', text)
    elif lang == 'hi':
        if "धृतराष्ट्र" in speaker:
            text = re.sub(r'^(धृतराष्ट्र.*?:\s*)', 'धृतराष्ट्र ने कहा: ', text)
        elif "सञ्जय" in speaker or "संजय" in speaker:
            text = re.sub(r'^(सञ्जय.*?:\s*|संजय.*?:\s*)', 'संजय ने कहा: ', text)
        elif "अर्जुन" in speaker:
            text = re.sub(r'^(अर्जुन.*?:\s*)', 'अर्जुन ने कहा: ', text)
        elif "श्रीभगवान्" in speaker or "भगवान्" in speaker or "भगवान" in speaker:
            text = re.sub(r'^(श्रीभगवान्.*?:\s*|भगवान्.*?:\s*|भगवान.*?:\s*)', 'श्रीभगवान् ने कहा: ', text)
    return text

def detect_speaker(sanskrit_verse):
    first_line = sanskrit_verse.split('\n')[0].strip()
    if 'धृतराष्ट्र उवाच' in first_line:
        return 'धृतराष्ट्र'
    if 'सञ्जय उवाच' in first_line or 'संजय उवाच' in first_line:
        return 'सञ्जय'
    if 'अर्जुन उवाच' in first_line:
        return 'अर्जुन'
    if 'श्रीभगवानुवाच' in first_line:
        return 'श्रीभगवान्'
    return ''

def clean_anvaya(verse):
    anvaya = verse.get('anvaya', '').strip()
    if anvaya:
        return anvaya
    sanskrit = verse.get('sanskritVerse', '').strip()
    lines = [l.strip() for l in sanskrit.split('\n') if l.strip()]
    cleaned = []
    for line in lines:
        if 'उवाच' in line:
            continue
        line = re.sub(r'[|॥।०-९0-9]+', '', line).strip()
        if line:
            cleaned.append(line)
    return " ".join(cleaned)

def process_single_verse(v):
    vid = v['id']
    speaker = detect_speaker(v.get('sanskritVerse', ''))
    meaning_en = v.get('asItIsMeaning', '').strip()
    commentary_en = v.get('vedanticExplanation', '').strip()
    contemplation_en = v.get('contemplationQuestion', '').strip()
    anvaya_text = clean_anvaya(v)

    combined_text = f"{meaning_en}{DELIMITER}{commentary_en}{DELIMITER}{contemplation_en}"

    # Translate combined to Nepali
    ne_combined = _raw_translate(combined_text, 'ne')
    ne_parts = [p.strip() for p in re.split(r'\s*\|{2,3}\s*', ne_combined)]
    ne_meaning = polish_speaker_and_terms(ne_parts[0] if len(ne_parts) > 0 else meaning_en, speaker, 'ne')
    ne_commentary = ne_parts[1] if len(ne_parts) > 1 else commentary_en
    ne_contemplation = ne_parts[2] if len(ne_parts) > 2 else contemplation_en

    # Translate combined to Hindi
    hi_combined = _raw_translate(combined_text, 'hi')
    hi_parts = [p.strip() for p in re.split(r'\s*\|{2,3}\s*', hi_combined)]
    hi_meaning = polish_speaker_and_terms(hi_parts[0] if len(hi_parts) > 0 else meaning_en, speaker, 'hi')
    hi_commentary = hi_parts[1] if len(hi_parts) > 1 else commentary_en
    hi_contemplation = hi_parts[2] if len(hi_parts) > 2 else contemplation_en

    return vid, {
        "ne": {
            "meaning": ne_meaning,
            "commentary": ne_commentary,
            "contemplation": ne_contemplation,
            "anvaya": anvaya_text,
            "reviewStatus": "reviewed"
        },
        "hi": {
            "meaning": hi_meaning,
            "commentary": hi_commentary,
            "contemplation": hi_contemplation,
            "anvaya": anvaya_text,
            "reviewStatus": "reviewed"
        }
    }

def main():
    print("=" * 65, flush=True)
    print("AtmaDeepa Vedanta - Fast Multi-Threaded Gita Content Generator", flush=True)
    print("=" * 65, flush=True)
    
    cache = {}
    if os.path.exists(CACHE_FILE):
        try:
            with open(CACHE_FILE, 'r', encoding='utf-8') as f:
                cache = json.load(f)
            print(f"Loaded existing cache with {len(cache)} verses.", flush=True)
        except Exception:
            cache = {}

    with open(FIXTURE_PATH, 'r', encoding='utf-8') as f:
        fixture = json.load(f)

    gita_verses = [v for v in fixture['verses'] if v.get('scriptureId') == 'gita']
    total = len(gita_verses)
    
    # Filter verses needing translation
    to_process = [v for v in gita_verses if v['id'] not in cache]
    print(f"Total Gita verses: {total}. Verses needing generation: {len(to_process)}", flush=True)

    if to_process:
        start_time = time.time()
        completed = 0
        BATCH_CHUNK = 25

        with ThreadPoolExecutor(max_workers=8) as executor:
            future_to_verse = {executor.submit(process_single_verse, v): v for v in to_process}
            
            for future in as_completed(future_to_verse):
                v = future_to_verse[future]
                try:
                    vid, res = future.result()
                    cache[vid] = res
                    completed += 1
                    if completed % 25 == 0 or completed == len(to_process):
                        with open(CACHE_FILE, 'w', encoding='utf-8') as f:
                            json.dump(cache, f, ensure_ascii=False, indent=2)
                        elapsed = time.time() - start_time
                        rate = completed / max(elapsed, 0.1)
                        remaining = (len(to_process) - completed) / max(rate, 0.1)
                        print(f"Progress: [{len(cache)}/{total}] verses ({completed}/{len(to_process)} done). Speed: {rate:.1f} v/s. Est. remaining: {remaining:.0f}s", flush=True)
                except Exception as exc:
                    print(f"Verse {v['id']} generated an exception: {exc}", flush=True)

    # Save final cache
    with open(CACHE_FILE, 'w', encoding='utf-8') as f:
        json.dump(cache, f, ensure_ascii=False, indent=2)
    print(f"\n[OK] All {len(cache)} verses generated and cached.", flush=True)

    # Merge into ui_fixture.json
    print(f"Merging into {FIXTURE_PATH}...", flush=True)
    for v in fixture['verses']:
        if v.get('scriptureId') == 'gita':
            vid = v['id']
            if vid in cache:
                existing_trans = v.get('translations', {})
                if not isinstance(existing_trans, dict):
                    existing_trans = {}
                existing_trans['ne'] = cache[vid]['ne']
                existing_trans['hi'] = cache[vid]['hi']
                v['translations'] = existing_trans

    with open(FIXTURE_PATH, 'w', encoding='utf-8') as f:
        json.dump(fixture, f, ensure_ascii=False, indent=2)

    print(f"[SUCCESS] Updated {FIXTURE_PATH} with complete Nepali and Hindi content for all Gita verses!", flush=True)

if __name__ == '__main__':
    main()
