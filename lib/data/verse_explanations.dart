/// Concise plain-language meanings and Gharib al-Qur'an word glosses for Surahs 78 & 79.
/// ZERO canonical Quran verses are duplicated here — all verse text loads strictly from
/// verified immutable KFGQPC CanonicalVerse JSON assets.
///
/// Edition-aware: Surah 79 Hafs 37–38 aligns to Warsh 37 (Madani II).
class GharibGloss {
  const GharibGloss(this.word, this.meaning);
  final String word;
  final String meaning;
}

class VerseStudyNote {
  const VerseStudyNote({
    required this.shortMeaningAr,
    this.gharib = const [],
    this.sourceLabelAr = 'مستند إلى: المختصر في تفسير القرآن الكريم وكتب غريب القرآن',
    this.reviewNoticeAr = 'مسودة مساعدة — قيد المراجعة العلمية المعتمدة قبل الإطلاق العام',
  });

  final String shortMeaningAr;
  final List<GharibGloss> gharib;
  final String sourceLabelAr;
  final String reviewNoticeAr;
}

VerseStudyNote? lookupVerseStudyNote({
  required int surahNumber,
  required bool isWarsh,
  required int verseNumber,
}) {
  if (surahNumber == 78) {
    return _surah78Notes[verseNumber];
  }
  if (surahNumber == 79) {
    // Convert Warsh Madani II (45 verses) back to canonical note key (Hafs Kufi index)
    final key = isWarsh && verseNumber >= 38 ? verseNumber + 1 : verseNumber;
    if (isWarsh && verseNumber == 37) {
      return const VerseStudyNote(
        shortMeaningAr: 'فأما من جاوز الحد في الكفر والمعصية وآثر الدنيا الفانية على الآخرة الباقية.',
        gharib: [
          GharibGloss('طَغَىٰ', 'تجاوز الحدّ في الكفر والعصيان.'),
          GharibGloss('ءَاثَرَ', 'فضّل واختار الدنيا على الآخرة.'),
        ],
      );
    }
    return _surah79Notes[key];
  }
  return null;
}

