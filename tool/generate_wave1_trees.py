#!/usr/bin/env python3
"""
Generates modular Milestone 6 Wave 1 JSON tree packs (25 complete Surahs):
  - assets/trees/index.json
  - assets/trees/surah_001.json (Al-Fatiha)
  - assets/trees/surah_078.json (An-Naba — migrated verbatim)
  - assets/trees/surah_079.json (An-Nazi'at — migrated verbatim)
  - assets/trees/surah_093.json .. surah_114.json (22 short Surahs)

ZERO canonical Quran verses are stored here — only structural thematic branches,
verified Hafs/Warsh numbering (`editionOnly` for exact 1:N / N:1 splits), and
multi-color semantic motif identifiers from the 60-motif `AyahCueKind` registry.
"""
import json
import os

PROVENANCE = {
    "reviewStatus": "beta_source_grounded",
    "sources": [
        "KFGQPC Hafs Kufi v18 & Warsh Madani II v10 verse boundaries",
        "Draft thematic outline aligned with Al-Mukhtasar fi Tafsir al-Qur'an (pending qualified scholar review)",
    ],
}

def s(v, cue=None, label=None, wv=None, eo=None):
    slot = {"verse": v}
    if wv is not None:
        slot["warshVerse"] = wv
    if cue:
        slot["cueKind"] = cue
    if label:
        slot["cueLabelAr"] = label
    if eo:
        slot["editionOnly"] = eo
    return {"type": "single", "slot": slot}

def f(slots):
    return {"type": "fork", "slots": slots}

def sl(v, cue=None, label=None, wv=None, eo=None):
    slot = {"verse": v}
    if wv is not None:
        slot["warshVerse"] = wv
    if cue:
        slot["cueKind"] = cue
    if label:
        slot["cueLabelAr"] = label
    if eo:
        slot["editionOnly"] = eo
    return slot

def br(bid, title, hint, color, hcue, hrange, wrange, blocks, trans=None):
    obj = {
        "branchId": bid,
        "titleAr": title,
        "hintAr": hint,
        "colorKey": color,
        "headerCue": hcue,
        "hafsRange": list(hrange),
        "warshRange": list(wrange),
        "blocks": blocks,
    }
    if trans:
        obj["transitionFromPrevAr"] = trans
    return obj

