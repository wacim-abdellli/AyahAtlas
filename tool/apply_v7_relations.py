"""V7 Quran-Wide Semantic Relations Annotator (all 114 Surahs).

Reads canonical KFGQPC Hafs text from `assets/data/quran_canonical_v1.db`
(strictly read-only!) and enriches `fork` and `single` blocks inside
`assets/trees/surah_001.json .. surah_114.json` with accurate
`TreeBlockRelation` values:
  - oathResponse, questionAnswer, parableLesson, commandReward,
    refrainAnchor, contrast, causeEffect, dialogue, proof, expansion,
    chronological, parallel.

NEVER mutates canonical Quran text, verse numbering, or riwaya mappings.
"""

from __future__ import annotations

import collections
import glob
import json
import os
import re
import sqlite3

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DB_PATH = os.path.join(ROOT, "assets", "data", "quran_canonical_v1.db")
TREES_DIR = os.path.join(ROOT, "assets", "trees")

DIACRITICS_RE = re.compile(r"[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]")


def strip_tashkeel(text: str) -> str:
    s = DIACRITICS_RE.sub("", text)
    s = s.replace("\u0671", "\u0627")  # alef wasla -> alef
    s = s.replace("أ", "ا").replace("إ", "ا").replace("آ", "ا")
    return re.sub(r"\s+", " ", s).strip()


def load_hafs_verses() -> dict[tuple[int, int], str]:
    conn = sqlite3.connect(f"file:{DB_PATH}?mode=ro", uri=True)
    cur = conn.cursor()
    # Discover table & columns safely
    tables = [r[0] for r in cur.execute("SELECT name FROM sqlite_master WHERE type='table'").fetchall()]
    verses: dict[tuple[int, int], str] = {}
    for t in ("verses", "canonical_verses", "ayahs"):
        if t in tables:
            cols = [r[1] for r in cur.execute(f"PRAGMA table_info({t})").fetchall()]
            if "surah" in cols and "ayah" in cols:
                s_col, a_col = "surah", "ayah"
            elif "surah_number" in cols and "verse_number" in cols:
                s_col, a_col = "surah_number", "verse_number"
            else:
                continue
            txt_col = "text_uthmani" if "text_uthmani" in cols else ("text" if "text" in cols else cols[-1])
            ed_col = "edition" if "edition" in cols else ("riwaya" if "riwaya" in cols else None)
            if ed_col:
                rows = cur.execute(
                    f"SELECT {s_col}, {a_col}, {txt_col} FROM {t} WHERE {ed_col} LIKE '%hafs%'"
                ).fetchall()
            else:
                rows = cur.execute(f"SELECT {s_col}, {a_col}, {txt_col} FROM {t}").fetchall()
            for s_num, a_num, txt in rows:
                verses[(int(s_num), int(a_num))] = strip_tashkeel(txt or "")
            if verses:
                break
    conn.close()
    if not verses:
        raise RuntimeError(f"Could not read Hafs verses from {DB_PATH} (tables={tables})")
    return verses


# Known oath-opening Surahs & specific patterns
OATH_RE = re.compile(
    r"^(لا اقسم|والسماء|والشمس|والليل|والنهار|والضحى|والفجر|والعصر|والتين|والعاديات|"
    r"والنازعات|والمرسلات|والذاريات|والطور|والنجم|والصافات|والقلم|وفجر|"
    r"والشفع|فلا اقسم|ورب السماء|فوربك|تالله|والله لا)"
)
QUESTION_RE = re.compile(
    r"(^يسالونك|^ويسالونك|^فهل|^هل اتاك|^هل ينظرون|^اما|^عم يتساءلون|"
    r"^وما ادراك|^افلا تعقلون|^افلا يتدبرون|^افلا ينظرون|^افلم يسيروا|"
    r"^الم تر|^الم نشرح|^الم يجعل|^الست|^اتستبدلون|^فباي الاء)"
)
PARABLE_RE = re.compile(
    r"(مثلهم كمثل|مثل الذين|مثل الجنة|ضرب الله مثلا|واضرب لهم مثلا|"
    r"كمثل |كمثل حبة|انما مثل الحياة)"
)
COMMAND_RE = re.compile(
    r"^(قل |يا ايها الذين امنوا|يا ايها الناس|يا ايها النبي|اتقوا |اقيموا |انفقوا |"
    r"واعبدوا |فاصبر |فاستقم |ادع الى|سبح |فسبح |اقرا )"
)
DIALOGUE_RE = re.compile(
    r"(^قال |^قالوا |^قالت |^فقال |^فقالوا |^يقولون |^ويقولون |^واذ قال )"
)
CAUSE_EFFECT_RE = re.compile(
    r"(بما كانوا|بما كسبت|فذوقوا|فبذلك|ولذلك|ذلك بان|فلما |فاذا |جزاء |"
    r"فجعلهم|فاهلكناهم|فانجيناه)"
)
PROOF_RE = re.compile(
    r"(ان في ذلك لايات|ان في خلق|الم نجعل|وهو الذي|الله الذي|افرايتم|"
    r"خلق السماوات|تبارك الذي|والذي )"
)
CONTRAST_RE = re.compile(
    r"(فاما من|واما من|ان الابرار|وان الفجار|فريق في الجنة|فريق في السعير|"
    r"يستوي |لا يستوي|الذين امنوا.*الذين كفروا)"
)

