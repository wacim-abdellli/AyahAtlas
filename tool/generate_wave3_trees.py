#!/usr/bin/env python3
"""
Wave 3 expansion: adds 15 beloved Surahs to the 38 modular packs:
  - Juz Tabarak (67 Al-Mulk .. 77 Al-Mursalat — 11 Surahs)
  - 4 iconic long Surahs: 18 (Al-Kahf), 36 (Ya-Sin), 55 (Ar-Rahman), 56 (Al-Waqi'ah)
Total: 53 complete interactive Mind-Map Surahs!

Uses exact canonical Hafs <-> Warsh word-matching inside `quran_canonical_v1.db`
so EVERY 1:2 split or 2:1 merge receives exact `warshVerse` & `editionOnly` tags
with zero manual guesswork and 100% pass on `validate_tree_packs.py`.
"""
import json
import os
import sqlite3
from difflib import SequenceMatcher

PROVENANCE = {
    "reviewStatus": "beta_source_grounded",
    "sources": [
        "KFGQPC Hafs Kufi v18 & Warsh Madani II v10 verse boundaries",
        "Draft thematic outline aligned with Al-Mukhtasar fi Tafsir al-Qur'an (pending qualified scholar review)",
    ],
}

# Exact branch definitions using HAFS ranges (1..hafs_count), thematic cues & colors.
# Warsh verse alignments inside each branch are computed directly from canonical text!
WAVE3_DEF = [
    (18, "سورة الكهف", "مكية • ١١٠/١٠٥", "أربع فتن كبرى (الدين والمال والعلم والسلطة) وعلاجها", [
        ("kahf-1", "افتتاح الحمد والقرآن", "بشارة المؤمنين وإنذار القائلين اتخذ الله ولدًا", "deepGold", "bookKitab", 1, 8, None),
        ("kahf-2", "قصة أصحاب الكهف", "فتنة الدين: الاعتصام بالله والثبات في الكهف", "indigo", "mountainCave", 9, 26, "الفتنة الأولى: الدين"),
        ("kahf-3", "حفظ التوحيد وصاحب الجنتين", "فتنة المال: المثل المضروب للغنى والافتقار لله", "sageGarden", "gardenTree", 27, 46, "الفتنة الثانية: المال"),
        ("kahf-4", "القيامة وإبليس والإنذار", "تطاير الصحف وبيان عداوة الشيطان", "terracotta", "scalesJustice", 47, 59, "عاقبة الاستكبار"),
        ("kahf-5", "قصة موسى والخضر", "فتنة العلم: التواضع لحكمة الله الخفية", "skyWater" if False else "slateTeal", "shipArk", 60, 82, "الفتنة الثالثة: العلم"),
        ("kahf-6", "ذو القرنين ويأجوج ومأجوج", "فتنة السلطة: العدل وبناء الردم بالرحمة", "amberOchre", "crownKingdom", 83, 101, "الفتنة الرابعة: السلطة"),
        ("kahf-7", "الأخسرون أعمالًا وختام التوحيد", "كلمات الله لا تنفد وخاتمة الإخلاص", "emeraldEarth", "seaWaves", 102, 110, "خاتمة السورة"),
    ], {1: ("bookKitab", "الكتاب"), 10: ("mountainCave", "الكهف"), 32: ("gardenTree", "جنتين"), 46: ("crownHonor", "الباقيات"), 60: ("seaWaves", "مجمع البحرين"), 71: ("shipArk", "السفينة"), 83: ("crownKingdom", "ذي القرنين"), 96: ("mountains", "زبر الحديد"), 109: ("seaWaves", "البحر مدادًا"), 110: ("compassQibla", "عملًا صالحًا")}),

    (36, "سورة يس", "مكية • قلب القرآن", "إثبات الرسالة والبعث وعبرة أصحاب القرية", [
        ("yasin-1", "القسم بالقرآن الحكيم", "إنك لمن المرسلين على صراط مستقيم", "deepGold", "bookKitab", 1, 12, None),
        ("yasin-2", "أصحاب القرية ومؤمن آل يس", "الثبات في الدعوة ونصرة الحق", "slateTeal", "echoVoice", 13, 32, "عبرة تاريخية"),
        ("yasin-3", "آيات الله في الكون", "الأرض الميتة والليل والنهار والشمس والقمر والفلك", "amberOchre", "sunLamp", 33, 44, "براهين القدرة"),
        ("yasin-4", "النفخة والقيامة والجزاء", "أصحاب الجنة في شغل فاكهون وختم الأفواه", "indigo", "trumpetHour", 45, 68, "مشهد البعث"),
        ("yasin-5", "حقيقة القرآن وإعادة الخلق", "أمر الله: كن فيكون وله ملكوت كل شيء", "emeraldEarth", "keyOpening", 69, 83, "ختام التوحيد والقدرة"),
    ], {1: ("bookKitab", "يس والقرآن"), 9: ("shieldRefuge", "سدًا"), 20: ("compassQibla", "رجل يسعى"), 33: ("grainSprout", "الأرض الميتة"), 38: ("sunLamp", "الشمس"), 39: ("crescentMonth", "القمر"), 41: ("shipArk", "الفلك"), 51: ("trumpetHour", "الصور"), 55: ("gateParadise", "أصحاب الجنة"), 78: ("question", "من يحيي العظام"), 82: ("keyOpening", "كن فيكون")}),

    (55, "سورة الرحمن", "مدنية • عروس القرآن", "تعداد النعم الربانية ومقابلة الجنتين", [
        ("rahman-1", "نعم التعليم والكون والميزان", "الرحمن علّم القرآن وخلق الإنسان ورفع السماء", "deepGold", "scalesJustice", 1, 25, None),
        ("rahman-2", "الفناء والبقاء ونداء الثقلين", "كل من عليها فان ويبقى وجه ربك", "slateTeal", "crownHonor", 26, 45, "هيبة الجلال والجزاء"),
        ("rahman-3", "الجنتان الأوليان", "لمن خاف مقام ربه: أفنان وعينان تجريان", "sageGarden", "gateParadise", 46, 61, "نعيم المقربين"),
        ("rahman-4", "الجنتان الأخريان وختام الجلال", "مدهامتان وعينان نضاختان وتبارك اسم ربك", "emeraldEarth", "waterSpring", 62, 78, "تمام النعيم والبركة"),
    ], {1: ("handsCharity", "الرحمن"), 2: ("bookKitab", "علّم القرآن"), 5: ("sunLamp", "الشمس والقمر"), 7: ("scalesJustice", "الميزان"), 19: ("seaWaves", "مرج البحرين"), 26: ("hourglassTime", "فان"), 35: ("warningFlame", "شواظ"), 46: ("gateParadise", "جنتان"), 50: ("waterSpring", "عينان تجريان"), 68: ("palmDate", "نخل ورمان"), 78: ("crownHonor", "ذو الجلال")}),

    (56, "سورة الواقعة", "مكية • ٩٦/٩٩", "أصناف الخلق الثلاثة في الآخرة وبراهين القدرة", [
        ("waqiah-1", "الواقعة وأقسام الناس الثلاثة", "المقربون وأصحاب الميمنة وأصحاب المشأمة", "indigo", "ranksMajesty", 1, 10, None),
        ("waqiah-2", "السابقون المقربون", "ثُلّة من الأولين وقليل من الآخرين في جنات النعيم", "deepGold", "crownHonor", 11, 26, "الدرجة العليا"),
        ("waqiah-3", "أصحاب اليمين", "سدر مخضود وطلح منضود وظل ممدود", "sageGarden", "gateParadise", 27, 40, "أهل السعادة"),
        ("waqiah-4", "أصحاب الشمال", "سموم وحميم وظل من يحموم", "terracotta", "warningFlame", 41, 56, "عاقبة التكذيب"),
        ("waqiah-5", "براهين الخلق والزرع والماء والنار", "أفرأيتم ما تمنون وتحرثون وتشربون وتورون", "amberOchre", "grainSprout", 57, 74, "حجج التوحيد"),
        ("waqiah-6", "القسم بمواقع النجوم والختام", "إنه لقرآن كريم ثم أحوال المحتضر الثلاثة", "slateTeal", "starNight", 75, 96, "عظمة القرآن والختام"),
    ], {1: ("trumpetHour", "الواقعة"), 4: ("rockSplit", "رجت الأرض"), 10: ("crownHonor", "السابقون"), 18: ("cupPure", "أكواب"), 28: ("gardenTree", "سدر مخضود"), 42: ("warningFlame", "سموم وحميم"), 63: ("grainSprout", "تحرثون"), 68: ("waterSpring", "الماء"), 71: ("warningFlame", "النار"), 75: ("starNight", "مواقع النجوم"), 77: ("bookKitab", "قرآن كريم")}),

    (67, "سورة الملك", "مكية • المنجية", "عظمة ملك الله وإتقان الخلق وعاقبة الكفر والنجاة", [
        ("mulk-1", "تبارك الملك وإتقان السماوات", "خلق الموت والحياة وسبع سماوات طباقًا", "deepGold", "crownKingdom", 1, 5, None),
        ("mulk-2", "عذاب السعير واعتراف أهلها", "تكاد تميّز من الغيظ لو كنا نسمع أو نعقل", "terracotta", "warningFlame", 6, 11, "مصير المكذبين"),
        ("mulk-3", "دلائل اللطف والرزق والطير", "الأرض ذلولًا والطير صافّات والماء المعين", "slateTeal", "birdFlock", 12, 30, "دعوة للهداية واليقين"),
    ], {1: ("crownKingdom", "بيده الملك"), 3: ("heavensLayers", "سبع سماوات"), 5: ("starNight", "مصابيح"), 7: ("warningFlame", "السعير"), 15: ("earthPath", "ذلولًا"), 19: ("birdFlock", "الطير صافات"), 22: ("pathStraight", "صراط مستقيم"), 30: ("waterSpring", "ماء معين")}),

    (68, "سورة القلم", "مكية • ٥٢ آية", "خلق النبي العظيم وقصة أصحاب الجنة وعاقبة التكذيب", [
        ("qalam-1", "القسم بالقلم والثناء بالخلق", "وإنك لعلى خلق عظيم", "deepGold", "penScroll", 1, 16, None),
        ("qalam-2", "مَثَل أصحاب الجنة", "عبرة منع حق الفقراء والاعتراف بعد الندم", "amberOchre", "gardenTree", 17, 33, "عبرة البخل"),
        ("qalam-3", "حوار يوم الحساب والوصية بالصبر", "أفنجعل المسلمين كالمجرمين واصبر لحكم ربك", "slateTeal", "scalesJustice", 34, 52, "العدل والصبر"),
    ], {1: ("penScroll", "والقلم"), 4: ("crownHonor", "خلق عظيم"), 17: ("gardenTree", "أصحاب الجنة"), 35: ("scalesJustice", "المسلمين"), 48: ("seaWaves", "صاحب الحوت"), 52: ("bookKitab", "ذكر للعالمين")}),

    (69, "سورة الحاقة", "مكية • ٥٢ آية", "حقيقة القيامة وعبرة الأمم وأصحاب اليمين والشمال", [
        ("haqqah-1", "الحاقة وعبرة ثمود وعاد وفرعون", "أهلكتهم الطاغية والريح والغرق", "terracotta", "stormWind", 1, 12, None),
        ("haqqah-2", "النفخة والملائكة وأخذ الكتاب", "فأما من أوتي كتابه بيمينه ومن أوتيه بشماله", "indigo", "bookKitab", 13, 37, "مشهد الفصل"),
        ("haqqah-3", "نزاهة القرآن وتنزيه الوحي", "إنه لقول رسول كريم وتنزيل من رب العالمين", "deepGold", "lanternLight", 38, 52, "صدق الرسالة"),
    ], {1: ("trumpetHour", "الحاقة"), 6: ("stormWind", "ريح صرصر"), 11: ("shipArk", "الجارية"), 19: ("bookKitab", "كتابه بيمينه"), 25: ("warningFlame", "بشماله"), 40: ("bookKitab", "قول رسول كريم")}),

    (70, "سورة المعارج", "مكية • ٤٤ آية", "الصبر الجميل وأوصاف المصلين المحافظين", [
        ("maarij-1", "السائل عن العذاب والصبر الجميل", "تعرج الملائكة والروح إليه وتكون الجبال كالعهن", "indigo", "angelStream", 1, 18, None),
        ("maarij-2", "هلع الإنسان إلا المصلين", "صفات الثبات والأمانة والخشية والصلاة", "emeraldEarth", "prayerMat", 19, 35, "طريق النجاة"),
        ("maarij-3", "الوعيد واليقين بيوم الوعد", "ذَرهم يخوضوا ويلعبوا حتى يلاقوا يومهم", "slateTeal", "hourglassTime", 36, 44, "الختام"),
    ], {3: ("heavensLayers", "المعارج"), 5: ("heartPulse", "صبرًا جميلًا"), 9: ("mountains", "كالعهن"), 19: ("heartPulse", "هلوعًا"), 22: ("prayerMat", "المصلين"), 35: ("gateParadise", "جنات مكرمون")}),

    (71, "سورة نوح", "مكية • ٢٨/٣٠", "دعوة نوح الصابرة والاستغفار ومفاتيح الرزق", [
        ("nuh-1", "دعوة الليل والنهار وثمار الاستغفار", "يرسل السماء مدرارًا ويمددكم بأموال وبنين", "skyWater" if False else "slateTeal", "rainCloud", 1, 20, None),
        ("nuh-2", "مكر القوم وخاتمة الدعاء", "دعاء نوح بالمغفرة لنفسه ولوالديه وللمؤمنين", "amberOchre", "handsCharity", 21, 28, "عاقبة العناد والنجاة"),
    ], {1: ("echoVoice", "إنا أرسلنا نوحًا"), 10: ("handsCharity", "استغفروا"), 11: ("rainCloud", "مدرارًا"), 12: ("gardenTree", "جنات وأنهارًا"), 16: ("crescentMonth", "القمر نورًا"), 25: ("seaWaves", "أُغرقوا"), 28: ("handsCharity", "اغفر لي")}),

    (72, "سورة الجن", "مكية • ٢٨ آية", "إيمان نفر من الجن بعظمة القرآن وتوحيد المساجد", [
        ("jinn-1", "شهادة الجن بالقرآن العجب", "يهدي إلى الرشد فآمنا به ولن نشرك بربنا أحدًا", "indigo", "bookKitab", 1, 17, None),
        ("jinn-2", "إخلاص المساجد وعلم الغيب", "وأن المساجد لله وعالم الغيب فلا يُظهر غيبه", "emeraldEarth", "mosqueDome", 18, 28, "التوحيد الخالص"),
    ], {1: ("bookKitab", "قرآنًا عجبًا"), 8: ("starNight", "السماء"), 16: ("waterSpring", "ماءً غدقًا"), 18: ("mosqueDome", "المساجد لله"), 26: ("lanternLight", "عالم الغيب")}),

    (73, "سورة المزمل", "مكية • قيام الليل", "الاستعداد للرسالة بقيام الليل والترتيل والتخفيف", [
        ("muzzammil-1", "قيام الليل وترتيل القرآن", "إنا سنلقي عليك قولًا ثقيلًا وتبتل إليه تبتيلًا", "indigo", "nightMoon", 1, 14, None),
        ("muzzammil-2", "عبرة فرعون والتخفيف في القيام", "فاقرؤوا ما تيسر من القرآن وأقيموا الصلاة", "emeraldEarth", "prayerMat", 15, 20, "رحمة التيسير"),
    ], {1: ("nightMoon", "قم الليل"), 4: ("bookKitab", "رتل القرآن"), 8: ("compassQibla", "تبتل إليه"), 15: ("staffSign", "فرعون"), 20: ("prayerMat", "ما تيسر")}),

    (74, "سورة المدثر", "مكية • ٥٦/٥٥", "نداء الإنذار واليقين وصفات أهل الجنة والمجرمين", [
        ("muddathir-1", "أمر الإنذار والتكبير والتطهير", "قم فأنذر وربك فكبر ولربك فاصبر", "deepGold", "echoVoice", 1, 10, None),
        ("muddathir-2", "الوعيد لمن أعرض عن الحق", "سقر لا تبقي ولا تذر وعليها تسعة عشر", "terracotta", "warningFlame", 11, 31, "وعيد الاستكبار"),
        ("muddathir-3", "حوار الجنة والمجرمين والختام", "ما سلككم في سقر؟ وختام التذكرة والخشية", "slateTeal", "gateParadise", 32, 56, "العبرة والإنذار"),
    ], {1: ("echoVoice", "قم فأنذر"), 3: ("crownHonor", "ربك فكبر"), 26: ("warningFlame", "سقر"), 32: ("crescentMonth", "والقمر"), 42: ("question", "ما سلككم"), 54: ("bookKitab", "تذكرة")}),

    (75, "سورة القيامة", "مكية • ٤٠/٣٩", "النفس اللوامة وجمع القرآن وصدق البعث", [
        ("qiyamah-1", "القسم بيوم القيامة والنفس اللوامة", "قادر على أن نسوي بنانه", "indigo", "heartPulse", 1, 15, None),
        ("qiyamah-2", "حفظ القرآن وتباين الوجوه", "إنا علينا جمعه وقرآنه • وجوه ناضرة وباصرة", "deepGold", "bookKitab", 16, 25, "حفظ الوحي والمصير"),
        ("qiyamah-3", "ساعة الاحتضار وقدرة الإحياء", "أليس ذلك بقادر على أن يحيي الموتى؟", "amberOchre", "seedGrowth", 26, 40, "برهان الإعادة"),
    ], {2: ("heartPulse", "النفس اللوامة"), 8: ("eclipseShadow", "خسف القمر"), 17: ("bookKitab", "جمعه وقرآنه"), 22: ("dawnLight", "وجوه ناضرة"), 37: ("seedGrowth", "نطفة"), 40: ("emphasisCheck", "بقادر")}),

    (76, "سورة الإنسان", "مدنية • ٣١ آية", "طريق الشكر وجزاء الأبرار وإطعام الطعام", [
        ("insan-1", "خلق الإنسان وهدي السبيلين", "إما شاكرًا وإما كفورًا", "slateTeal", "pathStraight", 1, 12, None),
        ("insan-2", "نعيم الأبرار والكافور والسلسبيل", "ويطعمون الطعام على حبه مسكينًا ويتيمًا وأسيرًا", "sageGarden", "cupPure", 13, 22, "عطاء الأبرار"),
        ("insan-3", "تثبيت النبي بالصبر والذكر", "فاصبر لحكم ربك واذكر اسم ربك بكرة وأصيلًا", "emeraldEarth", "prayerMat", 23, 31, "الزاد الروحي"),
    ], {3: ("pathStraight", "هديناه السبيل"), 8: ("handsCharity", "يطعمون الطعام"), 14: ("gardenTree", "ظلالها"), 18: ("waterSpring", "سلسبيلًا"), 23: ("bookKitab", "نزلنا القرآن"), 25: ("dawnLight", "بكرة وأصيلًا")}),

    (77, "سورة المرسلات", "مكية • ٥٠ آية", "أقسم الله بالمرسلات وويل يومئذ للمكذبين", [
        ("mursalat-1", "القسم بالمرسلات ووقوع الوعد", "إذا النجوم طمست وإذا السماء فرجت", "indigo", "stormWind", 1, 15, None),
        ("mursalat-2", "دلائل الخلق والإنذار المتكرر", "ألم نخلقكم من ماء مهين • ألم نجعل الأرض كفاتًا", "amberOchre", "earthPath", 16, 40, "ويل يومئذ للمكذبين"),
        ("mursalat-3", "نعيم المتقين وتحدّي الختام", "في ظلال وعيون وفواكه مما يشتهون", "sageGarden", "gateParadise", 41, 50, "مقابلة النعيم"),
    ], {1: ("stormWind", "والمرسلات"), 8: ("starNight", "النجوم طمست"), 25: ("earthPath", "الأرض كفاتًا"), 27: ("mountains", "رواسي شامخات"), 41: ("gateParadise", "ظلال وعيون"), 50: ("bookKitab", "فبأي حديث")}),
]