const Map<int, VerseStudyNote> _surah78Notes = {
  1: VerseStudyNote(
    shortMeaningAr: 'استفهام تعجّبي وتوبيخي: عن أيّ شيء عظيم يتساءل المشركون فيما بينهم؟',
    gharib: [GharibGloss('عَمَّ', 'أصلها: عن ما، أي عن أيّ شيء؟')],
  ),
  2: VerseStudyNote(
    shortMeaningAr: 'عن الخبر العظيم الجليل، وهو القرآن أو يوم البعث بعد الموت.',
    gharib: [GharibGloss('النَّبَإِ', 'الخبر العظيم ذو الشأن والخطر.')],
  ),
  6: VerseStudyNote(
    shortMeaningAr: 'تذكير بنعمة تمهيد الأرض وتذليلها لتصلح للحياة والاستقرار.',
    gharib: [GharibGloss('مِهَادًا', 'ممهدةً فراشًا صالحًا للاستقرار.')],
  ),
  7: VerseStudyNote(
    shortMeaningAr: 'جعل الله الجبال راسيةً تثبّت الأرض كما تثبّت الأوتاد الخيمة.',
    gharib: [GharibGloss('أَوْتَادًا', 'دعائم راسية تثبّت الأرض.')],
  ),
  8: VerseStudyNote(
    shortMeaningAr: 'خلق الله الإنسان أصنافًا: ذكرًا وأنثى، وتنوّعًا يسكن بعضه إلى بعض.',
    gharib: [GharibGloss('أَزْوَاجًا', 'أصنافًا: ذكرًا وأنثى.')],
  ),
  9: VerseStudyNote(
    shortMeaningAr: 'جعل النوم راحةً لأبدانكم وانقطاعًا عن التعب لتجديد النشاط.',
    gharib: [GharibGloss('سُبَاتًا', 'راحةً وانقطاعًا عن الحركة والجهد.')],
  ),
  10: VerseStudyNote(
    shortMeaningAr: 'جعل الليل ساترًا بظلامه كما يستر اللباسُ الجسم.',
    gharib: [GharibGloss('لِبَاسًا', 'غطاءً وسترًا بظلامه.')],
  ),
  11: VerseStudyNote(
    shortMeaningAr: 'جعل النهار مضيئًا للسعي والعمل وطلب الرزق.',
    gharib: [GharibGloss('مَعَاشًا', 'وقتًا لطلب الرزق والعمل.')],
  ),
  12: VerseStudyNote(
    shortMeaningAr: 'بنى فوقكم سبع سماوات محكمات قويات لا تصدّع فيها.',
    gharib: [GharibGloss('شِدَادًا', 'قويات متينات محكمة البناء.')],
  ),
  13: VerseStudyNote(
    shortMeaningAr: 'جعل الشمس كالمصباح العظيم المضيء شديد التوقّد والحرارة.',
    gharib: [GharibGloss('وَهَّاجًا', 'متوقّدًا شديد الإضاءة والحرارة.')],
  ),
  14: VerseStudyNote(
    shortMeaningAr: 'أنزل من السحب المملوءة ماءً غزيرًا متدفقًا يحيي به الأرض.',
    gharib: [
      GharibGloss('الْمُعْصِرَاتِ', 'السحب الممتلئة التي حان أن تمطر.'),
      GharibGloss('ثَجَّاجًا', 'منصبًّا بكثرة وتتابع.'),
    ],
  ),
  15: VerseStudyNote(
    shortMeaningAr: 'ليخرج بهذا المطر حبوبًا يُقتات بها ونباتات وعشبًا للأنعام.',
    gharib: [GharibGloss('حَبًّا', 'ما يُقتات به كالقمح والشعير.')],
  ),
  16: VerseStudyNote(
    shortMeaningAr: 'وبساتين كثيفة متشابكة الأشجار والأغصان.',
    gharib: [GharibGloss('أَلْفَافًا', 'ملتفة متشابكة الأغصان لكثرتها.')],
  ),
  17: VerseStudyNote(
    shortMeaningAr: 'إن يوم القيامة الذي يُفصل فيه بين الخلائق له وقت محدّد معلوم.',
    gharib: [GharibGloss('مِيقَاتًا', 'وقتًا وموعدًا محدّدًا لا يتبدل.')],
  ),
  18: VerseStudyNote(
    shortMeaningAr: 'يوم ينفخ إسرافيل في القرن فتأتون للحساب جماعاتٍ متتابعة.',
    gharib: [GharibGloss('أَفْوَاجًا', 'جماعاتٍ وفرقًا كثيرة.')],
  ),
  20: VerseStudyNote(
    shortMeaningAr: 'تُقتلع الجبال وتُسيّر فتتلاشى كالسراب الذي يُخيّل للناظر ماءً.',
    gharib: [GharibGloss('سَرَابًا', 'ما يظهر كالماء من بعيد ولا حقيقة له.')],
  ),
  21: VerseStudyNote(
    shortMeaningAr: 'إن جهنم تترصّد الكافرين وتنتظرهم جزاءً لطغيانهم.',
    gharib: [GharibGloss('مِرْصَادًا', 'موضع رصدٍ وترقّب للمتجاوزين.')],
  ),
  26: VerseStudyNote(
    shortMeaningAr: 'جزاءً موافقًا وعادلًا لما قدّموه من أعمال في الدنيا.',
    gharib: [GharibGloss('وِفَاقًا', 'موافقًا ومكافئًا لعملهم.')],
  ),
  31: VerseStudyNote(
    shortMeaningAr: 'إن للمتقين فوزًا عظيمًا ونجاةً من النار ودخولًا للجنة.',
    gharib: [GharibGloss('مَفَازًا', 'فوزًا وظفرًا ومكان نجاة.')],
  ),
  34: VerseStudyNote(
    shortMeaningAr: 'وكأسًا مملوءةً من شراب الجنة الصافي الطيب.',
    gharib: [GharibGloss('دِهَاقًا', 'مملوءةً متتابعةً.')],
  ),
  38: VerseStudyNote(
    shortMeaningAr: 'يوم يقوم جبريل والملائكة مصطفّين خاشعين لا يتكلمون إلا بإذن الله.',
    gharib: [GharibGloss('صَفًّا', 'مصطفّين في خضوعٍ وهيبة.')],
  ),
};

