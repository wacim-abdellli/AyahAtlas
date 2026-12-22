"""V10 Long-Ayah Semantic Waqf Clause Splitter (all 114 Surahs).

Splits every Hafs verse with >= 30 words strictly at authoritative KFGQPC
Waqf stop signs (ۖ ۗ ۘ ۙ ۚ ۛ), merging tiny < 5-word fragments into neighbors
so every clause card is calm, comfortable, and 100% byte-exact:
  ' '.join(sliceWordRange(text, c.startWord, c.endWord)) == text_uthmani.

Also replaces robotic 'مقطع وقف N' labels with concise semantic Arabic titles
and enriches missing `edgeLabelAr` bridges from V7 `TreeBlockRelation` / topic cues.

Strictly read-only on `assets/data/quran_canonical_v3.db` (zero text mutation!).
"""

from __future__ import annotations

import glob
import json
import os
import re
import sqlite3

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DB_PATH = os.path.join(ROOT, "assets", "data", "quran_canonical_v3.db")
TREES_DIR = os.path.join(ROOT, "assets", "trees")

WAQF_CHARS = {"\u06D6", "\u06D7", "\u06D8", "\u06D9", "\u06DA", "\u06DB"}
DIACRITICS_RE = re.compile(r"[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]")
MIN_LONG_WORDS = 30
MIN_CLAUSE_WORDS = 5
MAX_CLAUSES = 8


def strip_tashkeel(s: str) -> str:
    s = DIACRITICS_RE.sub("", s)
    s = s.replace("\u0671", "ا").replace("أ", "ا").replace("إ", "ا").replace("آ", "ا")
    return re.sub(r"\s+", " ", s).strip()


def load_all_editions() -> tuple[dict[tuple[int, int], str], dict[tuple[int, int], str], dict[tuple[int, int], str]]:
    conn = sqlite3.connect(f"file:{DB_PATH}?mode=ro", uri=True)
    cur = conn.cursor()
    tables = [r[0] for r in cur.execute("SELECT name FROM sqlite_master WHERE type='table'").fetchall()]
    for t in tables:
        cols = [r[1] for r in cur.execute(f"PRAGMA table_info({t})").fetchall()]
        if "text_uthmani" in cols:
            sc = "surah_number" if "surah_number" in cols else "surah"
            ac = "verse_number" if "verse_number" in cols else "ayah"
            ed = "edition_id" if "edition_id" in cols else "edition"
            def _fetch(pat: str) -> dict[tuple[int, int], str]:
                rows = cur.execute(
                    f"SELECT {sc}, {ac}, text_uthmani FROM {t} WHERE {ed} LIKE ?",
                    (pat,),
                ).fetchall()
                return {(int(s), int(a)): txt for s, a, txt in rows}
            hafs = _fetch("%hafs%")
            warsh = _fetch("%warsh%")
            qalun = _fetch("%qalun%")
            conn.close()
            return hafs, warsh, qalun
    conn.close()
    raise RuntimeError(f"Could not locate text_uthmani table in {DB_PATH} (tables={tables})")


def word_tokens(text: str) -> list[str]:
    return [w for w in text.split() if w.strip()]


def infer_clause_title(slice_text: str, idx: int, total: int) -> str:
    """Assigns a concise, respectful 2-3 word Arabic semantic label for a Waqf clause."""
    n = strip_tashkeel(slice_text)
    if n.startswith("يا ايها الذين امنوا"):
        return "نداء المؤمنين"
    if n.startswith("يا ايها الناس"):
        return "نداء للناس"
    if n.startswith("يا ايها النبي"):
        return "توجيه للنبي"
    if "والله بكل شيء عليم" in n or "ان الله عليم" in n or "وكان الله غفورا" in n or "ان الله غفور" in n:
        return "ختام بالتعظيم"
    if "والله بما تعملون" in n or "بما يعملون" in n:
        return "ختام بالرقابة"
    if "فان لم " in n or "وان كنتم " in n or "وان خفتم " in n or "وان طلقتم" in n:
        return "حالة واستثناء"
    if "الا من " in n or "الا الذين " in n or "الا ان " in n or "الا ابليس" in n:
        return "استثناء وبيان"
    if "ولقد " in n or "واذ " in n:
        return "مشهد وتذكير"
    if "ذلك بان" in n or "ذلكم " in n or "ذلك ادنى" in n or "ذلك خير" in n:
        return "حكمة وتعليل"
    if "فمن " in n or "ومن يفعل" in n or "ومن يتق" in n:
        return "شرط وجزاء"
    if "واتقوا الله" in n or "فتقوا الله" in n:
        return "أمر بالتقوى"
    if "قال " in n or "فقال" in n or "قالوا " in n:
        return "حوار ومقولة"
    if "ولا " in n[:14] or "لا جناح" in n[:16]:
        return "نهي أو رخصة"
    if "قد " in n[:6]:
        return "تحقيق وبيان"
    if "ان الذين " in n[:14] or "والذين " in n[:12]:
        return "صفة الفريق"
    if "كتب " in n[:12] or "اكتبوه" in n or "كاتب" in n:
        return "توثيق وكتابة"
    if "اشهدوا" in n or "استشهدوا" in n or "الشهادة" in n:
        return "إشهاد وشهادة"
    if "رهان" in n or "سفر" in n:
        return "استثناء السفر"
    if idx == 0:
        return "افتتاح المعنى"
    if idx == total - 1:
        return "خاتمة الآية"
    return f"متابعة المعنى ({idx + 1})"


