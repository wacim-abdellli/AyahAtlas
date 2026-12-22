#!/usr/bin/env python3
"""
Fetches curated, MIT-licensed Microsoft Fluent UI Emoji 3D illustrations
for AyahAtlas's inanimate nature, celestial, architectural & symbolic motifs.
Strictly ZERO depictions of Allah, prophets, angels, or human faces/figures.
Downscales each sprite to crisp 128x128 RGBA WebP (~3-6 KB each) so the
entire visual-trip pack stays ~300 KB and works 100% offline.

Also prints the exact Dart `kFluentSpriteMotifs` set for `quran_motif_icon.dart`.
"""
import concurrent.futures
import io
import json
import os
import urllib.parse
import urllib.request
from PIL import Image

OUT_DIR = "assets/motifs"
TARGET_SIZE = 128

# Strictly inanimate nature / weather / plants / sky / architecture / vessels / symbols.
# Abstract/sacred/human-adjacent concepts intentionally stay as our dignified custom vector scenes.
FLUENT_MAP = {
    # Original 25
    "question": "Red question mark",
    "emphasisCheck": "Check mark button",
    "earthPath": "Motorway",
    "mountains": "Snow-capped mountain",
    "sleepRest": "Zzz",
    "nightMoon": "Crescent moon",
    "dayDawn": "Sunrise",
    "sunLamp": "Sun",
    "rainCloud": "Cloud with rain",
    "grainSprout": "Sheaf of rice",
    "gardenTree": "Deciduous tree",
    "skyGates": "Sun behind cloud",
    "mirageWaves": "Desert",
    "warningFlame": "Fire",
    "scalesJustice": "Balance scale",
    "cupPure": "Amphora",
    "heartPulse": "Beating heart",
    "clockHour": "Mantelpiece clock",
    "waterPasture": "Droplet",
    # Extended 35
    "starNight": "Glowing star",
    "dawnLight": "Sunrise over mountains",
    "seaWaves": "Water wave",
    "shipArk": "Sailboat",
    "oliveFig": "Olive",
    "palmDate": "Palm tree",
    "penScroll": "Fountain pen",
    "bookKitab": "Open book",
    "mosqueDome": "Mosque",
    "kaabaHouse": "Kaaba",
    "shieldRefuge": "Shield",
    "lanternLight": "Diya lamp",
    "pathStraight": "Compass",
    "seedGrowth": "Seedling",
    "stormWind": "Leaf fluttering in wind",
    "honeyBee": "Honey pot",
    "spiderWeb": "Spider web",
    "mountainCave": "Mountain",
    "crescentMonth": "Waxing crescent moon",
    "waterSpring": "Fountain",
    "rockSplit": "Rock",
    "crownKingdom": "Crown",
    "keyOpening": "Old key",
    "compassQibla": "Compass",
    "birdFlock": "Feather",
    "stonePebble": "Rock",
    "camelDesert": "Camel",
    "eclipseShadow": "New moon",
    "ropeHold": "Knot",
    "crownHonor": "Gem stone",
    "hourglassTime": "Hourglass done",
    "gateParadise": "Evergreen tree",
    # V3 semantic 12 (select inanimate only)
    "familyHome": "House with garden",
    "contractScroll": "Scroll",
    "oliveBranch": "Herb",
    "thunderSign": "Cloud with lightning",
    "dawnStar": "Shooting star",
    "mercyDrop": "Sparkles",
    "lighthouseGuide": "Candle",
}


def _fetch_one(item: tuple[str, str]) -> tuple[str, int, str]:
    cue_kind, folder = item
    out_path = os.path.join(OUT_DIR, f"{cue_kind}.webp")
    enc_folder = urllib.parse.quote(folder, safe="")
    fname = folder.lower().replace(" ", "_").replace("-", "_") + "_3d.png"
    url = f"https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/{enc_folder}/3D/{urllib.parse.quote(fname)}"
    req = urllib.request.Request(url, headers={"User-Agent": "AyahAtlas-Builder"})
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            raw = r.read()
    except Exception:
        # Fallback: inspect folder/3D via GitHub API for exact filename
        api = f"https://api.github.com/repos/microsoft/fluentui-emoji/contents/assets/{enc_folder}/3D"
        with urllib.request.urlopen(urllib.request.Request(api, headers={"User-Agent": "AyahAtlas-Builder"}), timeout=20) as r:
            entries = json.loads(r.read().decode("utf-8"))
        pngs = [e["download_url"] for e in entries if e["name"].endswith(".png")]
        if not pngs:
            raise RuntimeError(f"No 3D PNG found in {folder}")
        with urllib.request.urlopen(urllib.request.Request(pngs[0], headers={"User-Agent": "AyahAtlas-Builder"}), timeout=20) as r:
            raw = r.read()

    img = Image.open(io.BytesIO(raw)).convert("RGBA")
    img = img.resize((TARGET_SIZE, TARGET_SIZE), Image.Resampling.LANCZOS)
    img.save(out_path, "WEBP", quality=88, method=6)
    return cue_kind, os.path.getsize(out_path), folder


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    # Deduplicate downloads by folder name for speed (e.g. Compass, Rock)
    by_folder: dict[str, list[str]] = {}
    for k, f in FLUENT_MAP.items():
        by_folder.setdefault(f, []).append(k)

    results = []
    errors = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=10) as ex:
        futs = {ex.submit(_fetch_one, (keys[0], folder)): (keys, folder) for folder, keys in by_folder.items()}
        for fut in concurrent.futures.as_completed(futs):
            keys, folder = futs[fut]
            try:
                src_key, sz, _ = fut.result()
                src_path = os.path.join(OUT_DIR, f"{src_key}.webp")
                with open(src_path, "rb") as rf:
                    blob = rf.read()
                for extra in keys[1:]:
                    with open(os.path.join(OUT_DIR, f"{extra}.webp"), "wb") as wf:
                        wf.write(blob)
                for k in keys:
                    results.append((k, sz, folder))
            except Exception as e:
                errors.append((keys, folder, str(e)))

    total_kb = sum(sz for _, sz, _ in results) / 1024.0
    print(f"Downloaded & optimized {len(results)} sprites -> {total_kb:.1f} KB total in {OUT_DIR}/")
    if errors:
        print("ERRORS:", errors)
    else:
        names = sorted(k for k, _, _ in results)
        print("kFluentSpriteMotifs (" + str(len(names)) + "):", names)


if __name__ == "__main__":
    main()
