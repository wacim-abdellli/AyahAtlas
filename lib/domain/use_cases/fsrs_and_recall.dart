import 'dart:math' as math;

import '../models/quran_models.dart';

const String kHafsEditionId = 'kfgqpc-hafs-kufi-v1';
const String kWarshEditionId = 'kfgqpc-warsh-madani2-v1';
const String kQalunEditionId = 'kfgqpc-qalun-madani2-v1';

/// 73 live-verified continuous full-Surah reciters from `mp3quran.net/api/v3/ayat_timing/reads`
/// (47 Hafs Murattal/Mujawwad/Mu'allim + ALL 14 Warsh + ALL 12 Qalun, S2 & S79 verified live).
/// Strict riwaya separation enforces CD-02 (zero silent cross-riwaya substitution).
const List<ReciterInfo> kReciterCatalog = [
  // === HAFS 'AN ASIM (47: live-verified S2=286, S79=46) ===
  ReciterInfo(readId: 123, riwaya: QuranRiwaya.hafs, nameAr: 'مشاري العفاسي', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/mishary-alafasy/r1/'),
  ReciterInfo(readId: 118, riwaya: QuranRiwaya.hafs, nameAr: 'محمود خليل الحصري', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/mahmoud-husary/r1/'),
  ReciterInfo(readId: 112, riwaya: QuranRiwaya.hafs, nameAr: 'محمد صديق المنشاوي', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/muhammad-minshawi/r1/'),
  ReciterInfo(readId: 53, riwaya: QuranRiwaya.hafs, nameAr: 'عبدالباسط عبدالصمد', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/abdulbasit-abdulsamad/r3/'),
  ReciterInfo(readId: 102, riwaya: QuranRiwaya.hafs, nameAr: 'ماهر المعيقلي', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/maher-muaiqly/r1/'),
  ReciterInfo(readId: 92, riwaya: QuranRiwaya.hafs, nameAr: 'ياسر الدوسري', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/yasser-dosari/r1/'),
  ReciterInfo(readId: 86, riwaya: QuranRiwaya.hafs, nameAr: 'ناصر القطامي', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/nasser-qatami/r1/'),
  ReciterInfo(readId: 30, riwaya: QuranRiwaya.hafs, nameAr: 'سعد الغامدي', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/saad-ghamdi/r1/'),
  ReciterInfo(readId: 31, riwaya: QuranRiwaya.hafs, nameAr: 'سعود الشريم', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/saud-shuraim/r1/'),
  ReciterInfo(readId: 54, riwaya: QuranRiwaya.hafs, nameAr: 'عبدالرحمن السديس', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/abdulrahman-sudais/r1/'),
  ReciterInfo(readId: 74, riwaya: QuranRiwaya.hafs, nameAr: 'علي بن عبدالرحمن الحذيفي', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/ali-hudhaifi/r1/'),
  ReciterInfo(readId: 109, riwaya: QuranRiwaya.hafs, nameAr: 'محمد أيوب', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/muhammad-ayyub/r1/'),
  ReciterInfo(readId: 81, riwaya: QuranRiwaya.hafs, nameAr: 'فارس عباد', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/fares-abbad/r1/'),
  ReciterInfo(readId: 4, riwaya: QuranRiwaya.hafs, nameAr: 'أبو بكر الشاطري', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/abubakr-shatri/r1/'),
  ReciterInfo(readId: 24, riwaya: QuranRiwaya.hafs, nameAr: 'خليفة الطنيجي', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/khalifa-tunaiji/r1/'),
  ReciterInfo(readId: 1, riwaya: QuranRiwaya.hafs, nameAr: 'إبراهيم الأخضر', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/ibrahim-akhdar/r1/'),
  ReciterInfo(readId: 5, riwaya: QuranRiwaya.hafs, nameAr: 'أحمد بن علي العجمي', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/ahmad-ajmi/r1/'),
  ReciterInfo(readId: 9, riwaya: QuranRiwaya.hafs, nameAr: 'أحمد نعينع', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/ahmad-naina/r1/'),
  ReciterInfo(readId: 12, riwaya: QuranRiwaya.hafs, nameAr: 'إدريس أبكر', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/idrees-abkar/r1/'),
  ReciterInfo(readId: 13, riwaya: QuranRiwaya.hafs, nameAr: 'الزين محمد أحمد', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/zain-ahmad/r1/'),
  ReciterInfo(readId: 17, riwaya: QuranRiwaya.hafs, nameAr: 'توفيق الصايغ', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/tawfeeq-sayegh/r1/'),
  ReciterInfo(readId: 20, riwaya: QuranRiwaya.hafs, nameAr: 'خالد الجليل', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/khalid-jalil/r1/'),
  ReciterInfo(readId: 21, riwaya: QuranRiwaya.hafs, nameAr: 'خالد القحطاني', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/khalid-qahtani/r1/'),
  ReciterInfo(readId: 36, riwaya: QuranRiwaya.hafs, nameAr: 'سيد رمضان', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/sayed-ramadan/r1/'),
  ReciterInfo(readId: 43, riwaya: QuranRiwaya.hafs, nameAr: 'صلاح البدير', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/salah-budair/r1/'),
  ReciterInfo(readId: 46, riwaya: QuranRiwaya.hafs, nameAr: 'صلاح بو خاطر', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/salah-bukhatir/r1/'),
  ReciterInfo(readId: 60, riwaya: QuranRiwaya.hafs, nameAr: 'عبدالله بصفر', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/abdullah-basfar/r1/'),
  ReciterInfo(readId: 62, riwaya: QuranRiwaya.hafs, nameAr: 'عبدالله عواد الجهني', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/abdullah-juhani/r1/'),
  ReciterInfo(readId: 72, riwaya: QuranRiwaya.hafs, nameAr: 'عبدالولي الأركاني', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/abdulwali-arkani/r1/'),
  ReciterInfo(readId: 89, riwaya: QuranRiwaya.hafs, nameAr: 'هاني الرفاعي', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/hani-rifai/r1/'),
  ReciterInfo(readId: 107, riwaya: QuranRiwaya.hafs, nameAr: 'محمد اللحيدان', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/muhammad-luhaidan/r1/'),
  ReciterInfo(readId: 111, riwaya: QuranRiwaya.hafs, nameAr: 'محمد جبريل', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/muhammad-jibreel/r1/'),
  ReciterInfo(readId: 115, riwaya: QuranRiwaya.hafs, nameAr: 'محمد عبدالكريم', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/muhammad-abdulkareem/r1/'),
  ReciterInfo(readId: 125, riwaya: QuranRiwaya.hafs, nameAr: 'مصطفى إسماعيل', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/mustafa-ismail/r1/'),
  ReciterInfo(readId: 139, riwaya: QuranRiwaya.hafs, nameAr: 'ماجد الزامل', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/majed-zamil/r1/'),
  ReciterInfo(readId: 152, riwaya: QuranRiwaya.hafs, nameAr: 'ياسر سلامة', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/yasser-salama/r1/'),
  ReciterInfo(readId: 219, riwaya: QuranRiwaya.hafs, nameAr: 'وديع اليمني', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/wadee-yamani/r1/'),
  ReciterInfo(readId: 221, riwaya: QuranRiwaya.hafs, nameAr: 'رعد محمد الكردي', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/raad-kurdi/r1/'),
  ReciterInfo(readId: 225, riwaya: QuranRiwaya.hafs, nameAr: 'عبدالرحمن العوسي', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/abdulrahman-oosi/r1/'),
  ReciterInfo(readId: 245, riwaya: QuranRiwaya.hafs, nameAr: 'منصور السالمي', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/mansour-salimi/r1/'),
  ReciterInfo(readId: 253, riwaya: QuranRiwaya.hafs, nameAr: 'إسلام صبحي', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/islam-sobhi/r1/'),
  ReciterInfo(readId: 51, riwaya: QuranRiwaya.hafs, nameAr: 'عبدالباسط عبدالصمد', styleAr: 'مجود', serverUrl: 'https://cdn.mp3quran.net/audio/abdulbasit-abdulsamad/r1/'),
  ReciterInfo(readId: 113, riwaya: QuranRiwaya.hafs, nameAr: 'محمد صديق المنشاوي', styleAr: 'مجود', serverUrl: 'https://cdn.mp3quran.net/audio/muhammad-minshawi/r2/'),
  ReciterInfo(readId: 119, riwaya: QuranRiwaya.hafs, nameAr: 'محمود خليل الحصري', styleAr: 'مجود', serverUrl: 'https://cdn.mp3quran.net/audio/mahmoud-husary/r2/'),
  ReciterInfo(readId: 288, riwaya: QuranRiwaya.hafs, nameAr: 'مصطفى إسماعيل', styleAr: 'مجود', serverUrl: 'https://cdn.mp3quran.net/audio/mustafa-ismail/r2/'),
  ReciterInfo(readId: 114, riwaya: QuranRiwaya.hafs, nameAr: 'محمد صديق المنشاوي', styleAr: 'معلم', serverUrl: 'https://cdn.mp3quran.net/audio/muhammad-minshawi/r3/'),
  ReciterInfo(readId: 332, riwaya: QuranRiwaya.hafs, nameAr: 'محمود خليل الحصري', styleAr: 'معلم', serverUrl: 'https://cdn.mp3quran.net/audio/mahmoud-husary/r6/'),

  // === WARSH 'AN NAFI' (ALL 14 live-verified timed reciters: S2=285, S79=45) ===
  ReciterInfo(readId: 14, riwaya: QuranRiwaya.warsh, nameAr: 'القارئ ياسين الجزائري', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/yassen-jazairi/r1/'),
  ReciterInfo(readId: 120, riwaya: QuranRiwaya.warsh, nameAr: 'محمود خليل الحصري', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/mahmoud-husary/r3/'),
  ReciterInfo(readId: 52, riwaya: QuranRiwaya.warsh, nameAr: 'عبدالباسط عبدالصمد', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/abdulbasit-abdulsamad/r2/'),
  ReciterInfo(readId: 80, riwaya: QuranRiwaya.warsh, nameAr: 'عمر القزابري', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/omar-kazabri/r1/'),
  ReciterInfo(readId: 16, riwaya: QuranRiwaya.warsh, nameAr: 'العيون الكوشي', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/laayoun-kouchi/r1/'),
  ReciterInfo(readId: 27, riwaya: QuranRiwaya.warsh, nameAr: 'رشيد بلعالية', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/rachid-belalia/r1/'),
  ReciterInfo(readId: 178, riwaya: QuranRiwaya.warsh, nameAr: 'إبراهيم الدوسري', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/ibrahim-dosari/r1/'),
  ReciterInfo(readId: 134, riwaya: QuranRiwaya.warsh, nameAr: 'محمد سايد', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/muhammad-saayed/r1/'),
  ReciterInfo(readId: 301, riwaya: QuranRiwaya.warsh, nameAr: 'أحمد ديبان (الأزرق)', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/ahmad-deeban/r7/'),
  ReciterInfo(readId: 264, riwaya: QuranRiwaya.warsh, nameAr: 'يونس اسويلص', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/younes-souilass/r1/'),
  ReciterInfo(readId: 317, riwaya: QuranRiwaya.warsh, nameAr: 'هشام الهراز', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/hicham-lharraz/r1/'),
  ReciterInfo(readId: 104, riwaya: QuranRiwaya.warsh, nameAr: 'محمد الأيراوي', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/muhammad-iraoui/r1/'),
  ReciterInfo(readId: 10920, riwaya: QuranRiwaya.warsh, nameAr: 'عبد المجيب بنكيران', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/abdelmoujib-benkirane/r1/'),
  ReciterInfo(readId: 10926, riwaya: QuranRiwaya.warsh, nameAr: 'مصطفى غربي', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/mustapha-gharbi/r1/'),

  // === QALUN 'AN NAFI' (ALL 12 live-verified timed reciters: S2=285, S79=45) ===
  ReciterInfo(readId: 270, riwaya: QuranRiwaya.qalun, nameAr: 'محمود خليل الحصري', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/mahmoud-husary/r5/'),
  ReciterInfo(readId: 75, riwaya: QuranRiwaya.qalun, nameAr: 'علي بن عبدالرحمن الحذيفي', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/ali-hudhaifi/r2/'),
  ReciterInfo(readId: 199, riwaya: QuranRiwaya.qalun, nameAr: 'أحمد الطرابلسي', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/ahmad-tarabulsi/r1/'),
  ReciterInfo(readId: 208, riwaya: QuranRiwaya.qalun, nameAr: 'الدوكالي محمد العالم', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/dokali-alim/r1/'),
  ReciterInfo(readId: 212, riwaya: QuranRiwaya.qalun, nameAr: 'طارق عبدالغني دعوب', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/tareq-daawob/r1/'),
  ReciterInfo(readId: 91, riwaya: QuranRiwaya.qalun, nameAr: 'وليد النائحي', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/waleed-naehi/r1/'),
  ReciterInfo(readId: 274, riwaya: QuranRiwaya.qalun, nameAr: 'محمد أبو سنينة', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/muhammad-abusnaina/r1/'),
  ReciterInfo(readId: 275, riwaya: QuranRiwaya.qalun, nameAr: 'محمد الأمين قنيوة', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/muhammad-qeniwa/r1/'),
  ReciterInfo(readId: 280, riwaya: QuranRiwaya.qalun, nameAr: 'أحمد ديبان', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/ahmad-deeban/r5/'),
  ReciterInfo(readId: 287, riwaya: QuranRiwaya.qalun, nameAr: 'مروان العكري', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/marwan-akri/r1/'),
  ReciterInfo(readId: 291, riwaya: QuranRiwaya.qalun, nameAr: 'إبراهيم كشيدان', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/ibrahim-kshidan/r1/'),
  ReciterInfo(readId: 10927, riwaya: QuranRiwaya.qalun, nameAr: 'نور الدين المسلاتي', styleAr: 'مرتل', serverUrl: 'https://cdn.mp3quran.net/audio/nour-al-din-al-maslati/r1/'),
];

List<ReciterInfo> recitersForRiwaya(QuranRiwaya riwaya) =>
    kReciterCatalog.where((r) => r.riwaya == riwaya).toList();

ReciterInfo resolveReciterForRiwaya(QuranRiwaya riwaya, {int? preferredReadId}) {
  final list = recitersForRiwaya(riwaya);
  if (preferredReadId != null) {
    for (final r in list) {
      if (r.readId == preferredReadId) return r;
    }
  }
  return list.first;
}

const List<AudioEdition> kAudioRegistry = [
  AudioEdition(
    audioEditionId: 'everyayah-hafs-husary-64',
    reciterNameAr: 'محمود خليل الحصري',
    editionId: kHafsEditionId,
    baseUrl: 'https://everyayah.com/data/Husary_64kbps/',
    boundaryAuditOk: true,
  ),
  AudioEdition(
    audioEditionId: 'everyayah-warsh-abdulbasit-128',
    reciterNameAr: 'عبد الباسط عبد الصمد (ورش)',
    editionId: kWarshEditionId,
    baseUrl: 'https://everyayah.com/data/warsh/warsh_Abdul_Basit_128kbps/',
    boundaryAuditOk: false, // 50 divergent-count Surahs (incl. 79) locked pending human ear audit!
    // Exact 64 non-divergent Surahs verified live via tool/audit_audio_boundaries.py
    // (hafs_count == warsh_count AND HTTP 200 on 1 & N AND HTTP 404 on N+1, 0 errors):
    auditedSurahs: {
      1, 3, 7, 10, 12, 15, 16, 25, 28, 29, 32, 33, 34, 37, 43, 48, 49, 50, 51, 54,
      59, 60, 61, 62, 63, 64, 65, 66, 68, 69, 70, 72, 76, 77, 78, 80, 81, 82, 83,
      84, 85, 86, 87, 88, 90, 91, 92, 93, 94, 95, 97, 98, 100, 102, 103, 104, 105,
      108, 109, 110, 111, 112, 113, 114,
    },
  ),
];

/// Zero silent fallback: returns unavailable whenever a matching audited audio pack is absent.
/// Supports per-Surah verification (e.g. Surah 78 Warsh 40/40 vs Surah 79 Warsh pending ear audit).
AudioResolution resolveAudioForEdition(String editionId, {int? surahNumber}) {
  final matches = kAudioRegistry.where((a) => a.editionId == editionId).toList();
  if (matches.isEmpty) {
    return const AudioResolution(
      available: false,
      edition: null,
      reasonAr: 'لا تتوفر تلاوة مطابقة لهذه الرواية حاليًا. لن يستبدل التطبيق رواية أخرى أبدًا.',
    );
  }
  final audited = matches
      .where((a) => surahNumber != null ? a.isVerifiedForSurah(surahNumber) : a.boundaryAuditOk)
      .toList();
  if (audited.isEmpty) {
    return const AudioResolution(
      available: false,
      edition: null,
      reasonAr: 'صوت ورش لهذه السورة قيد التدقيق السمعي لمطابقة فواصل الآيات (٤٥ آية). لا استبدال تلقائي بحفص.',
    );
  }
  return AudioResolution(
    available: true,
    edition: audited.first,
    reasonAr: 'تلاوة مطابقة ومعتمدة',
  );
}

/// Normalizes Arabic query text for resilient offline Surah & Quranic verse search.
/// Strips tashkeel/Quranic annotation marks and unifies alef/taa marbuta/yaa forms.
String normalizeArabicForSearch(String input) {
  var s = input
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED\u0640]'), '')
      .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return s;
}

/// Active UI numeral preference (`western` = `1, 2, 3` default; `eastern` = `١, ٢, ٣`).
/// Never applied to canonical KFGQPC Quranic text bytes.
abstract final class AtlasDigits {
  static NumeralStyle style = NumeralStyle.western;
}

String toArabicDigits(Object value) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  final s = value.toString();
  final buf = StringBuffer();
  for (final ch in s.split('')) {
    final code = ch.codeUnitAt(0);
    if (code >= 48 && code <= 57) {
      buf.write(digits[code - 48]);
    } else {
      buf.write(ch);
    }
  }
  return buf.toString();
}

/// Formats numbers for UI display using the selected [NumeralStyle] (defaults to `AtlasDigits.style`,
/// which defaults to Western Arabic numerals `1, 2, 3`).
String formatNum(Object value, {NumeralStyle? style}) {
  final effective = style ?? AtlasDigits.style;
  return effective == NumeralStyle.eastern ? toArabicDigits(value) : value.toString();
}

String formatRangeAr(int start, int end, {NumeralStyle? style}) =>
    '\u2066${formatNum(start, style: style)}–${formatNum(end, style: style)}\u2069';

String formatDurationMmSs(Duration d, {NumeralStyle? style}) {
  final totalSeconds = d.inSeconds < 0 ? 0 : d.inSeconds;
  final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
  final secs = (totalSeconds % 60).toString().padLeft(2, '0');
  return formatNum('$mins:$secs', style: style);
}

/// Computes exact character offsets for every whitespace-delimited word token
/// in canonical `text` so `sliceWordRange` preserves EVERY diacritic, NBSP (`\u00A0`),
/// waqf mark, and trailing ayah marker byte-for-byte.
List<int> _wordStartOffsets(String text) {
  final starts = <int>[];
  var i = 0;
  final n = text.length;
  final ws = RegExp(r'\s');
  while (i < n) {
    while (i < n && ws.hasMatch(text[i])) {
      i++;
    }
    if (i < n) {
      starts.add(i);
      while (i < n && !ws.hasMatch(text[i])) {
        i++;
      }
    }
  }
  return starts;
}

/// Non-destructive word-range slice `[startWord, endWord)` preserving exact bytes.
/// Concatenating contiguous slices covering `[0, wordCount)` ALWAYS equals `text`!
String sliceWordRange(String text, int startWord, int endWord) {
  final starts = _wordStartOffsets(text);
  if (starts.isEmpty) return '';
  final clampedStart = startWord.clamp(0, starts.length);
  final clampedEnd = endWord.clamp(clampedStart, starts.length);
  if (clampedStart >= clampedEnd) return '';
  final from = clampedStart == 0 ? 0 : starts[clampedStart];
  final to = clampedEnd >= starts.length ? text.length : starts[clampedEnd];
  return text.substring(from, to);
}

int countCanonicalWords(String text) => _wordStartOffsets(text).length;

/// Non-destructive character-offset split preserving EVERY whitespace & diacritic byte (incl. \u00A0).
(String, String) splitAtLeadingWords(String text, int count) {
  var pos = 0;
  var wordsSeen = 0;
  final len = text.length;
  while (pos < len && wordsSeen < count) {
    // skip leading whitespace
    while (pos < len && RegExp(r'\s').hasMatch(text[pos])) {
      pos++;
    }
    // advance through word chars (stops at ASCII space or NBSP)
    while (pos < len && !RegExp(r'\s').hasMatch(text[pos])) {
      pos++;
    }
    wordsSeen++;
  }
  // include single trailing separator space with prefix boundary check
  while (pos < len && text[pos] == ' ') {
    pos++;
  }
  return (text.substring(0, pos), text.substring(pos));
}

String sliceLeadingWords(String text, int count) => splitAtLeadingWords(text, count).$1.trimRight();

String sliceTrailingWords(String text, int count) {
  final parts = stripTrailingMarkerForDisplay(text)
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '';
  final start = (parts.length - count).clamp(0, parts.length);
  return parts.sublist(start).join(' ');
}

String dropLeadingWords(String text, int count) => splitAtLeadingWords(text, count).$2;

/// Display-only helper: removes KFGQPC's embedded trailing NBSP + Arabic-Indic verse marker
/// so a bubble with an ornate Ayah rosette doesn't display the verse number twice.
/// NEVER mutates stored canonical `textUthmani` or its SHA-256 hash!
String stripTrailingMarkerForDisplay(String text) =>
    text.replaceFirst(RegExp(r'[\u00A0\s]+[\u0660-\u0669]+$'), '').trimRight();

String buildFirstWordsHint(String text) {
  final parts = text.trim().split(RegExp(r'\s+'));
  if (parts.length <= 2) return parts.join(' ');
  return '${parts.take(2).join(' ')} ...';
}

class ClozeToken {
  const ClozeToken({
    required this.word,
    required this.isBlank,
    required this.blankIndex,
  });

  final String word;
  final bool isBlank;
  final int blankIndex;
}

List<ClozeToken> buildClozeTokens(String text, {int step = 2}) {
  final parts = text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (parts.length <= 2) {
    return [for (final w in parts) ClozeToken(word: w, isBlank: false, blankIndex: -1)];
  }
  final out = <ClozeToken>[];
  var blankIdx = 0;
  for (var i = 0; i < parts.length; i++) {
    final hide = i > 0 && i % step == 0;
    out.add(ClozeToken(
      word: parts[i],
      isBlank: hide,
      blankIndex: hide ? blankIdx++ : -1,
    ));
  }
  return out;
}

/// Builds deterministic distractor + correct branch options for a calm "Rabt" (next-branch link) check.
List<TreeBranch> buildRabtOptions({
  required SurahTreeSpec spec,
  required int currentBranchIndex,
}) {
  final nextIdx = currentBranchIndex + 1;
  if (nextIdx >= spec.branches.length) return const [];
  final correct = spec.branches[nextIdx];
  final others = spec.branches
      .where((b) => b.branchId != correct.branchId && b.branchId != spec.branches[currentBranchIndex].branchId)
      .take(2)
      .toList();
  final options = [correct, ...others]
    ..sort((a, b) => a.branchId.compareTo(b.branchId));
  return options;
}

String buildClozeText(String text, {int step = 2}) {
  final parts = text.trim().split(RegExp(r'\s+'));
  if (parts.length <= 2) return text;
  final out = <String>[];
  for (var i = 0; i < parts.length; i++) {
    if (i > 0 && i % step == 0) {
      out.add('______');
    } else {
      out.add(parts[i]);
    }
  }
  return out.join(' ');
}

String masteryLabelAr(MasteryStatus status) => switch (status) {
      MasteryStatus.notStarted => 'لم يبدأ بعد',
      MasteryStatus.currentlyLearning => 'قيد الحفظ',
      MasteryStatus.memorizedSelfAssessed => 'محفوظ (تقييم ذاتي)',
      MasteryStatus.needsRevision => 'يحتاج مراجعة قريبة',
      MasteryStatus.recentlyRevised => 'رُوجِع حديثًا',
      MasteryStatus.stronglyRetained => 'راسخ بأداء متكرر',
    };

String ratingLabelAr(RecallRating rating) => switch (rating) {
      RecallRating.again => 'إعادة',
      RecallRating.hard => 'صعب',
      RecallRating.good => 'جيد',
      RecallRating.easy => 'متقن',
    };

/// Pure Dart FSRS DSR scheduler (gentle recovery avoids SM-2 "ease hell").
(FsrsCardState, int) scheduleNextFsrs(
  FsrsCardState card,
  RecallRating rating,
  DateTime now,
) {
  final r = switch (rating) {
    RecallRating.again => 1,
    RecallRating.hard => 2,
    RecallRating.good => 3,
    RecallRating.easy => 4,
  };
  final first = card.reps == 0 || card.stability == 0;
  double stability;
  double difficulty = card.difficulty;
  var lapses = card.lapses;
  String state = card.state;

  if (first) {
    stability = switch (rating) {
      RecallRating.again => 0.4,
      RecallRating.hard => 1.2,
      RecallRating.good => 3.0,
      RecallRating.easy => 6.5,
    };
    difficulty = (6.2 - (r - 2) * 0.9).clamp(1.0, 10.0);
    state = rating == RecallRating.again ? 'learning' : 'review';
    if (rating == RecallRating.again) lapses += 1;
  } else {
    final elapsedDays = card.lastReviewAt != null
        ? math.max(0.1, now.difference(card.lastReviewAt!).inMinutes / 1440.0)
        : card.stability;
    final retrievability = math.exp(-elapsedDays / math.max(0.5, card.stability));
    difficulty = (card.difficulty - 0.35 * (r - 3)).clamp(1.0, 10.0);

    if (rating == RecallRating.again) {
      stability = math.max(0.5, card.stability * 0.45);
      lapses += 1;
      state = 'relearning';
    } else {
      final hardPenalty = rating == RecallRating.hard ? 0.78 : 1.0;
      final easyBonus = rating == RecallRating.easy ? 1.32 : 1.0;
      final diffFactor = math.max(0.6, 1.55 - difficulty * 0.08);
      final growth = 1 + diffFactor * (1.25 - retrievability * 0.45) * hardPenalty * easyBonus;
      stability = math.min(365.0, math.max(card.stability + 0.5, card.stability * growth));
      state = 'review';
    }
  }

  final intervalDays = rating == RecallRating.again ? 1 : math.max(1, stability.round());
  final next = FsrsCardState(
    targetId: card.targetId,
    surahNumber: card.surahNumber,
    branchId: card.branchId,
    titleAr: card.titleAr,
    stability: double.parse(stability.toStringAsFixed(2)),
    difficulty: double.parse(difficulty.toStringAsFixed(2)),
    reps: card.reps + 1,
    lapses: lapses,
    state: state,
    lastReviewAt: now,
    dueAt: now.add(Duration(days: intervalDays)),
  );
  return (next, intervalDays);
}

MasteryStatus classifyMastery({
  required RecallRating rating,
  required double objectiveAccuracyAvg,
  required int attempts,
}) {
  if (attempts >= 3 && objectiveAccuracyAvg >= 0.85) return MasteryStatus.stronglyRetained;
  if (rating == RecallRating.again || rating == RecallRating.hard) return MasteryStatus.currentlyLearning;
  if (attempts >= 1 && objectiveAccuracyAvg >= 0.75) return MasteryStatus.recentlyRevised;
  return MasteryStatus.memorizedSelfAssessed;
}
