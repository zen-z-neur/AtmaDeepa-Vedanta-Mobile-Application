"""Copy source content into a local UI fixture; this is not a production export."""
import json
import re
from pathlib import Path

SOURCE = Path(r"D:\As a Developer\AtmaDeepa - Kotlin")
REPO = SOURCE / "app/src/main/java/com/example/data/repository"
OUT = Path(__file__).resolve().parents[1] / "assets/content"


def split_args(text):
    result, start, depth, quote, escape = [], 0, 0, False, False
    for i, char in enumerate(text):
        if quote:
            if escape:
                escape = False
            elif char == "\\":
                escape = True
            elif char == '"':
                quote = False
        elif char == '"':
            quote = True
        elif char in "([{":
            depth += 1
        elif char in ")]}":
            depth -= 1
        elif char == "," and depth == 0:
            result.append(text[start:i].strip())
            start = i + 1
    result.append(text[start:].strip())
    return [x for x in result if x]


def value(raw):
    raw = raw.strip()
    if raw.startswith('"'):
        try:
            return json.loads(raw.replace("\\$", "$"))
        except json.JSONDecodeError:
            return raw[1:raw.rfind('"')].replace("\\n", "\n").replace('\\"', '"')
    if raw.startswith("listOf("):
        return [value(x) for x in split_args(raw[7:raw.rfind(")")])]
    if raw == "null":
        return None
    if raw in ("true", "false"):
        return raw == "true"
    if re.fullmatch(r"\d+", raw):
        return int(raw)
    return raw.rsplit(".", 1)[-1]


def calls(text, name):
    for match in re.finditer(r"\b" + name + r"\(", text):
        if "data class" in text[max(0, match.start()-20):match.start()]:
            continue
        start = match.end()
        depth, quote, escape = 1, False, False
        for i in range(start, len(text)):
            c = text[i]
            if quote:
                if escape:
                    escape = False
                elif c == "\\":
                    escape = True
                elif c == '"':
                    quote = False
            elif c == '"':
                quote = True
            elif c == "(":
                depth += 1
            elif c == ")":
                depth -= 1
                if depth == 0:
                    yield split_args(text[start:i])
                    break


def named(filename, name):
    result = []
    for args in calls((REPO / filename).read_text(encoding="utf-8"), name):
        item = {}
        for arg in args:
            m = re.match(r"(?:\s*//[^\n]*\n)*\s*(\w+)\s*=\s*(.*)", arg, re.S)
            if m:
                item[m[1]] = value(m[2])
        if item.get("id"):
            result.append(item)
    return result


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    scriptures = named("VedantaDataRepository.kt", "Scripture")
    scriptures += named("VedantaPrakaranaData.kt", "Scripture")
    scriptures = list({s["id"]: s for s in scriptures}.values())
    verses = json.loads((SOURCE / "app/src/main/assets/corpus/all_verses.json").read_text(encoding="utf-8-sig"))
    verses = list({v["id"]: v for v in reversed(verses)}.values())
    verses.sort(key=lambda v: (v["scriptureId"], v.get("chapterNumber", 1), v.get("verseNumber", 1)))
    canon = []
    keys = ["number", "nameSanskrit", "nameEnglish", "veda", "isMajorOrAvailable", "availableScriptureId", "briefTheme"]
    for args in calls((REPO / "Vedanta108UpanishadsRepository.kt").read_text(encoding="utf-8"), "MuktikaUpanishad"):
        if args and re.match(r"^\d", args[0]):
            canon.append(dict(zip(keys, map(value, args))))
    payload = {
        "fixtureOnly": True,
        "source": "Existing Kotlin metadata and bundled all_verses.json; not a verified runtime corpus export",
        "scriptures": scriptures,
        "chapters": named("VedantaChaptersData.kt", "ChapterInfo") + named("VedantaPrakaranaData.kt", "ChapterInfo"),
        "verses": verses,
        "dictionary": named("VedantaDictionaryRepository.kt", "VedantaDictionaryEntry"),
        "concepts": named("VedantaDataRepository.kt", "VedantaConcept"),
        "faqs": named("VedantaFaqRepository.kt", "VedantaFaqItem"),
        "canon": canon,
    }
    (OUT / "ui_fixture.json").write_text(json.dumps(payload, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(json.dumps({k: len(v) for k, v in payload.items() if isinstance(v, list)}))


if __name__ == "__main__":
    main()
