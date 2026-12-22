#!/usr/bin/env python3
"""
Applies the V5 full-Quran Tafsir semantic icon & category audit (`tmp/v5_audit_results.json`)
cleanly across all 114 modular Surah tree packs (`assets/trees/surah_001..114.json`),
preserving 100% Hafs + Warsh + Qalun alignment, Waqf clauses, stemHubs, Nida' tags, and refrains.

Rules enforced:
  - Every non-null cueKind is verified against the 84-motif enum in `quran_motif_icon.dart`.
  - When `cueKind` is None (intentionally iconless), both `cueKind` and `cueLabelAr` are omitted.
  - Warsh/Qalun split slots (`editionOnly == "warsh"`) inherit their mapped Hafs verse's verified
    motif/label/category via `assets/trees/riwaya_alignment.json`.
  - Any slot with `nidaKind != null` retains `category = "nidaCall"`.
"""
import collections
import json
import re
import sys


def parse_motif_names() -> set[str]:
    with open("lib/ui/core/widgets/quran_motif_icon.dart", "r", encoding="utf-8") as f:
        src = f.read()
    m = re.search(r"enum AyahCueKind \{(.*?)\}", src, re.S)
    if not m:
        raise SystemExit("Could not parse AyahCueKind enum!")
    return {
        ln.split("//")[0].strip().rstrip(",").strip()
        for ln in m.group(1).splitlines()
        if ln.split("//")[0].strip().rstrip(",").strip()
    }


VALID_CATS = {
    "nidaCall",
    "tawhidCreation",
    "paradiseMercy",
    "warningHell",
    "contrastPair",
    "prophetsStory",
    "legislationEthics",
    "hereafterUnseen",
}


def apply_to_slot(sl: dict, rec: dict, valid_motifs: set[str]) -> str:
    """Applies a single audit record to a slot. Returns 'icon', 'null', or 'unchanged'."""
    ck = rec.get("cueKind")
    lbl = (rec.get("cueLabelAr") or "").strip() if rec.get("cueLabelAr") else ""
    cat = rec.get("category")

    if sl.get("nidaKind"):
        sl["category"] = "nidaCall"
    elif cat in VALID_CATS:
        sl["category"] = cat

    if ck and ck in valid_motifs and lbl:
        sl["cueKind"] = ck
        sl["cueLabelAr"] = lbl
        return "icon"
    else:
        sl.pop("cueKind", None)
        sl.pop("cueLabelAr", None)
        return "null"


def main():
    results_path = sys.argv[1] if len(sys.argv) > 1 else "tmp/v5_audit_results.json"
    with open(results_path, "r", encoding="utf-8") as f:
        audit_data = json.load(f)
    updates = audit_data.get("updates", audit_data)

    valid_motifs = parse_motif_names()
    with open("assets/trees/index.json", "r", encoding="utf-8") as f:
        packs = json.load(f)["packs"]
    with open("assets/trees/riwaya_alignment.json", "r", encoding="utf-8") as f:
        align_m2h = json.load(f).get("madani2ToHafs", {})

    total_slots = 0
    updated_hafs = 0
    updated_warsh_only = 0
    final_with_icon = 0
    final_null = 0
    motif_hist = collections.Counter()

    for p in packs:
        with open(p, "r", encoding="utf-8") as f:
            doc = json.load(f)
        surah = doc["surah"]
        sn = surah["surahNumber"]
        amap = align_m2h.get(str(sn), {})

        # First pass: apply Hafs/shared slots and capture final state per Hafs verse
        final_by_hafs: dict[int, dict] = {}
        warsh_only_slots: list[dict] = []

        for br in surah["branches"]:
            for blk in br["blocks"]:
                if blk["type"] == "contrast":
                    continue
                slots = [blk["slot"]] if blk["type"] == "single" else blk["slots"]
                for sl in slots:
                    total_slots += 1
                    if sl.get("editionOnly") == "warsh":
                        warsh_only_slots.append(sl)
                        continue
                    hv = sl["verse"]
                    key = f"{sn}:{hv}"
                    if key in updates:
                        apply_to_slot(sl, updates[key], valid_motifs)
                        updated_hafs += 1
                    else:
                        # Clean any accidental empty label / invalid motif on untouched slots
                        ck = sl.get("cueKind")
                        lbl = (sl.get("cueLabelAr") or "").strip()
                        if not ck or ck not in valid_motifs or not lbl:
                            sl.pop("cueKind", None)
                            sl.pop("cueLabelAr", None)
                        if sl.get("nidaKind"):
                            sl["category"] = "nidaCall"
                    final_by_hafs[hv] = {
                        "cueKind": sl.get("cueKind"),
                        "cueLabelAr": sl.get("cueLabelAr"),
                        "category": sl.get("category"),
                    }

        # Second pass: sync Warsh/Qalun-only split slots from their aligned Hafs verse
        for sl in warsh_only_slots:
            wv = sl.get("warshVerse", sl["verse"])
            mapped = amap.get(str(wv), [])
            src_rec = None
            for hv in mapped:
                if hv in final_by_hafs:
                    src_rec = final_by_hafs[hv]
                    break
            if src_rec is not None:
                apply_to_slot(sl, src_rec, valid_motifs)
                updated_warsh_only += 1
            else:
                ck = sl.get("cueKind")
                lbl = (sl.get("cueLabelAr") or "").strip()
                if not ck or ck not in valid_motifs or not lbl:
                    sl.pop("cueKind", None)
                    sl.pop("cueLabelAr", None)

        # Count final stats across all slots in this Surah
        for br in surah["branches"]:
            for blk in br["blocks"]:
                if blk["type"] == "contrast":
                    continue
                slots = [blk["slot"]] if blk["type"] == "single" else blk["slots"]
                for sl in slots:
                    ck = sl.get("cueKind")
                    if ck:
                        final_with_icon += 1
                        motif_hist[ck] += 1
                    else:
                        final_null += 1

        doc["reviewStatus"] = "tafsir_audited_v5"
        sources = doc.get("sources", [])
        v5_src = "Ayah-by-ayah Tafsir visual motif & Islamic sensitivity audit (V5)"
        if v5_src not in sources:
            sources.append(v5_src)
        doc["sources"] = sources

        with open(p, "w", encoding="utf-8") as wf:
            json.dump(doc, wf, ensure_ascii=False, indent=2)
            wf.write("\n")

    pct = (final_with_icon * 100.0 / total_slots) if total_slots else 0.0
    print(f"APPLIED V5 AUDIT ACROSS {len(packs)} SURAHS:")
    print(f"  Total slots            : {total_slots}")
    print(f"  Updated Hafs/shared    : {updated_hafs}")
    print(f"  Synced Warsh/Qalun-only: {updated_warsh_only}")
    print(f"  Final WITH icon        : {final_with_icon} ({pct:.1f}%)")
    print(f"  Final ICONLESS (null)  : {final_null} ({100.0 - pct:.1f}%)")
    print("  Top 15 motifs used:")
    for mk, cnt in motif_hist.most_common(15):
        print(f"    {cnt:4d}  {mk}")


if __name__ == "__main__":
    main()