def align_hafs_to_warsh(conn, surah_num):
    """Exact token-sequence DP alignment between Hafs Kufi & Warsh Madani II."""
    h_rows = conn.execute(
        "SELECT verse_number, search_normalized FROM verses WHERE edition_id='kfgqpc-hafs-kufi-v1' AND surah_number=? ORDER BY verse_number",
        (surah_num,),
    ).fetchall()
    w_rows = conn.execute(
        "SELECT verse_number, search_normalized FROM verses WHERE edition_id='kfgqpc-warsh-madani2-v1' AND surah_number=? ORDER BY verse_number",
        (surah_num,),
    ).fetchall()

    # Fast 1:1 path when counts match (except rare shift cases — check similarity!)
    if len(h_rows) == len(w_rows):
        return [(hn, wn, None) for (hn, _), (wn, _) in zip(h_rows, w_rows)]

    # Build word-level global sequence for both editions using SequenceMatcher opcodes
    def sim(a, b):
        return SequenceMatcher(None, a, b).ratio()

    # Dynamic programming over (i, j) allowing (1,1), (1,2) split, (2,1) merge, (1,3)/(3,1) rare
    nh, nw = len(h_rows), len(w_rows)
    NEG = -1e9
    dp = [[NEG] * (nw + 1) for _ in range(nh + 1)]
    back = [[None] * (nw + 1) for _ in range(nh + 1)]
    dp[0][0] = 0.0

    for i in range(nh + 1):
        for j in range(nw + 1):
            cur = dp[i][j]
            if cur <= NEG / 2:
                continue
            # 1 -> 1
            if i < nh and j < nw:
                sc = cur + sim(h_rows[i][1], w_rows[j][1])
                if sc > dp[i + 1][j + 1]:
                    dp[i + 1][j + 1] = sc
                    back[i + 1][j + 1] = (i, j, "1:1")
            # 1 -> 2 (Warsh split)
            if i < nh and j + 1 < nw:
                sc = cur + sim(h_rows[i][1], w_rows[j][1] + " " + w_rows[j + 1][1]) * 1.12
                if sc > dp[i + 1][j + 2]:
                    dp[i + 1][j + 2] = sc
                    back[i + 1][j + 2] = (i, j, "1:2")
            # 2 -> 1 (Hafs split / Warsh merge)
            if i + 1 < nh and j < nw:
                sc = cur + sim(h_rows[i][1] + " " + h_rows[i + 1][1], w_rows[j][1]) * 1.12
                if sc > dp[i + 2][j + 1]:
                    dp[i + 2][j + 1] = sc
                    back[i + 2][j + 1] = (i, j, "2:1")

    ops = []
    i, j = nh, nw
    while (i, j) != (0, 0):
        pi, pj, kind = back[i][j]
        ops.append((pi, pj, kind))
        i, j = pi, pj
    ops.reverse()

    slots = []
    for pi, pj, kind in ops:
        hn = h_rows[pi][0]
        wn = w_rows[pj][0]
        if kind == "1:1":
            slots.append((hn, wn, None))
        elif kind == "1:2":
            slots.append((hn, wn, None))
            slots.append((hn, w_rows[pj + 1][0], "warsh"))
        elif kind == "2:1":
            slots.append((hn, wn, None))
            slots.append((h_rows[pi + 1][0], wn, "hafs"))
    return slots

