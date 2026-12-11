"""Builds assets/quran/ from the downloaded sources. Text is copied verbatim.

Usage: python -I tool/build_quran_data.py <download folder> <repo root>

The download folder holds:
  uthmani.txt, simple.txt   tanzil.net/download, "text with aya numbers"
  quran-data.xml            tanzil.net/res/text/metadata/quran-data.xml
  bengali_rwwad/<n>.json    quranenc.com/api/v1/translation/sura/bengali_rwwad/<n>
  english_saheeh/<n>.json   quranenc.com/api/v1/translation/sura/english_saheeh/<n>
  list_bn.json, list_en.json  quranenc.com/api/v1/translations/list/<lang>
"""

import hashlib
import json
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

TOTAL = 6236
TRANSLATIONS = {"bn": ("bengali_rwwad", "list_bn.json"), "en": ("english_saheeh", "list_en.json")}


def read_tanzil(path):
    verses, notice = {}, []
    for line in path.read_text(encoding="utf-8-sig").split("\n"):
        line = line.rstrip("\r")
        if line.startswith("#"):
            notice.append(line)
        elif line:
            sura, aya, text = line.split("|", 2)
            verses[(int(sura), int(aya))] = text
    assert len(verses) == TOTAL, (path, len(verses))
    return verses, "\n".join(notice) + "\n"


def write_json(path, value):
    path.write_text(json.dumps(value, ensure_ascii=False, separators=(",", ":")), encoding="utf-8", newline="\n")


def main(source, repo):
    out = repo / "assets" / "quran"
    out.mkdir(parents=True, exist_ok=True)
    uthmani, notice = read_tanzil(source / "uthmani.txt")
    simple, _ = read_tanzil(source / "simple.txt")
    xml = (source / "quran-data.xml").read_text(encoding="utf-8")
    # The metadata file has no DTD; refusing one rules out entity attacks.
    assert "<!DOCTYPE" not in xml and "<!ENTITY" not in xml
    meta = ET.fromstring(xml.encode("utf-8"))
    surahs = json.loads((repo / "assets" / "json" / "surahs.json").read_text(encoding="utf-8"))

    counts = [int(s.get("ayas")) for s in meta.find("suras")]
    assert len(counts) == 114 and sum(counts) == TOTAL
    assert [s["numberOfAyahs"] for s in surahs] == counts, "surahs.json disagrees with Tanzil"

    juz = [[int(j.get("sura")), int(j.get("aya"))] for j in meta.find("juzs")]
    assert len(juz) == 30

    sources = {"arabic": {"name": "Tanzil Project, Uthmani text 1.1", "url": "https://tanzil.net", "license": "CC BY 3.0"}}
    digests = {}
    for number, count in enumerate(counts, 1):
        translated = {}
        for lang, (key, _) in TRANSLATIONS.items():
            rows = json.loads((source / key / f"{number}.json").read_text(encoding="utf-8"))["result"]
            assert [int(r["aya"]) for r in rows] == list(range(1, count + 1)), (key, number)
            translated[lang] = rows
        ayahs = []
        for i in range(count):
            ayah = {"a": uthmani[(number, i + 1)], "s": simple[(number, i + 1)]}
            for lang, rows in translated.items():
                ayah[lang] = rows[i]["translation"]
                if rows[i]["footnotes"]:
                    ayah[f"{lang}Note"] = rows[i]["footnotes"]
            ayahs.append(ayah)
        write_json(out / f"{number}.json", ayahs)
        text = "\n".join(a["a"] for a in ayahs)
        digests[str(number)] = {"count": count, "sha256": hashlib.sha256(text.encode()).hexdigest()}

    for lang, (key, listing) in TRANSLATIONS.items():
        entries = json.loads((source / listing).read_text(encoding="utf-8"))["translations"]
        entry = next(e for e in entries if e["key"] == key)
        sources[lang] = {"name": entry["title"], "url": f"https://quranenc.com/en/browse/{key}", "version": entry["version"]}

    write_json(out / "meta.json", {"juz": juz, "sources": sources})
    (out / "LICENSE-tanzil.txt").write_text(notice, encoding="utf-8", newline="\n")

    fixture_path = repo / "test" / "fixtures" / "arabic_integrity.json"
    fixture = json.loads(fixture_path.read_text(encoding="utf-8"))
    fixture.pop("quran.json", None)
    fixture = {"quran": digests, **{k: v for k, v in fixture.items() if k != "quran"}}
    fixture_path.write_text(json.dumps(fixture, indent=2) + "\n", encoding="utf-8", newline="\n")
    print("wrote", len(counts), "surahs")


main(Path(sys.argv[1]), Path(sys.argv[2]))