STORY_SURAHS = {7, 11, 12, 18, 19, 20, 21, 26, 27, 28, 37, 38, 51, 54, 71}


def classify_block(
    surah_num: int,
    block: dict,
    branch_cat: str,
    hafs_map: dict[tuple[int, int], str],
) -> str | None:
    btype = block.get("type")
    if btype == "contrast":
        return None  # ContrastColumnsBlock already carries explicit contrast layout

    slots: list[dict] = []
    if btype == "single" and isinstance(block.get("slot"), dict):
        slots = [block["slot"]]
    else:
        if isinstance(block.get("leadSlot"), dict):
            slots.append(block["leadSlot"])
        slots.extend(s for s in block.get("slots", []) if isinstance(s, dict))

    if not slots:
        return block.get("relation")

    # 1. Refrain anchors take highest clarity priority when explicitly tagged
    if any(s.get("refrainGroup") for s in slots) and len(slots) <= 4:
        first_ref = [s for s in slots if s.get("refrainGroup")]
        if len(first_ref) >= 1 and (
            btype == "single" or any(s.get("refrainTotal", 0) >= 3 for s in first_ref)
        ):
            # Only tag as refrainAnchor when refrain is the defining anchor of this block
            if len(first_ref) == len(slots) or (btype == "single"):
                return "refrainAnchor"

    texts = [hafs_map.get((surah_num, int(s.get("verse", 0))), "") for s in slots]
    joined = " ".join(t for t in texts if t)
    lead_text = texts[0] if texts else ""
    existing = block.get("relation")

    # 2. High-precision Quranic structures override generic/missing relations
    if OATH_RE.search(lead_text) or any(t.startswith(("لا اقسم", "فلا اقسم")) for t in texts):
        return "oathResponse"

    if PARABLE_RE.search(joined):
        return "parableLesson"

    if any(QUESTION_RE.search(t) for t in texts[:2]) and ("فباي الاء" not in joined):
        return "questionAnswer"

    if existing:
        return existing

    # 3. Classify remaining unannotated blocks with clear Quranic rules
    if CONTRAST_RE.search(joined):
        return "contrast"

    if any(s.get("nidaKind") for s in slots) or COMMAND_RE.search(lead_text):
        return "commandReward"

    if any(DIALOGUE_RE.search(t) for t in texts) or branch_cat == "dialogue":
        return "dialogue"

    if any(PROOF_RE.search(t) for t in texts) or branch_cat == "tawhidCreation":
        return "proof"

    if any(CAUSE_EFFECT_RE.search(t) for t in texts):
        return "causeEffect"

    if surah_num in STORY_SURAHS or branch_cat in ("propheticStory", "storyHistory"):
        return "chronological"

    if btype == "fork":
        return "expansion" if len(slots) >= 3 else "parallel"

    return "parallel"


def main() -> None:
    hafs_map = load_hafs_verses()
    print(f"Loaded {len(hafs_map)} canonical Hafs verses (read-only).")

    stats = collections.Counter()
    updated_blocks = 0
    total_blocks = 0
    touched_files = 0

    for path in sorted(glob.glob(os.path.join(TREES_DIR, "surah_*.json"))):
        if os.path.basename(path) == "surah_trees.json":
            continue
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        if "surah" not in data:
            continue

        surah = data["surah"]
        s_num = int(surah["surahNumber"])
        changed = False

        for branch in surah.get("branches", []):
            b_cat = branch.get("category") or ""
            for block in branch.get("blocks", []):
                total_blocks += 1
                new_rel = classify_block(s_num, block, b_cat, hafs_map)
                if new_rel is not None:
                    stats[new_rel] += 1
                    if block.get("relation") != new_rel:
                        block["relation"] = new_rel
                        updated_blocks += 1
                        changed = True
                elif block.get("type") == "contrast":
                    stats["contrast_layout"] += 1

        if changed:
            with open(path, "w", encoding="utf-8") as f:
                json.dump(data, f, ensure_ascii=False, indent=2)
                f.write("\n")
            touched_files += 1

    print(f"Updated {updated_blocks}/{total_blocks} blocks across {touched_files} Surah JSON packs.")
    print("Relation distribution across ALL 114 Surahs:")
    for k, v in stats.most_common():
        print(f"  {k:18s}: {v}")


if __name__ == "__main__":
    main()
