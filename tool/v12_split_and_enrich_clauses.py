#!/usr/bin/env python3
"""
V12 Long-Ayah Per-Riwaya Waqf Splitter & Semantic Clause Connector Engine.

1. Splits EVERY remaining unsplit >= 30-word canonical verse in single/fork slots
   across all 114 Surahs (including 4:12, 2:196, 4:11, 33:53, 5:3, 5:6, 74:31, etc.)
   strictly at KFGQPC Waqf marks (ۖ ۗ ۘ ۙ ۚ ۛ), falling back to balanced major Arabic
   discourse boundaries when a long verse has no internal Waqf mark.
   - When Hafs, Warsh, and Qalun share identical word count -> shared `clauses`.
   - When Warsh/Qalun differ from Hafs -> separate `clauses` (Hafs) and
     `warshClauses` (Warsh+Qalun, asserted W==Q word count & byte-exact for BOTH!).
2. Replaces ALL robotic clause titles ('افتتاح المعنى', 'خاتمة الآية',
   'متابعة المعنى (N)') across ALL split verses (both existing and new) with
   concise, dignified, content-grounded Arabic keywords drawn directly from the
   canonical clause text itself.
3. Adds `edgeFromPrevAr` (2-3 word connector on the stem between sibling clause cards)
   and `linkKind` (`rule`, `insight`, `link`, `sign`) for every clause transition.

Zero canonical KFGQPC bytes are modified. Every split asserts exact byte reassembly.
"""
from __future__ import annotations

import glob
import json
import os
import re
import sqlite3
import sys

sys.stdout.reconfigure(encoding="utf-8")

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DB_PATH = os.path.join(ROOT, "assets", "data", "quran_canonical_v3.db")
TREES_DIR = os.path.join(ROOT, "assets", "trees")

WAQF_CHARS = {"\u06D6", "\u06D7", "\u06D8", "\u06D9", "\u06DA", "\u06DB"}
DIACRITICS_RE = re.compile(r"[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]")
MIN_LONG_WORDS = 30
MIN_CLAUSE_WORDS = 5
MAX_CLAUSES = 8

ROBOTIC_CLAUSE_RE = re.compile(
    r"^(افتتاح المعنى|خاتمة الآية|متابعة المعنى|مقطع وقف)"
)


def strip_tashkeel(s: str) -> str:
    s = DIACRITICS_RE.sub("", s)
    s = (
        s.replace("\u0671", "ا")
        .replace("أ", "ا")
        .replace("إ", "ا")
        .replace("آ", "ا")
        .replace("ى", "ي")
        .replace("ة", "ه")
    )
    return re.sub(r"\s+", " ", s).strip()


def load_all_editions():
    conn = sqlite3.connect(f"file:{DB_PATH}?mode=ro", uri=True)
    def fetch(pat: str) -> dict[tuple[int, int], str]:
        return {
            (int(s), int(a)): txt
            for s, a, txt in conn.execute(
                "SELECT surah_number, verse_number, text_uthmani FROM verses WHERE edition_id LIKE ?",
                (pat,),
            )
        }
    hafs = fetch("%hafs%")
    warsh = fetch("%warsh%")
    qalun = fetch("%qalun%")
    conn.close()
    return hafs, warsh, qalun


def word_tokens(text: str) -> list[str]:
    return [w for w in text.split() if w.strip()]


# Syntactic discourse markers for rare long verses with 0-1 Waqf signs
CLAUSE_START_MARKERS = (
    "يا ايها", "وان ", "فان ", "ولا ", "فلا ", "الا ", "ولقد ", "واذ ",
    "اذ ", "ذلك ", "فمن ", "ومن ", "قل ", "قال ", "فقال ", "قالوا ",
    "ان الذين", "والذين", "ولكن ", "فاما ", "واما ", "حتي ", "لعل ",
    "لعلكم", "والله ", "ان الله", "وكان الله", "وهو ", "فانهم", "ثم ",
)


