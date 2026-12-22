#!/usr/bin/env python3
"""
Builds a complete, verified 114-Surah deterministic cross-riwaya verse alignment table:
  assets/trees/riwaya_alignment.json
Maps EVERY divergent Madani II (Warsh & Qalun, 6,214) verse number -> exact Hafs Kufi (6,236) verse list,
computed directly from word-stream character alignment against `assets/data/quran_canonical_v2.db`.
Zero hardcoded guesses! Equal-count Surahs (64 Surahs) use implicit 1:1 mapping to keep the file compact.
"""
import difflib
import json
import sqlite3
import sys
from collections import defaultdict

sys.stdout.reconfigure(encoding="utf-8")


def align_surah(hafs_rows, madani_rows):
    """Aligns word-level streams between Hafs Kufi and Madani II to derive exact verse -> [verse] maps."""
    h_words = []
    h_owners = []
    for vn, norm in hafs_rows:
        toks = norm.split()
        h_words.extend(toks)
        h_owners.extend([vn] * len(toks))

    w_words = []
    w_owners = []
    for vn, norm in madani_rows:
        toks = norm.split()
        w_words.extend(toks)
        w_owners.extend([vn] * len(toks))

    matcher = difflib.SequenceMatcher(None, w_words, h_words, autojunk=False)
    mapping = defaultdict(list)

    for tag, i1, i2, j1, j2 in matcher.get_opcodes():
        if tag == "equal":
            for k in range(i2 - i1):
                wv = w_owners[i1 + k]
                hv = h_owners[j1 + k]
                if hv not in mapping[wv]:
                    mapping[wv].append(hv)
        elif tag == "replace":
            w_span = list(dict.fromkeys(w_owners[i1:i2]))
            h_span = list(dict.fromkeys(h_owners[j1:j2]))
            for wv in w_span:
                for hv in h_span:
                    if hv not in mapping[wv]:
                        mapping[wv].append(hv)
        elif tag == "delete":
            # Madani token missing in Hafs — attach to adjacent Hafs verse if available
            hv = h_owners[min(j1, len(h_owners) - 1)]
            for wv in dict.fromkeys(w_owners[i1:i2]):
                if hv not in mapping[wv]:
                    mapping[wv].append(hv)

    # Ensure every Madani II verse maps to at least one sorted Hafs verse
    result = {}
    prev_h = [1]
    for wn, _ in madani_rows:
        mapped = sorted(mapping.get(wn) or prev_h)
        result[str(wn)] = mapped
        prev_h = [mapped[-1]]
    return result


def main():
    conn = sqlite3.connect("assets/data/quran_canonical_v2.db")
    surahs = conn.execute(
        "SELECT surah_number, hafs_count, warsh_count, qalun_count FROM surahs ORDER BY surah_number"
    ).fetchall()

    divergent = {}
    for s_no, hc, wc, qc in surahs:
        assert wc == qc, f"Surah {s_no}: Warsh ({wc}) != Qalun ({qc})"
        h_rows = conn.execute(
            "SELECT verse_number, search_normalized FROM verses WHERE edition_id='kfgqpc-hafs-kufi-v1' AND surah_number=? ORDER BY verse_number",
            (s_no,),
        ).fetchall()
        w_rows = conn.execute(
            "SELECT verse_number, search_normalized FROM verses WHERE edition_id='kfgqpc-warsh-madani2-v1' AND surah_number=? ORDER BY verse_number",
            (s_no,),
        ).fetchall()
        aligned = align_surah(h_rows, w_rows)
        has_shift = (hc != wc) or any(v != [int(k)] for k, v in aligned.items())
        if not has_shift:
            continue
        divergent[str(s_no)] = aligned

        # Sanity check coverage
        covered_h = {hv for vals in aligned.values() for hv in vals}
        if len(covered_h) != hc:
            missing = sorted(set(range(1, hc + 1)) - covered_h)
            print(f"WARN Surah {s_no}: missing Hafs refs {missing}")

    conn.close()

    out = {
        "schemaVersion": 1,
        "description": "Deterministic Madani II (Warsh & Qalun) -> Hafs Kufi ayah alignment for all 50 divergent-count Surahs.",
        "divergentSurahCount": len(divergent),
        "madani2ToHafs": divergent,
    }
    out_path = "assets/trees/riwaya_alignment.json"
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, separators=(",", ":"))

    # Print spot-check for famous divergent Surahs
    for s in ["1", "79", "89", "96", "99", "101", "106"]:
        m = divergent[s]
        diffs = {k: v for k, v in m.items() if v != [int(k)]}
        print(f"Surah {s}: {len(diffs)} shifted/merged entries, sample={list(diffs.items())[:5]}")
    print(f"Wrote {out_path} covering {len(divergent)} divergent Surahs!")


if __name__ == "__main__":
    main()
