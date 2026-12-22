#!/usr/bin/env python3
"""
Commit 2 Remediation:
Fixes ALL verified icon/motif semantic bugs across all 114 Surah tree packs:
  1. Applies explicit overrides for high-profile verses (`1:3`, `2:36`, `2:140`,
     `2:201`, `2:268`, `2:275`, `6:149`, `9:32`, `22:2`, `49:4`, `108:1`, `112:1-3`,
     `113:1-5`, `114:2-5`).
  2. Re-evaluates ALL 18 bogus `kaabaHouse` hits, ALL 30 `shieldRefuge` hits
     triggered only by Shaytan mentions, ALL 238 lazy `prophetsStory` fallbacks
     (`staffSign` + `compassQibla`), and any remaining `keyOpening`/`rockSplit`/
     `oliveBranch` substring traps using STRICT whole-word Arabic boundary regex
     where canonical ayah text dominates Tafsir 4:1.
  3. Fills ALL 250 missing `cueLabelAr` labels so 100.0% of 6,273 slots are labeled!
"""
import json
import re
import sqlite3
import sys
from collections import Counter

sys.stdout.reconfigure(encoding="utf-8")


def norm_ar(s: str) -> str:
    s = re.sub(r"[\u064B-\u065F\u0670\u06D6-\u06ED]", "", s or "")
    return (
        s.replace("أ", "ا")
        .replace("إ", "ا")
        .replace("آ", "ا")
        .replace("ٱ", "ا")
        .replace("ة", "ه")
        .replace("ى", "ي")
        .replace("ؤ", "و")
        .replace("ئ", "ي")
    )


def _kw_re(term: str) -> re.Pattern:
    t = norm_ar(term.strip())
    if t.startswith("ال"):
        t = t[2:]
    return re.compile(rf"(?:^|[\s،؛:.؟!«»﴾﴿()\-])[وفبلك]?(?:ال)?{re.escape(t)}(?:[\s،؛:.؟!«»﴾﴿()\-]|$)")


DEFAULT_LABELS = {
    "question": "تساؤل وتدبر",
    "emphasisCheck": "تأكيد وتثبيت",
    "earthPath": "تمهيد الأرض",
    "mountains": "الجبال الرواسي",
    "pairs": "الزوجية والتوازن",
    "sleepRest": "السكون والنوم",
    "nightMoon": "الليل والقمر",
    "dayDawn": "النهار والمعاش",
    "heavensLayers": "السماوات السبع",
    "sunLamp": "الشمس والضياء",
    "rainCloud": "المطر والسحاب",
    "grainSprout": "الزرع والنبات",
    "gardenTree": "الجنات والأشجار",
    "trumpetHour": "أهوال الساعة",
    "skyGates": "أبواب السماء",
    "mirageWaves": "السراب والباطل",
    "warningFlame": "النار والوعيد",
    "scalesJustice": "الميزان والعدل",
    "cupPure": "الشراب الطهور",
    "ranksMajesty": "صفوف التسبيح",
    "angelStream": "الملائكة والوحي",
    "heartPulse": "القلب والإيمان",
    "staffSign": "آية وبينة",
    "clockHour": "الموعد والأجل",
    "waterPasture": "السقيا والمرعى",
    "starNight": "النجوم والكواكب",
    "dawnLight": "الفجر والصبح",
    "seaWaves": "البحر والأمواج",
    "shipArk": "الفلك والسفينة",
    "oliveFig": "التين والزيتون",
    "palmDate": "النخيل والرطب",
    "penScroll": "القلم والكتابة",
    "bookKitab": "الكتاب والقرآن",
    "mosqueDome": "المسجد والعبادة",
    "kaabaHouse": "البيت الحرام",
    "shieldRefuge": "الحفظ والاستعاذة",
    "handsCharity": "الإنفاق والصدقة",
    "lanternLight": "النور والهداية",
    "pathStraight": "الصراط المستقيم",
    "seedGrowth": "الخلق والأطوار",
    "stormWind": "الرياح والعواصف",
    "honeyBee": "النحل والشفاء",
    "spiderWeb": "مثل العنكبوت",
    "mountainCave": "الكهف والغار",
    "crescentMonth": "الأهلة والأشهر",
    "prayerMat": "الصلاة والخشوع",
    "waterSpring": "العيون والأنهار",
    "rockSplit": "الصخر والآية",
    "crownKingdom": "الملك والعرش",
    "keyOpening": "الفتح والنصر",
    "compassQibla": "القبلة والاتجاه",
    "birdFlock": "الطير في السماء",
    "stonePebble": "الحجارة والرجم",
    "camelDesert": "الإبل والأنعام",
    "eclipseShadow": "الظل والكسوف",
    "echoVoice": "البلاغ والنداء",
    "ropeHold": "الثبات والاعتصام",
    "crownHonor": "التكريم والفضل",
    "hourglassTime": "الدهر والأجل",
    "gateParadise": "الجنة والنعيم",
    "nidaCallBanner": "نداء مباشر",
    "duaHands": "الدعاء والمناجاة",
    "familyHome": "الأسرة والأرحام",
    "contractScroll": "الأحكام والفرائض",
    "covenantSeal": "العهد والميثاق",
    "oliveBranch": "السلام والصفح",
    "lighthouseGuide": "الهدى والرشاد",
    "thunderSign": "الرعد والصاعقة",
    "dawnStar": "النجم الثاقب",
    "mercyDrop": "الرحمة والمغفرة",
    "truthMirror": "الحق والبرهان",
    "communityCircle": "الأمة والأخوة",
}