def infer_clause_cue(slice_text: str, fallback: str | None) -> str:
    n = strip_tashkeel(slice_text)
    if "كاتب" in n or "اكتبوه" in n or "كتب" in n:
        return "contractScroll"
    if "شهد" in n or "الشهادة" in n:
        return "scalesJustice"
    if "سفر" in n or "رهان" in n:
        return "camelDesert"
    if "اتقوا" in n or "تقوى" in n:
        return "shieldRefuge"
    if "يا ايها" in n[:12]:
        return "nidaCallBanner"
    if "نار" in n or "عذاب" in n or "جهنم" in n:
        return "warningFlame"
    if "جنة" in n or "جنات" in n:
        return "gateParadise"
    if "سماء" in n or "السموات" in n:
        return "heavensLayers"
    if "ارض" in n:
        return "earthPath"
    if "ماء" in n or "مطر" in n:
        return "rainCloud"
    if "قال" in n[:10] or "يقول" in n[:10]:
        return "echoVoice"
    if "عليم" in n or "حكيم" in n or "غفور" in n:
        return "lighthouseGuide"
    if "صلاة" in n or "صوم" in n or "زكاة" in n:
        return "prayerMat"
    return fallback or "bookKitab"


def split_at_waqf(text: str) -> list[tuple[int, int]]:
    words = word_tokens(text)
    n = len(words)
    if n < MIN_LONG_WORDS:
        return []

    raw_cuts: list[int] = [0]
    for i, w in enumerate(words):
        if i == n - 1:
            continue
        if any(c in w for c in WAQF_CHARS):
            raw_cuts.append(i + 1)
    raw_cuts.append(n)

    # Deduplicate cuts
    cuts = sorted(set(raw_cuts))
    if len(cuts) < 3:
        return []

    # Merge tiny fragments (< MIN_CLAUSE_WORDS) into neighbor
    merged: list[tuple[int, int]] = []
    for a, b in zip(cuts, cuts[1:]):
        if merged and (b - a) < MIN_CLAUSE_WORDS:
            pa, _pb = merged[-1]
            merged[-1] = (pa, b)
        else:
            merged.append((a, b))
    if len(merged) >= 2 and (merged[0][1] - merged[0][0]) < MIN_CLAUSE_WORDS:
        a0, _ = merged[0]
        _, b1 = merged[1]
        merged[0:2] = [(a0, b1)]

    # Cap at MAX_CLAUSES by merging shortest adjacent pair
    while len(merged) > MAX_CLAUSES:
        best_i = min(range(len(merged) - 1), key=lambda i: (merged[i][1] - merged[i][0]) + (merged[i + 1][1] - merged[i + 1][0]))
        a0, _ = merged[best_i]
        _, b1 = merged[best_i + 1]
        merged[best_i : best_i + 2] = [(a0, b1)]

    if len(merged) < 2:
        return []
    return merged


