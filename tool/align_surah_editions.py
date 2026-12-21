#!/usr/bin/env python3
"""Prints exact Hafs <-> Warsh verse alignments for divergent Wave 3 Surahs."""
import sqlite3, sys
sys.stdout.reconfigure(encoding="utf-8")

def load_ed(conn, s, ed):
    return conn.execute(
        "SELECT verse_number, search_normalized, text_uthmani FROM verses WHERE surah_number=? AND edition_id=? ORDER BY verse_number",
        (s, ed),
    ).fetchall()

def show_diff(conn, s):
    h = load_ed(conn, s, "kfgqpc-hafs-kufi-v1")
    w = load_ed(conn, s, "kfgqpc-warsh-madani2-v1")
    print(f"\n=== SURAH {s} (H={len(h)}, W={len(w)}) ===")
    i = j = 0
    while i < len(h) and j < len(w):
        hn, ht, _ = h[i]
        wn, wt, _ = w[j]
        hw = ht.split()
        ww = wt.split()
        # Check prefix overlap ratio
        common = 0
        for a, b in zip(hw, ww):
            if a == b:
                common += 1
            else:
                break
        if len(hw) > 0 and len(ww) > 0 and abs(len(hw) - len(ww)) <= 2:
            i += 1; j += 1; continue
        # Check 1 Hafs -> 2 Warsh split
        if j + 1 < len(w):
            comb_w = (wt + " " + w[j+1][1]).split()
            if abs(len(comb_w) - len(hw)) <= 2:
                print(f"  H {hn} ({len(hw)}w)  ==>  W {wn} ({len(ww)}w) + W {w[j+1][0]} ({len(w[j+1][1].split())}w)   [H: {ht[:45]}]")
                i += 1; j += 2; continue
        # Check 2 Hafs -> 1 Warsh merge
        if i + 1 < len(h):
            comb_h = (ht + " " + h[i+1][1]).split()
            if abs(len(comb_h) - len(ww)) <= 2:
                print(f"  H {hn} ({len(hw)}w) + H {h[i+1][0]} ({len(h[i+1][1].split())}w)  ==>  W {wn} ({len(ww)}w)   [W: {wt[:45]}]")
                i += 2; j += 1; continue
        print(f"  ? H {hn} ({len(hw)}w: {ht[:35]}) | W {wn} ({len(ww)}w: {wt[:35]})")
        i += 1; j += 1
    while i < len(h):
        print(f"  TRAIL H {h[i][0]}: {h[i][1][:40]}")
        i += 1
    while j < len(w):
        print(f"  TRAIL W {w[j][0]}: {w[j][1][:40]}")
        j += 1

def main():
    conn = sqlite3.connect("assets/data/quran_canonical_v1.db")
    for s in [18, 36, 55, 56, 67, 71, 73, 74, 75]:
        show_diff(conn, s)

if __name__ == "__main__":
    main()
