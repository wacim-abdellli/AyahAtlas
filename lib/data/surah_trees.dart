import '../domain/models/quran_models.dart';
import '../ui/core/widgets/ayah_visual_cue.dart';

/// Complete Declarative Tree Mind-Map Structures.
/// ZERO hardcoded Quran text — all verses and shared-stem hubs (أَلَمْ / لِنُخْرِجَ بِهِ)
/// resolve dynamically from verified immutable KFGQPC CanonicalVerse assets!
/// Every thematic verse carries a dignified, palette-matched custom vector cue (`AyahCueKind`)
/// to anchor literal meaning in visual memory (e.g., rain cloud, sun lamp, mountains, lush garden).
const SurahTreeSpec kSurah78Tree = SurahTreeSpec(
  surahNumber: 78,
  nameAr: 'سورة النبأ',
  subtitleAr: 'مرجع التصميم البصري • ٤٠ آية',
  centralThemeAr: 'إثبات البعث والجزاء وبراهين القدرة الإلهية',
  hafsCount: 40,
  warshCount: 40,
  branches: [
    TreeBranch(
      branchId: 'naba-1',
      titleAr: 'التساؤل والإنذار',
      hintAr: 'استفتاح بالتساؤل عن النبأ العظيم والتهديد المؤكّد',
      colorKey: ThematicColorKey.slateTeal,
      headerCue: AyahCueKind.question,
      hafsRange: (1, 5),
      warshRange: (1, 5),
      blocks: [
        SingleBlock(slot: TreeVerseSlot(verse: 1, cueKind: AyahCueKind.question, cueLabelAr: 'تساؤل')),
        SingleBlock(slot: TreeVerseSlot(verse: 2, cueKind: AyahCueKind.bookKitab, cueLabelAr: 'النبأ')),
        SingleBlock(slot: TreeVerseSlot(verse: 3)),
        ForkRowBlock(slots: [
          TreeVerseSlot(verse: 4),
          TreeVerseSlot(verse: 5, cueKind: AyahCueKind.emphasisCheck, cueLabelAr: 'تأكيد'),
        ]),
      ],
    ),
    TreeBranch(
      branchId: 'naba-2',
      titleAr: 'براهين القدرة في الكون',
      hintAr: 'محوران لفظيان مشتركان: أَلَمْ • لِنُخْرِجَ بِهِ',
      colorKey: ThematicColorKey.amberOchre,
      headerCue: AyahCueKind.sunLamp,
      hafsRange: (6, 16),
      warshRange: (6, 16),
      transitionFromPrevAr: 'رد بالبرهان الكوني',
      blocks: [
        // Exact shared-stem hub `أَلَمْ` branching into verses 6, 7, 8!
        ForkRowBlock(
          stemHub: StemHubSpec(fromVerse: 6, leadingWords: 1),
          slots: [
            TreeVerseSlot(verse: 6, skipLeadingWords: 1, cueKind: AyahCueKind.earthPath, cueLabelAr: 'مهادًا'),
            TreeVerseSlot(verse: 7, cueKind: AyahCueKind.mountains, cueLabelAr: 'أوتادًا'),
            TreeVerseSlot(verse: 8, cueKind: AyahCueKind.pairs, cueLabelAr: 'أزواجًا'),
          ],
        ),
        // Sleep, Night & Day
        ForkRowBlock(slots: [
          TreeVerseSlot(verse: 9, cueKind: AyahCueKind.sleepRest, cueLabelAr: 'سباتًا'),
          TreeVerseSlot(verse: 10, cueKind: AyahCueKind.nightMoon, cueLabelAr: 'لباسًا'),
          TreeVerseSlot(verse: 11, cueKind: AyahCueKind.dayDawn, cueLabelAr: 'معاشًا'),
        ]),
        // Seven strong heavens & blazing lamp
        ForkRowBlock(slots: [
          TreeVerseSlot(verse: 12, cueKind: AyahCueKind.heavensLayers, cueLabelAr: 'سبعًا شدادًا'),
          TreeVerseSlot(verse: 13, cueKind: AyahCueKind.sunLamp, cueLabelAr: 'سراجًا وهاجًا'),
        ]),
        // Pouring rain from clouds!
        SingleBlock(slot: TreeVerseSlot(verse: 14, cueKind: AyahCueKind.rainCloud, cueLabelAr: 'ماءً ثجاجًا')),
        // Exact shared-stem hub `لِنُخْرِجَ بِهِ` branching into grain & lush gardens!
        ForkRowBlock(
          stemHub: StemHubSpec(fromVerse: 15, leadingWords: 2),
          slots: [
            TreeVerseSlot(verse: 15, skipLeadingWords: 2, cueKind: AyahCueKind.grainSprout, cueLabelAr: 'حبًا ونباتًا'),
            TreeVerseSlot(verse: 16, cueKind: AyahCueKind.gardenTree, cueLabelAr: 'جناتٍ ألفافًا'),
          ],
        ),
      ],
    ),
    TreeBranch(
      branchId: 'naba-3',
      titleAr: 'مشاهد يوم الفصل',
      hintAr: 'النفخ في الصور وفتح السماء وتسيير الجبال',
      colorKey: ThematicColorKey.indigo,
      headerCue: AyahCueKind.scalesJustice,
      hafsRange: (17, 20),
      warshRange: (17, 20),
      transitionFromPrevAr: 'إثبات يوم الفصل والجزاء',
      blocks: [
        SingleBlock(slot: TreeVerseSlot(verse: 17, cueKind: AyahCueKind.scalesJustice, cueLabelAr: 'ميقاتًا')),
        SingleBlock(slot: TreeVerseSlot(verse: 18, cueKind: AyahCueKind.trumpetHour, cueLabelAr: 'الصور')),
        ForkRowBlock(slots: [
          TreeVerseSlot(verse: 19, cueKind: AyahCueKind.skyGates, cueLabelAr: 'أبوابًا'),
          TreeVerseSlot(verse: 20, cueKind: AyahCueKind.mirageWaves, cueLabelAr: 'سرابًا'),
        ]),
      ],
    ),
    TreeBranch(
      branchId: 'naba-4',
      titleAr: 'مصير الفريقين (تقابل)',
      hintAr: 'تقابل واضح بين مصير الطاغين ومفاز المتقين',
      colorKey: ThematicColorKey.terracotta,
      headerCue: AyahCueKind.scalesJustice,
      hafsRange: (21, 36),
      warshRange: (21, 36),
      transitionFromPrevAr: 'تفصيل الجزاء العادل',
      blocks: [
        ContrastColumnsBlock(
          labelAr: 'تقابل المصيرين',
          rightHeaderAr: 'للطاغين: جهنم',
          rightColor: ThematicColorKey.terracotta,
          rightVerses: [21, 22, 23, 24, 25, 26, 27, 28, 29, 30],
          rightWarshVerses: [21, 22, 23, 24, 25, 26, 27, 28, 29, 30],
          leftHeaderAr: 'للمتقين: مفازًا',
          leftColor: ThematicColorKey.sageGarden,
          leftVerses: [31, 32, 33, 34, 35, 36],
          leftWarshVerses: [31, 32, 33, 34, 35, 36],
        ),
      ],
    ),
    TreeBranch(
      branchId: 'naba-5',
      titleAr: 'عظمة الملك والإنذار الأخير',
      hintAr: 'المشهد المهيب ونداء الاتعاظ والإنذار',
      colorKey: ThematicColorKey.deepGold,
      headerCue: AyahCueKind.ranksMajesty,
      hafsRange: (37, 40),
      warshRange: (37, 40),
      transitionFromPrevAr: 'ختام السورة',
      blocks: [
        SingleBlock(slot: TreeVerseSlot(verse: 37, cueKind: AyahCueKind.heavensLayers, cueLabelAr: 'رب السماوات')),
        SingleBlock(slot: TreeVerseSlot(verse: 38, cueKind: AyahCueKind.ranksMajesty, cueLabelAr: 'صفًا')),
        SingleBlock(slot: TreeVerseSlot(verse: 39, cueKind: AyahCueKind.pathStraight, cueLabelAr: 'مآبًا')),
        SingleBlock(slot: TreeVerseSlot(verse: 40, cueKind: AyahCueKind.hourglassTime, cueLabelAr: 'قريبًا')),
      ],
    ),
  ],
);