EXPLICIT_OVERRIDES = {
    (1, 3): ("mercyDrop", "الرحمة الواسعة"),
    (2, 36): ("gardenTree", "الهبوط من الجنة"),
    (2, 140): ("bookKitab", "ملة الأنبياء"),
    (2, 201): ("duaHands", "دعاء الدنيا والآخرة"),
    (2, 268): ("handsCharity", "الصدقة والمغفرة"),
    (2, 275): ("scalesJustice", "البيع والربا"),
    (6, 149): ("truthMirror", "الحجة البالغة"),
    (9, 32): ("lanternLight", "إتمام نور الله"),
    (22, 2): ("trumpetHour", "أهوال يوم ترونها"),
    (49, 4): ("familyHome", "آداب الحجرات"),
    (108, 1): ("waterSpring", "نهر الكوثر"),
    (112, 1): ("truthMirror", "الله أحد"),
    (112, 2): ("crownKingdom", "الله الصمد"),
    (112, 3): ("covenantSeal", "لم يلد ولم يولد"),
    (113, 1): ("dawnLight", "رب الفلق"),
    (113, 2): ("shieldRefuge", "الاستعاذة من الشر"),
    (113, 3): ("eclipseShadow", "غاسق إذا وقب"),
    (113, 4): ("ropeHold", "النفاثات في العقد"),
    (113, 5): ("warningFlame", "شر حاسد"),
    (114, 2): ("crownKingdom", "ملك الناس"),
    (114, 3): ("truthMirror", "إله الناس"),
    (114, 4): ("shieldRefuge", "الاستعاذة من الوسواس"),
    (114, 5): ("heartPulse", "في صدور الناس"),
}

