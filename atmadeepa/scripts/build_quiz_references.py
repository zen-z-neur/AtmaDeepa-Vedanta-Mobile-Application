"""Package only the app's existing source passages cited by the daily quiz.

No downloads, new translations, corpus publication or database writes. Canonical
addresses are resolved against the pinned Sanskrit inventory, not guessed from
the reader's flattened chapter numbers.
"""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BACKEND = ROOT.parent / 'backend'
bank = (ROOT / 'lib/quiz/quiz_bank.dart').read_text(encoding='utf-8')
rows = bank.split("const englishQuiz = r'''", 1)[1].split("'''", 1)[0].strip().splitlines()
corpus = json.loads((BACKEND / 'artifacts/corpus_draft.json').read_text(encoding='utf-8'))
records = {v['id']: v for v in corpus['verses']}
sources = {}
prose = {
    'Sadhana-chatushtaya: viveka': 'tattvabodha_1_3',
    'Sadhana-chatushtaya: vairagya': 'tattvabodha_1_4',
    'Shama-adi-shatka-sampatti: uparama': 'tattvabodha_1_5',
    'Atma-viveka': 'tattvabodha_2_1',
    'Sthula-sharira': 'tattvabodha_2_2',
    'Sukshma-sharira': 'tattvabodha_2_3',
    'Karana-sharira': 'tattvabodha_2_4',
    'Avastha-traya: sushupti': 'tattvabodha_3_3',
}
references, verses = {}, {}
for index, row in enumerate(rows, 1):
    sid, address, *_ = row.split('|')
    if sid not in sources:
        sources[sid] = json.loads((BACKEND / f'artifacts/sanskrit_sources/{sid}.json').read_text(encoding='utf-8'))['units']
    units = sources[sid]
    nums = [int(n) for n in re.split(r'[.–]', address) if n.isdigit()]
    if sid == 'tattvabodha':
        candidates = [u for u in units if u['id'] == prose[address]]
    elif sid == 'brahma_sutras':
        candidates = [u for u in units if (u['adhyayaNumber'], u['padaNumber'], u['verseNumber']) == tuple(nums)]
    elif sid in ('chandogya', 'brihadaranyaka'):
        target = '.'.join(map(str, nums[:3]))
        candidates = [u for u in units if u.get('canonicalReference', u['id'].removeprefix(sid + '_').replace('_', '.')) == target]
    else:
        if sid == 'katha':
            chapter, number = (nums[0] - 1) * 3 + nums[1], nums[2]
        elif sid == 'mundaka':
            chapter, number = (nums[0] - 1) * 2 + nums[1], nums[2]
        elif sid == 'aitareya':
            chapter, number = nums[0], nums[2] + ({1: 0, 2: 4, 3: 9}[nums[1]] if nums[0] == 1 else 0)
        elif sid == 'taittiriya':
            chapter, number = nums[:2]
        elif len(nums) == 1:
            chapter, number = 1, nums[0]
        else:
            chapter, number = nums[:2]
        candidates = [u for u in units if (u['chapterNumber'], u['verseNumber']) == (chapter, number)]
    if len(candidates) != 1:
        raise ValueError((index, sid, address, [u['id'] for u in candidates]))
    unit = candidates[0]
    verse_id = f"chandogya_{unit['canonicalReference'].replace('.', '_')}" if sid == 'chandogya' else unit['id']
    if verse_id not in records:
        matches = [v for v in corpus['verses'] if v['scriptureId'] == sid
                   and (v['chapterNumber'], v['verseNumber']) == (unit['chapterNumber'], unit['verseNumber'])]
        if len(matches) != 1:
            raise ValueError((verse_id, 'ambiguous app address'))
        verse_id = matches[0]['id']
    verse = dict(records[verse_id])
    if verse['scriptureId'] != sid or not verse['sanskritVerse'].strip():
        raise ValueError((verse_id, 'missing source text'))
    normalize = lambda text: re.sub(r'[\s\d०-९।॥.,:;()\[\]\u0951-\u0954\u200c\u200d]', '', text)
    expected, actual = normalize(unit['sanskritVerse']), normalize(verse['sanskritVerse'])
    if not actual.startswith(expected[:48]):
        raise ValueError((index, verse_id, 'source text does not match pinned canonical address', expected[:48], actual[:48]))
    # Preserve existing source text, locale provenance and editorial status.
    references[f'vedanta_{index:03d}'] = {'verseId': verse_id, 'scriptureId': sid, 'address': address}
    verses[verse_id] = verse
output = ROOT / 'assets/content/quiz_references.json'
output.write_text(json.dumps({'version': 1, 'references': references, 'verses': list(verses.values())}, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
print(f'{len(references)} exact quiz references, {len(verses)} source passages, {output.stat().st_size:,} bytes')
