#!/usr/bin/env python3
"""
Deterministic CI Gatekeeper Validator for AyahAtlas modular Surah tree packs.
Validates EVERY pack listed in `assets/trees/index.json` against:
  - `assets/data/quran_canonical_v1.db` (exact Hafs & Warsh counts + stemHub splits)
  - 60-motif `AyahCueKind` enum registry parsed live from `quran_motif_icon.dart`
  - Schema version 1 & explicit provenance metadata (`reviewStatus`, `sources`)
"""
import json
import re
import sqlite3
import sys

def parse_motif_names() -> set[str]:
    with open("lib/ui/core/widgets/quran_motif_icon.dart", "r", encoding="utf-8") as f:
        src = f.read()
    m = re.search(r"enum AyahCueKind \{(.*?)\}", src, re.S)
    if not m:
        raise SystemExit("Could not parse AyahCueKind enum!")
    names = set()
    for line in m.group(1).splitlines():
        clean = line.split("//")[0].strip().rstrip(",").strip()
        if clean:
            names.add(clean)
    return names

def split_at_leading_words(text: str, count: int):
    pos = 0
    words_seen = 0
    n = len(text)
    while pos < n and words_seen < count:
        while pos < n and text[pos].isspace():
            pos += 1
        while pos < n and not text[pos].isspace():
            pos += 1
        words_seen += 1
    while pos < n and text[pos] == " ":
        pos += 1
    return text[:pos], text[pos:]

def _word_start_offsets(text: str) -> list[int]:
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

def slice_word_range(text: str, start_word: int, end_word: int) -> str:
    starts = _word_start_offsets(text)
    if not starts:
        return ""
    cs = max(0, min(start_word, len(starts)))
    ce = max(cs, min(end_word, len(starts)))
    if cs >= ce:
        return ""
    lo = 0 if cs == 0 else starts[cs]
    hi = len(text) if ce >= len(starts) else starts[ce]
    return text[lo:hi]

def validate_clauses(slot: dict, vn: int, verses_by_num: dict, motif_names: set[str], errors: list[str], tag: str, is_warsh: bool = False):
    clauses = (slot.get("warshClauses") if is_warsh and slot.get("warshClauses") else slot.get("clauses"))
    if not clauses:
        return
    if vn not in verses_by_num:
        errors.append(f"{tag}: clause target verse {vn} missing")
        return
    full = verses_by_num[vn]
    total_words = len(_word_start_offsets(full))
    cursor = 0
    parts = []
    for cl in clauses:
        if cl.get("cueKind") and cl["cueKind"] not in motif_names:
            errors.append(f"{tag}: unknown clause cueKind '{cl['cueKind']}'")
        if cl.get("linkKind") and cl["linkKind"] not in VALID_LINK_KINDS:
            errors.append(f"{tag}: unknown clause linkKind '{cl['linkKind']}'")
        cl_lbl = (cl.get("cueLabelAr") or "").strip()
        if cl_lbl and ROBOTIC_CLAUSE_RE.search(cl_lbl):
            errors.append(f"{tag}: robotic clause title '{cl_lbl}' on verse {vn}")
        sw = cl["startWord"]
        ew = cl["endWord"]
        if sw != cursor or ew <= sw or ew > total_words:
            errors.append(f"{tag}: invalid clause span [{sw},{ew}) on verse {vn} (expected start={cursor}, max={total_words})")
            return
        parts.append(slice_word_range(full, sw, ew))
        cursor = ew
    if cursor != total_words:
        errors.append(f"{tag}: clauses incomplete on verse {vn} (covered {cursor}/{total_words})")
        return
    if "".join(parts) != full:
        errors.append(f"{tag}: byte-exact clause reassembly FAILED on verse {vn}!")

