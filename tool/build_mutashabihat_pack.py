"""Converts CC0 1.0 Waqar144/Quran_Mutashabihat_Data (global Hafs 1..6236 IDs)
into a compact, ID-only offline JSON pack: `assets/quizzes/mutashabihat_v1.json`.

Source license: CC0 1.0 Universal (Public Domain Dedication)
Attribution: Qari Idrees Al Asim / Waqar144/Quran_Mutashabihat_Data
Zero canonical Quran text is duplicated — stores ONLY verified (surah:ayah) ID links.
"""

from __future__ import annotations

import collections
import json
import os
import sqlite3

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC_PATH = os.path.join(ROOT, "tmp_v9", "mutashabiha_data.json")
DB_PATH = os.path.join(ROOT, "assets", "data", "quran_canonical_v1.db")
OUT_PATH = os.path.join(ROOT, "assets", "quizzes", "mutashabihat_v1.json")


def build_global_to_sa() -> dict[int, tuple[int, int]]:
    conn = sqlite3.connect(f"file:{DB_PATH}?mode=ro", uri=True)
    cur = conn.cursor()
    tables = [r[0] for r in cur.execute("SELECT name FROM sqlite_master WHERE type='table'").fetchall()]
    counts: list[tuple[int, int]] = []
    for t in ("verses", "canonical_verses", "ayahs"):
        if t not in tables:
            continue
        cols = [r[1] for r in cur.execute(f"PRAGMA table_info({t})").fetchall()]
        s_col = "surah_number" if "surah_number" in cols else ("surah" if "surah" in cols else None)
        a_col = "verse_number" if "verse_number" in cols else ("ayah" if "ayah" in cols else None)
        ed_col = "edition_id" if "edition_id" in cols else ("edition" if "edition" in cols else None)
        if not s_col or not a_col:
            continue
        if ed_col:
            rows = cur.execute(
                f"SELECT {s_col}, MAX({a_col}) FROM {t} WHERE {ed_col} LIKE '%hafs%' GROUP BY {s_col} ORDER BY {s_col}"
            ).fetchall()
        else:
            rows = cur.execute(
                f"SELECT {s_col}, MAX({a_col}) FROM {t} GROUP BY {s_col} ORDER BY {s_col}"
            ).fetchall()
        if len(rows) == 114:
            counts = [(int(s), int(m)) for s, m in rows]
            break
    conn.close()
    if len(counts) != 114:
        raise RuntimeError(f"Expected 114 Hafs surahs, got {len(counts)}")

    g2sa: dict[int, tuple[int, int]] = {}
    g = 1
    for s_num, max_a in counts:
        for a_num in range(1, max_a + 1):
            g2sa[g] = (s_num, a_num)
            g += 1
    assert g - 1 == 6236, f"Expected 6236 Hafs verses, got {g - 1}"
    return g2sa


def expand_ayah_field(val) -> list[int]:
    if isinstance(val, int):
        return [val]
    if isinstance(val, list) and len(val) >= 1:
        return [int(x) for x in val if isinstance(x, (int, float))]
    return []


def main() -> None:
    with open(SRC_PATH, encoding="utf-8") as f:
        raw = json.load(f)

    g2sa = build_global_to_sa()
    graph: dict[str, set[str]] = collections.defaultdict(set)

    for _juz, entries in raw.items():
        if not isinstance(entries, list):
            continue
        for entry in entries:
            src_globals = expand_ayah_field(entry.get("src", {}).get("ayah"))
            mut_globals: list[int] = []
            for m in entry.get("muts", []):
                if isinstance(m, dict):
                    mut_globals.extend(expand_ayah_field(m.get("ayah")))
            if not src_globals or not mut_globals:
                continue
            src_first = src_globals[0]
            if src_first not in g2sa:
                continue
            sk = f"{g2sa[src_first][0]}:{g2sa[src_first][1]}"
            for mg in mut_globals:
                if mg not in g2sa or mg == src_first:
                    continue
                mk = f"{g2sa[mg][0]}:{g2sa[mg][1]}"
                graph[sk].add(mk)
                graph[mk].add(sk)

    out_pairs = {k: sorted(v) for k, v in sorted(graph.items())}
    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
    payload = {
        "schemaVersion": 1,
        "riwayaBase": "hafs_kufi",
        "license": "CC0-1.0",
        "source": "Waqar144/Quran_Mutashabihat_Data (Qari Idrees Al Asim)",
        "totalKeys": len(out_pairs),
        "pairs": out_pairs,
    }
    with open(OUT_PATH, "w", encoding="utf-8") as f:
        json.dump(payload, f, ensure_ascii=False, separators=(",", ":"))

    size_kb = os.path.getsize(OUT_PATH) / 1024.0
    print(f"Wrote {OUT_PATH}: {len(out_pairs)} verses with mutashabihat links ({size_kb:.1f} KB).")


if __name__ == "__main__":
    main()
