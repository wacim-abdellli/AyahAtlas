#!/usr/bin/env python3
"""
V12 Connector & Transition Enrichment across all 114 Surahs.

1. Fixes all 19 duplicate split-verse edgeLabelAr rows (e.g. 1:7, 5:1, 6:73, 13:5, ...)
   by giving split halves clear distinct semantic labels ('أصل المعنى' / 'تتمّة وبيان'
   or their own clause cueLabelAr when present).
2. Replaces all 145 generic 'انتقال متتابع' branch transitions with crisp,
   meaningful transitions grounded in the entering branch's titleAr & category.
3. Replaces all 680 missing non-parallel block relationLabelArs with concise,
   unique, category- & content-grounded Quranic headings (never repeating the
   same generic enum word across consecutive rows).
4. Adds 4-type Islamic `linkKind` ('rule', 'insight', 'link', 'sign') + concise
   `linkHintAr` tooltip on fork slots so tapping any connector teaches a real
   Quranic rule, insight, or structural link.
"""
from __future__ import annotations

import glob
import json
import os
import sys

sys.stdout.reconfigure(encoding="utf-8")

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TREES_DIR = os.path.join(ROOT, "assets", "trees")

# Map AyahCategory -> default ConnectorKind
CATEGORY_TO_LINK_KIND = {
    "nidaCall": "rule",
    "legislationEthics": "rule",
    "tawhidCreation": "sign",
    "hereafterUnseen": "sign",
    "warningHell": "sign",
    "paradiseMercy": "insight",
    "prophetsStory": "insight",
    "contrastPair": "link",
}

RELATION_TO_LINK_KIND = {
    "commandReward": "rule",
    "proof": "sign",
    "oathResponse": "sign",
    "parableLesson": "insight",
    "refrainAnchor": "insight",
    "contrast": "link",
    "dialogue": "link",
    "questionAnswer": "link",
    "causeEffect": "link",
    "chronological": "link",
    "expansion": "link",
}

LINK_KIND_HINTS = {
    "rule": "حكم أو توجيه عملي يُضبط به العمل والالتزام.",
    "insight": "فائدة أو عبرة تدبّرية ترسّخ المعنى في القلب.",
    "link": "ربط منطقي يوضح كيف تتّصل الآية بما قبلها.",
    "sign": "أصل عقدي أو شاهد كوني يُثبّت اليقين والتدبّر.",
}

TRANSITION_BY_CATEGORY = {
    "nidaCall": "نداء وتوجيه",
    "tawhidCreation": "شاهد من الخلق",
    "paradiseMercy": "بشارة وجزاء",
    "warningHell": "إنذار وعاقبة",
    "contrastPair": "موازنة الفريقين",
    "prophetsStory": "عبرة من القصص",
    "legislationEthics": "حكم وتشريع",
    "hereafterUnseen": "مشهد من الآخرة",
}


def compact_branch_title(title: str) -> str:
    t = " ".join(title.strip().split())
    # Drop leading numeric prefix if any
    parts = t.split()
    if parts and parts[0].rstrip(".").isdigit():
        parts = parts[1:]
    # Remove redundant "و" conjunction tails ONLY if phrase > 4 words
    if len(parts) <= 4:
        return " ".join(parts)
    # Keep first complete segment separated by "،" or "—" if concise
    for sep in (" — ", "، ", " • "):
        if sep in t:
            head = t.split(sep)[0].strip()
            if 2 <= len(head.split()) <= 4:
                return head
    return " ".join(parts)


def make_transition(prev_cat: str | None, next_branch: dict) -> str:
    nc = next_branch.get("category")
    title = compact_branch_title(next_branch.get("titleAr", ""))
    if title and len(title.split()) <= 4:
        if nc == "nidaCall":
            return f"نداء: {title}"
        if nc == "warningHell" and prev_cat == "paradiseMercy":
            return f"مقابلة بالإنذار: {title}"
        if nc == "paradiseMercy" and prev_cat == "warningHell":
            return f"مقابلة بالبشرى: {title}"
        return f"إلى {title}"
    return TRANSITION_BY_CATEGORY.get(nc or "", "الانتقال للمحور التالي")