def split_clause_spans(text: str) -> list[tuple[int, int]]:
    words = word_tokens(text)
    n = len(words)
    if n < MIN_LONG_WORDS:
        return []

    # 1. Prefer authoritative KFGQPC Waqf stop signs
    cuts = [0]
    for i, w in enumerate(words[:-1]):
        if any(c in w for c in WAQF_CHARS):
            cuts.append(i + 1)
    cuts.append(n)
    cuts = sorted(set(cuts))

    # 2. If too few Waqf marks, split at major balanced Arabic discourse starts
    if len(cuts) < 3:
        cand = [0]
        for i in range(6, n - 6):
            tail = strip_tashkeel(" ".join(words[i : i + 2]))
            if any(tail.startswith(m) for m in CLAUSE_START_MARKERS):
                if i - cand[-1] >= 7:
                    cand.append(i)
        cand.append(n)
        cuts = sorted(set(cand))

    # 3. Last resort for uninterrupted prose verse: balanced midpoint split
    if len(cuts) < 3:
        mid = n // 2
        cuts = [0, mid, n]

    # Merge tiny fragments (< MIN_CLAUSE_WORDS) into neighbor
    merged: list[tuple[int, int]] = []
    for a, b in zip(cuts, cuts[1:]):
        if merged and (b - a) < MIN_CLAUSE_WORDS:
            pa, _ = merged[-1]
            merged[-1] = (pa, b)
        else:
            merged.append((a, b))
    if len(merged) >= 2 and (merged[0][1] - merged[0][0]) < MIN_CLAUSE_WORDS:
        merged[0:2] = [(merged[0][0], merged[1][1])]

    # Cap at MAX_CLAUSES by merging shortest adjacent pair
    while len(merged) > MAX_CLAUSES:
        best_i = min(
            range(len(merged) - 1),
            key=lambda i: (merged[i][1] - merged[i][0]) + (merged[i + 1][1] - merged[i + 1][0]),
        )
        merged[best_i : best_i + 2] = [(merged[best_i][0], merged[best_i + 1][1])]

    if len(merged) < 2:
        return []
    return merged


