import type {
  AudioEdition,
  ComplexityLevel,
  FsrsCardState,
  Locale,
  RecallRating,
  SectionProgressRecord,
  SyncOutboxEvent,
} from '@ayahatlas/shared-types';
import { createInitialFsrsCard } from '@ayahatlas/domain';

export interface MobileSurahSection {
  nodeId: string;
  titleAr: string;
  hintAr: string;
  colorToken:
    | 'theme_slate_teal'
    | 'theme_indigo'
    | 'theme_amber_ochre'
    | 'theme_emerald_earth'
    | 'theme_sage_garden'
    | 'theme_terracotta'
    | 'theme_deep_gold';
  relationshipNextLabelAr: string;
  hafsRange: { start: number; end: number };
  warshRange: { start: number; end: number };
  pairedContrast?: boolean;
  sharedStemLabelAr?: string;
}

export interface MobileSurahCatalogItem {
  surahNumber: number;
  nameAr: string;
  subtitleAr: string;
  status: 'beta_published' | 'published';
  hafsCount: number;
  warshCount: number;
  sections: MobileSurahSection[];
}

export const HAFS_EDITION_ID = 'kfgqpc-hafs-kufi-v1';
export const WARSH_EDITION_ID = 'kfgqpc-warsh-madani2-v1';

/**
 * Audited audio registry (matching Spike 0 live findings!).
 * Warsh Madani II audio stays `boundary_audit_ok: false` until human ear-audit completes.
 */
export const AUDIO_REGISTRY: AudioEdition[] = [
  {
    audio_edition_id: 'everyayah-hafs-husary-64',
    reciter_id: 'husary',
    reciter_name_ar: 'محمود خليل الحصري',
    reciter_name_en: 'Mahmoud Khalil Al-Husary',
    edition_id: HAFS_EDITION_ID,
    source_id: 'everyayah',
    base_url: 'https://everyayah.com/data/Husary_64kbps/',
    bitrate_kbps: 64,
    format: 'mp3',
    segmentation_mode: 'per_verse',
    bismillah_policy: 'omitted',
    boundary_audit_ok: true,
    offline_allowed: false,
  },
  {
    audio_edition_id: 'everyayah-warsh-abdulbasit-128',
    reciter_id: 'abdulbasit-warsh',
    reciter_name_ar: 'عبد الباسط عبد الصمد (ورش)',
    reciter_name_en: 'Abdul Basit (Warsh)',
    edition_id: WARSH_EDITION_ID,
    source_id: 'everyayah',
    base_url: 'https://everyayah.com/data/warsh/warsh_Abdul_Basit_128kbps/',
    bitrate_kbps: 128,
    format: 'mp3',
    segmentation_mode: 'per_verse',
    bismillah_policy: 'omitted',
    boundary_audit_ok: false,
    offline_allowed: false,
  },
];

/**
 * Metadata-only structural catalog.
 * Verbatim canonical Quran text is NEVER hardcoded into mobile source files — it loads at runtime
 * from verified offline SQLite packs imported via `scripts/import-quran.mjs`!
 */