const Map<int, VerseStudyNote> _surah79Notes = {
  1: VerseStudyNote(
    shortMeaningAr: 'قسم بالملائكة التي تنزع أرواح الكفار نزعًا شديدًا.',
    gharib: [GharibGloss('غَرْقًا', 'نزعًا شديدًا بالغًا.')],
  ),
  2: VerseStudyNote(
    shortMeaningAr: 'والملائكة التي تسلّ أرواح المؤمنين برفقٍ ولين.',
    gharib: [GharibGloss('نَشْطًا', 'سلًّا رفيقًا سهلًا.')],
  ),
  6: VerseStudyNote(
    shortMeaningAr: 'يوم تضطرب الأرض والجبال بالنفخة الأولى.',
    gharib: [GharibGloss('الرَّاجِفَةُ', 'النفخة الأولى التي ترجف لها الأرض.')],
  ),
  7: VerseStudyNote(
    shortMeaningAr: 'تتبعها النفخة الثانية التي يُبعث بها الناس.',
    gharib: [GharibGloss('الرَّادِفَةُ', 'النفخة الثانية اللاحقة للأولى.')],
  ),
  8: VerseStudyNote(
    shortMeaningAr: 'قلوب الكافرين يومئذ مضطربة خائفة من هول الموقف.',
    gharib: [GharibGloss('وَاجِفَةٌ', 'مضطربة شديدة الخوف والقلق.')],
  ),
  13: VerseStudyNote(
    shortMeaningAr: 'فإنما هي صيحة واحدة يُبعث بها جميع الخلائق.',
    gharib: [GharibGloss('زَجْرَةٌ', 'صيحة عظيمة شديدة.')],
  ),
  14: VerseStudyNote(
    shortMeaningAr: 'فإذا هم أحياء مجتمعون على وجه الأرض للحساب.',
    gharib: [GharibGloss('السَّاهِرَةِ', 'وجه الأرض التي يُجمع الناس عليها.')],
  ),
  16: VerseStudyNote(
    shortMeaningAr: 'إذ ناداه ربه في الوادي المبارك المطهّر المسمى طوى.',
    gharib: [GharibGloss('طُوًى', 'اسم الوادي المقدّس عند جبل الطور.')],
  ),
  25: VerseStudyNote(
    shortMeaningAr: 'فأخذه الله عذابًا وعبرةً في الدنيا بالغرق وفي الآخرة بالنار.',
    gharib: [GharibGloss('نَكَالَ', 'عقوبة شديدة تكون عبرةً لغيره.')],
  ),
  27: VerseStudyNote(
    shortMeaningAr: 'أإعادتكم أيها المنكرون أصعب خلقًا أم السماء العظيمة التي بناها الله؟',
    gharib: [GharibGloss('بَنَاهَا', 'أحكم خلقها ورفعها بغير عمد.')],
  ),
  30: VerseStudyNote(
    shortMeaningAr: 'والأرض بعد ذلك بسطها ومهّدها وهيّأها للعيش.',
    gharib: [GharibGloss('دَحَاهَا', 'بسطها ومهّدها وأخرج منها خيراتها.')],
  ),
  32: VerseStudyNote(
    shortMeaningAr: 'وثبّت الجبال في الأرض لئلا تضطرب بمن عليها.',
    gharib: [GharibGloss('أَرْسَاهَا', 'ثبّتها في الأرض ثباتًا راسخًا.')],
  ),
  34: VerseStudyNote(
    shortMeaningAr: 'فإذا جاءت القيامة الداهية العظمى التي تطغى على كل هول.',
    gharib: [GharibGloss('الطَّامَّةُ', 'الشدة العظيمة التي تعلو وتغلب كل شيء.')],
  ),
  37: VerseStudyNote(
    shortMeaningAr: 'فأما من جاوز الحدّ في الكفر والعصيان.',
    gharib: [GharibGloss('طَغَىٰ', 'تجاوز الحدّ في العناد والعصيان.')],
  ),
  38: VerseStudyNote(
    shortMeaningAr: 'وفضّل الدنيا الفانية على الآخرة الباقية.',
    gharib: [GharibGloss('ءَاثَرَ', 'فضّل واختار.')],
  ),
  42: VerseStudyNote(
    shortMeaningAr: 'يسألك المكذبون عن وقت قيام الساعة وموعد وقوعها.',
    gharib: [GharibGloss('مُرْسَاهَا', 'وقت وقوعها وثبوتها.')],
  ),
};