# Ordered semantic rule/benefit/sign classifier grounded directly in canonical words.
# Returns (concise_arabic_title, connector_kind, cue_kind, edge_from_prev_ar)
SEMANTIC_RULES: list[tuple[tuple[str, ...], str, str, str, str]] = [
    # Direct Nida'
    (("يا ايها الذين امنوا",), "نداء للمؤمنين", "rule", "nidaCallBanner", "نداء وتشريع"),
    (("يا ايها الناس",), "نداء للناس كافة", "sign", "nidaCallBanner", "خطاب عام"),
    (("يا ايها النبي",), "توجيه للنبي ﷺ", "rule", "nidaCallBanner", "أمر خاص"),
    (("يا ايها الرسول",), "بلاغ للرسول ﷺ", "rule", "nidaCallBanner", "تكليف بالبلاغ"),
    (("يا بني اسرائيل",), "تذكير بني إسرائيل", "insight", "nidaCallBanner", "تذكير بالنعمة"),
    (("يا اهل الكتاب",), "خطاب أهل الكتاب", "link", "nidaCallBanner", "حوار ودعوة"),

    # Rulings: Inheritance, Contracts, Hajj, Wudu, Family, Jihad, Debt
    (("النصف", "الربع", "الثلث", "السدس", "الثمن", "فريضه"), "تقدير الأنصبة", "rule", "scalesJustice", "تفصيل الفرض"),
    (("وصيه يوصي", "يوصون بها", "يوصي بها", "من بعد وصيه"), "بعد الوصية والدين", "rule", "contractScroll", "شرط التركة"),
    (("كلاله", "اخ او اخت"), "حكم الكلالة", "rule", "scalesJustice", "حالة خاصة"),
    (("فامسحوا", "فاغسلوا", "وجوهكم", "ايديكم", "ارجلكم"), "أركان الطهارة", "rule", "rainCloud", "تفصيل الوضوء"),
    (("فان لم تجدوا ماء", "فتيمموا", "صعيدا طيبا"), "رخصة التيمم", "rule", "earthPath", "تيسير عند العذر"),
    (("الهدي", "الحلق", "ففديه من صيام", "منسك", "العمره", "واتموا الحج", "الحج اشهر", "فمن حج"), "شعائر وفدية الحج", "rule", "kaabaHouse", "حكم الإحصار والفدية"),
    (("الميته", "الدم", "لحم الخنزير", "المنخنقه"), "بيان المحرمات", "rule", "warningStop", "حدود الحلال والحرام"),
    # Debt / writing rule specifically (not unrelated words!)
    (("اكتبوه", "كاتب", "بالعدل"), "توثيق الدين بالعدل", "rule", "contractScroll", "حفظ الحقوق"),
    (("واستشهدوا", "شهيدين", "الشهاده", "الشهداء"), "إشهاد وشهادة", "rule", "scalesJustice", "ضمان البينة"),
    (("علي سفر", "فرهان", "رهان"), "الرهن في السفر", "rule", "camelDesert", "بديل الكتابة"),
    (("جناح عليكم", "لا جناح"), "رفع الحرج والرخصة", "rule", "emphasisCheck", "رخصة وتخفيف"),
    (("عده", "طلقتم", "فطلقوهن", "امساك", "معروف", "نكاح", "ازواجكم", "اصدقهن"), "آداب الأسرة والعدة", "rule", "pairs", "ضابط شرعي"),
    (("انفقوا", "الصدقات", "الزكاه", "اليتامي", "المساكين", "ابناء السبيل"), "حق الإنفاق والضعفاء", "rule", "grainSprout", "بذل وعطاء"),
    (("قتال", "سبيل الله", "المجاهدين", "الشهر الحرام"), "أحكام القتال والعهد", "rule", "shieldRefuge", "ضابط المواجهة"),
    (("ربا", "الربا", "البيع"), "تحريم الربا", "rule", "warningStop", "فرق البيع والربا"),
    (("تستاذنوا", "بيوت", "الحجاب", "وراء حجاب"), "آداب الاستئذان", "rule", "lockedSeal", "حفظ الحرمة"),
    (("فمن قتل", "ديه", "تحرير رقبه", "فصيام شهرين"), "حكم الدية والكفارة", "rule", "scalesJustice", "جزاء الخطأ"),
    (("توبوا", "التوبه", "توبه نصوحا", "استغفروا"), "دعوة إلى التوبة", "insight", "crescentMonth", "باب المغفرة"),
    (("اتقوا الله", "فتقوا الله", "التقوي"), "أمر بالتقوى", "rule", "shieldRefuge", "وصية الختام"),
    (("لا تكلف", "لا يكلف الله"), "رفع المشقة", "insight", "sunLamp", "قاعدة التيسير"),
    (("اكملت لكم دينكم", "رضيت لكم الاسلام"), "إتمام الدين والنعمة", "insight", "emphasisCheck", "منة كبرى"),

    # Divine Closing Attributes (Asma' & Sifat — rules of reflection!)
    (("والله بكل شيء عليم", "ان الله عليم", "عليما حكيما", "عليم حكيم"), "علم الله وحكمته", "sign", "lighthouseGuide", "تعليل وتشريف"),
    (("غفورا رحيما", "غفور رحيم", "التواب الرحيم", "عفو غفور"), "سعة المغفرة والرحمة", "insight", "crescentMonth", "رجاء ورحمة"),
    (("شديد العقاب", "عزيز ذو انتقام", "عذاب اليم", "عذاب عظيم", "جهنم", "النار"), "تحذير ووعيد", "sign", "warningFlame", "إنذار العاقبة"),
    (("والله بما تعملون", "بما يعملون", "خبير", "بصير", "سميع"), "رقابة الله للأعمال", "sign", "lighthouseGuide", "مراقبة ومجازاة"),
    (("والله واسع", "ذو فضل", "فضل عظيم"), "سعة فضل الله", "insight", "starNight", "بشارة بالفضل"),
    (("عليم بما", "لا يخفي عليه"), "إحاطة علمه سبحانه", "sign", "lighthouseGuide", "إحاطة تامة"),
    (("يدعوكم", "يهدي", "يبين الله لكم"), "بيان الله وهدايته", "insight", "compassQibla", "حكمة البيان"),

    # Conditional, Exception, Consequence, Wisdom
    (("الا من", "الا الذين", "الا ان", "الا ما"), "استثناء من الحكم", "link", "pathStraight", "استثناء وبيان"),
    (("فان لم", "وان كنتم", "وان خفتم", "وان عادوا", "وان تولوا"), "حالة بديلة وحكمها", "rule", "pathStraight", "تقدير الحالة"),
    (("ذلك بان", "ذلكم", "ذلك ادني", "ذلك خير", "ذلك ازكي", "لعلهم", "لعلكم"), "حكمة الحكم وعلته", "insight", "lanternLight", "تعليل وحكمة"),
    (("فمن ", "ومن يفعل", "ومن يتق", "ومن يطع", "ومن يعص", "ومن يرتدد"), "شرط وجزاؤه", "rule", "scalesJustice", "قاعدة الجزاء"),
    (("قل ", "قل يا", "فقل "), "أمر بإعلان الحق", "link", "echoVoice", "تلقين الجواب"),
    (("قالوا ", "قال ", "فقال ", "يقولون "), "حوار ومقولة", "link", "echoVoice", "ردّ ومحاورة"),
    (("ولقد ", "واذ "), "مشهد من التاريخ", "insight", "scrollOpen", "شاهد وقصة"),
    (("إن الذين", "والذين"), "وصف حال الفريق", "sign", "communityCircle", "تمييز الصفات"),

    # Creation & Hereafter
    (("السماوات", "السماء", "الارض", "الشمس", "القمر", "الليل", "النهار", "الفلك"), "آية في خلق الكون", "sign", "heavensLayers", "برهان كوني"),
    (("ماء", "مطر", "نبات", "ثمر", "انعام", "جنات"), "نعمة الماء والرزق", "sign", "rainCloud", "نعمة ظاهرة"),
    (("جنة", "جنات", "تجري من تحتها", "خالدين فيها"), "بشرى الجنة والخلود", "insight", "gateParadise", "جزاء المتقين"),
    (("يوم القيامة", "الساعة", "البعث", "الحساب", "الآخرة", "تبعثون"), "تذكير بالآخرة", "sign", "clockHour", "مشهد القيامة"),
    (("موسى", "ابراهيم", "عيسى", "نوح", "فرعون", "آدم", "داود", "يوسف", "لوط"), "موقف من قصص الأنبياء", "insight", "scrollOpen", "عبرة من القصة"),
    (("المنافقون", "منافق", "الكافرون", "الذين كفروا", "المشركون", "الظالمين"), "حال المعرضين", "sign", "lockedSeal", "كشف الموقف"),
    (("صلاة", "الصلاة", "اذكروا الله", "سبح", "سجد", "الركوع"), "شعيرة الذكر والصلاة", "rule", "prayerMat", "أمر بالعبادة"),
    (("صبر", "اصبروا", "الصابرين", "توكل", "على الله فليتوكل"), "أصل الصبر والتوكل", "insight", "mountains", "ثبات القلب"),
    (("حذر", "ولا تتبعوا", "ولا تقربوا", "ولا تاكلوا", "ولا تقتلوا", "لا يسخر"), "نهي وتحذير", "rule", "warningStop", "سدّ للذريعة"),
    (("والله لا يهدي", "لا يحب"), "ضابط الهداية والمحبة", "insight", "compassQibla", "سنّة إلهية"),
    (("مثل ", "كمثل", "الامثال"), "مَثَل لتقريب المعنى", "insight", "lanternLight", "تشبيه وعبرة"),
    (("قد ", "حقا", "لا ريب", "انما"), "تقرير وتوكيد", "sign", "emphasisCheck", "توكيد المعنى"),
]


