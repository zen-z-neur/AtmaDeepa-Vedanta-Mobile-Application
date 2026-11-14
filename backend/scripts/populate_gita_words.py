#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
AtmaDeepa Vedanta - Fast Word-by-Word Translation Populator for Bhagavad Gita
Populates translations.ne.words and translations.hi.words for all Gita verses.
"""

import sys
import os
import json
import time
import urllib.request
import urllib.parse
import re

sys.stdout.reconfigure(encoding='utf-8')

FIXTURE_PATH = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../atmadeepa/assets/content/ui_fixture.json'))
WORD_CACHE_FILE = os.path.abspath(os.path.join(os.path.dirname(__file__), 'gita_word_dictionary_cache.json'))

def translate_batch(batch, target_lang):
    if not batch:
        return []
    
    text = "\n".join(batch)
    url = f"https://clients5.google.com/translate_a/t?client=dict-chrome-ex&sl=en&tl={target_lang}&q=" + urllib.parse.quote(text)
    req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'})
    
    for attempt in range(4):
        try:
            with urllib.request.urlopen(req, timeout=10) as resp:
                res = json.loads(resp.read().decode('utf-8'))
                raw = res[0] if isinstance(res, list) and len(res) > 0 else ""
                lines = raw.split("\n")
                # Handle possible line count mismatch
                if len(lines) == len(batch):
                    return [l.strip() for l in lines]
                elif len(lines) > len(batch):
                    return [l.strip() for l in lines[:len(batch)]]
                else:
                    # Pad missing with original
                    while len(lines) < len(batch):
                        lines.append(batch[len(lines)])
                    return [l.strip() for l in lines]
        except Exception as e:
            if attempt == 3:
                print(f"  [Warn] Failed batch translation ({e}). Falling back.")
                return batch
            time.sleep(1.0 * (attempt + 1))
    return batch

def main():
    print("=" * 65)
    print("AtmaDeepa Vedanta - Populating Word-by-Word Nepali & Hindi for Gita")
    print("=" * 65)

    with open(FIXTURE_PATH, 'r', encoding='utf-8') as f:
        fixture = json.load(f)

    gita_verses = [v for v in fixture['verses'] if v.get('scriptureId') == 'gita']
    print(f"Found {len(gita_verses)} Gita verses.")

    # 1. Collect all unique English directMeanings
    meaning_dict = {} # raw -> normalized
    all_unique = []
    
    # Common Vedantic overrides
    fixed_ne = {
        "king dhritarashtra": "राजा धृतराष्ट्र",
        "said": "भने",
        "holy land": "धर्मभूमि",
        "kurukshetra": "कुरुक्षेत्र",
        "assembled": "भेला भएका",
        "desiring to fight": "युद्ध गर्न उत्सुक",
        "my sons": "मेरा छोराहरू",
        "sons of pandu": "पाण्डुका छोराहरू",
        "and": "र",
        "certainly": "निश्चित रूपमा",
        "what": "के",
        "did they do": "गरे",
        "sanjaya": "हे सञ्जय",
        "arjuna": "अर्जुन",
        "krishna": "श्रीकृष्ण",
        "action": "कर्म",
        "knowledge": "ज्ञान",
        "self": "आत्मा",
        "supreme": "परमात्मा",
        "duty": "कर्तव्य",
        "devotion": "भक्ति",
        "renunciation": "संन्यास / त्याग"
    }

    fixed_hi = {
        "king dhritarashtra": "राजा धृतराष्ट्र",
        "said": "कहा",
        "holy land": "धर्मभूमि",
        "kurukshetra": "कुरुक्षेत्र",
        "assembled": "एकत्रित",
        "desiring to fight": "युद्ध की इच्छा वाले",
        "my sons": "मेरे पुत्र",
        "sons of pandu": "पाण्डु के पुत्र",
        "and": "और",
        "certainly": "निश्चित रूप से",
        "what": "क्या",
        "did they do": "किया",
        "sanjaya": "हे संजय",
        "arjuna": "अर्जुन",
        "krishna": "श्रीकृष्ण",
        "action": "कर्म",
        "knowledge": "ज्ञान",
        "self": "आत्मा",
        "supreme": "परमात्मा",
        "duty": "कर्तव्य",
        "devotion": "भक्ति",
        "renunciation": "संन्यास / त्याग"
    }

    for v in gita_verses:
        for w in v.get('wordBreakdown', []):
            dm = (w.get('directMeaning') or '').strip()
            if dm and dm not in meaning_dict:
                meaning_dict[dm] = True
                all_unique.append(dm)

    print(f"Total unique English word glosses to translate: {len(all_unique)}")

    # Load cache if exists
    cache = {"ne": {}, "hi": {}}
    if os.path.exists(WORD_CACHE_FILE):
        try:
            with open(WORD_CACHE_FILE, 'r', encoding='utf-8') as f:
                cache = json.load(f)
            print(f"Loaded existing word dictionary cache: {len(cache.get('ne', {}))} Nepali, {len(cache.get('hi', {}))} Hindi terms.")
        except Exception:
            cache = {"ne": {}, "hi": {}}

    # Fill fixed terms
    for k, v in fixed_ne.items():
        cache["ne"][k] = v
    for k, v in fixed_hi.items():
        cache["hi"][k] = v

    # Find what needs translation
    untranslated = [m for m in all_unique if m not in cache["ne"] or m not in cache["hi"]]
    print(f"Terms needing translation: {len(untranslated)}")

    BATCH_SIZE = 35
    if untranslated:
        start_time = time.time()
        for i in range(0, len(untranslated), BATCH_SIZE):
            chunk = untranslated[i:i + BATCH_SIZE]
            
            # Translate Nepali
            ne_trans = translate_batch(chunk, 'ne')
            for orig, tr in zip(chunk, ne_trans):
                cache["ne"][orig] = tr

            # Translate Hindi
            hi_trans = translate_batch(chunk, 'hi')
            for orig, tr in zip(chunk, hi_trans):
                cache["hi"][orig] = tr

            done = min(i + BATCH_SIZE, len(untranslated))
            elapsed = time.time() - start_time
            print(f"Translated [{done}/{len(untranslated)}] word meanings ({done/max(elapsed, 0.1):.1f} terms/sec)...")
            
            # Periodically save cache
            if done % 140 == 0 or done == len(untranslated):
                with open(WORD_CACHE_FILE, 'w', encoding='utf-8') as f:
                    json.dump(cache, f, ensure_ascii=False, indent=2)
                time.sleep(0.3)

    # Save final cache
    with open(WORD_CACHE_FILE, 'w', encoding='utf-8') as f:
        json.dump(cache, f, ensure_ascii=False, indent=2)
    print(f"\n[OK] Word dictionary fully built with {len(cache['ne'])} terms.")

    # 2. Populate translations.ne.words and translations.hi.words for all Gita verses
    print(f"Populating 'words' array across all {len(gita_verses)} Gita verses...")
    total_words_populated = 0

    for v in fixture['verses']:
        if v.get('scriptureId') == 'gita':
            wb = v.get('wordBreakdown', [])
            if not wb:
                continue

            ne_words = []
            hi_words = []

            for item in wb:
                s_word = item.get('sanskritWord', '')
                t_word = item.get('transliteration', '')
                g_role = item.get('grammaticalRole', 'पदार्थः')
                d_meaning = item.get('directMeaning', '')

                # Nepali word
                ne_meaning = cache['ne'].get(d_meaning, d_meaning)
                ne_words.append({
                    "sanskritWord": s_word,
                    "transliteration": t_word,
                    "grammaticalRole": g_role,
                    "directMeaning": ne_meaning
                })

                # Hindi word
                hi_meaning = cache['hi'].get(d_meaning, d_meaning)
                hi_words.append({
                    "sanskritWord": s_word,
                    "transliteration": t_word,
                    "grammaticalRole": g_role,
                    "directMeaning": hi_meaning
                })

            translations = v.get('translations', {})
            if not isinstance(translations, dict):
                translations = {}

            if 'ne' in translations:
                translations['ne']['words'] = ne_words
            else:
                translations['ne'] = {"words": ne_words}

            if 'hi' in translations:
                translations['hi']['words'] = hi_words
            else:
                translations['hi'] = {"words": hi_words}

            v['translations'] = translations
            total_words_populated += len(wb)

    print(f"Total word entries populated: {total_words_populated} words across all verses.")

    # Save updated ui_fixture.json
    print(f"Saving updated {FIXTURE_PATH}...")
    with open(FIXTURE_PATH, 'w', encoding='utf-8') as f:
        json.dump(fixture, f, ensure_ascii=False, indent=2)

    print(f"[SUCCESS] ui_fixture.json updated with complete word-by-word breakdown for Nepali and Hindi!")

if __name__ == '__main__':
    main()
