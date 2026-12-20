import type { ThematicColorToken } from '@ayahatlas/shared-types';

/**
 * Declarative Tree Layout Definitions for Surah Mind Maps.
 * ZERO hardcoded Quran text — every verse/clause slice is resolved dynamically at runtime
 * from the verified immutable KFGQPC CanonicalVerse[] array! (PD-14 compliant.)
 */

export interface TreeVerseSlot {
  verse: number; // Edition-specific verse number (Warsh override via `warshVerse` if diverged)
  warshVerse?: number;
  /** Optional non-destructive word count to omit from the start when preceded by a stem_hub */
  skipLeadingWords?: number;
  /** Subtle dignified icon cue (never noisy emoji clutter) */
  cueIcon?: string;
}

export type TreeBlock =
  | {
      kind: 'single';
      slot: TreeVerseSlot;
      align?: 'center' | 'start' | 'end';
      note?: string;
    }
  | {
      kind: 'fork_row';
      /** Optional circular/pill hub sitting directly above the fork (e.g., أَلَمْ, لِنُخْرِجَ بِهِ) */
      stemHub?: {
        fromVerse: number;
        warshFromVerse?: number;
        leadingWords: number; // Exact canonical prefix words shown inside the hub!
        icon?: string;
      };
      slots: TreeVerseSlot[];
      relationSymbol?: '⇄' | '∥' | '↓' | '◆';
    }
  | {
      kind: 'contrast_columns';
      labelAr: string;
      leftHeaderAr: string;
      leftColor: ThematicColorToken;
      leftVerses: number[];
      leftWarshVerses: number[];
      rightHeaderAr: string;
      rightColor: ThematicColorToken;
      rightVerses: number[];
      rightWarshVerses: number[];
    };

export interface TreeBranch {
  branchId: string;
  titleAr: string;
  colorToken: ThematicColorToken;
  headerIcon?: string;
  transitionFromPrevAr?: string;
  blocks: TreeBlock[];
}

export interface SurahTreeSpec {
  surahNumber: number;
  nameAr: string;
  centralThemeAr: string;
  branches: TreeBranch[];
}

/**
 * SURAH AN-NABA (78) — Complete 40-verse Visual Mind Map Tree
 * Directly inspired by the founder's uploaded An-Naba reference (78:1-20) and extended seamlessly through 78:40!
 * Verse count: 40 in both Hafs (Kufi) and Warsh (Madani II).
 */