WAVE1_SPECS = [
    # 1. Al-Fatiha (H=7, W=7 — exact divergence: Hafs 1=Basmalah, Warsh 7=Ghayril maghdubi)
    {
        "surahNumber": 1, "nameAr": "سورة الفاتحة", "subtitleAr": "أم الكتاب • ٧ آيات",
        "centralThemeAr": "تمجيد الله وتوحيده في العبادة والدعاء بالهداية",
        "hafsCount": 7, "warshCount": 7,
        "branches": [
            br("fatiha-1", "الثناء والتمجيد", "افتتاح بالحمد والرحمة وملك يوم الدين", "deepGold", "bookKitab", (1, 4), (1, 3), [
                s(1, "bookKitab", "البسملة", eo="hafs"),
                s(2, "crownHonor", "الحمد لله", wv=1),
                f([sl(3, "handsCharity", "الرحمن", wv=2), sl(4, "scalesJustice", "يوم الدين", wv=3)]),
            ]),
            br("fatiha-2", "عهد العبادة والاستعانة", "محور السورة الفاصل بين العبد وربه", "emeraldEarth", "prayerMat", (5, 5), (4, 4), [
                s(5, "prayerMat", "إياك نعبد", wv=4),
            ], "من الثناء إلى العهد"),
            br("fatiha-3", "دعاء الصراط المستقيم", "طلب الهداية والثبات على طريق المنعم عليهم", "sageGarden", "pathStraight", (6, 7), (5, 7), [
                s(6, "pathStraight", "الصراط المستقيم", wv=5),
                s(7, "emphasisCheck", "أنعمت عليهم", wv=6),
                s(7, "shieldRefuge", "غير المغضوب", wv=7, eo="warsh"),
            ], "أعظم مطلوب في الدعاء"),
        ],
    },
    # 93. Ad-Duha (11 / 11)
    {
        "surahNumber": 93, "nameAr": "سورة الضحى", "subtitleAr": "مكية • ١١ آية",
        "centralThemeAr": "تثبيت القلب بأن رعاية الله لا تنقطع",
        "hafsCount": 11, "warshCount": 11,
        "branches": [
            br("duha-1", "القسم بالضحى والليل", "تعاقب النور والسكون بشارة بالفرج", "amberOchre", "dawnLight", (1, 5), (1, 5), [
                f([sl(1, "dawnLight", "والضحى"), sl(2, "nightMoon", "والليل")]),
                s(3, "heartPulse", "ما ودّعك"),
                f([sl(4, "starNight", "الآخرة"), sl(5, "handsCharity", "فترضى")]),
            ]),
            br("duha-2", "تذكير النعم والوصية", "ثلاث نعم يقابلها ثلاث وصايا عملية", "emeraldEarth", "handsCharity", (6, 11), (6, 11), [
                f([sl(6, "shieldRefuge", "يتيمًا"), sl(7, "pathStraight", "ضالًا"), sl(8, "seedGrowth", "عائلًا")]),
                f([sl(9, "heartPulse", "اليتيم"), sl(10, "handsCharity", "السائل")]),
                s(11, "echoVoice", "فحدّث"),
            ], "شكر النعمة بالعمل"),
        ],
    },
    # 94. Ash-Sharh (8 / 8)
    {
        "surahNumber": 94, "nameAr": "سورة الشرح", "subtitleAr": "مكية • ٨ آيات",
        "centralThemeAr": "انشراح الصدر وبشارة اليسر بعد العسر",
        "hafsCount": 8, "warshCount": 8,
        "branches": [
            br("sharh-1", "منن الله على نبيه", "انشراح الصدر وحط الوزر ورفع الذكر", "slateTeal", "heartPulse", (1, 4), (1, 4), [
                f([sl(1, "heartPulse", "نشرح صدرك"), sl(2, "emphasisCheck", "وزرك")]),
                f([sl(3, "shieldRefuge", "ظهرك"), sl(4, "crownHonor", "ذكرك")]),
            ]),
            br("sharh-2", "قاعدة اليسر والعبادة", "تكرار البشارة باليسر ثم الإقبال على الرب", "sageGarden", "dawnLight", (5, 8), (5, 8), [
                f([sl(5, "dawnLight", "يسرًا"), sl(6, "emphasisCheck", "يسرًا")]),
                f([sl(7, "prayerMat", "فانصب"), sl(8, "compassQibla", "فارغب")]),
            ], "من المنّة إلى الطمأنينة"),
        ],
    },
    # 95. At-Tin (8 / 8)
    {
        "surahNumber": 95, "nameAr": "سورة التين", "subtitleAr": "مكية • ٨ آيات",
        "centralThemeAr": "تكريم خلق الإنسان وجزاء الإيمان والعمل الصالح",
        "hafsCount": 8, "warshCount": 8,
        "branches": [
            br("tin-1", "القسم بالبقاع المباركة", "التين والزيتون وطور سينين والبلد الأمين", "sageGarden", "oliveFig", (1, 3), (1, 3), [
                f([sl(1, "oliveFig", "التين والزيتون"), sl(2, "mountains", "طور سينين"), sl(3, "kaabaHouse", "البلد الأمين")]),
            ]),
            br("tin-2", "أحسن تقويم والمصير", "التقويم ثم الاستثناء بالإيمان والعمل الصالح", "deepGold", "scalesJustice", (4, 8), (4, 8), [
                s(4, "crownHonor", "أحسن تقويم"),
                f([sl(5, "warningFlame", "أسفل سافلين"), sl(6, "gateParadise", "أجر غير ممنون")]),
                f([sl(7, "question", "يكذّبك"), sl(8, "scalesJustice", "أحكم الحاكمين")]),
            ], "بيان المقسم عليه"),
        ],
    },
    # 96. Al-'Alaq (H=19, W=20 — Warsh splits H 15 into W 15 + W 16!)
    {
        "surahNumber": 96, "nameAr": "سورة العلق", "subtitleAr": "أول ما نزل • حفص ١٩ / ورش ٢٠",
        "centralThemeAr": "العلم والقلم في مقابل الطغيان والاستغناء",
        "hafsCount": 19, "warshCount": 20,
        "branches": [
            br("alaq-1", "أمر القراءة والعلم", "أول الوحي: اقرأ بالقلم الذي علّم الإنسان", "deepGold", "penScroll", (1, 5), (1, 5), [
                f([sl(1, "bookKitab", "اقرأ"), sl(2, "seedGrowth", "من علق")]),
                s(3, "crownHonor", "الأكرم"),
                f([sl(4, "penScroll", "بالقلم"), sl(5, "lanternLight", "ما لم يعلم")]),
            ]),
            br("alaq-2", "طغيان الإنسان وإنكار الرؤية", "خطر الاستغناء ونَهْي العبد المصلّي", "terracotta", "warningFlame", (6, 14), (6, 14), [
                f([sl(6, "warningFlame", "ليطغى"), sl(7, "crownKingdom", "استغنى"), sl(8, "compassQibla", "الرجعى")]),
                f([sl(9, "question", "ينهى"), sl(10, "prayerMat", "إذا صلّى")]),
                f([sl(11, "pathStraight", "على الهدى"), sl(12, "handsCharity", "بالتقوى")]),
                f([sl(13, "question", "كذّب"), sl(14, "lanternLight", "الله يرى")]),
            ], "التحذير من الطغيان"),
            br("alaq-3", "الوعيد وختام السجود", "فرق العد: حفص ١٥ يقابله ورش ١٥–١٦", "indigo", "prayerMat", (15, 19), (15, 20), [
                s(15, "warningFlame", "لئن لم ينته"),
                s(16, "warningFlame", "لنسفعًا", eo="warsh"),
                f([sl(16, "warningFlame", "ناصية", wv=17), sl(17, "echoVoice", "ناديه", wv=18), sl(18, "ranksMajesty", "الزبانية", wv=19)]),
                s(19, "prayerMat", "واسجد واقترب", wv=20),
            ], "القرب بالسجود"),
        ],
    },
    # 97. Al-Qadr (5 / 5)
    {
        "surahNumber": 97, "nameAr": "سورة القدر", "subtitleAr": "مكية • ٥ آيات",
        "centralThemeAr": "فضل ليلة القدر ونزول القرآن والملائكة بالسلام",
        "hafsCount": 5, "warshCount": 5,
        "branches": [
            br("qadr-1", "شرف الليلة المباركة", "نزول القرآن ليلة خير من ألف شهر", "indigo", "crescentMonth", (1, 3), (1, 3), [
                f([sl(1, "bookKitab", "ليلة القدر"), sl(2, "question", "ما ليلة القدر")]),
                s(3, "starNight", "خير من ألف شهر"),
            ]),
            br("qadr-2", "نزول الملائكة والسلام", "سكينة وأمان حتى مطلع الفجر", "emeraldEarth", "dawnLight", (4, 5), (4, 5), [
                s(4, "angelStream", "تنزل الملائكة"),
                s(5, "dawnLight", "مطلع الفجر"),
            ], "بركة الليلة"),
        ],
    },
    # 98. Al-Bayyinah (8 / 8)
    {
        "surahNumber": 98, "nameAr": "سورة البينة", "subtitleAr": "مدنية • ٨ آيات",
        "centralThemeAr": "مجيء الرسول والكتاب الفاصل وجزاء الفريقين",
        "hafsCount": 8, "warshCount": 8,
        "branches": [
            br("bayyinah-1", "البينة وحقيقة الدين", "رسول يتلو صحفًا مطهّرة وإخلاص العبادة", "slateTeal", "bookKitab", (1, 5), (1, 5), [
                f([sl(1, "bookKitab", "البينة"), sl(2, "penScroll", "صحفًا مطهرة"), sl(3, "scalesJustice", "كتب قيّمة")]),
                f([sl(4, "question", "تفرقوا"), sl(5, "prayerMat", "مخلصين")]),
            ]),
            br("bayyinah-2", "شرّ البرية وخير البرية", "مقابلة حاسمة بين المصيرين", "sageGarden", "gateParadise", (6, 8), (6, 8), [
                s(6, "warningFlame", "شر البرية"),
                f([sl(7, "emphasisCheck", "خير البرية"), sl(8, "gateParadise", "جنات عدن")]),
            ], "الجزاء العادل"),
        ],
    },
    # 99. Az-Zalzalah (H=8, W=9 — Warsh splits H 6 into W 6 + W 7!)
    {
        "surahNumber": 99, "nameAr": "سورة الزلزلة", "subtitleAr": "مدنية • حفص ٨ / ورش ٩",
        "centralThemeAr": "زلزلة الأرض وإظهار كل ذرة خير أو شر",
        "hafsCount": 8, "warshCount": 9,
        "branches": [
            br("zalzalah-1", "زلزلة الأرض وأخبارها", "تشهد الأرض بما عُمل عليها يوم البعث", "earthMountain", "rockSplit", (1, 5), (1, 5), [
                f([sl(1, "rockSplit", "زلزلت"), sl(2, "earthPath", "أثقالها"), sl(3, "question", "ما لها")]),
                f([sl(4, "echoVoice", "أخبارها"), sl(5, "angelStream", "أوحى لها")]),
            ]) if False else br("zalzalah-1", "زلزلة الأرض وأخبارها", "تشهد الأرض بما عُمل عليها يوم البعث", "amberOchre", "rockSplit", (1, 5), (1, 5), [
                f([sl(1, "rockSplit", "زلزلت"), sl(2, "earthPath", "أثقالها"), sl(3, "question", "ما لها")]),
                f([sl(4, "echoVoice", "أخبارها"), sl(5, "angelStream", "أوحى لها")]),
            ]),
            br("zalzalah-2", "الحساب بمثقال الذرة", "فرق العد: حفص ٦ يقابله ورش ٦–٧", "deepGold", "scalesJustice", (6, 8), (6, 9), [
                s(6, "ranksMajesty", "أشتاتًا"),
                s(7, "scalesJustice", "ليروا أعمالهم", eo="warsh"),
                f([sl(7, "emphasisCheck", "ذرة خيرًا", wv=8), sl(8, "warningFlame", "ذرة شرًا", wv=9)]),
            ], "دقة الميزان"),
        ],
    },
    # 100. Al-'Adiyat (11 / 11)
    {
        "surahNumber": 100, "nameAr": "سورة العاديات", "subtitleAr": "مكية • ١١ آية",
        "centralThemeAr": "كفران الإنسان لنعم ربه وكشف السرائر يوم القيامة",
        "hafsCount": 11, "warshCount": 11,
        "branches": [
            br("adiyat-1", "القسم بالعاديات", "مشهد الخيل المسرعة ضبحًا وقدحًا وصبحًا", "amberOchre", "stormWind", (1, 5), (1, 5), [
                f([sl(1, "stormWind", "ضبحًا"), sl(2, "warningFlame", "قدحًا"), sl(3, "dawnLight", "صبحًا")]),
                f([sl(4, "camelDesert", "نقعًا"), sl(5, "ranksMajesty", "جمعًا")]),
            ]),
            br("adiyat-2", "كنود الإنسان وكشف الصدور", "التنبيه على الجحود وعلم الله بالسرائر", "terracotta", "heartPulse", (6, 11), (6, 11), [
                f([sl(6, "heartPulse", "لكنود"), sl(7, "emphasisCheck", "لشهيد"), sl(8, "crownKingdom", "لحب الخير")]),
                f([sl(9, "rockSplit", "القبور"), sl(10, "lanternLight", "في الصدور"), sl(11, "scalesJustice", "لخبير")]),
            ], "بيان المقسم عليه"),
        ],
    },
    # 101. Al-Qari'ah (H=11, W=10 — Hafs splits W 1 into H 1 + H 2!)
    {
        "surahNumber": 101, "nameAr": "سورة القارعة", "subtitleAr": "مكية • حفص ١١ / ورش ١٠",
        "centralThemeAr": "هول الساعة وموازين الأعمال بين الرضى والهاوية",
        "hafsCount": 11, "warshCount": 10,
        "branches": [
            br("qariah-1", "نداء القارعة وهولها", "فرق العد: حفص ١–٢ يقابله ورش ١", "indigo", "trumpetHour", (1, 5), (1, 4), [
                s(1, "trumpetHour", "القارعة"),
                s(2, "question", "ما القارعة", eo="hafs"),
                s(3, "question", "وما أدراك", wv=2),
                f([sl(4, "birdFlock", "كالفراش", wv=3), sl(5, "mountains", "كالعهن", wv=4)]),
            ]),
            br("qariah-2", "الموازين والمصيرين", "من ثقلت موازينه ومن خفت موازينه", "terracotta", "scalesJustice", (6, 11), (5, 10), [
                f([sl(6, "scalesJustice", "ثقلت", wv=5), sl(7, "gateParadise", "عيشة راضية", wv=6)]),
                f([sl(8, "scalesJustice", "خفت", wv=7), sl(9, "warningFlame", "هاوية", wv=8)]),
                f([sl(10, "question", "ما هيه", wv=9), sl(11, "warningFlame", "نار حامية", wv=10)]),
            ], "انقسام الموازين"),
        ],
    },
    # 102. At-Takathur (8 / 8)
    {
        "surahNumber": 102, "nameAr": "سورة التكاثر", "subtitleAr": "مكية • ٨ آيات",
        "centralThemeAr": "خطر الانشغال بالدنيا والسؤال عن النعيم",
        "hafsCount": 8, "warshCount": 8,
        "branches": [
            br("takathur-1", "الانشغال بالتكاثر", "الهوى بالدنيا حتى زيارة المقابر ثم التأكيد", "amberOchre", "hourglassTime", (1, 5), (1, 5), [
                f([sl(1, "hourglassTime", "التكاثر"), sl(2, "earthPath", "المقابر")]),
                f([sl(3, "emphasisCheck", "ستعلمون"), sl(4, "emphasisCheck", "ثم كلا")]),
                s(5, "lanternLight", "علم اليقين"),
            ]),
            br("takathur-2", "رؤية الجحيم وسؤال النعيم", "يوم تُسأل النفوس عن كل نعيم", "terracotta", "warningFlame", (6, 8), (6, 8), [
                f([sl(6, "warningFlame", "الجحيم"), sl(7, "lanternLight", "عين اليقين")]),
                s(8, "scalesJustice", "عن النعيم"),
            ], "السؤال الحاسم"),
        ],
    },
    # 103. Al-'Asr (3 / 3)
    {
        "surahNumber": 103, "nameAr": "سورة العصر", "subtitleAr": "مكية • ٣ آيات",
        "centralThemeAr": "منهج النجاة الأربعي: الإيمان والعمل والحق والصبر",
        "hafsCount": 3, "warshCount": 3,
        "branches": [
            br("asr-1", "الزمان وحال الإنسان", "أصول النجاة في أربع صفات جامعة", "deepGold", "hourglassTime", (1, 3), (1, 3), [
                s(1, "hourglassTime", "والعصر"),
                s(2, "warningFlame", "في خسر"),
                s(3, "ropeHold", "إلا الذين آمنوا"),
            ]),
        ],
    },
    # 104. Al-Humazah (9 / 9)
    {
        "surahNumber": 104, "nameAr": "سورة الهمزة", "subtitleAr": "مكية • ٩ آيات",
        "centralThemeAr": "وعيد الطعن بالناس والاغترار بالمال",
        "hafsCount": 9, "warshCount": 9,
        "branches": [
            br("humazah-1", "صفات الهماز اللمّاز", "العيب بالناس وجمع المال ظنًا بالخلود", "amberOchre", "crownKingdom", (1, 4), (1, 4), [
                f([sl(1, "echoVoice", "همزة لمزة"), sl(2, "crownKingdom", "جمع مالًا"), sl(3, "clockHour", "أخلده")]),
                s(4, "warningFlame", "الحطمة"),
            ]),
            br("humazah-2", "وصف الحطمة", "نار الله الموقدة المطبقة على المذنبين", "terracotta", "warningFlame", (5, 9), (5, 9), [
                f([sl(5, "question", "ما الحطمة"), sl(6, "warningFlame", "نار الله")]),
                f([sl(7, "heartPulse", "الأفئدة"), sl(8, "skyGates", "مؤصدة"), sl(9, "ranksMajesty", "عمد ممددة")]),
            ], "عاقبة الطغيان"),
        ],
    },
    # 105. Al-Fil (5 / 5)
    {
        "surahNumber": 105, "nameAr": "سورة الفيل", "subtitleAr": "مكية • ٥ آيات",
        "centralThemeAr": "حفظ الله لبيته الحرام وهزيمة كيد المعتدين",
        "hafsCount": 5, "warshCount": 5,
        "branches": [
            br("fil-1", "كيد أصحاب الفيل", "إبطال الكيد بإرسال الطير الأبابيل", "slateTeal", "kaabaHouse", (1, 5), (1, 5), [
                f([sl(1, "kaabaHouse", "أصحاب الفيل"), sl(2, "shieldRefuge", "كيدهم")]),
                f([sl(3, "birdFlock", "طيرًا أبابيل"), sl(4, "stonePebble", "سجيل")]),
                s(5, "grainSprout", "كعصف مأكول"),
            ]),
        ],
    },
    # 106. Quraysh (H=4, W=5 — Warsh splits H 4 into W 4 + W 5!)
    {
        "surahNumber": 106, "nameAr": "سورة قريش", "subtitleAr": "مكية • حفص ٤ / ورش ٥",
        "centralThemeAr": "نعمة الأمن والرزق تستوجب عبادة رب البيت",
        "hafsCount": 4, "warshCount": 5,
        "branches": [
            br("quraysh-1", "نعمة الإيلاف والعبادة", "فرق العد: حفص ٤ يقابله ورش ٤–٥", "emeraldEarth", "kaabaHouse", (1, 4), (1, 5), [
                f([sl(1, "camelDesert", "قريش"), sl(2, "compassQibla", "الشتاء والصيف")]),
                s(3, "kaabaHouse", "رب هذا البيت"),
                s(4, "grainSprout", "من جوع"),
                s(5, "shieldRefuge", "من خوف", eo="warsh"),
            ]),
        ],
    },
    # 107. Al-Ma'un (H=7, W=6 — Hafs splits W 6 into H 6 + H 7!)
    {
        "surahNumber": 107, "nameAr": "سورة الماعون", "subtitleAr": "مكية • حفص ٧ / ورش ٦",
        "centralThemeAr": "الصلة الوثيقة بين الإيمان والرحمة والصدق في العبادة",
        "hafsCount": 7, "warshCount": 6,
        "branches": [
            br("maun-1", "علامات التكذيب بالدين", "قهر اليتيم وترك إطعام المسكين", "terracotta", "handsCharity", (1, 3), (1, 3), [
                s(1, "question", "يكذب بالدين"),
                f([sl(2, "heartPulse", "اليتيم"), sl(3, "handsCharity", "المسكين")]),
            ]),
            br("maun-2", "السهو والرياء في العبادة", "فرق العد: حفص ٦–٧ يقابله ورش ٦", "amberOchre", "prayerMat", (4, 7), (4, 6), [
                f([sl(4, "warningFlame", "للمصلين"), sl(5, "prayerMat", "ساهون")]),
                s(6, "lanternLight", "يراؤون"),
                s(7, "cupPure", "الماعون", eo="hafs"),
            ], "من القسوة إلى الرياء"),
        ],
    },
    # 108. Al-Kawthar (3 / 3)
    {
        "surahNumber": 108, "nameAr": "سورة الكوثر", "subtitleAr": "مكية • ٣ آيات",
        "centralThemeAr": "العطاء الرباني الواسع وشكره بالصلاة والنحر",
        "hafsCount": 3, "warshCount": 3,
        "branches": [
            br("kawthar-1", "الكوثر والشكر واليقين", "الخير الكثير وبشارة بقاء الذكر", "emeraldEarth", "waterSpring", (1, 3), (1, 3), [
                s(1, "waterSpring", "الكوثر"),
                s(2, "prayerMat", "فصلّ لربك"),
                s(3, "emphasisCheck", "الأبتر"),
            ]),
        ],
    },
    # 109. Al-Kafirun (6 / 6)
    {
        "surahNumber": 109, "nameAr": "سورة الكافرون", "subtitleAr": "مكية • ٦ آيات",
        "centralThemeAr": "المفاصلة الصريحة في التوحيد وإخلاص العبادة",
        "hafsCount": 6, "warshCount": 6,
        "branches": [
            br("kafirun-1", "براءة التوحيد", "لا مساومة في أصل العبادة لله وحده", "slateTeal", "keyOpening", (1, 6), (1, 6), [
                s(1, "echoVoice", "يا أيها الكافرون"),
                f([sl(2, "shieldRefuge", "لا أعبد"), sl(3, "prayerMat", "ولا أنتم")]),
                f([sl(4, "shieldRefuge", "ما عبدتم"), sl(5, "prayerMat", "ما أعبد")]),
                s(6, "emphasisCheck", "لكم دينكم"),
            ]),
        ],
    },
    # 110. An-Nasr (3 / 3)
    {
        "surahNumber": 110, "nameAr": "سورة النصر", "subtitleAr": "مدنية • ٣ آيات",
        "centralThemeAr": "تمام النصر والفتح ويقابله التسبيح والاستغفار",
        "hafsCount": 3, "warshCount": 3,
        "branches": [
            br("nasr-1", "الفتح والتسبيح", "نهاية الرسالة بالتواضع والحمد والاستغفار", "sageGarden", "mosqueDome", (1, 3), (1, 3), [
                s(1, "crownHonor", "نصر الله"),
                s(2, "mosqueDome", "أفواجًا"),
                s(3, "handsCharity", "فسبّح واستغفره"),
            ]),
        ],
    },
    # 111. Al-Masad (5 / 5)
    {
        "surahNumber": 111, "nameAr": "سورة المسد", "subtitleAr": "مكية • ٥ آيات",
        "centralThemeAr": "بطلان المال والعصبية أمام عدل الله",
        "hafsCount": 5, "warshCount": 5,
        "branches": [
            br("masad-1", "خسارة الطغيان", "المال والجاه لا يغنيان عن صاحبهما شيئًا", "terracotta", "warningFlame", (1, 5), (1, 5), [
                f([sl(1, "warningFlame", "تبّت"), sl(2, "crownKingdom", "ما أغنى ماله")]),
                s(3, "warningFlame", "ذات لهب"),
                f([sl(4, "ropeHold", "حمالة الحطب"), sl(5, "ropeHold", "مسد")]),
            ]),
        ],
    },
    # 112. Al-Ikhlas (4 / 4)
    {
        "surahNumber": 112, "nameAr": "سورة الإخلاص", "subtitleAr": "تعدل ثلث القرآن • ٤ آيات",
        "centralThemeAr": "خلاصة التوحيد الخالص وتنزيه الله عن الشريك والمثيل",
        "hafsCount": 4, "warshCount": 4,
        "branches": [
            br("ikhlas-1", "أصول التوحيد الأربعة", "الأحدية والصمدية ونفي الولد والمثيل", "deepGold", "sunLamp", (1, 4), (1, 4), [
                f([sl(1, "sunLamp", "الله أحد"), sl(2, "mountains", "الصمد")]),
                f([sl(3, "shieldRefuge", "لم يلد"), sl(4, "emphasisCheck", "كفوًا أحد")]),
            ]),
        ],
    },
    # 113. Al-Falaq (5 / 5)
    {
        "surahNumber": 113, "nameAr": "سورة الفلق", "subtitleAr": "المعوذتان • ٥ آيات",
        "centralThemeAr": "الاعتصام برب الصبح من كل شر ظاهر وخفي",
        "hafsCount": 5, "warshCount": 5,
        "branches": [
            br("falaq-1", "الاستعاذة برب الفلق", "أربع استعاذات متدرجة بالله من كل شر", "emeraldEarth", "shieldRefuge", (1, 5), (1, 5), [
                s(1, "dawnLight", "رب الفلق"),
                f([sl(2, "shieldRefuge", "ما خلق"), sl(3, "eclipseShadow", "غاسق")]),
                f([sl(4, "ropeHold", "النفاثات"), sl(5, "warningFlame", "حاسد")]),
            ]),
        ],
    },
    # 114. An-Nas (6 / 6)
    {
        "surahNumber": 114, "nameAr": "سورة الناس", "subtitleAr": "خاتمة المصحف • ٦ آيات",
        "centralThemeAr": "الاعتصام برب الناس وملكهم وإلههم من شر الوسواس",
        "hafsCount": 6, "warshCount": 6,
        "branches": [
            br("nas-1", "صفات الربوبية والحفظ", "رب الناس، ملك الناس، إله الناس", "slateTeal", "shieldRefuge", (1, 3), (1, 3), [
                f([sl(1, "shieldRefuge", "رب الناس"), sl(2, "crownKingdom", "ملك الناس"), sl(3, "heartPulse", "إله الناس")]),
            ]),
            br("nas-2", "النجاة من الوسواس", "شر الوسواس الخناس من الجنة والناس", "indigo", "heartPulse", (4, 6), (4, 6), [
                s(4, "echoVoice", "الوسواس الخناس"),
                f([sl(5, "heartPulse", "في صدور الناس"), sl(6, "pairs", "الجنة والناس")]),
            ], "المستعاذ منه"),
        ],
    },
]

