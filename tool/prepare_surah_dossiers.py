#!/usr/bin/env python3
"""
Builds compact, gitignored per-Surah Tafsir & semantic-signal dossiers in `tmp/dossiers/`
for all 114 Surahs (canonical KFGQPC Hafs + Madani II alignment + Al-Mukhtasar Tafsir +
word count + exact Nida' detection + long-ayah flag).
Used to author accurate, Tafsir-grounded V3 Surah structures with ZERO hallucinated text.
"""
import json
import os
import re
import sqlite3
import sys
import time
import urllib.request

sys.stdout.reconfigure(encoding="utf-8")

MUKHTASAR_BASE = "https://cdn.jsdelivr.net/gh/spa5k/tafsir_api@main/tafsir/ar-tafsir-al-mukhtasar"
OUT_DIR = "tmp/dossiers"
CACHE_DIR = "tmp/tafsir_mukhtasar"

NIDA_RULES = [
    ("believers", r"\bيا ايها الذين امنوا\b"),
    ("mankind", r"\bيا ايها الناس\b"),
    ("baniAdam", r"\bيا بني ادم\b"),
    ("baniIsrael", r"\bيا بني اسرايل\b"),
    ("peopleOfBook", r"\bيا اهل الكتاب\b"),
    ("prophet", r"\bيا ايها النبي\b"),
    ("messenger", r"\bيا ايها الرسول\b"),
    ("disbelievers", r"\bيا ايها (الذين كفروا|الكافرون)\b"),
    ("myServants", r"\bيا عبادي\b|\bيا عباد\b"),
    ("myPeople", r"\bيا قوم\b"),
    ("myFatherOrSon", r"\bيا ابت\b|\bيا بني\b"),
]

CATEGORY_RULES = [
    ("paradiseMercy", r"(جنات تجري|للمتقين|في جنات|اصحاب الجنه|اصحاب اليمين|ولهم فيها|رحمته|مغفره)"),
    ("warningHell", r"(اصحاب النار|اصحاب الشمال|جهنم|عذاب اليم|عذاب مهين|عذاب عظيم|ويل يومئذ|السعير|الحميم|سقر)"),
    ("tawhidCreation", r"(ومن اياته|الم تر|الم نجعل|الله الذي خلق|وهو الذي خلق|وهو الذي انشا|خلق السموات|السموات والارض)"),
    ("legislationEthics", r"(يسالونك عن|كتب عليكم|حرمت عليكم|احل لكم|ولكم نصف|يوصيكم الله|اقيموا الصلاه|اتوا الزكاه|بالوالدين احسانا)"),
    ("prophetsStory", r"^(واذ |اذ قال|ولقد ارسلنا|كذبت |وقال فرعون|قال موسي|قال ابراهيم|قال نوح)"),
    ("hereafterUnseen", r"^(اذا |يوم |ربنا |رب |قل هو الله|قل اعوذ)"),
]


def detect_nida(norm: str):
    for kind, pat in NIDA_RULES:
        if re.search(pat, norm):
            return kind
    return None


def detect_category(norm: str, nida):
    if nida is not None:
        return "nidaCall"
    for cat, pat in CATEGORY_RULES:
        if re.search(pat, norm):
            return cat
    return None


def fetch_mukhtasar(surah_no: int):
    os.makedirs(CACHE_DIR, exist_ok=True)
    cache_path = os.path.join(CACHE_DIR, f"{surah_no:03d}.json")
    if os.path.exists(cache_path) and os.path.getsize(cache_path) > 20:
        return json.load(open(cache_path, encoding="utf-8"))
    url = f"{MUKHTASAR_BASE}/{surah_no}.json"
    req = urllib.request.Request(url, headers={"User-Agent": "AyahAtlas-Dossier/3.0"})
    with urllib.request.urlopen(req, timeout=20) as r:
        data = json.loads(r.read().decode("utf-8"))
    with open(cache_path, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False)
    time.sleep(0.05)
    return data


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    conn = sqlite3.connect("assets/data/quran_canonical_v3.db")
    surahs = conn.execute(
        "SELECT surah_number, name_ar, revelation_place, hafs_count, warsh_count FROM surahs ORDER BY surah_number"
    ).fetchall()

    # Optional CLI filter: python tool/prepare_surah_dossiers.py 1 2 7
    wanted = {int(x) for x in sys.argv[1:]} if len(sys.argv) > 1 else set(range(1, 115))

    built = 0
    nida_index = []
    for sno, name_ar, rev, hc, wc in surahs:
        if sno not in wanted:
            continue
        taf_list = fetch_mukhtasar(sno)
        taf_by_ayah = {int(x["ayah"]): str(x.get("text", "")).strip() for x in taf_list}
        rows = conn.execute(
            "SELECT verse_number, text_uthmani, search_normalized FROM verses WHERE edition_id='kfgqpc-hafs-kufi-v1' AND surah_number=? ORDER BY verse_number",
            (sno,),
        ).fetchall()
        verses = []
        for vn, uth, norm in rows:
            wc_tok = len(uth.split())
            nida = detect_nida(norm)
            cat = detect_category(norm, nida)
            if nida:
                nida_index.append({"s": sno, "v": vn, "nida": nida, "snippet": norm[:70]})
            verses.append({
                "v": vn,
                "words": wc_tok,
                "long": wc_tok > 30,
                "nida": nida,
                "autoCat": cat,
                "norm": norm[:120],
                "tafsir": taf_by_ayah.get(vn, "")[:260],
            })
        dossier = {
            "surahNumber": sno,
            "nameAr": name_ar,
            "revelation": rev,
            "hafsCount": hc,
            "warshQalunCount": wc,
            "longAyahCount": sum(1 for x in verses if x["long"]),
            "nidaCount": sum(1 for x in verses if x["nida"]),
            "verses": verses,
        }
        with open(os.path.join(OUT_DIR, f"surah_{sno:03d}.json"), "w", encoding="utf-8") as f:
            json.dump(dossier, f, ensure_ascii=False, indent=1)
        built += 1

    conn.close()
    if nida_index and len(wanted) == 114:
        with open(os.path.join(OUT_DIR, "nida_index.json"), "w", encoding="utf-8") as f:
            json.dump(nida_index, f, ensure_ascii=False, indent=1)
    print(f"Prepared {built} Surah dossiers in {OUT_DIR}/ (nida hits indexed: {len(nida_index)})")


if __name__ == "__main__":
    main()