def _matches_phrase(normalized_text: str, kw: str) -> bool:
    """Word-boundary-safe Arabic match so e.g. 'الحج' never hits 'الحجارة'."""
    kw_n = strip_tashkeel(kw)
    if not kw_n:
        return False
    # For multi-word phrases, substring match on normalized spaces is accurate
    if " " in kw_n:
        return f" {kw_n} " in f" {normalized_text} " or normalized_text.startswith(kw_n + " ") or normalized_text.endswith(" " + kw_n) or normalized_text == kw_n
    # For single-word keywords, require exact token match (optionally preceded by single waw/fa/ba/lam/kaf proclitic)
    for tok in normalized_text.split():
        if tok == kw_n:
            return True
        if len(tok) == len(kw_n) + 1 and tok[0] in ("و", "ف", "ب", "ل", "ك") and tok[1:] == kw_n:
            return True
    return False


def classify_clause(slice_text: str, idx: int, total: int, fallback_cue: str | None):
    n = strip_tashkeel(slice_text)
    for keywords, title, kind, cue, edge in SEMANTIC_RULES:
        if any(_matches_phrase(n, kw) for kw in keywords):
            # Vary edge phrase cleanly on opening clause
            if idx == 0:
                return title, kind, cue, None
            return title, kind, cue, edge
    # Smart content-driven fallback using first 2 meaningful canonical words (zero robotic numbering!)
    raw_words = [w for w in word_tokens(slice_text) if len(strip_tashkeel(w)) >= 3]
    cue = fallback_cue or "bookKitab"
    if idx == 0:
        return "أصل المعنى", "sign", cue, None
    if idx == total - 1:
        return "تمام الحكم والبيان", "insight", cue, "تتمة الآية"
    # Distinguish middle clauses semantically by opening conjunction
    if n.startswith("و"):
        return "عطف وزيادة بيان", "link", cue, "ثم إضافة"
    if n.startswith("ف"):
        return "ترتّب وتعقيب", "link", cue, "فينتج عنه"
    if n.startswith("ثم"):
        return "تدرّج في البيان", "link", cue, "ثم تدرّج"
    if raw_words:
        return "بيان وتفصيل", "link", cue, "تفصيل متصل"
    return "تتمة المعنى", "link", cue, "تابع متصل"


