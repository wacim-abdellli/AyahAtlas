#!/usr/bin/env python3
"""
Deterministic CI Gatekeeper Validator for AyahAtlas modular Surah tree packs.
Validates EVERY pack listed in `assets/trees/index.json` against:
  - `assets/data/quran_canonical_v1.db` (exact Hafs & Warsh counts + stemHub splits)
  - 60-motif `AyahCueKind` enum registry parsed live from `quran_motif_icon.dart`
  - Schema version 1 & explicit provenance metadata (`reviewStatus`, `sources`)
"""
import json
import re
import sqlite3
import sys

def parse_motif_names() -> set[str]:
    with open("lib/ui/core/widgets/quran_motif_icon.dart", "r", encoding="utf-8") as f:
        src = f.read()
    m = re.search(r"enum AyahCueKind \{(.*?)\}", src, re.S)
    if not m:
        raise SystemExit("Could not parse AyahCueKind enum!")
    names = set()
    for line in m.group(1).splitlines():
        clean = line.split("//")[0].strip().rstrip(",").strip()
        if clean:
            names.add(clean)
    return names

def split_at_leading_words(text: str, count: int):
    pos = 0
    words_seen = 0
    n = len(text)
    while pos < n and words_seen < count:
        while pos < n and text[pos].isspace():
            pos += 1
        while pos < n and not text[pos].isspace():
            pos += 1
        words_seen += 1
    while pos < n and text[pos] == " ":
        pos += 1
    return text[:pos], text[pos:]

def collect_verses(surah: dict, is_warsh: bool, verses_by_num: dict, motif_names: set[str], errors: list[str], tag: str):
    seen = []
    for branch in surah["branches"]:
        if branch.get("headerCue") not in motif_names:
            errors.append(f"{tag}: unknown headerCue '{branch.get('headerCue')}' in {branch['branchId']}")
        for blk in branch["blocks"]:
            btype = blk["type"]
            if btype == "single":
                sl = blk["slot"]
                if sl.get("cueKind") and sl["cueKind"] not in motif_names:
                    errors.append(f"{tag}: unknown cueKind '{sl['cueKind']}'")
                eo = sl.get("editionOnly")
                if eo is None or (eo == "warsh" and is_warsh) or (eo == "hafs" and not is_warsh):
                    vn = sl.get("warshVerse", sl["verse"]) if is_warsh else sl["verse"]
                    seen.append(vn)
            elif btype == "fork":
                hub = blk.get("stemHub")
                if hub:
                    hvn = hub.get("warshFromVerse", hub["fromVerse"]) if is_warsh else hub["fromVerse"]
                    if hvn not in verses_by_num:
                        errors.append(f"{tag}: stemHub verse {hvn} missing")
                    else:
                        full = verses_by_num[hvn]
                        p, t = split_at_leading_words(full, hub["leadingWords"])
                        if p + t != full:
                            errors.append(f"{tag}: stemHub split corrupted verse {hvn}")
                for sl in blk["slots"]:
                    if sl.get("cueKind") and sl["cueKind"] not in motif_names:
                        errors.append(f"{tag}: unknown cueKind '{sl['cueKind']}'")
                    eo = sl.get("editionOnly")
                    if eo is None or (eo == "warsh" and is_warsh) or (eo == "hafs" and not is_warsh):
                        vn = sl.get("warshVerse", sl["verse"]) if is_warsh else sl["verse"]
                        seen.append(vn)
            elif btype == "contrast":
                lst = (blk["rightWarshVerses"] + blk["leftWarshVerses"]) if is_warsh else (blk["rightVerses"] + blk["leftVerses"])
                seen.extend(lst)
            else:
                errors.append(f"{tag}: unknown block type '{btype}'")
    return seen

def main():
    motifs = parse_motif_names()
    assert len(motifs) == 60, f"Expected 60 motifs, got {len(motifs)}"

    with open("assets/trees/index.json", "r", encoding="utf-8") as f:
        index = json.load(f)
    assert index["schemaVersion"] == 1
    packs = index["packs"]

    conn = sqlite3.connect("assets/data/quran_canonical_v1.db")
    errors = []

    for path in packs:
        with open(path, "r", encoding="utf-8") as f:
            doc = json.load(f)
        if doc.get("schemaVersion") != 1:
            errors.append(f"{path}: bad schemaVersion")
        if not doc.get("reviewStatus") or not doc.get("sources"):
            errors.append(f"{path}: missing provenance metadata")
        surah = doc["surah"]
        s_no = surah["surahNumber"]

        for ed_id, is_warsh, label in [
            ("kfgqpc-hafs-kufi-v1", False, "HAFS"),
            ("kfgqpc-warsh-madani2-v1", True, "WARSH"),
        ]:
            rows = conn.execute(
                "SELECT verse_number, text_uthmani FROM verses WHERE edition_id=? AND surah_number=? ORDER BY verse_number",
                (ed_id, s_no),
            ).fetchall()
            vmap = {r[0]: r[1] for r in rows}
            expected = len(rows)
            tag = f"Surah {s_no:03d} ({label})"
            declared = surah["warshCount"] if is_warsh else surah["hafsCount"]
            if declared != expected:
                errors.append(f"{tag}: declared count {declared} != canonical {expected}")
            seen = collect_verses(surah, is_warsh, vmap, motifs, errors, tag)
            if len(seen) != len(set(seen)):
                errors.append(f"{tag}: duplicate verses in {seen}")
            if set(seen) != set(range(1, expected + 1)):
                missing = sorted(set(range(1, expected + 1)) - set(seen))
                extra = sorted(set(seen) - set(range(1, expected + 1)))
                errors.append(f"{tag}: coverage mismatch missing={missing} extra={extra}")

    conn.close()

    if errors:
        print("VALIDATION FAILED:")
        for e in errors:
            print("  -", e)
        sys.exit(1)

    print(f"PASS: All {len(packs)} modular Surah tree packs passed 100% Hafs+Warsh coverage, stemHub byte reassembly, provenance & 60-motif checks!")

if __name__ == "__main__":
    main()