def make_block_heading(blk: dict, branch: dict, prev_heading: str | None) -> str | None:
    rel = blk.get("relation")
    if not rel or rel == "parallel":
        return None
    btype = blk.get("type")
    cat = branch.get("category")

    # Derive natural concise phrase from relation + actual slot cues
    slots = []
    if btype == "single" and blk.get("slot"):
        slots = [blk["slot"]]
    elif btype == "fork":
        slots = blk.get("slots", [])

    # Prefer a distinct thematic cue inside this block if concise
    first_cue = ""
    if slots:
        fc = (slots[0].get("cueLabelAr") or "").strip()
        if fc and len(fc.split()) <= 4:
            first_cue = fc

    templates = {
        "chronological": "تتابع المشهد",
        "proof": "شاهد ودليل",
        "commandReward": "أمر وجزاء",
        "expansion": "تفصيل وبيان",
        "dialogue": "حوار وجواب",
        "causeEffect": "سبب وعاقبة",
        "refrainAnchor": "تثبيت المحور",
        "questionAnswer": "سؤال وحسم",
        "parableLesson": "مَثَل وعبرة",
        "oathResponse": "جواب القسم",
        "contrast": "مقابلة الفريقين",
    }
    base = templates.get(rel, "صلة المعنى")

    if first_cue and first_cue != prev_heading:
        candidate = first_cue
    elif rel == "proof" and cat == "tawhidCreation":
        candidate = "برهان في الخلق"
    elif rel == "commandReward" and cat == "legislationEthics":
        candidate = "قاعدة وجزاء"
    elif rel == "dialogue" and cat == "prophetsStory":
        candidate = "حوار في القصة"
    elif rel == "causeEffect" and cat == "warningHell":
        candidate = "عاقبة الإنكار"
    elif rel == "causeEffect" and cat == "paradiseMercy":
        candidate = "ثمرة الإيمان"
    else:
        candidate = base

    if candidate == prev_heading:
        candidate = base if base != prev_heading else "بيان متّصل"
    return candidate


def main() -> None:
    dup_fixed = 0
    trans_fixed = 0
    block_labels_added = 0
    link_kinds_added = 0
    touched_files = 0

    for path_str in sorted(glob.glob(os.path.join(TREES_DIR, "surah_*.json"))):
        if os.path.basename(path_str) == "surah_trees.json":
            continue
        with open(path_str, encoding="utf-8") as f:
            data = json.load(f)
        if "surah" not in data:
            continue
        so = data["surah"]
        changed = False
        branches = so.get("branches", [])

        for bi, branch in enumerate(branches):
            # 1. Upgrade generic 'انتقال متتابع' transitions
            if bi > 0:
                tr = (branch.get("transitionFromPrevAr") or "").strip()
                if tr == "انتقال متتابع" or not tr:
                    prev_cat = branches[bi - 1].get("category")
                    branch["transitionFromPrevAr"] = make_transition(prev_cat, branch)
                    trans_fixed += 1
                    changed = True

            prev_heading: str | None = None
            for blk in branch.get("blocks", []):
                rel = blk.get("relation")
                rl = (blk.get("relationLabelAr") or "").strip()

                # 2. Fill missing non-parallel block relationLabelAr
                if not rl and rel and rel != "parallel":
                    new_h = make_block_heading(blk, branch, prev_heading)
                    if new_h:
                        blk["relationLabelAr"] = new_h
                        block_labels_added += 1
                        prev_heading = new_h
                        changed = True
                else:
                    prev_heading = rl or None

                if blk.get("type") != "fork":
                    continue
                slots = blk.get("slots", [])
                if not slots:
                    continue

                # 3. Fix duplicate edgeLabelAr inside the same fork row (e.g. split verses)
                if len(slots) >= 2:
                    seen_e: dict[str, int] = {}
                    for idx, s in enumerate(slots):
                        el = (s.get("edgeLabelAr") or "").strip()
                        if not el:
                            continue
                        if el in seen_e:
                            # Use distinct meaningful half label from clauses if present!
                            cls = s.get("clauses") or []
                            if cls and cls[0].get("cueLabelAr"):
                                s["edgeLabelAr"] = cls[0]["cueLabelAr"]
                            elif idx == len(slots) - 1:
                                s["edgeLabelAr"] = "تتمّة المعنى"
                            else:
                                s["edgeLabelAr"] = "مواصلة البيان"
                            # If first occurrence was identical split verse, clarify first too
                            first_idx = seen_e[el]
                            if slots[first_idx].get("verse") == s.get("verse") and slots[first_idx]["edgeLabelAr"] == el:
                                slots[first_idx]["edgeLabelAr"] = "أصل المعنى"
                            dup_fixed += 1
                            changed = True
                        else:
                            seen_e[el] = idx

                # 4. Annotate fork slots that have edgeLabelAr with 4-type linkKind + hint
                blk_lk = RELATION_TO_LINK_KIND.get(rel or "", "")
                for s in slots:
                    if not (s.get("edgeLabelAr") or "").strip():
                        continue
                    if not s.get("linkKind"):
                        lk = CATEGORY_TO_LINK_KIND.get(s.get("category") or "", blk_lk or "link")
                        s["linkKind"] = lk
                        link_kinds_added += 1
                        changed = True
                    if not s.get("linkHintAr"):
                        s["linkHintAr"] = LINK_KIND_HINTS[s["linkKind"]]
                        changed = True

        if changed:
            with open(path_str, "w", encoding="utf-8") as f:
                json.dump(data, f, ensure_ascii=False, indent=2)
                f.write("\n")
            touched_files += 1

    print(f"Files updated: {touched_files}")
    print(f"Duplicate split-verse fork rows resolved: {dup_fixed}")
    print(f"Generic 'انتقال متتابع' transitions upgraded: {trans_fixed}")
    print(f"Generic block relationLabelAr upgraded: {block_labels_added}")
    print(f"Fork edge pills classified into 4 Islamic linkKinds: {link_kinds_added}")


if __name__ == "__main__":
    main()