def main():
    os.makedirs("assets/trees", exist_ok=True)
    # Migrate Surahs 78 & 79 verbatim from existing verified surah_trees.json
    with open("assets/trees/surah_trees.json", "r", encoding="utf-8") as f:
        legacy = json.load(f)
    by_num = {s["surahNumber"]: s for s in legacy["surahs"]}
    for spec in WAVE1_SPECS:
        by_num[spec["surahNumber"]] = spec

    ordered_nums = sorted(by_num.keys())
    packs = []
    for num in ordered_nums:
        filename = f"assets/trees/surah_{num:03d}.json"
        payload = {
            "schemaVersion": 1,
            **PROVENANCE,
            "surah": by_num[num],
        }
        with open(filename, "w", encoding="utf-8") as out:
            json.dump(payload, out, ensure_ascii=False, indent=2)
            out.write("\n")
        packs.append(filename)

    index = {
        "schemaVersion": 1,
        "wave": "wave-1 (25 complete Surahs: 1, 78-79, 93-114)",
        "packs": packs,
    }
    with open("assets/trees/index.json", "w", encoding="utf-8") as out:
        json.dump(index, out, ensure_ascii=False, indent=2)
        out.write("\n")

    print(f"Generated {len(packs)} modular Surah tree packs + assets/trees/index.json.")

if __name__ == "__main__":
    main()
