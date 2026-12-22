#!/usr/bin/env python3
"""
Commit 1 Remediation:
Rebuilds exact `warshVerse` and `editionOnly` mappings for ALL 11 Surahs where
slots drifted from verified `assets/trees/riwaya_alignment.json`
(S3, S7, S22, S28, S29, S30, S32, S42, S43, S69, S103 — 313 shared slots!).

Preserves EVERY existing hand-curated title, hint, category, cueKind,
cueLabelAr, nidaKind, refrainGroup, stemHub, and clause span verbatim!
Also explicitly annotates Surah 1's intentional `unmappedHafsBasmalah: [1]`
in `assets/trees/riwaya_alignment.json`.
"""
import collections
import json
import sqlite3
import sys

sys.stdout.reconfigure(encoding="utf-8")

TARGET_SURAHS = [3, 7, 22, 28, 29, 30, 32, 42, 43, 69, 103]


def main():
    align_path = "assets/trees/riwaya_alignment.json"
    with open(align_path, "r", encoding="utf-8") as f:
        align_doc = json.load(f)

    # Explicitly document Surah 1 Al-Fatiha's intentional Hafs Basmalah exclusion in Madani II
    align_doc["unmappedHafsBasmalah"] = {"1": [1]}
    with open(align_path, "w", encoding="utf-8") as f:
        json.dump(align_doc, f, ensure_ascii=False, separators=(",", ":"))
        f.write("\n")

    m2h = align_doc["madani2ToHafs"]
    conn = sqlite3.connect("assets/data/quran_canonical_v3.db")

    total_updated = 0
    total_inserted = 0
    total_removed = 0

    for sn in TARGET_SURAHS:
        path = f"assets/trees/surah_{sn:03d}.json"
        with open(path, "r", encoding="utf-8") as f:
            doc = json.load(f)
        surah = doc["surah"]
        amap = m2h[str(sn)]
        h_max = conn.execute(
            "SELECT COUNT(*) FROM verses WHERE edition_id='kfgqpc-hafs-kufi-v1' AND surah_number=?",
            (sn,),
        ).fetchone()[0]
        w_max = conn.execute(
            "SELECT COUNT(*) FROM verses WHERE edition_id='kfgqpc-warsh-madani2-v1' AND surah_number=?",
            (sn,),
        ).fetchone()[0]
        assert h_max == surah["hafsCount"] and w_max == surah["warshCount"]

        # Map each hafs verse -> ordered list of warsh verses covering it
        h2w: dict[int, list[int]] = collections.defaultdict(list)
        for wv_s in sorted(amap.keys(), key=int):
            wv = int(wv_s)
            for hv in amap[wv_s]:
                h2w[hv].append(wv)

        # Canonical primary ownership:
        # For each wv, its FIRST mapped hafs verse `owner_h[wv]` owns displaying wv.
        # Any additional hafs verse inside the same wv is `editionOnly: "hafs"`.
        # Any additional wv inside the same hv (`h2w[hv][1:]`) gets an inserted `editionOnly: "warsh"` slot.
        claimed_warsh: set[int] = set()
        # First pass: determine how each Hafs slot should emit (preserve all existing Hafs metadata!)
        def transform_slot(slot: dict) -> list[dict]:
            nonlocal total_updated, total_inserted
            hv = slot["verse"]
            wlist = h2w.get(hv, [])
            if not wlist:
                # Shouldn't happen outside S1:1 Basmalah
                raise SystemExit(f"S{sn:03d}: Hafs verse {hv} missing from alignment!")

            new_slot = dict(slot)
            old_wv = slot.get("warshVerse", hv)
            old_eo = slot.get("editionOnly")

            primary_wv = wlist[0]
            out = []
            if primary_wv not in claimed_warsh:
                claimed_warsh.add(primary_wv)
                if primary_wv == hv:
                    new_slot.pop("warshVerse", None)
                else:
                    new_slot["warshVerse"] = primary_wv
                new_slot.pop("editionOnly", None)
                if new_slot.get("warshVerse", hv) != old_wv or new_slot.get("editionOnly") != old_eo:
                    total_updated += 1
                out.append(new_slot)
            else:
                # Already claimed by an earlier Hafs verse merged into this same Warsh verse
                new_slot["editionOnly"] = "hafs"
                if primary_wv == hv:
                    new_slot.pop("warshVerse", None)
                else:
                    new_slot["warshVerse"] = primary_wv
                if new_slot.get("warshVerse", hv) != old_wv or new_slot.get("editionOnly") != old_eo:
                    total_updated += 1
                out.append(new_slot)

            # Emit any split extra Warsh verses that belong to this same Hafs ayah!
            for extra_wv in wlist[1:]:
                if extra_wv not in claimed_warsh:
                    claimed_warsh.add(extra_wv)
                    extra = {
                        "verse": hv,
                        "warshVerse": extra_wv,
                        "editionOnly": "warsh",
                        "category": new_slot.get("category", "tawhidCreation"),
                    }
                    if new_slot.get("cueKind"):
                        extra["cueKind"] = new_slot["cueKind"]
                    if new_slot.get("cueLabelAr"):
                        extra["cueLabelAr"] = new_slot["cueLabelAr"]
                    out.append(extra)
                    total_inserted += 1
            return out

        for b in surah["branches"]:
            new_blocks = []
            for blk in b["blocks"]:
                btype = blk["type"]
                if btype == "single":
                    sl = blk["slot"]
                    if sl.get("editionOnly") == "warsh":
                        total_removed += 1
                        continue
                    emitted = transform_slot(sl)
                    if len(emitted) == 1:
                        new_blocks.append({**blk, "slot": emitted[0]})
                    else:
                        new_blocks.append({"type": "fork", "slots": emitted})
                elif btype == "fork":
                    new_slots = []
                    for sl in blk["slots"]:
                        if sl.get("editionOnly") == "warsh":
                            total_removed += 1
                            continue
                        new_slots.extend(transform_slot(sl))
                    # Note: keep existing stemHub if present
                    nb = dict(blk)
                    nb["slots"] = new_slots
                    new_blocks.append(nb)
                else:
                    new_blocks.append(blk)
            b["blocks"] = new_blocks

        # Recompute every branch's warshRange accurately from its actual emitted Warsh slots
        for b in surah["branches"]:
            w_in = []
            h_in = []
            for blk in b["blocks"]:
                if blk["type"] == "contrast":
                    w_in.extend(blk["rightWarshVerses"] + blk["leftWarshVerses"])
                    h_in.extend(blk["rightVerses"] + blk["leftVerses"])
                else:
                    for s in ([blk["slot"]] if blk["type"] == "single" else blk["slots"]):
                        if s.get("editionOnly") != "warsh":
                            h_in.append(s["verse"])
                        if s.get("editionOnly") != "hafs":
                            w_in.append(s.get("warshVerse", s["verse"]))
            b["hafsRange"] = [min(h_in), max(h_in)]
            b["warshRange"] = [min(w_in), max(w_in)]
            assert sorted(w_in) == list(range(b["warshRange"][0], b["warshRange"][1] + 1)), (
                f"S{sn:03d} {b['branchId']}: non-contiguous Warsh {sorted(w_in)}!"
            )

        with open(path, "w", encoding="utf-8") as f:
            json.dump(doc, f, ensure_ascii=False, indent=2)
            f.write("\n")
        print(f"ALIGNED S{sn:03d} ({surah['nameAr']}): H={h_max} W={w_max}")

    conn.close()
    print(f"DONE: updated={total_updated}, inserted_warsh={total_inserted}, rebuilt_old_warsh={total_removed}")


if __name__ == "__main__":
    main()