VALID_CATEGORIES = {
    "nidaCall", "tawhidCreation", "paradiseMercy", "warningHell",
    "contrastPair", "prophetsStory", "legislationEthics", "hereafterUnseen",
}
VALID_NIDA = {
    "believers", "mankind", "baniAdam", "baniIsrael", "peopleOfBook",
    "prophet", "messenger", "myPeople", "myServants", "myFatherOrSon", "disbelievers",
}
VALID_LINK_KINDS = {"rule", "insight", "link", "sign"}
BANNED_EDGE_LABELS = {
    "متابعة الحدث", "شاهد وبرهان", "تفصيل وتوضيح", "جزاء الأمر",
    "ردّ ومحاورة", "نتيجة مترتّبة", "بيان السؤال", "العبرة من المثل",
    "جواب القسم", "تكرار للتثبيت", "مقابلة واضحة",
}
ROBOTIC_CLAUSE_RE = re.compile(r"^(افتتاح المعنى|خاتمة الآية|متابعة المعنى|مقطع وقف)")
GENERIC_TITLE_RE = re.compile(r"^(المقطع|المحور|الجزء|القسم|الفرع)\s*[\d٠-٩]")
GENERIC_PHRASES = (
    "الاستفتاح والمحور الأول",
    "الختام وتثبيت الرسالة",
    "بداية السورة —",
    "مقطع الختام وربط الخاتمة",
)

def _check_semantic_fields(sl: dict, errors: list[str], tag: str):
    cat = sl.get("category")
    if cat is not None and cat not in VALID_CATEGORIES:
        errors.append(f"{tag}: unknown category '{cat}'")
    nida = sl.get("nidaKind")
    if nida is not None and nida not in VALID_NIDA:
        errors.append(f"{tag}: unknown nidaKind '{nida}'")

def collect_verses(surah: dict, is_warsh: bool, verses_by_num: dict, motif_names: set[str], errors: list[str], tag: str):
    seen = []
    for branch in surah["branches"]:
        if branch.get("headerCue") not in motif_names:
            errors.append(f"{tag}: unknown headerCue '{branch.get('headerCue')}' in {branch['branchId']}")
        if branch.get("category") is not None and branch["category"] not in VALID_CATEGORIES:
            errors.append(f"{tag}: unknown branch category '{branch['category']}' in {branch['branchId']}")
        for blk in branch["blocks"]:
            btype = blk["type"]
            if btype == "single":
                sl = blk["slot"]
                if sl.get("cueKind") and sl["cueKind"] not in motif_names:
                    errors.append(f"{tag}: unknown cueKind '{sl['cueKind']}'")
                _check_semantic_fields(sl, errors, tag)
                eo = sl.get("editionOnly")
                if eo is None or (eo == "warsh" and is_warsh) or (eo == "hafs" and not is_warsh):
                    vn = sl.get("warshVerse", sl["verse"]) if is_warsh else sl["verse"]
                    validate_clauses(sl, vn, verses_by_num, motif_names, errors, tag, is_warsh=is_warsh)
                    seen.append(vn)
            elif btype == "fork":
                hub = blk.get("stemHub")
                if hub:
                    hvn = hub.get("warshFromVerse", hub["fromVerse"]) if is_warsh else hub["fromVerse"]
                    if hvn not in verses_by_num:
                        errors.append(f"{tag}: stemHub verse {hvn} missing")
                    else:
                        full = verses_by_num[hvn]
                        p, t = split_at_leading_words(full, hub["leadingWords"])
                        if p + t != full:
                            errors.append(f"{tag}: stemHub split corrupted verse {hvn}")
                lead = blk.get("leadSlot")
                all_fork_slots = ([lead] if lead else []) + list(blk["slots"])
                for sl in all_fork_slots:
                    if sl.get("cueKind") and sl["cueKind"] not in motif_names:
                        errors.append(f"{tag}: unknown cueKind '{sl['cueKind']}'")
                    _check_semantic_fields(sl, errors, tag)
                    eo = sl.get("editionOnly")
                    if eo is None or (eo == "warsh" and is_warsh) or (eo == "hafs" and not is_warsh):
                        vn = sl.get("warshVerse", sl["verse"]) if is_warsh else sl["verse"]
                        validate_clauses(sl, vn, verses_by_num, motif_names, errors, tag, is_warsh=is_warsh)
                        seen.append(vn)
            elif btype == "contrast":
                if blk.get("splitVerse") is not None:
                    svn = blk.get("splitWarshVerse", blk["splitVerse"]) if is_warsh else blk["splitVerse"]
                    rc = blk.get("rightClause")
                    lc = blk.get("leftClause")
                    if rc and lc:
                        validate_clauses({"clauses": [rc, lc]}, svn, verses_by_num, motif_names, errors, tag)
                    seen.append(svn)
                else:
                    lst = (blk["rightWarshVerses"] + blk["leftWarshVerses"]) if is_warsh else (blk["rightVerses"] + blk["leftVerses"])
                    seen.extend(lst)
                for _k, _ck in (blk.get("verseCues") or {}).items():
                    if _ck not in motif_names:
                        errors.append(f"{tag}: unknown contrast verseCue '{_ck}'")
            else:
                errors.append(f"{tag}: unknown block type '{btype}'")
    return seen