def main() -> None:
    hafs, warsh, qalun = load_all_editions()
    print(f"Loaded Hafs={len(hafs)}, Warsh={len(warsh)}, Qalun={len(qalun)} verses from {os.path.basename(DB_PATH)}.")

    split_count = 0
    relabeled_count = 0
    edge_added = 0
    touched_files = 0

    for path in sorted(glob.glob(os.path.join(TREES_DIR, "surah_*.json"))):
        if os.path.basename(path) == "surah_trees.json":
            continue
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        if "surah" not in data:
            continue
        s_num = int(data["surah"]["surahNumber"])
        changed = False

        for branch in data["surah"].get("branches", []):
            for block in branch.get("blocks", []):
                btype = block.get("type")
                if btype == "contrast":
                    continue
                rel = block.get("relation")
                slots = [block["slot"]] if btype == "single" else (
                    ([block["leadSlot"]] if isinstance(block.get("leadSlot"), dict) else [])
                    + [s for s in block.get("slots", []) if isinstance(s, dict)]
                )
                for s_idx, slot in enumerate(slots):
                    v_num = int(slot.get("verse", 0))
                    # 1. Enrich missing edgeLabelAr from relation label (tier-2 micro bridge!)
                    if not slot.get("edgeLabelAr") and s_idx > 0 and rel and rel != "parallel":
                        edge_map = {
                            "causeEffect": "نتيجة مترتّبة",
                            "dialogue": "ردّ ومحاورة",
                            "proof": "شاهد وبرهان",
                            "expansion": "تفصيل وتوضيح",
                            "chronological": "متابعة الحدث",
                            "contrast": "مقابلة واضحة",
                            "oathResponse": "جواب القسم",
                            "questionAnswer": "بيان السؤال",
                            "parableLesson": "العبرة من المثل",
                            "commandReward": "جزاء الأمر",
                            "refrainAnchor": "تكرار للتثبيت",
                        }
                        if rel in edge_map:
                            slot["edgeLabelAr"] = edge_map[rel]
                            edge_added += 1
                            changed = True

                    # 2. Split >= 30 word verses strictly at KFGQPC Waqf boundaries
                    raw = hafs.get((s_num, v_num))
                    if not raw:
                        continue
                    words = word_tokens(raw)
                    if len(words) < MIN_LONG_WORDS:
                        continue

                    existing = slot.get("clauses")
                    if existing and isinstance(existing, list) and len(existing) >= 2:
                        # Upgrade robotic placeholder labels like "مقطع وقف 1"
                        updated_any = False
                        for ci, cl in enumerate(existing):
                            lbl = str(cl.get("cueLabelAr") or "")
                            if not lbl or lbl.startswith("مقطع وقف"):
                                slice_txt = " ".join(words[cl["startWord"] : cl["endWord"]])
                                cl["cueLabelAr"] = infer_clause_title(slice_txt, ci, len(existing))
                                updated_any = True
                        if updated_any:
                            relabeled_count += 1
                            changed = True
                        continue

                    # Skip warsh-only slots
                    if slot.get("editionOnly") == "warsh":
                        continue

                    # Strict CD-02 safety: only attach shared clause indices when
                    # Hafs, Warsh, and Qalun share the EXACT same word count!
                    w_num = int(slot.get("warshVerse", v_num))
                    if slot.get("editionOnly") != "hafs":
                        w_txt = warsh.get((s_num, w_num))
                        q_txt = qalun.get((s_num, w_num))
                        if not w_txt or not q_txt:
                            continue
                        if len(word_tokens(w_txt)) != len(words) or len(word_tokens(q_txt)) != len(words):
                            continue

                    spans = split_at_waqf(raw)
                    if not spans:
                        continue
                    new_clauses = []
                    for ci, (a, b) in enumerate(spans):
                        slice_txt = " ".join(words[a:b])
                        new_clauses.append({
                            "startWord": a,
                            "endWord": b,
                            "cueKind": infer_clause_cue(slice_txt, slot.get("cueKind")),
                            "cueLabelAr": infer_clause_title(slice_txt, ci, len(spans)),
                        })
                    # Byte-exact assertion before writing!
                    rebuilt = " ".join(" ".join(words[c["startWord"] : c["endWord"]]) for c in new_clauses)
                    assert rebuilt == " ".join(words), f"Byte mismatch on {s_num}:{v_num}"
                    slot["clauses"] = new_clauses
                    split_count += 1
                    changed = True

        if changed:
            with open(path, "w", encoding="utf-8") as f:
                json.dump(data, f, ensure_ascii=False, indent=2)
                f.write("\n")
            touched_files += 1

    print(
        f"Done! Split {split_count} new long verses (>=30w), relabeled {relabeled_count} existing, "
        f"added {edge_added} micro-bridge labels across {touched_files} Surah JSON files."
    )


if __name__ == "__main__":
    main()