export const SURAH_78_TREE: SurahTreeSpec = {
  surahNumber: 78,
  nameAr: 'سورة النبأ',
  centralThemeAr: 'إثبات البعث والجزاء وبراهين القدرة الإلهية',
  branches: [
    {
      branchId: 'naba-1',
      titleAr: 'التساؤل والإنذار',
      colorToken: 'theme_slate_teal',
      headerIcon: '؟',
      blocks: [
        { kind: 'single', slot: { verse: 1, cueIcon: '؟' } },
        { kind: 'single', slot: { verse: 2 } },
        { kind: 'single', slot: { verse: 3 } },
        {
          kind: 'fork_row',
          relationSymbol: '∥',
          slots: [
            { verse: 4 },
            { verse: 5, cueIcon: '✓' },
          ],
        },
      ],
    },
    {
      branchId: 'naba-2',
      titleAr: 'براهين القدرة في الكون',
      colorToken: 'theme_amber_ochre',
      headerIcon: '☀',
      transitionFromPrevAr: 'رد بالبرهان الكوني',
      blocks: [
        // Exact shared-stem hub `أَلَمْ` branching into verses 6, 7, 8!
        {
          kind: 'fork_row',
          stemHub: { fromVerse: 6, leadingWords: 1 },
          slots: [
            { verse: 6, skipLeadingWords: 1 },
            { verse: 7, cueIcon: '⛰' },
            { verse: 8 },
          ],
        },
        // 3 parallel human-rest & night/day signs (9, 10, 11)
        {
          kind: 'fork_row',
          slots: [
            { verse: 9 },
            { verse: 10 },
            { verse: 11 },
          ],
        },
        // Paired heavens & sun (12, 13)
        {
          kind: 'fork_row',
          slots: [
            { verse: 12 },
            { verse: 13, cueIcon: '☀' },
          ],
        },
        // Rain source (14) -> shared-stem hub `لِنُخْرِجَ بِهِ` -> outputs (15, 16)
        { kind: 'single', slot: { verse: 14, cueIcon: '🌧' } },
        {
          kind: 'fork_row',
          stemHub: { fromVerse: 15, leadingWords: 2 },
          slots: [
            { verse: 15, skipLeadingWords: 2 },
            { verse: 16, cueIcon: '🌳' },
          ],
        },
      ],
    },
    {
      branchId: 'naba-3',
      titleAr: 'مشاهد يوم الفصل',
      colorToken: 'theme_indigo',
      headerIcon: '⚖',
      transitionFromPrevAr: 'إثبات يوم الفصل والجزاء',
      blocks: [
        { kind: 'single', slot: { verse: 17 } },
        { kind: 'single', slot: { verse: 18 } },
        {
          kind: 'fork_row',
          slots: [
            { verse: 19 },
            { verse: 20 },
          ],
        },
      ],
    },
    {
      branchId: 'naba-4',
      titleAr: 'مصير الفريقين (تقابل)',
      colorToken: 'theme_terracotta',
      headerIcon: '⇄',
      transitionFromPrevAr: 'تفصيل الجزاء العادل',
      blocks: [
        {
          kind: 'contrast_columns',
          labelAr: 'تقابل المصيرين',
          rightHeaderAr: 'للطاغين: جهنم',
          rightColor: 'theme_terracotta',
          rightVerses: [21, 22, 23, 24, 25, 26, 27, 28, 29, 30],
          rightWarshVerses: [21, 22, 23, 24, 25, 26, 27, 28, 29, 30],
          leftHeaderAr: 'للمتقين: مفازًا',
          leftColor: 'theme_sage_garden',
          leftVerses: [31, 32, 33, 34, 35, 36],
          leftWarshVerses: [31, 32, 33, 34, 35, 36],
        },
      ],
    },
    {
      branchId: 'naba-5',
      titleAr: 'عظمة الملك والإنذار الأخير',
      colorToken: 'theme_deep_gold',
      headerIcon: '✦',
      transitionFromPrevAr: 'ختام السورة',
      blocks: [
        { kind: 'single', slot: { verse: 37 } },
        { kind: 'single', slot: { verse: 38 } },
        { kind: 'single', slot: { verse: 39 } },
        { kind: 'single', slot: { verse: 40 } },
      ],
    },
  ],
};

/**
 * SURAH AN-NAZI'AT (79) — Complete 46-verse (Hafs Kufi) / 45-verse (Warsh Madani II) Mind Map Tree!
 * Handles the REAL verified N:1 divergence at Hafs 37-38 ↔ Warsh 37 cleanly inside the contrast columns!
 */
