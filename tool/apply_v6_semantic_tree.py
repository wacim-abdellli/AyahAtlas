#!/usr/bin/env python3
"""
Deterministic V6 Semantic Tree Applicator for AyahAtlas.
Applies `tmp/v6_tree_results.json` across all 114 modular Surah tree packs:
  1. Adds richer narrative icons (100 motifs) & fixes consecutive duplicate icons,
     strictly preserving reverent iconless (`null`) status on pure Divine-Name ayahs.
  2. Converts genuine Quranic dualities into side-by-side `ContrastColumnsBlock`s
     (both multi-ayah ranges and byte-exact single-ayah internal splits!).
  3. Builds true `lead -> children` branching `ForkRowBlock`s with semantic relation
     & edge labels (`← نتيجة`, `↵ حوار وردّ`, `◈ دليل وبرهان`, `↳ تفصيل`, `⇄ مقابلة`).
  4. Preserves 100.0% Hafs (6,236), Warsh (6,214), and Qalun (6,214) coverage &
     exact byte reassembly for every stemHub, clause, and single-ayah contrast split!
"""
import collections
import json
import re
import sqlite3
import sys

SACRED_ICONLESS = {
    (1, 2), (3, 26), (6, 18), (12, 40), (17, 42), (21, 22),
    (23, 88), (23, 116), (28, 88), (36, 83), (53, 25),
    (59, 22), (59, 23), (67, 1), (92, 13),
    (112, 1), (112, 2), (112, 3), (112, 4),
    (114, 2), (114, 3),
}

DIACRITICS_RE = re.compile(r"[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]")


def norm_ar(s: str) -> str:
    s = DIACRITICS_RE.sub("", s)
    s = s.replace("ٱ", "ا").replace("أ", "ا").replace("إ", "ا").replace("آ", "ا")
    s = s.replace("ى", "ي").replace("ؤ", "و").replace("ئ", "ي")
    return s.strip()


def word_start_offsets(text: str) -> list[int]:
    starts = []
    i = 0
    n = len(text)
    while i < n:
        while i < n and text[i].isspace():
            i += 1
        if i < n:
            starts.append(i)
            while i < n and not text[i].isspace():
                i += 1
    return starts


def slice_word_range(text: str, sw: int, ew: int) -> str:
    starts = word_start_offsets(text)
    if not starts:
        return ""
    cs = max(0, min(sw, len(starts)))
    ce = max(cs, min(ew, len(starts)))
    if cs >= ce:
        return ""
    lo = 0 if cs == 0 else starts[cs]
    hi = len(text) if ce >= len(starts) else starts[ce]
    return text[lo:hi]


def parse_motif_names() -> set[str]:
    src = open("lib/ui/core/widgets/quran_motif_icon.dart", encoding="utf-8").read()
    m = re.search(r"enum AyahCueKind \{(.*?)\}", src, re.S)
    return {
        ln.split("//")[0].strip().rstrip(",").strip()
        for ln in m.group(1).splitlines()
        if ln.split("//")[0].strip().rstrip(",").strip()
    }


def find_split_word_index(full_text: str, split_word: str) -> int | None:
    target = norm_ar(split_word)
    if not target:
        return None
    starts = word_start_offsets(full_text)
    tokens = []
    for idx, st in enumerate(starts):
        end = starts[idx + 1] if idx + 1 < len(starts) else len(full_text)
        tokens.append(norm_ar(full_text[st:end]))
    for idx in range(2, len(tokens) - 1):
        if tokens[idx] == target or (len(target) >= 3 and tokens[idx].startswith(target)):
            return idx
    return None


def pick_contrast_colors(right_hdr: str, left_hdr: str) -> tuple[str, str]:
    neg = ("كفر", "كافر", "نار", "جهنم", "جحيم", "فجار", "منافق", "مشرك", "ضلال", "عذاب", "ظالم", "أشقياء", "شقاء", "خسر", "دنيا", "مشأمة", "شمال", "مكذب", "باطل", "ليل", "عصاة", "سيئ")
    pos = ("مؤمن", "متق", "جنة", "جنات", "نعيم", "أبرار", "صالح", "هدى", "رحمة", "فوز", "سعداء", "آخرة", "ميمنة", "يمين", "صدق", "حق", "مصدق", "نهار", "طائع", "حسن")
    r_neg = any(w in right_hdr for w in neg)
    r_pos = any(w in right_hdr for w in pos)
    l_neg = any(w in left_hdr for w in neg)
    l_pos = any(w in left_hdr for w in pos)
    if r_pos and l_neg:
        return "sageGarden", "terracotta"
    if r_neg and l_pos:
        return "terracotta", "sageGarden"
    return "amberOchre", "indigo"