const SurahTreeSpec kSurah79Tree = SurahTreeSpec(
  surahNumber: 79,
  nameAr: 'سورة النازعات',
  subtitleAr: 'السورة الرائدة • حفص ٤٦ / ورش ٤٥',
  centralThemeAr: 'تقرير البعث والجزاء والتحذير من الساعة',
  hafsCount: 46,
  warshCount: 45,
  branches: [
    TreeBranch(
      branchId: 'naziat-1',
      titleAr: 'القسم بأحوال الملائكة',
      hintAr: 'قسم عظيم يهيّئ القلب لحقيقة البعث',
      colorKey: ThematicColorKey.slateTeal,
      headerCue: AyahCueKind.angelStream,
      hafsRange: (1, 5),
      warshRange: (1, 5),
      blocks: [
        SingleBlock(slot: TreeVerseSlot(verse: 1, cueKind: AyahCueKind.angelStream, cueLabelAr: 'النازعات')),
        ForkRowBlock(slots: [
          TreeVerseSlot(verse: 2),
          TreeVerseSlot(verse: 3),
        ]),
        ForkRowBlock(slots: [
          TreeVerseSlot(verse: 4),
          TreeVerseSlot(verse: 5),
        ]),
      ],
    ),
    TreeBranch(
      branchId: 'naziat-2',
      titleAr: 'أهوال القيامة وإنكار المكذبين',
      hintAr: 'الراجفة والرادفة وخشوع الأبصار ثم زجرة واحدة',
      colorKey: ThematicColorKey.indigo,
      headerCue: AyahCueKind.heartPulse,
      hafsRange: (6, 14),
      warshRange: (6, 14),
      transitionFromPrevAr: 'بيان المقسم عليه',
      blocks: [
        ForkRowBlock(slots: [
          TreeVerseSlot(verse: 6, cueKind: AyahCueKind.trumpetHour, cueLabelAr: 'الراجفة'),
          TreeVerseSlot(verse: 7),
        ]),
        ForkRowBlock(slots: [
          TreeVerseSlot(verse: 8, cueKind: AyahCueKind.heartPulse, cueLabelAr: 'واجفة'),
          TreeVerseSlot(verse: 9),
        ]),
        SingleBlock(slot: TreeVerseSlot(verse: 10, cueKind: AyahCueKind.question, cueLabelAr: 'إنكار')),
        SingleBlock(slot: TreeVerseSlot(verse: 11, cueKind: AyahCueKind.question)),
        SingleBlock(slot: TreeVerseSlot(verse: 12)),
        ForkRowBlock(slots: [
          TreeVerseSlot(verse: 13, cueKind: AyahCueKind.echoVoice, cueLabelAr: 'زجرة'),
          TreeVerseSlot(verse: 14, cueKind: AyahCueKind.earthPath, cueLabelAr: 'الساهرة'),
        ]),
      ],
    ),
    TreeBranch(
      branchId: 'naziat-3',
      titleAr: 'قصة موسى وفرعون',
      hintAr: 'عبرة تاريخية للطغيان لمن يخشى',
      colorKey: ThematicColorKey.amberOchre,
      headerCue: AyahCueKind.staffSign,
      hafsRange: (15, 26),
      warshRange: (15, 26),
      transitionFromPrevAr: 'عبرة تاريخية للطغيان',
      blocks: [
        SingleBlock(slot: TreeVerseSlot(verse: 15, cueKind: AyahCueKind.question, cueLabelAr: 'تذكير')),
        ForkRowBlock(slots: [
          TreeVerseSlot(verse: 16, cueKind: AyahCueKind.staffSign, cueLabelAr: 'طوى'),
          TreeVerseSlot(verse: 17),
        ]),
        ForkRowBlock(slots: [TreeVerseSlot(verse: 18), TreeVerseSlot(verse: 19)]),
        SingleBlock(slot: TreeVerseSlot(verse: 20, cueKind: AyahCueKind.staffSign, cueLabelAr: 'الآية الكبرى')),
        ForkRowBlock(slots: [TreeVerseSlot(verse: 21), TreeVerseSlot(verse: 22)]),
        ForkRowBlock(slots: [TreeVerseSlot(verse: 23), TreeVerseSlot(verse: 24)]),
        ForkRowBlock(slots: [
          TreeVerseSlot(verse: 25, cueKind: AyahCueKind.warningFlame, cueLabelAr: 'نكال'),
          TreeVerseSlot(verse: 26, cueKind: AyahCueKind.emphasisCheck, cueLabelAr: 'عبرة'),
        ]),
      ],
    ),
    TreeBranch(
      branchId: 'naziat-4',
      titleAr: 'دلائل القدرة في خلق الكون',
      hintAr: 'برهان عقلي على إمكانية إعادة الخلق',
      colorKey: ThematicColorKey.emeraldEarth,
      headerCue: AyahCueKind.mountains,
      hafsRange: (27, 33),
      warshRange: (27, 33),
      transitionFromPrevAr: 'برهان إعادة الخلق',
      blocks: [
        SingleBlock(slot: TreeVerseSlot(verse: 27, cueKind: AyahCueKind.heavensLayers, cueLabelAr: 'السماء')),
        ForkRowBlock(slots: [
          TreeVerseSlot(verse: 28),
          TreeVerseSlot(verse: 29, cueKind: AyahCueKind.nightMoon, cueLabelAr: 'ليلها وضحاها'),
        ]),
        ForkRowBlock(slots: [
          TreeVerseSlot(verse: 30, cueKind: AyahCueKind.earthPath, cueLabelAr: 'دحاها'),
          TreeVerseSlot(verse: 31, cueKind: AyahCueKind.waterSpring, cueLabelAr: 'ماءها ومرعاها'),
        ]),
        ForkRowBlock(slots: [
          TreeVerseSlot(verse: 32, cueKind: AyahCueKind.mountains, cueLabelAr: 'أرساها'),
          TreeVerseSlot(verse: 33, cueKind: AyahCueKind.grainSprout, cueLabelAr: 'متاعًا'),
        ]),
      ],
    ),
    TreeBranch(
      branchId: 'naziat-5',
      titleAr: 'الطامة الكبرى ومصير الفريقين',
      hintAr: 'فرق العدّ الموثق: حفص ٣٧–٣٨ يقابله ورش ٣٧',
      colorKey: ThematicColorKey.terracotta,
      headerCue: AyahCueKind.scalesJustice,
      hafsRange: (34, 41),
      warshRange: (34, 40),
      transitionFromPrevAr: 'مجيء الطامة والجزاء',
      blocks: [
        SingleBlock(slot: TreeVerseSlot(verse: 34, cueKind: AyahCueKind.trumpetHour, cueLabelAr: 'الطامة')),
        ForkRowBlock(slots: [
          TreeVerseSlot(verse: 35),
          TreeVerseSlot(verse: 36, cueKind: AyahCueKind.warningFlame, cueLabelAr: 'الجحيم'),
        ]),
        ContrastColumnsBlock(
          labelAr: 'تقابل المصيرين',
          rightHeaderAr: 'من طغى: الجحيم',
          rightColor: ThematicColorKey.terracotta,
          rightVerses: [37, 38, 39],
          rightWarshVerses: [37, 38],
          leftHeaderAr: 'من خاف: الجنة',
          leftColor: ThematicColorKey.sageGarden,
          leftVerses: [40, 41],
          leftWarshVerses: [39, 40],
        ),
      ],
    ),
    TreeBranch(
      branchId: 'naziat-6',
      titleAr: 'حقيقة وقت الساعة والإنذار',
      hintAr: 'علم الساعة عند الله، والدنيا عشية أو ضحاها',
      colorKey: ThematicColorKey.deepGold,
      headerCue: AyahCueKind.clockHour,
      hafsRange: (42, 46),
      warshRange: (41, 45),
      transitionFromPrevAr: 'ختام يعود لذكر البعث',
      blocks: [
        SingleBlock(slot: TreeVerseSlot(verse: 42, warshVerse: 41, cueKind: AyahCueKind.clockHour, cueLabelAr: 'الساعة')),
        ForkRowBlock(slots: [
          TreeVerseSlot(verse: 43, warshVerse: 42),
          TreeVerseSlot(verse: 44, warshVerse: 43),
        ]),
        ForkRowBlock(slots: [
          TreeVerseSlot(verse: 45, warshVerse: 44, cueKind: AyahCueKind.echoVoice, cueLabelAr: 'منذر'),
          TreeVerseSlot(verse: 46, warshVerse: 45, cueKind: AyahCueKind.dawnLight, cueLabelAr: 'عشية أو ضحاها'),
        ]),
      ],
    ),
  ],
);

const List<SurahTreeSpec> kAllSurahTrees = [kSurah78Tree, kSurah79Tree];
