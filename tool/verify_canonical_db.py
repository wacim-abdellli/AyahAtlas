#!/usr/bin/env python3
"""Verifies all 114 Surahs / 12,450 canonical KFGQPC verses inside quran_canonical_v1.db."""
import hashlib
import sqlite3
import time

def main():
    t0 = time.time()
    conn = sqlite3.connect("assets/data/quran_canonical_v1.db")
    rows = conn.execute(
        "SELECT edition_id, surah_number, verse_number, text_uthmani, sha256_verse_hash FROM verses"
    ).fetchall()
    bad = [r[:3] for r in rows if hashlib.sha256(r[3].encode("utf-8")).hexdigest() != r[4]]
    sc = conn.execute("SELECT COUNT(*) FROM surahs").fetchone()[0]
    hc = conn.execute("SELECT COUNT(*) FROM verses WHERE edition_id = ?", ("kfgqpc-hafs-kufi-v1",)).fetchone()[0]
    wc = conn.execute("SELECT COUNT(*) FROM verses WHERE edition_id = ?", ("kfgqpc-warsh-madani2-v1",)).fetchone()[0]
    t1 = time.time()

    baqarah = conn.execute(
        "SELECT COUNT(*) FROM verses WHERE edition_id = ? AND surah_number = 2",
        ("kfgqpc-hafs-kufi-v1",),
    ).fetchone()[0]
    t2 = time.time()

    hits = conn.execute(
        "SELECT surah_number, verse_number FROM verses WHERE edition_id = ? AND search_normalized LIKE ?",
        ("kfgqpc-hafs-kufi-v1", "%ثجاجا%"),
    ).fetchall()
    t3 = time.time()

    assert sc == 114, f"Expected 114 surahs, got {sc}"
    assert hc == 6236, f"Expected 6236 Hafs verses, got {hc}"
    assert wc == 6214, f"Expected 6214 Warsh verses, got {wc}"
    assert baqarah == 286, f"Expected 286 Al-Baqarah Hafs verses, got {baqarah}"
    assert len(bad) == 0, f"SHA-256 mismatch count: {len(bad)} ({bad[:5]})"
    assert (78, 14) in hits, f"Expected (78, 14) in search hits, got {hits}"

    print(
        f"PASS: Surahs={sc} | Hafs={hc} | Warsh={wc} | BadHashes=0 | "
        f"HashAudit={(t1-t0)*1000:.0f}ms | BaqarahLoad={(t2-t1)*1000:.2f}ms | "
        f"FullQuranSearch={(t3-t2)*1000:.2f}ms | Hits={hits}"
    )

if __name__ == "__main__":
    main()