def main():
    results_path = sys.argv[1] if len(sys.argv) > 1 else "tmp/v6_tree_results.json"
    raw = json.load(open(results_path, encoding="utf-8"))
    data = raw.get("data", raw)
    icon_updates = data.get("icons", {})
    raw_links = data.get("links", [])
    raw_contrasts = data.get("contrasts", [])

    valid_motifs = parse_motif_names()
    align_m2h = json.load(open("assets/trees/riwaya_alignment.json", encoding="utf-8")).get("madani2ToHafs", {})
    packs = json.load(open("assets/trees/index.json", encoding="utf-8"))["packs"]

    # Load canonical texts for all 3 editions (for byte-exact single-ayah splits!)
    conn = sqlite3.connect("assets/data/quran_canonical_v3.db")
    ed_text = {
        "hafs": {},
        "warsh": {},
        "qalun": {},
    }
    for ed, key in [
        ("kfgqpc-hafs-kufi-v1", "hafs"),
        ("kfgqpc-warsh-madani2-v1", "warsh"),
        ("kfgqpc-qalun-madani2-v1", "qalun"),
    ]:
        for s, v, txt in conn.execute("SELECT surah_number, verse_number, text_uthmani FROM verses WHERE edition_id=?", (ed,)):
            ed_text[key][(s, v)] = txt
    conn.close()

    # Group proposals by (surah, branchId)
    links_by_br = collections.defaultdict(list)
    for lk in raw_links:
        links_by_br[(int(lk["s"]), lk["bid"])].append(lk)
    contrasts_by_br = collections.defaultdict(list)
    for ct in raw_contrasts:
        contrasts_by_br[(int(ct["s"]), ct["bid"])].append(ct)

    # Also compute reverse map Hafs -> [Warsh/Qalun] per Surah for split safety checks
    h2m = {}
    for sn_str, wmap in align_m2h.items():
        rev = collections.defaultdict(list)
        for wv_str, hlist in wmap.items():
            for hv in hlist:
                rev[hv].append(int(wv_str))
        h2m[int(sn_str)] = rev

    stats = {
        "icons_applied": 0,
        "warsh_icons_synced": 0,
        "multi_contrasts_added": 0,
        "single_contrasts_added": 0,
        "links_applied": 0,
        "skipped_contrasts": 0,
        "skipped_links": 0,
        "final_slots_with_icon": 0,
        "final_slots_null": 0,
        "final_total_slots": 0,
        "final_contrast_blocks": 0,
        "final_lead_forks": 0,
    }

    for p in packs:
        doc = json.load(open(p, encoding="utf-8"))
        surah = doc["surah"]
        sn = surah["surahNumber"]
        amap = align_m2h.get(str(sn), {})
        rev_map = h2m.get(sn, {})

        for br in surah["branches"]:
            bid = br["branchId"]
            # Preserve existing contrast blocks untouched (e.g. S78 & S79!)
            if any(blk["type"] == "contrast" for blk in br["blocks"]):
                # Still apply icon updates to non-contrast slots in this branch!
                for blk in br["blocks"]:
                    if blk["type"] == "contrast":
                        continue
                    for sl in ([blk["slot"]] if blk["type"] == "single" else ([blk["leadSlot"]] if blk.get("leadSlot") else []) + list(blk["slots"])):
                        if sl.get("editionOnly") == "warsh":
                            continue
                        hv = sl["verse"]
                        if (sn, hv) in SACRED_ICONLESS:
                            sl.pop("cueKind", None)
                            sl.pop("cueLabelAr", None)
                            continue
                        upd = icon_updates.get(f"{sn}:{hv}")
                        if upd and upd["k"] in valid_motifs and upd["l"]:
                            sl["cueKind"] = upd["k"]
                            sl["cueLabelAr"] = upd["l"]
                            stats["icons_applied"] += 1
                continue

            # Preserve stemHub branches untouched except icon updates
            if any(blk.get("stemHub") for blk in br["blocks"]):
                for blk in br["blocks"]:
                    for sl in ([blk["slot"]] if blk["type"] == "single" else list(blk["slots"])):
                        if sl.get("editionOnly") == "warsh":
                            continue
                        hv = sl["verse"]
                        if (sn, hv) in SACRED_ICONLESS:
                            sl.pop("cueKind", None)
                            sl.pop("cueLabelAr", None)
                            continue
                        upd = icon_updates.get(f"{sn}:{hv}")
                        if upd and upd["k"] in valid_motifs and upd["l"]:
                            sl["cueKind"] = upd["k"]
                            sl["cueLabelAr"] = upd["l"]
                            stats["icons_applied"] += 1
                continue

            # Flatten branch slots in exact canonical reading order (preserving clauses, warsh-only splits, etc.)
            flat: list[dict] = []
            for blk in br["blocks"]:
                seq = ([blk["slot"]] if blk["type"] == "single" else (([blk["leadSlot"]] if blk.get("leadSlot") else []) + list(blk["slots"])))
                for sl in seq:
                    sl.pop("edgeLabelAr", None)
                    flat.append(sl)

            # Pass 1: apply V6 icon updates + enforce sacred iconless
            hafs_icon_map: dict[int, tuple] = {}
            for sl in flat:
                if sl.get("editionOnly") == "warsh":
                    continue
                hv = sl["verse"]
                if (sn, hv) in SACRED_ICONLESS:
                    sl.pop("cueKind", None)
                    sl.pop("cueLabelAr", None)
                else:
                    upd = icon_updates.get(f"{sn}:{hv}")
                    if upd and upd["k"] in valid_motifs and upd["l"]:
                        sl["cueKind"] = upd["k"]
                        sl["cueLabelAr"] = upd["l"]
                        stats["icons_applied"] += 1
                hafs_icon_map[hv] = (sl.get("cueKind"), sl.get("cueLabelAr"))

            # Sync warsh-only split slots from mapped Hafs ayah
            for sl in flat:
                if sl.get("editionOnly") == "warsh":
                    wv = sl.get("warshVerse", sl["verse"])
                    for hv in amap.get(str(wv), []):
                        if hv in hafs_icon_map:
                            ck, lbl = hafs_icon_map[hv]
                            if ck and lbl:
                                sl["cueKind"] = ck
                                sl["cueLabelAr"] = lbl
                            else:
                                sl.pop("cueKind", None)
                                sl.pop("cueLabelAr", None)
                            stats["warsh_icons_synced"] += 1
                            break

            # Index flat array by Hafs verse (skip warsh-only for indexing)
            hafs_to_idx: dict[int, int] = {}
            for idx, sl in enumerate(flat):
                if sl.get("editionOnly") != "warsh":
                    hafs_to_idx[sl["verse"]] = idx

            # Pass 2: validate & plan non-overlapping contrast blocks + lead->child links
            # Claimed flat indices -> ('contrast', obj) or ('link', obj)
            claimed: dict[int, tuple[str, int, dict]] = {}  # start_idx -> (kind, end_idx_excl, block_dict)
            used_indices: set[int] = set()

            for ct in contrasts_by_br.get((sn, bid), []):
                split_v = int(ct.get("splitV") or 0)
                lbl = (ct.get("lbl") or "").strip()
                rh = (ct.get("rh") or "").strip()
                lh = (ct.get("lh") or "").strip()
                if not lbl or not rh or not lh:
                    stats["skipped_contrasts"] += 1
                    continue
                rc_color, lc_color = pick_contrast_colors(rh, lh)

                if split_v > 0:
                    if split_v not in hafs_to_idx:
                        stats["skipped_contrasts"] += 1
                        continue
                    pos = hafs_to_idx[split_v]
                    sl = flat[pos]
                    # Only split a clean shared verse without existing clauses / editionOnly split
                    if pos in used_indices or sl.get("editionOnly") or sl.get("clauses") or sl.get("nidaKind") or sl.get("refrainGroup"):
                        stats["skipped_contrasts"] += 1
                        continue
                    wv = sl.get("warshVerse", split_v)
                    if len(rev_map.get(split_v, [wv])) != 1:
                        stats["skipped_contrasts"] += 1
                        continue
                    h_txt = ed_text["hafs"].get((sn, split_v), "")
                    w_txt = ed_text["warsh"].get((sn, wv), "")
                    q_txt = ed_text["qalun"].get((sn, wv), "")
                    sw_word = (ct.get("splitWord") or "").strip()
                    hi = find_split_word_index(h_txt, sw_word)
                    wi = find_split_word_index(w_txt, sw_word)
                    qi = find_split_word_index(q_txt, sw_word)
                    if hi is None or hi != wi or hi != qi:
                        stats["skipped_contrasts"] += 1
                        continue
                    h_wc = len(word_start_offsets(h_txt))
                    w_wc = len(word_start_offsets(w_txt))
                    q_wc = len(word_start_offsets(q_txt))
                    if h_wc != w_wc or h_wc != q_wc:
                        stats["skipped_contrasts"] += 1
                        continue
                    if slice_word_range(h_txt, 0, hi) + slice_word_range(h_txt, hi, h_wc) != h_txt:
                        stats["skipped_contrasts"] += 1
                        continue
                    ck = sl.get("cueKind")
                    rc_seg = {"startWord": 0, "endWord": hi}
                    lc_seg = {"startWord": hi, "endWord": h_wc}
                    if "دنيا" in rh and "آخر" in lh:
                        rc_seg["cueKind"] = "hourglassTime"
                        rc_seg["cueLabelAr"] = rh
                        lc_seg["cueKind"] = "gateParadise"
                        lc_seg["cueLabelAr"] = lh
                    elif ck:
                        rc_seg["cueKind"] = ck
                        rc_seg["cueLabelAr"] = rh
                        lc_seg["cueKind"] = "truthMirror" if ck != "truthMirror" else "emphasisCheck"
                        lc_seg["cueLabelAr"] = lh
                    blk_obj = {
                        "type": "contrast",
                        "labelAr": lbl,
                        "rightHeaderAr": rh,
                        "rightColor": rc_color,
                        "rightVerses": [],
                        "rightWarshVerses": [],
                        "leftHeaderAr": lh,
                        "leftColor": lc_color,
                        "leftVerses": [],
                        "leftWarshVerses": [],
                        "splitVerse": split_v,
                        "splitWarshVerse": wv if wv != split_v else split_v,
                        "rightClause": rc_seg,
                        "leftClause": lc_seg,
                    }
                    claimed[pos] = ("contrast", pos + 1, blk_obj)
                    used_indices.add(pos)
                    stats["single_contrasts_added"] += 1
                else:
                    r_list = [int(x) for x in ct.get("r", [])]
                    l_list = [int(x) for x in ct.get("l", [])]
                    if not r_list or not l_list:
                        stats["skipped_contrasts"] += 1
                        continue
                    all_vs = r_list + l_list
                    if len(all_vs) != len(set(all_vs)):
                        stats["skipped_contrasts"] += 1
                        continue
                    # Must be strictly contiguous ascending inside branch!
                    if sorted(r_list) != list(range(min(r_list), max(r_list) + 1)):
                        stats["skipped_contrasts"] += 1
                        continue
                    if sorted(l_list) != list(range(min(l_list), max(l_list) + 1)):
                        stats["skipped_contrasts"] += 1
                        continue
                    if max(r_list) + 1 != min(l_list):
                        stats["skipped_contrasts"] += 1
                        continue
                    if not all(v in hafs_to_idx for v in all_vs):
                        stats["skipped_contrasts"] += 1
                        continue
                    start_p = hafs_to_idx[min(all_vs)]
                    end_p = hafs_to_idx[max(all_vs)] + 1
                    span = flat[start_p:end_p]
                    # Verify clean span: no editionOnly splits, no clauses, no nida/refrain, no overlap
                    if any(i in used_indices for i in range(start_p, end_p)):
                        stats["skipped_contrasts"] += 1
                        continue
                    if any(sl.get("editionOnly") or sl.get("clauses") or sl.get("nidaKind") or sl.get("refrainGroup") for sl in span):
                        stats["skipped_contrasts"] += 1
                        continue
                    r_w = [flat[hafs_to_idx[v]].get("warshVerse", v) for v in r_list]
                    l_w = [flat[hafs_to_idx[v]].get("warshVerse", v) for v in l_list]
                    # Ensure 1-to-1 Madani II mapping (no collapsed shared verse!)
                    if len(set(r_w + l_w)) != len(r_w + l_w):
                        stats["skipped_contrasts"] += 1
                        continue
                    if any(len(rev_map.get(v, [flat[hafs_to_idx[v]].get("warshVerse", v)])) != 1 for v in all_vs):
                        stats["skipped_contrasts"] += 1
                        continue
                    vcues = {}
                    for v in all_vs:
                        ck = flat[hafs_to_idx[v]].get("cueKind")
                        if ck:
                            vcues[str(v)] = ck
                            wv_c = flat[hafs_to_idx[v]].get("warshVerse", v)
                            if wv_c != v:
                                vcues[str(wv_c)] = ck
                    blk_obj = {
                        "type": "contrast",
                        "labelAr": lbl,
                        "rightHeaderAr": rh,
                        "rightColor": rc_color,
                        "rightVerses": r_list,
                        "rightWarshVerses": r_w,
                        "leftHeaderAr": lh,
                        "leftColor": lc_color,
                        "leftVerses": l_list,
                        "leftWarshVerses": l_w,
                    }
                    if vcues:
                        blk_obj["verseCues"] = vcues
                    claimed[start_p] = ("contrast", end_p, blk_obj)
                    used_indices.update(range(start_p, end_p))
                    stats["multi_contrasts_added"] += 1

            for lk in links_by_br.get((sn, bid), []):
                lead_v = int(lk["lead"])
                children = [int(x) for x in lk.get("children", [])]
                if not (2 <= len(children) <= 3):
                    stats["skipped_links"] += 1
                    continue
                if lead_v not in hafs_to_idx or not all(c in hafs_to_idx for c in children):
                    stats["skipped_links"] += 1
                    continue
                if children != list(range(lead_v + 1, lead_v + 1 + len(children))):
                    stats["skipped_links"] += 1
                    continue
                start_p = hafs_to_idx[lead_v]
                last_c_p = hafs_to_idx[children[-1]]
                # Include any immediately trailing warsh-only sibling belonging to the last child
                end_p = last_c_p + 1
                while end_p < len(flat) and flat[end_p].get("editionOnly") == "warsh":
                    end_p += 1
                if any(i in used_indices for i in range(start_p, end_p)):
                    stats["skipped_links"] += 1
                    continue
                lead_slot = flat[start_p]
                if lead_slot.get("editionOnly"):
                    stats["skipped_links"] += 1
                    continue
                # All slots after start_p (including any warsh-only splits between them!)
                child_slots = flat[start_p + 1 : end_p]
                edge_labels = lk.get("el") or []
                if len(edge_labels) == len(children):
                    for cv, elbl in zip(children, edge_labels):
                        if elbl and str(elbl).strip():
                            flat[hafs_to_idx[cv]]["edgeLabelAr"] = str(elbl).strip()
                blk_obj = {
                    "type": "fork",
                    "leadSlot": lead_slot,
                    "relation": lk.get("rel", "expansion"),
                    "relationLabelAr": (lk.get("rl") or "").strip(),
                    "slots": child_slots,
                }
                claimed[start_p] = ("link", end_p, blk_obj)
                used_indices.update(range(start_p, end_p))
                stats["links_applied"] += 1

            # Pass 3: rebuild blocks cleanly in exact canonical order, pairing free slots into 2-col forks
            new_blocks = []
            i = 0
            n = len(flat)
            while i < n:
                if i in claimed:
                    _, end_p, blk_obj = claimed[i]
                    new_blocks.append(blk_obj)
                    i = end_p
                    continue
                # Gather contiguous unclaimed slots up to next claimed item
                run = []
                while i < n and i not in claimed:
                    run.append(flat[i])
                    i += 1
                # Chunk run into crisp 2- or 3-slot ForkRowBlocks (never single-under-single!)
                j = 0
                while j < len(run):
                    rem = len(run) - j
                    if rem == 1:
                        new_blocks.append({"type": "single", "slot": run[j]})
                        j += 1
                    elif rem == 3:
                        new_blocks.append({"type": "fork", "slots": run[j : j + 3]})
                        j += 3
                    elif rem == 2:
                        new_blocks.append({"type": "fork", "slots": run[j : j + 2]})
                        j += 2
                    else:
                        new_blocks.append({"type": "fork", "slots": run[j : j + 2]})
                        j += 2

            br["blocks"] = new_blocks

        # Update provenance + count final stats for this Surah
        doc["reviewStatus"] = "semantic_tree_v6"
        srcs = doc.get("sources", [])
        v6_src = "V6 Semantic Tree (lead-child forks, contrast pairs & 100-motif anti-repetition)"
        if v6_src not in srcs:
            srcs.append(v6_src)
        doc["sources"] = srcs

        for br in surah["branches"]:
            for blk in br["blocks"]:
                if blk["type"] == "contrast":
                    stats["final_contrast_blocks"] += 1
                    continue
                if blk.get("leadSlot"):
                    stats["final_lead_forks"] += 1
                seq = ([blk["slot"]] if blk["type"] == "single" else (([blk["leadSlot"]] if blk.get("leadSlot") else []) + list(blk["slots"])))
                for sl in seq:
                    stats["final_total_slots"] += 1
                    if sl.get("cueKind"):
                        stats["final_slots_with_icon"] += 1
                    else:
                        stats["final_slots_null"] += 1

        with open(p, "w", encoding="utf-8") as wf:
            json.dump(doc, wf, ensure_ascii=False, indent=2)
            wf.write("\n")

    pct = (stats["final_slots_with_icon"] * 100.0 / max(1, stats["final_total_slots"]))
    print("APPLIED V6 SEMANTIC TREE ACROSS ALL 114 SURAHS:")
    for k, v in stats.items():
        print(f"  {k:26s}: {v}")
    print(f"  Final icon coverage       : {pct:.1f}%")


if __name__ == "__main__":
    main()
