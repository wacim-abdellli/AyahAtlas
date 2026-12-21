#!/usr/bin/env python3
"""
Fast concurrent HTTP HEAD boundary audit across all 114 Surahs for EveryAyah Warsh
(`warsh_Abdul_Basit_128kbps`) against exact canonical KFGQPC Hafs & Warsh counts.
Only marks a Surah audio-verified when:
  1) hafs_count == warsh_count (zero numbering divergence), AND
  2) verse N returns HTTP 200, AND
  3) verse N+1 returns HTTP 404 (exact file boundary match).
"""
import concurrent.futures
import json
import sqlite3
import urllib.error
import urllib.request

BASE = "https://everyayah.com/data/warsh/warsh_Abdul_Basit_128kbps/"

def head_status(surah: int, verse: int) -> int:
    url = f"{BASE}{surah:03d}{verse:03d}.mp3"
    req = urllib.request.Request(url, method="HEAD", headers={"User-Agent": "AyahAtlas-Audit/1.0"})
    try:
        with urllib.request.urlopen(req, timeout=8) as r:
            return r.status
    except urllib.error.HTTPError as e:
        return e.code
    except Exception:
        return -1

def audit_surah(row):
    s_no, h_cnt, w_cnt = row
    if h_cnt != w_cnt:
        return (s_no, "divergent", h_cnt, w_cnt)
    s1 = head_status(s_no, 1)
    sn = head_status(s_no, w_cnt)
    sn1 = head_status(s_no, w_cnt + 1)
    if s1 == 200 and sn == 200 and sn1 == 404:
        return (s_no, "verified", h_cnt, w_cnt)
    return (s_no, f"mismatch({s1},{sn},{sn1})", h_cnt, w_cnt)

def main():
    conn = sqlite3.connect("assets/data/quran_canonical_v1.db")
    rows = conn.execute("SELECT surah_number, hafs_count, warsh_count FROM surahs ORDER BY surah_number").fetchall()
    conn.close()

    verified = []
    divergent = []
    other = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=12) as ex:
        for s_no, status, h_cnt, w_cnt in sorted(ex.map(audit_surah, rows)):
            if status == "verified":
                verified.append(s_no)
            elif status == "divergent":
                divergent.append((s_no, h_cnt, w_cnt))
            else:
                other.append((s_no, status))

    print(f"Verified exact-boundary non-divergent Surahs ({len(verified)}): {verified}")
    print(f"Divergent count Surahs kept locked ({len(divergent)}): {len(divergent)}")
    print(f"Mismatched/network ({len(other)}): {other}")

    with open("assets/data/warsh_audio_audit.json", "w", encoding="utf-8") as f:
        json.dump({"verified_surahs": verified, "divergent_count": len(divergent), "other": other}, f, indent=2)

if __name__ == "__main__":
    main()
