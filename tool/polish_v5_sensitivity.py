#!/usr/bin/env python3
"""
Final V5 Islamic reverence polish:
Removes the jeweled `crownKingdom` sprite from all 21 ayahs directly referring to
Allah's absolute sovereignty, Throne (`العرش`), or Divine Names (`ملك الناس`,
`مالك الملك`, `بيده الملك`), reserving `crownKingdom` strictly for earthly kings
and rulers (Talut, Dawud, Sulayman, King of Egypt, Queen of Sheba, Pharaoh, etc.).
Also syncs any Warsh/Qalun split sibling via `riwaya_alignment.json`.
"""
import json

DIVINE_CROWN_FIX = {
    (3, 26): (None, None),
    (6, 18): (None, None),
    (12, 40): (None, None),
    (17, 42): (None, None),
    (21, 22): (None, None),
    (23, 88): (None, None),
    (23, 116): (None, None),
    (24, 42): ("heavensLayers", "لله ملك السماوات والأرض"),
    (25, 2): ("heavensLayers", "ملك السماوات وتقدير الخلق"),
    (25, 26): ("scalesJustice", "الملك الحق للرحمن"),
    (28, 88): (None, None),
    (34, 1): ("heavensLayers", "ملك السماوات والأرض"),
    (36, 83): (None, None),
    (53, 25): (None, None),
    (57, 2): ("heavensLayers", "له ملك السماوات والأرض"),
    (57, 5): ("heavensLayers", "له الملك وإليه المرجع"),
    (67, 1): (None, None),
    (82, 19): ("scalesJustice", "الأمر يومئذ لله"),
    (85, 9): ("heavensLayers", "ملك السماوات والأرض"),
    (92, 13): (None, None),
    (114, 2): (None, None),
}


def main():
    align_m2h = json.load(open("assets/trees/riwaya_alignment.json", encoding="utf-8")).get("madani2ToHafs", {})
    by_surah: dict[int, dict[int, tuple]] = {}
    for (sn, v), val in DIVINE_CROWN_FIX.items():
        by_surah.setdefault(sn, {})[v] = val

    changed = 0
    synced_warsh = 0
    for sn, vmap in sorted(by_surah.items()):
        path = f"assets/trees/surah_{sn:03d}.json"
        doc = json.load(open(path, encoding="utf-8"))
        amap = align_m2h.get(str(sn), {})
        for br in doc["surah"]["branches"]:
            for blk in br["blocks"]:
                if blk["type"] == "contrast":
                    continue
                for sl in ([blk["slot"]] if blk["type"] == "single" else blk["slots"]):
                    if sl.get("editionOnly") == "warsh":
                        wv = sl.get("warshVerse", sl["verse"])
                        mapped = amap.get(str(wv), [])
                        for hv in mapped:
                            if hv in vmap:
                                ck, lbl = vmap[hv]
                                if ck:
                                    sl["cueKind"] = ck
                                    sl["cueLabelAr"] = lbl
                                else:
                                    sl.pop("cueKind", None)
                                    sl.pop("cueLabelAr", None)
                                synced_warsh += 1
                                break
                        continue
                    v = sl["verse"]
                    if v in vmap:
                        ck, lbl = vmap[v]
                        if ck:
                            sl["cueKind"] = ck
                            sl["cueLabelAr"] = lbl
                        else:
                            sl.pop("cueKind", None)
                            sl.pop("cueLabelAr", None)
                        changed += 1
        with open(path, "w", encoding="utf-8") as wf:
            json.dump(doc, wf, ensure_ascii=False, indent=2)
            wf.write("\n")

    print(f"Polished {changed} Hafs/shared divine-sovereignty slots (+ {synced_warsh} Warsh/Qalun split slots) across {len(by_surah)} Surahs.")


if __name__ == "__main__":
    main()