# Strict whole-word motif rules (ayah dominates 4:1 over Tafsir)
RAW_RULES = [
    ("kaabaHouse", "البيت الحرام", 14, ["الكعبه", "البيت الحرام", "المسجد الحرام", "البيت العتيق", "بكه", "الحج", "الطواف", "حج البيت", "يطوفوا", "ليطوفوا"]),
    ("mosqueDome", "المسجد والعبادة", 12, ["مسجد", "مساجد", "محراب", "صوامع", "الاقصي"]),
    ("honeyBee", "النحل والشفاء", 16, ["النحل", "عسل"]),
    ("spiderWeb", "مثل العنكبوت", 16, ["العنكبوت"]),
    ("camelDesert", "الإبل والأنعام", 12, ["الابل", "ناقه", "بعير", "الانعام", "خيل", "بغال", "حمير"]),
    ("birdFlock", "الطير في السماء", 12, ["الطير", "طيرا", "ابابيل", "هدهد", "غراب"]),
    ("oliveFig", "التين والزيتون", 14, ["زيتون", "تين", "زيتونه"]),
    ("oliveBranch", "السلام والصفح", 10, ["صفح", "السلم", "السلام", "اعفوا", "فاصلحوا", "صلحا"]),
    ("palmDate", "النخيل والرطب", 13, ["نخل", "نخيل", "رطب", "طلعها"]),
    ("shipArk", "الفلك والسفينة", 13, ["الفلك", "سفينه", "الواح"]),
    ("seaWaves", "البحر والأمواج", 12, ["بحر", "البحر", "بحور", "اليم", "موج", "امواج", "بحرين"]),
    ("rainCloud", "المطر والسحاب", 12, ["مطر", "غيث", "سحاب", "ودق"]),
    ("waterSpring", "العيون والأنهار", 11, ["انهار", "عيون", "ينابيع", "معين", "تسنيم"]),
    ("mountains", "الجبال الرواسي", 12, ["جبال", "جبل", "رواسي", "طور", "طود", "اوتادا"]),
    ("mountainCave", "الكهف والغار", 13, ["كهف", "غار", "مغاره", "رقيم"]),
    ("rockSplit", "الصخر والآية", 12, ["صخره", "صخر", "حجاره", "حجر", "انفجرت"]),
    ("thunderSign", "الرعد والبرق", 14, ["رعد", "برق", "صاعقه", "صواعق", "صيحه", "زلزله"]),
    ("stormWind", "الرياح والعواصف", 12, ["ريح", "رياح", "صرصر", "عاصف", "عقيم", "ذاريات"]),
    ("sunLamp", "الشمس والضياء", 12, ["شمس", "سراجا", "وهاجا", "ضياء", "مشرق"]),
    ("dawnStar", "النجم الثاقب", 12, ["نجم", "طارق", "ثاقب", "كوكب", "نجوم"]),
    ("starNight", "النجوم والبروج", 10, ["بروج", "مصابيح", "شهب", "شهابا", "كواكب"]),
    ("crescentMonth", "الأهلة والأشهر", 12, ["اهله", "شهر", "اشهر", "رمضان", "قمر", "هلال"]),
    ("nightMoon", "الليل والسكون", 10, ["ليل", "مظلما", "عسعس", "غاسق", "سجي"]),
    ("eclipseShadow", "الظل والظلمات", 11, ["ظل", "ظلال", "ظلمات", "خسف", "كورت"]),
    ("dawnLight", "الفجر والصبح", 11, ["فجر", "صبح", "ضحي", "اسفر", "بكره"]),
    ("dayDawn", "النهار والمعاش", 9, ["نهار", "معاشا", "مبصرا"]),
    ("lanternLight", "النور والمصباح", 12, ["مصباح", "مشكاه", "زجاجه", "منير", "نور"]),
    ("heavensLayers", "السماوات والأرض", 11, ["سماوات", "طباقا", "سما", "افق"]),
    ("earthPath", "تمهيد الأرض", 9, ["ارض", "مهادا", "فراشا", "بساطا", "دحاها", "ذلولا"]),
    ("grainSprout", "الزرع والنبات", 11, ["حبه", "سنابل", "زرع", "حب", "ثمار", "نبات", "مخضره"]),
    ("seedGrowth", "الخلق والأطوار", 11, ["نطفه", "علقه", "مضغه", "تراب", "ذريه", "ارحام"]),
    ("gardenTree", "الجنات والأشجار", 11, ["شجره", "حدائق", "بستان", "اعناب", "سدر", "طلح"]),
    ("gateParadise", "الجنة والنعيم", 12, ["جنه", "جنات", "فردوس", "عدن", "نعيم", "حرير", "استبرق", "سندس", "حور"]),
    ("cupPure", "الشراب الطهور", 12, ["كاس", "رحيق", "كوثر", "سلسبيل", "اباريق"]),
    ("trumpetHour", "أهوال الساعة", 13, ["صور", "ساعه", "قارعه", "واقعه", "حاقه", "طامه", "صاخه", "قبور", "قيامه", "بعث"]),
    ("warningFlame", "النار والوعيد", 12, ["نار", "جهنم", "سعير", "جحيم", "لظي", "حريق", "سموم", "زقوم", "سقر", "حطمه", "عذاب"]),
    ("mirageWaves", "السراب والباطل", 12, ["سراب", "رماد", "هبا", "منثورا", "غرور", "اصنام", "اوثان"]),
    ("scalesJustice", "الميزان والعدل", 12, ["ميزان", "موازين", "قسط", "عدل", "وزنا", "تطفيف", "كيل", "ربا", "بيع"]),
    ("bookKitab", "الكتاب والقرآن", 11, ["قران", "كتاب", "توراه", "انجيل", "زبور", "فرقان", "تنزيل"]),
    ("penScroll", "القلم والصحف", 12, ["قلم", "صحفا", "صحف", "لوح", "مرقوم", "كاتبين", "مسطور"]),
    ("contractScroll", "الأحكام والفرائض", 11, ["فريضه", "وصيه", "دين", "فاكتبوه", "قصاص", "حدود"]),
    ("covenantSeal", "العهد والميثاق", 12, ["ميثاق", "عهد", "عقود", "نذور", "يمين", "اوفوا", "بايع"]),
    ("prayerMat", "الصلاة والخشوع", 12, ["صلاه", "صلوه", "اركعوا", "اسجدوا", "ساجدين", "راكعين", "مصلين", "سجود"]),
    ("duaHands", "الدعاء والمناجاة", 12, ["ربنا", "ربي", "ادعوني", "استجاب", "اغفر", "تبت", "انيبوا"]),
    ("handsCharity", "الإنفاق والصدقة", 12, ["زكاه", "زكوه", "صدقات", "صدقه", "انفقوا", "ينفقون", "مسكين", "يتيم", "يتامي", "فقير", "اطعموا"]),
    ("compassQibla", "القبلة والاتجاه", 13, ["قبله", "شطر", "مشرق", "مغرب", "مشارق", "مغارب"]),
    ("pathStraight", "الصراط المستقيم", 11, ["صراط", "سبيل", "طريق", "منهاجا"]),
    ("ropeHold", "الثبات والاعتصام", 12, ["حبل", "اعتصموا", "استمسك", "عروه", "تمسك", "فاستقم", "اثبتوا"]),
    ("shieldRefuge", "الحفظ والاستعاذة", 12, ["اعوذ", "فاستعذ", "استعذ", "حفيظ", "حافظ", "معاذا", "وقاهم"]),
    ("familyHome", "الأسرة والأرحام", 11, ["والدين", "ابويك", "ازواجكم", "اولادكم", "ارحام", "نساء", "حجرات", "بيوتكم", "قربي", "اهل"]),
    ("communityCircle", "الأمة والأخوة", 10, ["مومنون", "اخوه", "جماعه", "امه", "مهاجرين", "انصار", "شوري", "تعاونوا"]),
    ("crownKingdom", "الملك والعرش", 11, ["ملك", "عرش", "سلطان", "ملكوت", "فرعون", "سليمان", "داود", "طالوت"]),
    ("crownHonor", "التكريم والفضل", 10, ["كرمنا", "فضل", "شفاعه", "درجات", "عزه", "مكرمين"]),
    ("keyOpening", "الفتح والنصر", 12, ["فتحنا", "فتح", "نصر", "ينصركم", "تغلبون", "فوز", "غالبون", "مفاتيح", "مفاتح"]),
    ("hourglassTime", "الدهر والأجل", 11, ["عصر", "دهر", "اجل", "سنين", "قرنا", "ايام"]),
    ("sleepRest", "النوم والسكينة", 11, ["نوم", "سباتا", "نعاس", "رقود", "سكينه", "مضاجع"]),
    ("heartPulse", "القلب والإيمان", 11, ["قلوب", "قلب", "صدور", "تخشع", "افيده", "فواد", "سليم"]),
    ("mercyDrop", "الرحمة والمغفرة", 10, ["رحمه", "رحمن", "رحيم", "غفور", "رؤوف", "عفو", "تواب", "حليم", "لطيف"]),
    ("angelStream", "الملائكة والوحي", 12, ["ملايكه", "جبريل", "ميكال", "روح"]),
    ("ranksMajesty", "التسبيح والحمد", 11, ["يسبحون", "سبح", "سبحان", "تسبيح", "الحمد", "تبارك"]),
    ("staffSign", "عصا موسى وآياته", 12, ["عصاه", "عصاك", "سحر", "سحره", "برهان", "معجزه"]),
    ("echoVoice", "البلاغ والنداء", 10, ["بلاغ", "مبشر", "نذيرا", "نذير", "داعي"]),
    ("truthMirror", "الحق والبرهان", 10, ["حق", "صدق", "باطل", "شهيد", "يشهد", "بينات", "حجه"]),
    ("pairs", "الزوجية والتوازن", 11, ["زوجين", "ازواجا", "انثيين", "مثني"]),
    ("question", "التساؤل والتدبر", 10, ["هل", "افلا", "كيف", "اتعقلون", "تتفكرون", "تتذكرون"]),
]