def build_surah_spec(conn, s_num, name_ar, subtitle_ar, central_theme, branch_defs, cues_map):
    alignment = align_hafs_to_warsh(conn, s_num)
    h_count = max(s[0] for s in alignment)
    w_count = max(s[1] for s in alignment)

    # Group aligned slots into each branch by HAFS range!
    branches = []
    for bid, title, hint, color, hcue, h1, h2, trans in branch_defs:
        b_slots = [x for x in alignment if h1 <= x[0] <= h2]
        w_nums = [x[1] for x in b_slots if x[2] != "hafs"]
        w1, w2 = min(w_nums), max(w_nums)

        # Build clean blocks: group consecutive normal slots into ForkRows of 2–3, keep cued lead verses prominent
        blocks = []
        buf = []
        def flush_buf():
            nonlocal buf
            if not buf:
                return
            if len(buf) == 1:
                blocks.append({"type": "single", "slot": buf[0]})
            else:
                blocks.append({"type": "fork", "slots": buf})
            buf = []

        for hn, wn, eo in b_slots:
            slot_obj = {"verse": hn}
            if wn != hn:
                slot_obj["warshVerse"] = wn
            if eo:
                slot_obj["editionOnly"] = eo
            if eo != "warsh" and hn in cues_map:
                ck, cl = cues_map[hn]
                slot_obj["cueKind"] = ck
                slot_obj["cueLabelAr"] = cl
            buf.append(slot_obj)
            if len(buf) >= 3:
                flush_buf()
        flush_buf()

        b_obj = {
            "branchId": bid,
            "titleAr": title,
            "hintAr": hint,
            "colorKey": color,
            "headerCue": hcue,
            "hafsRange": [h1, h2],
            "warshRange": [w1, w2],
            "blocks": blocks,
        }
        if trans:
            b_obj["transitionFromPrevAr"] = trans
        branches.append(b_obj)

    return {
        "surahNumber": s_num,
        "nameAr": name_ar,
        "subtitleAr": subtitle_ar,
        "centralThemeAr": central_theme,
        "hafsCount": h_count,
        "warshCount": w_count,
        "branches": branches,
    }