export const PILOT_SURAH_CATALOG: MobileSurahCatalogItem[] = [
  {
    surahNumber: 79,
    nameAr: 'سورة النازعات',
    subtitleAr: 'السورة الرائدة • تقرير البعث والجزاء',
    status: 'beta_published',
    hafsCount: 46,
    warshCount: 45,
    sections: [
      {
        nodeId: 'arc-79-01',
        titleAr: 'القسم بأحوال الملائكة لتأكيد البعث',
        hintAr: 'تفتتح السورة بقسم عظيم يُهيّئ القلب ليوم البعث',
        colorToken: 'theme_slate_teal',
        relationshipNextLabelAr: 'تتابعي ← أهوال القيامة',
        hafsRange: { start: 1, end: 5 },
        warshRange: { start: 1, end: 5 },
      },
      {
        nodeId: 'arc-79-02',
        titleAr: 'أهوال يوم القيامة وإنكار المكذبين',
        hintAr: 'الراجفة والرادفة وخشوع الأبصار ثم الرد بزجرة واحدة',
        colorToken: 'theme_indigo',
        relationshipNextLabelAr: 'عبرة تاريخية ← قصة موسى وفرعون',
        hafsRange: { start: 6, end: 14 },
        warshRange: { start: 6, end: 14 },
      },
      {
        nodeId: 'arc-79-03',
        titleAr: 'قصة موسى وفرعون عبرةً لمن يخشى',
        hintAr: 'مثال تاريخي للطغيان ونكال الآخرة والأولى',
        colorToken: 'theme_amber_ochre',
        relationshipNextLabelAr: 'برهان الخلق ← دلائل القدرة الإلهية',
        hafsRange: { start: 15, end: 26 },
        warshRange: { start: 15, end: 26 },
      },
      {
        nodeId: 'arc-79-04',
        titleAr: 'دلائل القدرة الإلهية في خلق الكون',
        hintAr: 'السماء والليل والضحى والأرض والجبال والماء والمرعى',
        colorToken: 'theme_emerald_earth',
        relationshipNextLabelAr: 'سبب ونتيجة ← مجيء الطامة الكبرى',
        hafsRange: { start: 27, end: 33 },
        warshRange: { start: 27, end: 33 },
      },
      {
        nodeId: 'arc-79-05a',
        titleAr: 'مصير الطاغين: الجحيم',
        hintAr: 'من طغى وآثر الحياة الدنيا (فرق عدّ حفص ٣٧–٣٨ / ورش ٣٧)',
        colorToken: 'theme_terracotta',
        relationshipNextLabelAr: 'تقابل ↔ مصير المتقين',
        hafsRange: { start: 34, end: 39 },
        warshRange: { start: 34, end: 38 },
        pairedContrast: true,
      },
      {
        nodeId: 'arc-79-05b',
        titleAr: 'مصير من خاف مقام ربه: الجنة',
        hintAr: 'من خاف مقام ربه ونهى النفس عن الهوى',
        colorToken: 'theme_sage_garden',
        relationshipNextLabelAr: 'تتابعي ← حقيقة وقت الساعة',
        hafsRange: { start: 40, end: 41 },
        warshRange: { start: 39, end: 40 },
        pairedContrast: true,
      },
      {
        nodeId: 'arc-79-06',
        titleAr: 'حقيقة وقت الساعة والإنذار الأخير',
        hintAr: 'علم الساعة عند الله، والدنيا عشية أو ضحاها',
        colorToken: 'theme_deep_gold',
        relationshipNextLabelAr: 'مقدمة وخاتمة ⟲ يعود للبعث',
        hafsRange: { start: 42, end: 46 },
        warshRange: { start: 41, end: 45 },
      },
    ],
  },
  {
    surahNumber: 78,
    nameAr: 'سورة النبأ',
    subtitleAr: 'مرجع التصميم البصري • البراهين والجزاء',
    status: 'beta_published',
    hafsCount: 40,
    warshCount: 40,
    sections: [
      {
        nodeId: 'arc-78-01',
        titleAr: 'التساؤل عن النبأ العظيم والتهديد',
        hintAr: 'استفتاح بالتساؤل والرد الحاسم',
        colorToken: 'theme_slate_teal',
        relationshipNextLabelAr: 'رد بالبرهان ← الدلائل الكونية',
        hafsRange: { start: 1, end: 5 },
        warshRange: { start: 1, end: 5 },
      },
      {
        nodeId: 'arc-78-02',
        titleAr: 'براهين القدرة الإلهية في الكون',
        hintAr: 'محوران لفظيان مشتركان: أَلَمْ / لِنُخْرِجَ بِهِ (إسقاط عرض غير مدمّر)',
        colorToken: 'theme_amber_ochre',
        relationshipNextLabelAr: 'سبب ونتيجة ← يوم الفصل',
        hafsRange: { start: 6, end: 16 },
        warshRange: { start: 6, end: 16 },
        sharedStemLabelAr: 'أَلَمْ • لِنُخْرِجَ بِهِ',
      },
      {
        nodeId: 'arc-78-03',
        titleAr: 'يوم الفصل ومشاهد القيامة والجزاء',
        hintAr: 'تقابل الطاغين مع المتقين',
        colorToken: 'theme_indigo',
        relationshipNextLabelAr: 'تتابعي ← الخاتمة والإنذار',
        hafsRange: { start: 17, end: 36 },
        warshRange: { start: 17, end: 36 },
        pairedContrast: true,
      },
      {
        nodeId: 'arc-78-04',
        titleAr: 'عظمة الملك الإلهي والإنذار الأخير',
        hintAr: 'المشهد المهيب ونداء التوبة',
        colorToken: 'theme_deep_gold',
        relationshipNextLabelAr: 'ختام السورة',
        hafsRange: { start: 37, end: 40 },
        warshRange: { start: 37, end: 40 },
      },
    ],
  },
];

export interface AppSettingsState {
  locale: Locale;
  activeEditionId: string;
  complexity: ComplexityLevel;
  themeMode: 'light' | 'dark';
  dailyMinutes: number;
  onboardingDone: boolean;
}

export interface LearningStateSnapshot {
  settings: AppSettingsState;
  progress: Record<string, SectionProgressRecord>;
  schedules: Record<string, FsrsCardState>;
  outbox: SyncOutboxEvent[];
  lastRating?: RecallRating;
}

export function createDefaultSnapshot(): LearningStateSnapshot {
  const now = new Date().toISOString();
  return {
    settings: {
      locale: 'ar',
      activeEditionId: HAFS_EDITION_ID,
      complexity: 'standard',
      themeMode: 'light',
      dailyMinutes: 10,
      onboardingDone: false,
    },
    progress: {},
    schedules: {
      'arc-79-01': createInitialFsrsCard('section', 'arc-79-01', now),
    },
    outbox: [],
  };
}
