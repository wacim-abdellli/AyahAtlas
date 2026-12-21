#!/usr/bin/env python3
"""
Wave 2 expansion: adds Surahs 80 ('Abasa) through 92 (Al-Layl) to the existing
25 Wave 1 modular JSON tree packs, completing 100% of Juz 'Amma + Al-Fatiha = 38 Surahs!
Handles Surah 89 (Al-Fajr) exact Hafs 30 <-> Warsh 32 splits mathematically.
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

def f(slots):
    return {"type": "fork", "slots": slots}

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

WAVE2_SPECS = [
    # 80. 'Abasa (42 / 42)
    {
        "surahNumber": 80, "nameAr": "سورة عبس", "subtitleAr": "مكية • ٤٢ آية",
        "centralThemeAr": "كرامة طالب الحق ودلائل النعمة والبعث",
        "hafsCount": 42, "warshCount": 42,
        "branches": [
            br("abasa-1", "عتاب لطيف وكرامة طالب الحق", "قيمة طالب الهدى وتذكرة القرآن الكريم", "slateTeal", "bookKitab", (1, 16), (1, 16), [
                f([sl(1, "heartPulse", "عبس"), sl(2, "question", "الأعمى")]),
                f([sl(3, "lanternLight", "يزكى"), sl(4, "echoVoice", "الذكرى")]),
                f([sl(5), sl(6), sl(7)]),
                f([sl(8, "compassQibla", "يسعى"), sl(9), sl(10)]),
                f([sl(11, "bookKitab", "تذكرة"), sl(12)]),
                f([sl(13, "penScroll", "صحف مكرمة"), sl(14), sl(15, "angelStream", "سفرة"), sl(16)]),
            ]),
            br("abasa-2", "أصل الإنسان ونعمة الطعام", "التذكير بقدرة الخلق ثم إنزال الماء وإنبات الأرض", "amberOchre", "rainCloud", (17, 32), (17, 32), [
                f([sl(17, "question", "أكفره"), sl(18), sl(19, "seedGrowth", "نطفة")]),
                f([sl(20, "earthPath", "السبيل"), sl(21), sl(22)]),
                f([sl(23), sl(24, "grainSprout", "طعامه")]),
                f([sl(25, "rainCloud", "صببنا الماء"), sl(26, "rockSplit", "شققنا الأرض")]),
                f([sl(27, "grainSprout", "حبًا"), sl(28), sl(29, "oliveFig", "زيتونًا ونخلًا")]),
                f([sl(30, "gardenTree", "حدائق غلبًا"), sl(31), sl(32, "waterPasture", "متاعًا")]),
            ], "من الهداية إلى دلائل الخلق"),
            br("abasa-3", "الصاخة ومصير الوجوه", "هول يوم الفرار ثم وجوه مسفرة ووجوه غبرة", "indigo", "trumpetHour", (33, 42), (33, 42), [
                f([sl(33, "trumpetHour", "الصاخة"), sl(34, "pairs", "يفر المرء"), sl(35), sl(36)]),
                s(37, "heartPulse", "شأن يغنيه"),
                f([sl(38, "dawnLight", "مسفرة"), sl(39)]),
                f([sl(40, "eclipseShadow", "غبرة"), sl(41), sl(42, "warningFlame", "الكفرة")]),
            ], "مشاهد يوم الحساب"),
        ],
    },
    # 81. At-Takwir (29 / 29)
    {
        "surahNumber": 81, "nameAr": "سورة التكوير", "subtitleAr": "مكية • ٢٩ آية",
        "centralThemeAr": "أهوال تبدّل الكون وحقيقة الوحي والرسالة",
        "hafsCount": 29, "warshCount": 29,
        "branches": [
            br("takwir-1", "تبدّل الكون يوم القيامة", "اثنا عشر مشهدًا كونيًا تنتهي بعلم كل نفس عملها", "indigo", "eclipseShadow", (1, 14), (1, 14), [
                f([sl(1, "eclipseShadow", "الشمس كوّرت"), sl(2, "starNight", "النجوم انكدرت"), sl(3, "mountains", "الجبال سُيّرت")]),
                f([sl(4, "camelDesert", "العشار"), sl(5), sl(6, "seaWaves", "البحار سُجّرت")]),
                f([sl(7, "pairs", "النفوس زُوّجت"), sl(8), sl(9)]),
                f([sl(10, "penScroll", "الصحف نُشرت"), sl(11, "skyGates", "السماء كُشطت")]),
                f([sl(12, "warningFlame", "الجحيم"), sl(13, "gateParadise", "الجنة"), sl(14, "scalesJustice", "علمت نفس")]),
            ]),
            br("takwir-2", "صدق الوحي وعظمة جبريل", "قسم بالخُنّس والصبح على صدق القرآن والمبلّغ", "deepGold", "angelStream", (15, 29), (15, 29), [
                f([sl(15, "starNight", "بالخنس"), sl(16), sl(17, "nightMoon", "والليل"), sl(18, "dawnLight", "والصبح")]),
                f([sl(19, "angelStream", "رسول كريم"), sl(20), sl(21), sl(22)]),
                f([sl(23, "horizon" if False else "dawnLight", "الأفق المبين"), sl(24), sl(25)]),
                f([sl(26, "question", "فأين تذهبون"), sl(27, "bookKitab", "ذكر للعالمين")]),
                f([sl(28, "pathStraight", "يستقيم"), sl(29, "crownHonor", "رب العالمين")]),
            ], "تأكيد صدق الرسالة"),
        ],
    },
    # 82. Al-Infitar (19 / 19)
    {
        "surahNumber": 82, "nameAr": "سورة الانفطار", "subtitleAr": "مكية • ١٩ آية",
        "centralThemeAr": "انفطار السماء وكرامة الحفظة وجزاء الأبرار والفجار",
        "hafsCount": 19, "warshCount": 19,
        "branches": [
            br("infitar-1", "انفطار الكون وعتاب الغرور", "عتاب الإنسان المغتر بربّه الكريم", "slateTeal", "skyGates", (1, 8), (1, 8), [
                f([sl(1, "skyGates", "انفطرت"), sl(2, "starNight", "انتثرت"), sl(3, "seaWaves", "فُجّرت"), sl(4, "rockSplit", "بُعثرت")]),
                s(5, "scalesJustice", "ما قدّمت وأخّرت"),
                f([sl(6, "question", "ما غرّك"), sl(7), sl(8)]),
            ]),
            br("infitar-2", "الكرام الكاتبون والمصيران", "رقابة الملائكة وتقابل الأبرار والفجار", "emeraldEarth", "penScroll", (9, 19), (9, 19), [
                f([sl(9), sl(10, "angelStream", "حافظين"), sl(11, "penScroll", "كرامًا كاتبين"), sl(12)]),
                f([sl(13, "gateParadise", "الأبرار"), sl(14, "warningFlame", "الفجار")]),
                f([sl(15), sl(16)]),
                f([sl(17, "question", "يوم الدين"), sl(18), sl(19, "crownKingdom", "الأمر لله")]),
            ], "الرقابة ثم الجزاء"),
        ],
    },
    # 83. Al-Mutaffifin (36 / 36)
    {
        "surahNumber": 83, "nameAr": "سورة المطففين", "subtitleAr": "مكية • ٣٦ آية",
        "centralThemeAr": "العدل في الميزان وتباين سِجّين وعِلّيين",
        "hafsCount": 36, "warshCount": 36,
        "branches": [
            br("mutaffifin-1", "وعيد المطففين", "تحذير من بخس الكيل والميزان", "terracotta", "scalesJustice", (1, 6), (1, 6), [
                f([sl(1, "scalesJustice", "للمطففين"), sl(2), sl(3)]),
                f([sl(4, "question", "مبعوثون"), sl(5), sl(6, "ranksMajesty", "رب العالمين")]),
            ]),
            br("mutaffifin-2", "كتاب الفجار (سِجّين)", "الحجاب عن الرب والعذاب للمكذبين", "amberOchre", "penScroll", (7, 17), (7, 17), [
                f([sl(7, "penScroll", "سجّين"), sl(8), sl(9, "bookKitab", "مرقوم")]),
                f([sl(10, "warningFlame", "ويل"), sl(11), sl(12)]),
                f([sl(13), sl(14, "heartPulse", "ران على قلوبهم")]),
                f([sl(15), sl(16, "warningFlame", "الجحيم"), sl(17)]),
            ], "عاقبة التكذيب"),
            br("mutaffifin-3", "كتاب الأبرار (عِلّيين) والمقابلة", "المقربون والرحيق المختوم وانقلاب السخرية", "sageGarden", "gateParadise", (18, 36), (18, 36), [
                f([sl(18, "crownHonor", "عليين"), sl(19), sl(20), sl(21, "angelStream", "المقربون")]),
                f([sl(22, "gateParadise", "نعيم"), sl(23), sl(24, "dawnLight", "نضرة النعيم")]),
                f([sl(25, "cupPure", "رحيق مختوم"), sl(26), sl(27, "waterSpring", "تسنيم"), sl(28)]),
                f([sl(29), sl(30), sl(31), sl(32)]),
                f([sl(33), sl(34, "emphasisCheck", "يضحكون"), sl(35), sl(36, "scalesJustice", "ثوّب الكفار")]),
            ], "مقابلة النعيم"),
        ],
    },
    # 84. Al-Inshiqaq (25 / 25)
    {
        "surahNumber": 84, "nameAr": "سورة الانشقاق", "subtitleAr": "مكية • ٢٥ آية",
        "centralThemeAr": "الانقياد للرب والكدح إلى لقائه وكتاب اليمين والشمال",
        "hafsCount": 25, "warshCount": 25,
        "branches": [
            br("inshiqaq-1", "انشقاق السماء والكدح", "طاعة السماء والأرض ثم سعي الإنسان لربه", "slateTeal", "skyGates", (1, 6), (1, 6), [
                f([sl(1, "skyGates", "انشقت"), sl(2)]),
                f([sl(3, "earthPath", "مُدّت"), sl(4), sl(5)]),
                s(6, "pathStraight", "كادح إلى ربك"),
            ]),
            br("inshiqaq-2", "أخذ الكتاب وحسن العاقبة", "مقابلة الحساب اليسير بالثبور", "emeraldEarth", "bookKitab", (7, 15), (7, 15), [
                f([sl(7, "bookKitab", "بيمينه"), sl(8, "scalesJustice", "حسابًا يسيرًا"), sl(9)]),
                f([sl(10, "warningFlame", "وراء ظهره"), sl(11), sl(12), sl(13)]),
                f([sl(14), sl(15, "lanternLight", "بصيرًا")]),
            ], "نتيجة الكدح"),
            br("inshiqaq-3", "قسم الشفق والسجود", "تحوّل الأحوال من طبق إلى طبق", "indigo", "crescentMonth", (16, 25), (16, 25), [
                f([sl(16, "dawnLight", "بالشفق"), sl(17, "nightMoon", "والليل"), sl(18, "crescentMonth", "والقمر"), sl(19)]),
                f([sl(20, "question", "لا يؤمنون"), sl(21, "prayerMat", "لا يسجدون")]),
                f([sl(22), sl(23), sl(24), sl(25, "gateParadise", "أجر غير ممنون")]),
            ], "تأكيد البعث"),
        ],
    },
    # 85. Al-Buruj (22 / 22)
    {
        "surahNumber": 85, "nameAr": "سورة البروج", "subtitleAr": "مكية • ٢٢ آية",
        "centralThemeAr": "ثبات المؤمنين أمام الفتنة وحفظ اللوح المحفوظ",
        "hafsCount": 22, "warshCount": 22,
        "branches": [
            br("buruj-1", "أصحاب الأخدود", "الثبات الإيماني في وجه النار", "terracotta", "warningFlame", (1, 11), (1, 11), [
                f([sl(1, "starNight", "ذات البروج"), sl(2), sl(3)]),
                f([sl(4, "warningFlame", "الأخدود"), sl(5), sl(6), sl(7)]),
                f([sl(8, "shieldRefuge", "العزيز الحميد"), sl(9, "crownKingdom", "ملك السماوات")]),
                f([sl(10, "warningFlame", "جهنم"), sl(11, "gateParadise", "الفوز الكبير")]),
            ]),
            br("buruj-2", "بطش الله واللوح المحفوظ", "عظمة القدرة ومجيد القرآن", "deepGold", "bookKitab", (12, 22), (12, 22), [
                f([sl(12, "rockSplit", "بطش ربك"), sl(13), sl(14, "handsCharity", "الغفور الودود")]),
                f([sl(15, "crownHonor", "العرش المجيد"), sl(16)]),
                f([sl(17, "question", "الجنود"), sl(18), sl(19), sl(20)]),
                f([sl(21, "bookKitab", "قرآن مجيد"), sl(22, "penScroll", "لوح محفوظ")]),
            ], "حفظ الحق وكتابه"),
        ],
    },
    # 86. At-Tariq (17 / 17)
    {
        "surahNumber": 86, "nameAr": "سورة الطارق", "subtitleAr": "مكية • ١٧ آية",
        "centralThemeAr": "حفظ كل نفس وحقيقة القول الفصل",
        "hafsCount": 17, "warshCount": 17,
        "branches": [
            br("tariq-1", "النجم الثاقب وأصل الإنسان", "القسم بالطارق على الحفظ والبعث", "indigo", "starNight", (1, 10), (1, 10), [
                f([sl(1, "starNight", "والطارق"), sl(2), sl(3, "lanternLight", "النجم الثاقب")]),
                s(4, "shieldRefuge", "حافظ"),
                f([sl(5, "question", "مم خُلق"), sl(6, "waterSpring", "ماء دافق"), sl(7)]),
                f([sl(8, "emphasisCheck", "لرجعه لقادر"), sl(9, "lanternLight", "السرائر"), sl(10)]),
            ]),
            br("tariq-2", "القرآن قول فصل", "إمهال المكذبين قليلاً أمام كيد الله", "amberOchre", "bookKitab", (11, 17), (11, 17), [
                f([sl(11, "rainCloud", "ذات الرجع"), sl(12, "rockSplit", "ذات الصدع")]),
                f([sl(13, "bookKitab", "قول فصل"), sl(14)]),
                f([sl(15), sl(16), sl(17, "hourglassTime", "رويدًا")]),
            ], "صدق القرآن"),
        ],
    },
    # 87. Al-A'la (19 / 19)
    {
        "surahNumber": 87, "nameAr": "سورة الأعلى", "subtitleAr": "مكية • ١٩ آية",
        "centralThemeAr": "تنزيه الرب الأعلى وتيسير القرآن وفلاح المتزكي",
        "hafsCount": 19, "warshCount": 19,
        "branches": [
            br("ala-1", "التسبيح وتيسير الوحي", "الخلق والتقدير والتذكير بالقرآن", "emeraldEarth", "crownHonor", (1, 9), (1, 9), [
                f([sl(1, "crownHonor", "اسم ربك الأعلى"), sl(2), sl(3, "compassQibla", "قدّر فهدى")]),
                f([sl(4, "grainSprout", "المرعى"), sl(5)]),
                f([sl(6, "bookKitab", "سنقرئك"), sl(7), sl(8, "pathStraight", "لليسرى"), sl(9, "echoVoice", "فذكّر")]),
            ]),
            br("ala-2", "فلاح المتزكي والصحف الأولى", "المقابلة بين من يخشى ومن يتجنب", "deepGold", "penScroll", (10, 19), (10, 19), [
                f([sl(10, "heartPulse", "من يخشى"), sl(11), sl(12, "warningFlame", "النار الكبرى"), sl(13)]),
                f([sl(14, "emphasisCheck", "من تزكى"), sl(15, "prayerMat", "فصلّى")]),
                f([sl(16, "hourglassTime", "الحياة الدنيا"), sl(17, "gateParadise", "الآخرة خير")]),
                f([sl(18, "penScroll", "الصحف الأولى"), sl(19)]),
            ], "طريق الفلاح"),
        ],
    },
    # 88. Al-Ghashiyah (26 / 26)
    {
        "surahNumber": 88, "nameAr": "سورة الغاشية", "subtitleAr": "مكية • ٢٦ آية",
        "centralThemeAr": "مصير الوجوه ودلائل الكون ومآل الإياب",
        "hafsCount": 26, "warshCount": 26,
        "branches": [
            br("ghashiyah-1", "وجوه خاشعة ووجوه ناعمة", "تقابل أهل النار وأهل الجنة", "terracotta", "gateParadise", (1, 16), (1, 16), [
                s(1, "question", "الغاشية"),
                f([sl(2, "warningFlame", "خاشعة"), sl(3), sl(4), sl(5, "waterSpring", "عين آنية"), sl(6), sl(7)]),
                f([sl(8, "dawnLight", "ناعمة"), sl(9), sl(10, "gateParadise", "جنة عالية"), sl(11)]),
                f([sl(12, "waterSpring", "عين جارية"), sl(13), sl(14, "cupPure", "أكواب"), sl(15), sl(16)]),
            ]),
            br("ghashiyah-2", "النظر في آيات الكون والتذكير", "الإبل والسماء والجبال والأرض ثم الإياب والحساب", "amberOchre", "camelDesert", (17, 26), (17, 26), [
                f([sl(17, "camelDesert", "الإبل"), sl(18, "heavensLayers", "السماء")]),
                f([sl(19, "mountains", "الجبال"), sl(20, "earthPath", "الأرض")]),
                f([sl(21, "echoVoice", "مذكّر"), sl(22), sl(23), sl(24)]),
                f([sl(25, "compassQibla", "إيابهم"), sl(26, "scalesJustice", "حسابهم")]),
            ], "دعوة للتأمل"),
        ],
    },
    # 89. Al-Fajr (H=30, W=32 — EXACT verified splits!)
    {
        "surahNumber": 89, "nameAr": "سورة الفجر", "subtitleAr": "مكية • حفص ٣٠ / ورش ٣٢",
        "centralThemeAr": "عبرة الأمم الطاغية وحقيقة الابتلاء والنفس المطمئنة",
        "hafsCount": 30, "warshCount": 32,
        "branches": [
            br("fajr-1", "القسم وعبرة الأمم السابقة", "عاد وثمود وفرعون: إن ربك لبالمرصاد", "amberOchre", "dawnLight", (1, 14), (1, 14), [
                f([sl(1, "dawnLight", "والفجر"), sl(2, "crescentMonth", "ليال عشر"), sl(3, "pairs", "الشفع والوتر"), sl(4, "nightMoon", "والليل")]),
                s(5, "question", "لذي حجر"),
                f([sl(6, "rockSplit", "بعاد"), sl(7, "ranksMajesty", "ذات العماد"), sl(8)]),
                f([sl(9, "mountainCave", "ثمود"), sl(10, "mountains", "الأوتاد")]),
                f([sl(11), sl(12), sl(13, "stormWind", "سوط عذاب"), sl(14, "scalesJustice", "بالمرصاد")]),
            ]),
            br("fajr-2", "فتنة المال وحقوق الضعفاء", "فرق العد: حفص ١٥–١٦ يقابله ورش ١٥–١٨", "slateTeal", "handsCharity", (15, 20), (15, 22), [
                s(15, "crownKingdom", "فأكرمه ونعمه"),
                s(16, "echoVoice", "ربي أكرمن", eo="warsh"),
                s(16, "hourglassTime", "فقدر رزقه", wv=17),
                s(18, "echoVoice", "ربي أهانن", eo="warsh"),
                f([sl(17, "heartPulse", "اليتيم", wv=19), sl(18, "handsCharity", "المسكين", wv=20)]),
                f([sl(19, "crownKingdom", "التراث", wv=21), sl(20, "crownKingdom", "حبًا جمًا", wv=22)]),
            ], "حقيقة الابتلاء"),
            br("fajr-3", "دكّ الأرض والنفس المطمئنة", "فرق العد: حفص ٢٣ = ورش ٢٥–٢٦، وحفص ٢٩–٣٠ = ورش ٣٢", "sageGarden", "gateParadise", (21, 30), (23, 32), [
                f([sl(21, "rockSplit", "دُكّت الأرض", wv=23), sl(22, "ranksMajesty", "صفًا صفًا", wv=24)]),
                s(23, "warningFlame", "بجهنم", wv=25),
                s(26, "hourglassTime", "يتذكر الإنسان", eo="warsh"),
                f([sl(24, "echoVoice", "يا ليتني", wv=27), sl(25, "warningFlame", "عذابه", wv=28), sl(26, "ropeHold", "وثاقه", wv=29)]),
                f([sl(27, "heartPulse", "المطمئنة", wv=30), sl(28, "compassQibla", "راضية مرضية", wv=31)]),
                s(29, "mosqueDome", "في عبادي", wv=32),
                s(30, "gateParadise", "جنتي", eo="hafs"),
            ], "خاتمة السكينة"),
        ],
    },
    # 90. Al-Balad (20 / 20)
    {
        "surahNumber": 90, "nameAr": "سورة البلد", "subtitleAr": "مكية • ٢٠ آية",
        "centralThemeAr": "اقتحام العقبة بالعتق والإطعام والتواصي بالصبر والمرحمة",
        "hafsCount": 20, "warshCount": 20,
        "branches": [
            br("balad-1", "البلد الأمين وكبد الإنسان", "نعم البصر واللسان والنجدين", "amberOchre", "kaabaHouse", (1, 10), (1, 10), [
                f([sl(1, "kaabaHouse", "هذا البلد"), sl(2), sl(3, "pairs", "والد وما ولد"), sl(4, "mountains", "في كبد")]),
                f([sl(5, "question"), sl(6), sl(7)]),
                f([sl(8, "lanternLight", "عينين"), sl(9, "echoVoice", "لسانًا"), sl(10, "pathStraight", "النجدين")]),
            ]),
            br("balad-2", "اقتحام العقبة والميمنة", "تحرير الرقبة وإطعام المسكين والمرحمة", "emeraldEarth", "handsCharity", (11, 20), (11, 20), [
                f([sl(11, "mountains", "العقبة"), sl(12, "question")]),
                f([sl(13, "keyOpening", "فك رقبة"), sl(14, "handsCharity", "إطعام"), sl(15), sl(16)]),
                f([sl(17, "ropeHold", "بالصبر والمرحمة"), sl(18, "gateParadise", "أصحاب الميمنة")]),
                f([sl(19, "warningFlame", "أصحاب المشأمة"), sl(20, "skyGates", "نار مؤصدة")]),
            ], "طريق الميمنة"),
        ],
    },
    # 91. Ash-Shams (15 / 15)
    {
        "surahNumber": 91, "nameAr": "سورة الشمس", "subtitleAr": "مكية • ١٥ آية",
        "centralThemeAr": "فلاح من زكّى نفسه وعبرة ناقة ثمود",
        "hafsCount": 15, "warshCount": 15,
        "branches": [
            br("shams-1", "أقسم الله بالكون وتزكية النفس", "أحد عشر قَسَمًا متتاليًا على فلاح التزكية", "amberOchre", "sunLamp", (1, 10), (1, 10), [
                f([sl(1, "sunLamp", "والشمس"), sl(2, "crescentMonth", "والقمر"), sl(3, "dayDawn", "والنهار"), sl(4, "nightMoon", "والليل")]),
                f([sl(5, "heavensLayers", "والسماء"), sl(6, "earthPath", "والأرض")]),
                f([sl(7, "heartPulse", "ونفس"), sl(8, "scalesJustice", "فجورها وتقواها")]),
                f([sl(9, "emphasisCheck", "من زكاها"), sl(10, "warningFlame", "من دساها")]),
            ]),
            br("shams-2", "عبرة ثمود والناقة", "تحذير من عاقبة التكذيب والطغيان", "terracotta", "camelDesert", (11, 15), (11, 15), [
                f([sl(11, "warningFlame", "ثمود"), sl(12), sl(13, "camelDesert", "ناقة الله")]),
                f([sl(14, "rockSplit", "فدمدم"), sl(15, "scalesJustice", "عقباها")]),
            ], "عبرة من دسّاها"),
        ],
    },
    # 92. Al-Layl (21 / 21)
    {
        "surahNumber": 92, "nameAr": "سورة الليل", "subtitleAr": "مكية • ٢١ آية",
        "centralThemeAr": "تباين السعي بين طريق اليسرى وطريق العسرى",
        "hafsCount": 21, "warshCount": 21,
        "branches": [
            br("layl-1", "تقابل الساعيين: العطاء والبخل", "الليل والنهار وتيسير اليسرى مقابل العسرى", "indigo", "nightMoon", (1, 11), (1, 11), [
                f([sl(1, "nightMoon", "والليل"), sl(2, "dayDawn", "والنهار"), sl(3, "pairs", "الذكر والأنثى"), sl(4, "pathStraight", "لسعيكم لشتى")]),
                f([sl(5, "handsCharity", "أعطى واتقى"), sl(6), sl(7, "emphasisCheck", "لليسرى")]),
                f([sl(8, "crownKingdom", "بخل واستغنى"), sl(9), sl(10, "warningFlame", "للعسرى"), sl(11)]),
            ]),
            br("layl-2", "النار المتلظى وفلاح الأتقى", "إخلاص العطاء ابتغاء وجه ربه الأعلى", "sageGarden", "handsCharity", (12, 21), (12, 21), [
                f([sl(12, "pathStraight", "للهدى"), sl(13, "scalesJustice", "الآخرة والأولى")]),
                f([sl(14, "warningFlame", "نارًا تلظى"), sl(15), sl(16)]),
                f([sl(17, "shieldRefuge", "الأتقى"), sl(18, "handsCharity", "يتزكى")]),
                f([sl(19), sl(20, "crownHonor", "وجه ربه الأعلى"), sl(21, "emphasisCheck", "يرضى")]),
            ], "مصير الأتقى"),
        ],
    },
]

def main():
    os.makedirs("assets/trees", exist_ok=True)
    with open("assets/trees/index.json", "r", encoding="utf-8") as f:
        idx = json.load(f)

    # Load all existing Wave 1 packs
    existing_nums = set()
    for p in idx["packs"]:
        with open(p, "r", encoding="utf-8") as pf:
            doc = json.load(pf)
            existing_nums.add(doc["surah"]["surahNumber"])

    # Write Wave 2 packs (80..92)
    for spec in WAVE2_SPECS:
        num = spec["surahNumber"]
        filename = f"assets/trees/surah_{num:03d}.json"
        payload = {
            "schemaVersion": 1,
            **PROVENANCE,
            "surah": spec,
        }
        with open(filename, "w", encoding="utf-8") as out:
            json.dump(payload, out, ensure_ascii=False, indent=2)
            out.write("\n")
        existing_nums.add(num)

    ordered = sorted(existing_nums)
    packs = [f"assets/trees/surah_{n:03d}.json" for n in ordered]
    new_index = {
        "schemaVersion": 1,
        "wave": "wave-2 (38 complete Surahs: Al-Fatiha + 100% of Juz Amma 78-114)",
        "packs": packs,
    }
    with open("assets/trees/index.json", "w", encoding="utf-8") as out:
        json.dump(new_index, out, ensure_ascii=False, indent=2)
        out.write("\n")

    print(f"Generated Wave 2! Total modular Surah tree packs: {len(packs)} (Al-Fatiha + Juz Amma 78-114).")

if __name__ == "__main__":
    main()