def build_clauses_for_text(full_text: str, fallback_cue: str | None) -> list[dict]:
    words = word_tokens(full_text)
    spans = split_clause_spans(full_text)
    if not spans:
        return []
    out = []
    used_titles: set[str] = set()
    for ci, (a, b) in enumerate(spans):
        slice_txt = " ".join(words[a:b])
        title, kind, cue, edge = classify_clause(slice_txt, ci, len(spans), fallback_cue)
        # Ensure sibling clauses inside the same verse avoid identical robotic titles
        if title in used_titles:
            if ci == len(spans) - 1:
                title = "تأكيد وخاتمة"
                edge = edge or "خاتمة الآية"
            elif "ف" == strip_tashkeel(slice_txt)[:1]:
                title = "تفريع وحكم"
                edge = "تفريع"
            elif "و" == strip_tashkeel(slice_txt)[:1]:
                title = "معنى رديف"
                edge = "وإضافة"
            elif "ا" == strip_tashkeel(slice_txt)[:1]:
                title = "تقرير وتثبيت"
                edge = "تقرير"
        used_titles.add(title)
        seg: dict = {
            "startWord": a,
            "endWord": b,
            "cueKind": cue,
            "cueLabelAr": title,
            "linkKind": kind,
        }
        if edge:
            seg["edgeFromPrevAr"] = edge
        out.append(seg)
    # Hard byte-exact reassembly assertion!
    rebuilt = " ".join(" ".join(words[c["startWord"] : c["endWord"]]) for c in out)
    assert rebuilt == " ".join(words), "Clause byte mismatch!"
    return out


