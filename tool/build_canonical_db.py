#!/usr/bin/env python3
"""
Builds the strictly gitignored offline indexed canonical Quran SQLite database:
  assets/data/quran_canonical_v3.db
Containing ALL 114 Surahs for:
  - kfgqpc-hafs-kufi-v1       (6,236 verses)
  - kfgqpc-warsh-madani2-v1   (6,214 verses)
  - kfgqpc-qalun-madani2-v1   (6,214 verses)
V3 fixes Uthmani search normalization (expands dagger-alef \u0670 -> ا, normalizes
ءا / يايها / يبني -> natural Arabic queries like "يا بني آدم" & "يا أيها الذين آمنوا").
Zero LLM-generated text. Every row preserves exact KFGQPC `aya_text` bytes + SHA-256 hash.
"""
import hashlib
import json
import os
import re
import sqlite3
import urllib.request

HAFS_EDITION_ID = "kfgqpc-hafs-kufi-v1"
WARSH_EDITION_ID = "kfgqpc-warsh-madani2-v1"
QALUN_EDITION_ID = "kfgqpc-qalun-madani2-v1"

HAFS_URL = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/hafs/data/hafsData_v18.json"
WARSH_URL = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/warsh/data/warshData_v10.json"
QALUN_URL = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/qaloon/data/QaloonData_v10.json"
QALUN_FONT_URL = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/qaloon/font/qaloon.10.ttf"

DIACRITICS_RE = re.compile(r"[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]")
ALEF_RE = re.compile(r"[أإآٱ]")
WS_RE = re.compile(r"\s+")

# Canonical Makki/Madani classification (standard Mushaf / Madani convention)
MADANI_SURAHS = {
    2, 3, 4, 5, 8, 9, 13, 22, 24, 33, 47, 48, 49, 55, 57, 58, 59,
    60, 61, 62, 63, 64, 65, 66, 76, 98, 99, 110,
}

def normalize_search(text: str) -> str:
    # Expand Uthmani superscript dagger-alef BEFORE stripping diacritics so
    # يَٰبَنِيٓ / يَٰٓأَيُّهَا / ٱلصَّلَوٰةِ match natural Arabic queries!
    s = text.replace("\u0670", "ا").replace("ءا", "ا").replace("ء", "")
    s = DIACRITICS_RE.sub("", s)
    s = ALEF_RE.sub("ا", s)
    s = s.replace("ى", "ي").replace("ة", "ه").replace("ؤ", "و").replace("ئ", "ي")
    # Unify Uthmani joined vocatives with natural spaced Arabic spelling
    s = re.sub(r"\bيا+يها\b", "يا ايها", s)
    s = re.sub(r"\bيايها\b", "يا ايها", s)
    s = re.sub(r"\bيابني\b", "يا بني", s)
    s = re.sub(r"\bيبني\b", "يا بني", s)
    s = re.sub(r"\bيااهل\b", "يا اهل", s)
    s = re.sub(r"\bياعباد", "يا عباد", s)
    s = re.sub(r"\bياقوم\b", "يا قوم", s)
    s = re.sub(r"\bياابت\b", "يا ابت", s)
    # Normalize Uthmani waw-alef spelling in search index ONLY (never mutates text_uthmani!)
    s = s.replace("صلواه", "صلاه").replace("زكواه", "زكاه").replace("حيواه", "حياه").replace("مشكواه", "مشكاه").replace("نجواه", "نجاه")
    # Strip trailing verse digits marker for clean word matching
    s = re.sub(r"[\u0660-\u0669]+$", "", s)
    return WS_RE.sub(" ", s).strip()

def sha256_text(text: str) -> str:
    return hashlib.sha256(text.encode("utf-8")).hexdigest()

def det_uuid(key: str) -> str:
    h = sha256_text(key)
    return f"{h[:8]}-{h[8:12]}-4{h[13:16]}-a{h[17:20]}-{h[20:32]}"

def download_bytes(url: str, label: str) -> bytes:
    print(f"Downloading {label}...")
    req = urllib.request.Request(url, headers={"User-Agent": "AyahAtlas-Sync/2.0"})
    with urllib.request.urlopen(req, timeout=45) as resp:
        return resp.read()