export const SURAH_79_TREE: SurahTreeSpec = {
  surahNumber: 79,
  nameAr: 'سورة النازعات',
  centralThemeAr: 'تقرير البعث والجزاء والتحذير من الساعة',
  branches: [
    {
      branchId: 'naziat-1',
      titleAr: 'القسم بأحوال الملائكة',
      colorToken: 'theme_slate_teal',
      headerIcon: '✦',
      blocks: [
        { kind: 'single', slot: { verse: 1 } },
        {
          kind: 'fork_row',
          slots: [
            { verse: 2 },
            { verse: 3 },
          ],
        },
        {
          kind: 'fork_row',
          slots: [
            { verse: 4 },
            { verse: 5 },
          ],
        },
      ],
    },
    {
      branchId: 'naziat-2',
      titleAr: 'أهوال القيامة وإنكار المكذبين',
      colorToken: 'theme_indigo',
      headerIcon: '؟',
      transitionFromPrevAr: 'بيان المقسم عليه',
      blocks: [
        {
          kind: 'fork_row',
          slots: [
            { verse: 6 },
            { verse: 7 },
          ],
        },
        {
          kind: 'fork_row',
          slots: [
            { verse: 8 },
            { verse: 9 },
          ],
        },
        { kind: 'single', slot: { verse: 10, cueIcon: '؟' } },
        { kind: 'single', slot: { verse: 11, cueIcon: '؟' } },
        { kind: 'single', slot: { verse: 12 } },
        {
          kind: 'fork_row',
          slots: [
            { verse: 13 },
            { verse: 14 },
          ],
        },
      ],
    },
    {
      branchId: 'naziat-3',
      titleAr: 'قصة موسى وفرعون (عبرة زمنية)',
      colorToken: 'theme_amber_ochre',
      headerIcon: '→',
      transitionFromPrevAr: 'عبرة تاريخية للطغيان',
      blocks: [
        { kind: 'single', slot: { verse: 15, cueIcon: '؟' } },
        {
          kind: 'fork_row',
          slots: [
            { verse: 16 },
            { verse: 17 },
          ],
        },
        {
          kind: 'fork_row',
          slots: [
            { verse: 18 },
            { verse: 19 },
          ],
        },
        { kind: 'single', slot: { verse: 20 } },
        {
          kind: 'fork_row',
          slots: [
            { verse: 21 },
            { verse: 22 },
          ],
        },
        {
          kind: 'fork_row',
          slots: [
            { verse: 23 },
            { verse: 24 },
          ],
        },
        {
          kind: 'fork_row',
          slots: [
            { verse: 25 },
            { verse: 26, cueIcon: '✓' },
          ],
        },
      ],
    },
    {
      branchId: 'naziat-4',
      titleAr: 'دلائل القدرة في خلق الكون',
      colorToken: 'theme_emerald_earth',
      headerIcon: '⛰',
      transitionFromPrevAr: 'برهان إعادة الخلق',
      blocks: [
        { kind: 'single', slot: { verse: 27, cueIcon: '؟' } },
        {
          kind: 'fork_row',
          slots: [
            { verse: 28 },
            { verse: 29 },
          ],
        },
        {
          kind: 'fork_row',
          slots: [
            { verse: 30 },
            { verse: 31 },
          ],
        },
        {
          kind: 'fork_row',
          slots: [
            { verse: 32, cueIcon: '⛰' },
            { verse: 33 },
          ],
        },
      ],
    },
    {
      branchId: 'naziat-5',
      titleAr: 'الطامة الكبرى ومصير الفريقين',
      colorToken: 'theme_terracotta',
      headerIcon: '⇄',
      transitionFromPrevAr: 'مجيء الطامة والجزاء',
      blocks: [
        { kind: 'single', slot: { verse: 34 } },
        {
          kind: 'fork_row',
          slots: [
            { verse: 35 },
            { verse: 36 },
          ],
        },
        {
          kind: 'contrast_columns',
          labelAr: 'تقابل المصيرين',
          rightHeaderAr: 'من طغى: الجحيم',
          rightColor: 'theme_terracotta',
          rightVerses: [37, 38, 39],
          rightWarshVerses: [37, 38], // Exact verified N:1 divergence (Hafs 37-38 merged in Warsh 37)!
          leftHeaderAr: 'من خاف: الجنة',
          leftColor: 'theme_sage_garden',
          leftVerses: [40, 41],
          leftWarshVerses: [39, 40],
        },
      ],
    },
    {
      branchId: 'naziat-6',
      titleAr: 'حقيقة وقت الساعة والإنذار',
      colorToken: 'theme_deep_gold',
      headerIcon: '؟',
      transitionFromPrevAr: 'ختام يعود لذكر البعث',
      blocks: [
        { kind: 'single', slot: { verse: 42, warshVerse: 41, cueIcon: '؟' } },
        {
          kind: 'fork_row',
          slots: [
            { verse: 43, warshVerse: 42 },
            { verse: 44, warshVerse: 43 },
          ],
        },
        {
          kind: 'fork_row',
          slots: [
            { verse: 45, warshVerse: 44 },
            { verse: 46, warshVerse: 45 },
          ],
        },
      ],
    },
  ],
};

export const SURAH_TREES: Record<number, SurahTreeSpec> = {
  78: SURAH_78_TREE,
  79: SURAH_79_TREE,
};