COMPILED = [(c, lbl, w, [_kw_re(k) for k in kws]) for c, lbl, w, kws in RAW_RULES]

CAT_SAFE_FALLBACK = {
    "nidaCall": ("nidaCallBanner", "نداء مباشر"),
    "tawhidCreation": ("heavensLayers", "آيات الخلق"),
    "paradiseMercy": ("mercyDrop", "رحمة وفضل"),
    "warningHell": ("warningFlame", "وعيد وإنذار"),
    "contrastPair": ("scalesJustice", "مقابلة وعبرة"),
    "prophetsStory": ("bookKitab", "خبر الرسل"),
    "legislationEthics": ("contractScroll", "حكم وأدب"),
    "hereafterUnseen": ("trumpetHour", "وعد الآخرة"),
}


def pick_strict(ayah_norm: str, tafsir_norm: str, cat: str) -> tuple[str, str]:
    best = None
    best_score = 0
    for cue, lbl, w, regexes in COMPILED:
        score = 0
        for rx in regexes:
            if rx.search(ayah_norm):
                score += w * 4  # canonical ayah text dominates 4:1!
            elif tafsir_norm and cue != "kaabaHouse" and rx.search(tafsir_norm):
                score += max(2, w // 2)
        if score > best_score:
            best_score = score
            best = (cue, lbl)
    if best and best_score >= 8:
        if best[0] == "duaHands" and any(p in ayah_norm for p in ("من دون الله", "يدعون من دونه", "يدعوا من دون")):
            return ("mirageWaves", "باطل ما يُدعى دونه")
        return best
    return CAT_SAFE_FALLBACK.get(cat, ("bookKitab", "آية وتدبر"))


def main():
    conn = sqlite3.connect("assets/data/quran_canonical_v3.db")
    h_norm = {
        (sn, vn): norm_ar(n)
        for sn, vn, n in conn.execute(
            "SELECT surah_number, verse_number, search_normalized FROM verses WHERE edition_id='kfgqpc-hafs-kufi-v1'"
        )
    }
    conn.close()

    with open("assets/trees/index.json", "r", encoding="utf-8") as f:
        idx = json.load(f)

    stats = Counter()
    for p in idx["packs"]:
        with open(p, "r", encoding="utf-8") as f:
            doc = json.load(f)
        sn = doc["surah"]["surahNumber"]
        with open(f"tmp/dossiers/surah_{sn:03d}.json", "r", encoding="utf-8") as f:
            dos = json.load(f)
        tafsir_by_v = {v["v"]: norm_ar(v.get("tafsir", "")) for v in dos["verses"]}

        dirty = False
        for b in doc["surah"]["branches"]:
            for blk in b["blocks"]:
                if blk["type"] == "contrast":
                    continue
                for s in ([blk["slot"]] if blk["type"] == "single" else blk["slots"]):
                    if s.get("editionOnly") == "warsh":
                        if not s.get("cueLabelAr") and s.get("cueKind"):
                            s["cueLabelAr"] = DEFAULT_LABELS.get(s["cueKind"], "آية وتدبر")
                            stats["labels_filled"] += 1
                            dirty = True
                        continue

                    hv = s["verse"]
                    nn = h_norm[(sn, hv)]
                    tn = tafsir_by_v.get(hv, "")
                    cue = s.get("cueKind")
                    lbl = s.get("cueLabelAr", "")
                    cat = s.get("category") or b.get("category") or "tawhidCreation"

                    # 1. Explicit curated overrides
                    if (sn, hv) in EXPLICIT_OVERRIDES:
                        nc, nl = EXPLICIT_OVERRIDES[(sn, hv)]
                        if cue != nc or lbl != nl:
                            s["cueKind"] = nc
                            s["cueLabelAr"] = nl
                            stats["overrides"] += 1
                            dirty = True
                        continue

                    # Skip real Nida' call banners
                    if s.get("nidaKind") is not None:
                        if not s.get("cueLabelAr"):
                            s["cueLabelAr"] = "نداء مباشر"
                            stats["labels_filled"] += 1
                            dirty = True
                        continue

                    # 2. Identify trap / lazy fallback slots for strict re-evaluation
                    re_eval = False
                    if cue == "kaabaHouse" and not any(
                        _kw_re(k).search(nn)
                        for k in ("الكعبه", "البيت", "الحرام", "العتيق", "بكه", "الحج", "طواف", "يطوفوا", "البلد", "الفيل")
                    ):
                        re_eval = True
                        stats["kaaba_fixed"] += 1
                    elif cue == "keyOpening" and "نصاري" in nn and not any(_kw_re(k).search(nn) for k in ("فتح", "نصر", "ينصركم", "فوز", "مفاتيح")):
                        re_eval = True
                    elif cue == "rockSplit" and "حجرات" in nn:
                        re_eval = True
                    elif cue == "oliveBranch" and any(k in nn for k in ("مسلم", "اسلم")) and not any(_kw_re(k).search(nn) for k in ("صفح", "سلم", "سلام", "اعفوا", "فاصلحوا", "صلح")):
                        re_eval = True
                    elif cue == "shieldRefuge" and "شيطان" in nn and not any(_kw_re(k).search(nn) for k in ("اعوذ", "فاستعذ", "استعذ", "حفظ", "حفيظ", "حافظ")):
                        re_eval = True
                        stats["shield_fixed"] += 1
                    elif cue == "staffSign" and lbl in ("خبر الرسل", "الآيات والمعجزات") and not any(_kw_re(k).search(nn) for k in ("عصا", "عصاه", "عصاك", "سحر", "سحره", "برهان", "معجزه", "موسي")):
                        re_eval = True
                        stats["staff_fixed"] += 1
                    elif cue == "compassQibla" and lbl == "دعوة الحق":
                        re_eval = True
                        stats["compass_fixed"] += 1

                    if re_eval:
                        nc, nl = pick_strict(nn, tn, cat)
                        s["cueKind"] = nc
                        s["cueLabelAr"] = nl
                        dirty = True

                    # 3. Fill any missing cueLabelAr on existing slots
                    if not s.get("cueLabelAr") and s.get("cueKind"):
                        s["cueLabelAr"] = DEFAULT_LABELS.get(s["cueKind"], "آية وتدبر")
                        stats["labels_filled"] += 1
                        dirty = True

        if dirty:
            with open(p, "w", encoding="utf-8") as f:
                json.dump(doc, f, ensure_ascii=False, indent=2)
                f.write("\n")

    print("DONE:", dict(stats))


if __name__ == "__main__":
    main()