def download_json(url: str, label: str):
    raw = download_bytes(url, label)
    return raw, json.loads(raw.decode("utf-8"))

def main():
    os.makedirs("assets/data", exist_ok=True)
    os.makedirs("assets/fonts", exist_ok=True)

    qalun_font_path = "assets/fonts/qaloon.10.ttf"
    if not os.path.exists(qalun_font_path) or os.path.getsize(qalun_font_path) < 100000:
        font_bytes = download_bytes(QALUN_FONT_URL, "qaloon.10.ttf")
        with open(qalun_font_path, "wb") as f:
            f.write(font_bytes)
        print(f"Saved {qalun_font_path} ({len(font_bytes)} bytes)")

    db_path = "assets/data/quran_canonical_v3.db"
    if os.path.exists(db_path):
        os.remove(db_path)

    hafs_raw, hafs_rows = download_json(HAFS_URL, "hafsData_v18.json")
    warsh_raw, warsh_rows = download_json(WARSH_URL, "warshData_v10.json")
    qalun_raw, qalun_rows = download_json(QALUN_URL, "QaloonData_v10.json")

    if len(hafs_rows) != 6236:
        raise SystemExit(f"Hafs count mismatch: expected 6236, got {len(hafs_rows)}")
    if len(warsh_rows) != 6214:
        raise SystemExit(f"Warsh count mismatch: expected 6214, got {len(warsh_rows)}")
    if len(qalun_rows) != 6214:
        raise SystemExit(f"Qalun count mismatch: expected 6214, got {len(qalun_rows)}")

    conn = sqlite3.connect(db_path)
    cur = conn.cursor()
    cur.executescript("""
        PRAGMA journal_mode=DELETE;
        PRAGMA synchronous=FULL;
        PRAGMA user_version=3;

        CREATE TABLE meta (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
        );

        CREATE TABLE surahs (
            surah_number INTEGER PRIMARY KEY,
            name_ar TEXT NOT NULL,
            name_en TEXT NOT NULL,
            revelation_place TEXT NOT NULL,
            hafs_count INTEGER NOT NULL,
            warsh_count INTEGER NOT NULL,
            qalun_count INTEGER NOT NULL,
            juz_start INTEGER NOT NULL,
            page_start INTEGER NOT NULL,
            sha256_hafs TEXT NOT NULL,
            sha256_warsh TEXT NOT NULL,
            sha256_qalun TEXT NOT NULL
        );

        CREATE TABLE verses (
            verse_uid TEXT PRIMARY KEY,
            edition_id TEXT NOT NULL,
            surah_number INTEGER NOT NULL,
            verse_number INTEGER NOT NULL,
            text_uthmani TEXT NOT NULL,
            search_normalized TEXT NOT NULL,
            juz_number INTEGER,
            mushaf_page INTEGER,
            sha256_verse_hash TEXT NOT NULL
        );

        CREATE INDEX idx_verses_lookup ON verses (edition_id, surah_number, verse_number);
        CREATE INDEX idx_verses_surah_ed ON verses (surah_number, edition_id);
        CREATE INDEX idx_verses_juz ON verses (edition_id, juz_number);
    """)

    def ingest_edition(rows, edition_id: str):
        surah_map = {}
        insert_rows = []
        for row in rows:
            s_no = int(row.get("sura_no") or row.get("sora") or row.get("surah"))
            a_no = int(row.get("aya_no") or row.get("aya") or row.get("ayah"))
            text = str(row.get("aya_text") or row.get("text"))
            juz = int(str(row.get("jozz") or row.get("juz") or "1").split("-")[0].strip())
            page = int(str(row.get("page") or "1").split("-")[0].strip())
            v_hash = sha256_text(text)
            insert_rows.append((
                det_uuid(f"{edition_id}:{s_no}:{a_no}"),
                edition_id,
                s_no,
                a_no,
                text,
                normalize_search(text),
                juz,
                page,
                v_hash,
            ))
            info = surah_map.setdefault(s_no, {
                "name_ar": str(row.get("sura_name_ar") or row.get("sora_name_ar") or "").strip(),
                "name_en": str(row.get("sura_name_en") or row.get("sora_name_en") or "").strip(),
                "juz_start": juz,
                "page_start": page,
                "hashes": [],
                "count": 0,
            })
            info["count"] += 1
            info["juz_start"] = min(info["juz_start"], juz)
            info["page_start"] = min(info["page_start"], page)
            info["hashes"].append((a_no, v_hash))

        cur.executemany(
            """INSERT INTO verses (
                verse_uid, edition_id, surah_number, verse_number,
                text_uthmani, search_normalized, juz_number, mushaf_page, sha256_verse_hash
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)""",
            insert_rows,
        )
        return surah_map

    hafs_map = ingest_edition(hafs_rows, HAFS_EDITION_ID)
    warsh_map = ingest_edition(warsh_rows, WARSH_EDITION_ID)
    qalun_map = ingest_edition(qalun_rows, QALUN_EDITION_ID)

    if len(hafs_map) != 114 or len(warsh_map) != 114 or len(qalun_map) != 114:
        raise SystemExit(f"Expected 114 surahs: hafs={len(hafs_map)}, warsh={len(warsh_map)}, qalun={len(qalun_map)}")

    surah_inserts = []
    divergent_hw = []
    divergent_wq = []
    for s_no in range(1, 115):
        h = hafs_map[s_no]
        w = warsh_map[s_no]
        q = qalun_map[s_no]
        h_digest = sha256_text("|".join(x[1] for x in sorted(h["hashes"])))
        w_digest = sha256_text("|".join(x[1] for x in sorted(w["hashes"])))
        q_digest = sha256_text("|".join(x[1] for x in sorted(q["hashes"])))
        name_ar = h["name_ar"] or w["name_ar"] or q["name_ar"]
        name_en = h["name_en"] or w["name_en"] or q["name_en"]
        if not name_ar.startswith("سورة"):
            name_ar = f"سورة {name_ar}"
        rev = "madani" if s_no in MADANI_SURAHS else "makki"
        surah_inserts.append((
            s_no, name_ar, name_en, rev, h["count"], w["count"], q["count"],
            h["juz_start"], h["page_start"], h_digest, w_digest, q_digest,
        ))
        if h["count"] != w["count"]:
            divergent_hw.append((s_no, h["count"], w["count"]))
        if w["count"] != q["count"]:
            divergent_wq.append((s_no, w["count"], q["count"]))

    cur.executemany(
        """INSERT INTO surahs (
            surah_number, name_ar, name_en, revelation_place,
            hafs_count, warsh_count, qalun_count, juz_start, page_start,
            sha256_hafs, sha256_warsh, sha256_qalun
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)""",
        surah_inserts,
    )

    cur.executemany("INSERT INTO meta (key, value) VALUES (?, ?)", [
        ("schema_version", "3"),
        ("hafs_edition_id", HAFS_EDITION_ID),
        ("warsh_edition_id", WARSH_EDITION_ID),
        ("qalun_edition_id", QALUN_EDITION_ID),
        ("hafs_total", str(len(hafs_rows))),
        ("warsh_total", str(len(warsh_rows))),
        ("qalun_total", str(len(qalun_rows))),
        ("hafs_bundle_sha256", hashlib.sha256(hafs_raw).hexdigest()),
        ("warsh_bundle_sha256", hashlib.sha256(warsh_raw).hexdigest()),
        ("qalun_bundle_sha256", hashlib.sha256(qalun_raw).hexdigest()),
        ("qalun_font_bytes", str(os.path.getsize(qalun_font_path))),
    ])

    conn.commit()
    cur.execute("VACUUM")
    conn.close()

    size_mb = os.path.getsize(db_path) / (1024 * 1024)
    print(f"\n=== BUILT {db_path} ({size_mb:.2f} MB) ===")
    print(f"Surahs: 114 | Hafs: 6236 | Warsh: 6214 | Qalun: 6214")
    print(f"Divergent Hafs vs Warsh ({len(divergent_hw)}): {divergent_hw[:10]}...")
    print(f"Divergent Warsh vs Qalun ({len(divergent_wq)}): {divergent_wq}")

if __name__ == "__main__":
    main()