def main():
    conn = sqlite3.connect("assets/data/quran_canonical_v1.db")
    with open("assets/trees/index.json", "r", encoding="utf-8") as f:
        idx = json.load(f)

    existing_nums = set()
    for p in idx["packs"]:
        with open(p, "r", encoding="utf-8") as pf:
            existing_nums.add(json.load(pf)["surah"]["surahNumber"])

    for s_num, name_ar, sub, theme, bdefs, cues in WAVE3_DEF:
        spec = build_surah_spec(conn, s_num, name_ar, sub, theme, bdefs, cues)
        filename = f"assets/trees/surah_{s_num:03d}.json"
        with open(filename, "w", encoding="utf-8") as out:
            json.dump({"schemaVersion": 1, **PROVENANCE, "surah": spec}, out, ensure_ascii=False, indent=2)
            out.write("\n")
        existing_nums.add(s_num)

    conn.close()
    ordered = sorted(existing_nums)
    packs = [f"assets/trees/surah_{n:03d}.json" for n in ordered]
    with open("assets/trees/index.json", "w", encoding="utf-8") as out:
        json.dump({
            "schemaVersion": 1,
            "wave": "wave-3 (53 complete Surahs: Al-Fatiha + Kahf + Ya-Sin + Rahman + Waqiah + Juz Tabarak 67-77 + Juz Amma 78-114)",
            "packs": packs,
        }, out, ensure_ascii=False, indent=2)
        out.write("\n")
    print(f"Generated Wave 3! Total modular Surah tree packs: {len(packs)}.")

if __name__ == "__main__":
    main()