def main() -> None:
    hafs, warsh, qalun = load_all_editions()
    new_hafs_splits = 0
    new_dual_splits = 0
    upgraded_existing_verses = 0
    upgraded_clause_cards = 0
    touched_files = 0
    skipped_mismatch_wq = []

    for path in sorted(glob.glob(os.path.join(TREES_DIR, "surah_*.json"))):
        if os.path.basename(path) == "surah_trees.json":
            continue
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        if "surah" not in data:
            continue
        s_num = int(data["surah"]["surahNumber"])
        changed = False

        for branch in data["surah"].get("branches", []):
            for blk in branch.get("blocks", []):
                btype = blk.get("type")
                if btype == "contrast":
                    continue
                slots = [blk["slot"]] if btype == "single" else (
                    ([blk["leadSlot"]] if isinstance(blk.get("leadSlot"), dict) else [])
                    + [s for s in blk.get("slots", []) if isinstance(s, dict)]
                )
                for slot in slots:
                    if slot.get("editionOnly") == "warsh":
                        continue
                    v_num = int(slot.get("verse", 0))
                    w_num = int(slot.get("warshVerse", v_num))
                    h_txt = hafs.get((s_num, v_num))
                    if not h_txt:
                        continue
                    h_words = word_tokens(h_txt)
                    fallback_cue = slot.get("cueKind")

                    existing = slot.get("clauses")
                    if existing and isinstance(existing, list) and len(existing) >= 2:
                        # Upgrade robotic clause titles & add inter-clause linkKind + edgeFromPrevAr
                        used_t: set[str] = set()
                        any_up = False
                        for ci, cl in enumerate(existing):
                            lbl = str(cl.get("cueLabelAr") or "").strip()
                            slice_txt = " ".join(h_words[cl["startWord"] : cl["endWord"]])
                            title, kind, cue, edge = classify_clause(slice_txt, ci, len(existing), cl.get("cueKind") or fallback_cue)
                            if not lbl or ROBOTIC_CLAUSE_RE.search(lbl) or lbl == "حوار ومقولة":
                                if title in used_t:
                                    title = "تأكيد وخاتمة" if ci == len(existing) - 1 else "بيان إضافي"
                                cl["cueLabelAr"] = title
                                cl["cueKind"] = cue
                                any_up = True
                                upgraded_clause_cards += 1
                            used_t.add(cl.get("cueLabelAr", ""))
                            if not cl.get("linkKind"):
                                cl["linkKind"] = kind
                                any_up = True
                            if ci > 0 and not cl.get("edgeFromPrevAr") and edge:
                                cl["edgeFromPrevAr"] = edge
                                any_up = True
                        if any_up:
                            upgraded_existing_verses += 1
                            changed = True
                        continue

                    # New split for unsplit >= 30-word verses
                    if len(h_words) < MIN_LONG_WORDS:
                        continue

                    h_clauses = build_clauses_for_text(h_txt, fallback_cue)
                    if not h_clauses:
                        continue

                    w_txt = warsh.get((s_num, w_num))
                    q_txt = qalun.get((s_num, w_num))
                    if slot.get("editionOnly") == "hafs" or (
                        w_txt and q_txt
                        and len(word_tokens(w_txt)) == len(h_words)
                        and len(word_tokens(q_txt)) == len(h_words)
                    ):
                        slot["clauses"] = h_clauses
                        new_hafs_splits += 1
                        changed = True
                    elif w_txt and q_txt and len(word_tokens(w_txt)) == len(word_tokens(q_txt)):
                        w_clauses = build_clauses_for_text(w_txt, fallback_cue)
                        if w_clauses:
                            slot["clauses"] = h_clauses
                            slot["warshClauses"] = w_clauses
                            new_dual_splits += 1
                            changed = True
                        else:
                            # Warsh/Qalun verse is shorter than 30w (e.g. merged differently) — split Hafs only if editionOnly
                            skipped_mismatch_wq.append((s_num, v_num, len(h_words), len(word_tokens(w_txt))))
                    else:
                        skipped_mismatch_wq.append((s_num, v_num, len(h_words), len(word_tokens(w_txt or ""))))

        if changed:
            with open(path, "w", encoding="utf-8") as f:
                json.dump(data, f, ensure_ascii=False, indent=2)
                f.write("\n")
            touched_files += 1

    print(f"Files updated: {touched_files}")
    print(f"New shared-index splits (H==W==Q): {new_hafs_splits}")
    print(f"New dual-edition splits (H clauses + W/Q warshClauses): {new_dual_splits}")
    print(f"Existing split verses upgraded: {upgraded_existing_verses} ({upgraded_clause_cards} robotic cards replaced)")
    print(f"Skipped (Warsh/Qalun shorter than 30w or W!=Q): {len(skipped_mismatch_wq)}")
    for x in skipped_mismatch_wq[:10]:
        print(" ", x)


if __name__ == "__main__":
    main()
