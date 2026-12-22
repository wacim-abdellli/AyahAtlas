#!/usr/bin/env python3
"""
Hotfix for V11: restore intact Tafsir-grounded cueLabelAr wherever
compact_label(..., max_words=3) truncated an edgeLabelAr mid-phrase
(e.g. 'تنزيه الله عن' -> 'تنزيه الله عن الولد').

Zero canonical KFGQPC verse text is touched.
"""
from __future__ import annotations

import glob
import json
import sys
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8")

DANGLING = {
    "من", "في", "على", "عن", "إلى", "الى", "مع", "عند", "بين",
    "بعد", "قبل", "بأن", "أن", "إن", "لا", "ما", "لم", "لن",
    "قد", "ثم", "أو", "و", "ف", "ب", "ل", "مثل", "ومثل",
    "عبادة", "ونفخ", "وأحكام", "وأصحاب", "وعدم", "والنهي",
    "غير", "ذي", "ذو", "كل", "بني", "أهل", "آل", "ذات",
}


def main() -> None:
    restored = 0
    files_changed = 0
    remaining_dangling = []

    for path_str in sorted(glob.glob("assets/trees/surah_*.json")):
        path = Path(path_str)
        data = json.loads(path.read_text(encoding="utf-8"))
        so = data.get("surah") if isinstance(data.get("surah"), dict) else data
        if "surahNumber" not in so:
            continue
        sn = so["surahNumber"]
        changed = False

        for b in so.get("branches", []):
            for blk in b.get("blocks", []):
                if blk.get("type") != "fork":
                    continue
                for s in blk.get("slots", []):
                    el = (s.get("edgeLabelAr") or "").strip()
                    cue = " ".join((s.get("cueLabelAr") or "").strip().split())
                    if not el or not cue:
                        continue
                    # Restore exact full cue whenever edgeLabelAr is a strict prefix
                    if el != cue and cue.startswith(el + " "):
                        s["edgeLabelAr"] = cue
                        restored += 1
                        changed = True
                        el = cue
                    last_w = el.split()[-1]
                    if last_w in DANGLING:
                        remaining_dangling.append((sn, s.get("verse"), el))

        if changed:
            path.write_text(
                json.dumps(data, ensure_ascii=False, indent=2) + "\n",
                encoding="utf-8",
            )
            files_changed += 1

    print(f"Files updated: {files_changed}")
    print(f"Truncated edgeLabelAr restored to intact cueLabelAr: {restored}")
    print(f"Remaining dangling endings: {len(remaining_dangling)}")
    for item in remaining_dangling[:15]:
        print(" ", item)


if __name__ == "__main__":
    main()