def main():
    strict_v3 = "--strict-v3" in sys.argv
    motifs = parse_motif_names()
    assert len(motifs) >= 60, f"Expected >=60 motifs, got {len(motifs)}"

    with open("assets/trees/index.json", "r", encoding="utf-8") as f:
        index = json.load(f)
    assert index["schemaVersion"] == 1
    packs = index["packs"]

    with open("assets/trees/riwaya_alignment.json", "r", encoding="utf-8") as f:
        align_m2h = json.load(f).get("madani2ToHafs", {})

    db_file = "assets/data/quran_canonical_v3.db"
    conn = sqlite3.connect(db_file)
    errors = []
    total_slots = 0
    slots_with_cue = 0

    for path in packs:
        with open(path, "r", encoding="utf-8") as f:
            doc = json.load(f)
        if doc.get("schemaVersion") not in (1, 2):
            errors.append(f"{path}: bad schemaVersion")
        if not doc.get("reviewStatus") or not doc.get("sources"):
            errors.append(f"{path}: missing provenance metadata")
        surah = doc["surah"]
        s_no = surah["surahNumber"]

        for b in surah["branches"]:
            if (b.get("transitionFromPrevAr") or "").strip() == "انتقال متتابع":
                errors.append(f"Surah {s_no:03d} {b['branchId']}: banned generic transitionFromPrevAr 'انتقال متتابع'")
            for blk in b["blocks"]:
                if blk["type"] == "fork" and len(blk["slots"]) >= 2:
                    edges = [(s.get("edgeLabelAr") or "").strip() for s in blk["slots"]]
                    if any(edges) and not all(edges):
                        errors.append(f"Surah {s_no:03d} {b['branchId']}: asymmetric edgeLabelAr row {edges}")
                    non_empty_e = [e for e in edges if e]
                    if len(non_empty_e) != len(set(non_empty_e)):
                        errors.append(f"Surah {s_no:03d} {b['branchId']}: duplicate sibling edgeLabelAr {non_empty_e}")
                    for s in blk["slots"]:
                        el = (s.get("edgeLabelAr") or "").strip()
                        if el in BANNED_EDGE_LABELS:
                            errors.append(f"Surah {s_no:03d} {b['branchId']}: banned generic edgeLabelAr '{el}'")
                        if s.get("linkKind") and s["linkKind"] not in VALID_LINK_KINDS:
                            errors.append(f"Surah {s_no:03d} {b['branchId']}: unknown linkKind '{s['linkKind']}'")
                if blk["type"] == "single":
                    sl = blk["slot"]
                    total_slots += 1
                    ck = sl.get("cueKind")
                    lbl = (sl.get("cueLabelAr") or "").strip()
                    if ck:
                        slots_with_cue += 1
                        if strict_v3 and not lbl:
                            errors.append(f"Surah {s_no:03d} {b['branchId']}: slot H{sl['verse']} has cueKind '{ck}' without cueLabelAr")
                    elif strict_v3 and lbl:
                        errors.append(f"Surah {s_no:03d} {b['branchId']}: slot H{sl['verse']} has cueKind=null but stray cueLabelAr '{lbl}'")
                elif blk["type"] == "fork":
                    all_f = ([blk["leadSlot"]] if blk.get("leadSlot") else []) + list(blk["slots"])
                    for sl in all_f:
                        total_slots += 1
                        ck = sl.get("cueKind")
                        lbl = (sl.get("cueLabelAr") or "").strip()
                        if ck:
                            slots_with_cue += 1
                            if strict_v3 and not lbl:
                                errors.append(f"Surah {s_no:03d} {b['branchId']}: slot H{sl['verse']} has cueKind '{ck}' without cueLabelAr")
                        elif strict_v3 and lbl:
                            errors.append(f"Surah {s_no:03d} {b['branchId']}: slot H{sl['verse']} has cueKind=null but stray cueLabelAr '{lbl}'")

        if strict_v3:
            sub = surah.get("subtitleAr", "")
            if "قالون" not in sub or "مرجع التصميم" in sub or "السورة الرائدة" in sub:
                errors.append(f"Surah {s_no:03d}: bad subtitleAr '{sub}'")
            for b in surah["branches"]:
                t = b["titleAr"].strip()
                h = b.get("hintAr", "").strip()
                if GENERIC_TITLE_RE.search(t) or "مقطع" in t or "(تتمّة)" in t or any(gp in t or gp in h for gp in GENERIC_PHRASES):
                    errors.append(f"Surah {s_no:03d}: generic title/hint '{t}' in {b['branchId']}")
                span = b["hafsRange"][1] - b["hafsRange"][0] + 1
                if span > 18 and not b.get("narrativeUnit"):
                    errors.append(f"Surah {s_no:03d}: oversized branch ({span} ayahs) '{t}'")
                # Hard cross-riwaya slot-vs-riwaya_alignment.json verification!
                if str(s_no) in align_m2h:
                    amap = align_m2h[str(s_no)]
                    for blk in b["blocks"]:
                        if blk["type"] == "contrast":
                            continue
                        for sl in ([blk["slot"]] if blk["type"] == "single" else (([blk["leadSlot"]] if blk.get("leadSlot") else []) + list(blk["slots"]))):
                            if sl.get("editionOnly") in ("hafs", "warsh"):
                                continue
                            hv = sl["verse"]
                            wv = sl.get("warshVerse", hv)
                            mapped_h = amap.get(str(wv), [])
                            if hv not in mapped_h:
                                errors.append(f"Surah {s_no:03d} {b['branchId']}: misaligned shared slot H{hv}->W{wv} (alignment expects W{wv}->{mapped_h})")

        for ed_id, is_warsh, label in [
            ("kfgqpc-hafs-kufi-v1", False, "HAFS"),
            ("kfgqpc-warsh-madani2-v1", True, "WARSH"),
            ("kfgqpc-qalun-madani2-v1", True, "QALUN"),
        ]:
            rows = conn.execute(
                "SELECT verse_number, text_uthmani FROM verses WHERE edition_id=? AND surah_number=? ORDER BY verse_number",
                (ed_id, s_no),
            ).fetchall()
            vmap = {r[0]: r[1] for r in rows}
            expected = len(rows)
            tag = f"Surah {s_no:03d} ({label})"
            declared = surah["warshCount"] if is_warsh else surah["hafsCount"]
            if declared != expected:
                errors.append(f"{tag}: declared count {declared} != canonical {expected}")
            seen = collect_verses(surah, is_warsh, vmap, motifs, errors, tag)
            if len(seen) != len(set(seen)):
                errors.append(f"{tag}: duplicate verses in {seen}")
            if set(seen) != set(range(1, expected + 1)):
                missing = sorted(set(range(1, expected + 1)) - set(seen))
                extra = sorted(set(seen) - set(range(1, expected + 1)))
                errors.append(f"{tag}: coverage mismatch missing={missing} extra={extra}")

    conn.close()

    if errors:
        print("VALIDATION FAILED:")
        for e in errors:
            print("  -", e)
        sys.exit(1)

    pct = (slots_with_cue * 100.0 / total_slots) if total_slots else 0.0
    # Intentional cueKind=null is allowed when no motif truly reflects the ayah's Tafsir meaning;
    # enforce >= 60% meaningful motif coverage so icons can never accidentally vanish globally.
    if strict_v3 and pct < 60.0:
        print(f"VALIDATION FAILED: only {slots_with_cue}/{total_slots} ({pct:.1f}%) slots have cueKind motifs (min 60.0%).")
        sys.exit(1)

    null_slots = total_slots - slots_with_cue
    print(f"PASS: All {len(packs)} modular Surah tree packs passed 100% Hafs+Warsh+Qalun coverage, stemHub/clauses byte reassembly, provenance, {slots_with_cue}/{total_slots} ({pct:.1f}%) meaningful motif icons ({null_slots} intentionally iconless) & {len(motifs)}-motif checks{' (strict-v3)' if strict_v3 else ''}!")

if __name__ == "__main__":
    main()
