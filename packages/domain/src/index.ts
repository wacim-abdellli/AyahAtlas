import type {
  AudioEdition,
  AudioResolutionResult,
  CanonicalVerse,
  EditionAvailabilityResult,
  FsrsCardState,
  Locale,
  MasteryStatus,
  RecallRating,
  SectionProgressRecord,
  SyncOutboxEvent,
  VerseEditionAlignment,
} from '@ayahatlas/shared-types';

/** ========================================================================
 *  1. EDITION RESOLVER (ZERO SILENT FALLBACK!)
 *  ======================================================================== */
export function resolveAudioForEdition(
  editionId: string,
  audioEditions: AudioEdition[],
  preferredReciterId?: string | null
): AudioResolutionResult {
  const compatible = audioEditions.filter((a) => a.edition_id === editionId);
  if (compatible.length === 0) {
    return {
      status: 'unavailable_no_fallback',
      edition_id: editionId,
      audio_edition: null,
      reason_key: 'AUDIO_NO_MATCHING_RIWAYA',
    };
  }
  const audited = compatible.filter((a) => a.boundary_audit_ok);
  if (audited.length === 0) {
    return {
      status: 'unavailable_no_fallback',
      edition_id: editionId,
      audio_edition: null,
      reason_key: 'AUDIO_BOUNDARY_AUDIT_PENDING',
    };
  }
  const selected =
    (preferredReciterId && audited.find((a) => a.reciter_id === preferredReciterId)) || audited[0]!;
  return {
    status: 'available',
    edition_id: editionId,
    audio_edition: selected,
    reason_key: 'AUDIO_READY',
  };
}

export function resolveEditionAvailability(params: {
  editionId: string;
  hasText: boolean;
  hasFont: boolean;
  hasMapAlignment: boolean;
  audioEditions: AudioEdition[];
  preferredReciterId?: string | null;
}): EditionAvailabilityResult {
  return {
    edition_id: params.editionId,
    text_ready: params.hasText,
    font_ready: params.hasFont,
    map_aligned: params.hasMapAlignment,
    audio: resolveAudioForEdition(params.editionId, params.audioEditions, params.preferredReciterId),
  };
}

/** ========================================================================
 *  2. CROSS-EDITION ALIGNMENT MAPPER
 *  ======================================================================== */
export function mapVerseRangeAcrossEditions(
  surahNumber: number,
  fromEditionId: string,
  toEditionId: string,
  startVerse: number,
  endVerse: number,
  alignments: VerseEditionAlignment[]
): { start_verse: number; end_verse: number; exact_one_to_one: boolean } | null {
  if (fromEditionId === toEditionId) {
    return { start_verse: startVerse, end_verse: endVerse, exact_one_to_one: true };
  }
  const matches = alignments.filter(
    (a) =>
      a.surah_number === surahNumber &&
      a.from_edition_id === fromEditionId &&
      a.to_edition_id === toEditionId &&
      a.from_end_verse >= startVerse &&
      a.from_start_verse <= endVerse
  );
  if (matches.length === 0) return null;
  return {
    start_verse: Math.min(...matches.map((m) => m.to_start_verse)),
    end_verse: Math.max(...matches.map((m) => m.to_end_verse)),
    exact_one_to_one: matches.every((m) => m.cardinality === '1:1'),
  };
}

/** ========================================================================
 *  3. ARABIC SEARCH NORMALIZER (DERIVED ONLY — NEVER MUTATES CANONICAL TEXT)
 *  ======================================================================== */
export function normalizeArabicQuery(input: string): string {
  return input
    .replace(/[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]/g, '')
    .replace(/[\u0622\u0623\u0625\u0671]/g, '\u0627')
    .replace(/\u0649/g, '\u064A')
    .replace(/\u0629/g, '\u0647')
    .replace(/\s+/g, ' ')
    .trim();
}

export function searchVersesInEdition(
  verses: CanonicalVerse[],
  query: string
): CanonicalVerse[] {
  const q = normalizeArabicQuery(query);
  if (!q) return [];
  return verses.filter((v) => v.search_normalized.includes(q));
}

export function toArabicIndicDigits(n: number | string): string {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return String(n).replace(/[0-9]/g, (d) => digits[Number(d)] ?? d);
}

/** ========================================================================
 *  4. FSRS-INSPIRED SPACED REPETITION ENGINE (DSR MODEL, ZERO "EASE HELL")
 *  ======================================================================== */
const RATING_VALUE: Record<RecallRating, number> = {
  again: 1,
  hard: 2,
  good: 3,
  easy: 4,
};

const INITIAL_STABILITY_DAYS: Record<RecallRating, number> = {
  again: 0.4,
  hard: 1.2,
  good: 3.0,
  easy: 6.5,
};

export function createInitialFsrsCard(
  targetKind: 'section' | 'edge_rabt',
  targetId: string,
  nowIso: string = new Date().toISOString()
): FsrsCardState {
  return {
    target_kind: targetKind,
    target_id: targetId,
    stability: 0,
    difficulty: 5.0,
    reps: 0,
    lapses: 0,
    state: 'new',
    due_at: nowIso,
    last_review_at: null,
  };
}

export function scheduleNextFsrsReview(
  card: FsrsCardState,
  rating: RecallRating,
  nowDate: Date = new Date()
): { card: FsrsCardState; intervalDays: number } {
  const r = RATING_VALUE[rating];
  const isFirst = card.reps === 0 || card.stability === 0;

  let nextDifficulty = card.difficulty;
  let nextStability = card.stability;
  let nextLapses = card.lapses;
  let nextState: FsrsCardState['state'] = card.state;

  if (isFirst) {
    nextStability = INITIAL_STABILITY_DAYS[rating];
    nextDifficulty = Math.min(10, Math.max(1, 6.2 - (r - 2) * 0.9));
    nextState = rating === 'again' ? 'learning' : 'review';
    if (rating === 'again') nextLapses += 1;
  } else {
    const elapsedDays = card.last_review_at
      ? Math.max(0.1, (nowDate.getTime() - new Date(card.last_review_at).getTime()) / 86_400_000)
      : card.stability;
    const retrievability = Math.exp(-elapsedDays / Math.max(0.5, card.stability));

    // Gentle difficulty update clamped [1, 10]
    nextDifficulty = Math.min(10, Math.max(1, card.difficulty - 0.35 * (r - 3)));

    if (rating === 'again') {
      // Soft recovery avoids SM-2 permanent "ease hell"
      nextStability = Math.max(0.5, card.stability * 0.45);
      nextLapses += 1;
      nextState = 'relearning';
    } else {
      const hardPenalty = rating === 'hard' ? 0.78 : 1.0;
      const easyBonus = rating === 'easy' ? 1.32 : 1.0;
      const difficultyFactor = Math.max(0.6, 1.55 - nextDifficulty * 0.08);
      const growth = 1 + difficultyFactor * (1.25 - retrievability * 0.45) * hardPenalty * easyBonus;
      nextStability = Math.min(365, Math.max(card.stability + 0.5, card.stability * growth));
      nextState = 'review';
    }
  }

  // Target retention ~90% -> interval tracks stability smoothly
  const intervalDays = rating === 'again' ? 0.5 : Math.max(1, Math.round(nextStability));
  const dueDate = new Date(nowDate.getTime() + intervalDays * 86_400_000);

  return {
    intervalDays,
    card: {
      ...card,
      stability: Number(nextStability.toFixed(3)),
      difficulty: Number(nextDifficulty.toFixed(3)),
      reps: card.reps + 1,
      lapses: nextLapses,
      state: nextState,
      last_review_at: nowDate.toISOString(),
      due_at: dueDate.toISOString(),
    },
  };
}

/** ========================================================================
 *  5. ACTIVE RECALL EVALUATORS & DUAL MASTERY CLASSIFIER
 *  ======================================================================== */
export function buildProgressiveHint(textUthmani: string, mode: 'full' | 'first_words' | 'theme' | 'hidden'): string {
  if (mode === 'full') return textUthmani;
  if (mode === 'hidden' || mode === 'theme') return '';
  const words = textUthmani.trim().split(/\s+/);
  return words.slice(0, Math.min(2, words.length)).join(' ') + (words.length > 2 ? ' ...' : '');
}

export function buildClozePrompt(textUthmani: string, blankStep: number = 2): {
  tokens: Array<{ text: string; isBlank: boolean; answer: string }>;
} {
  const words = textUthmani.trim().split(/\s+/);
  return {
    tokens: words.map((w, idx) => {
      const shouldBlank = words.length > 2 && idx > 0 && idx % blankStep === 0;
      return { text: shouldBlank ? '______' : w, isBlank: shouldBlank, answer: w };
    }),
  };
}

export function classifyMasteryStatus(params: {
  selfRating: RecallRating;
  objectiveAccuracyAvg: number | null;
  objectiveAttemptsCount: number;
  isDueNow: boolean;
}): MasteryStatus {
  if (params.isDueNow && params.objectiveAttemptsCount > 0) return 'needs_revision';
  if (
    params.objectiveAttemptsCount >= 3 &&
    params.objectiveAccuracyAvg !== null &&
    params.objectiveAccuracyAvg >= 0.85
  ) {
    return 'strongly_retained';
  }
  if (params.selfRating === 'again' || params.selfRating === 'hard') return 'currently_learning';
  if (params.objectiveAttemptsCount >= 1 && params.objectiveAccuracyAvg !== null && params.objectiveAccuracyAvg >= 0.75) {
    return 'recently_revised';
  }
  return 'memorized_self_assessed';
}

export function updateSectionProgress(
  prev: SectionProgressRecord | undefined,
  params: {
    surahNumber: number;
    nodeId: string;
    editionId: string;
    rating: RecallRating;
    objectiveAccuracy: number;
    nowIso: string;
  }
): SectionProgressRecord {
  const count = (prev?.objective_attempts_count ?? 0) + 1;
  const prevAvg = prev?.objective_accuracy_avg ?? params.objectiveAccuracy;
  const nextAvg = ((prevAvg * (count - 1)) + params.objectiveAccuracy) / count;
  const selfScore = RATING_VALUE[params.rating] / 4;

  return {
    surah_number: params.surahNumber,
    node_id: params.nodeId,
    edition_id: params.editionId,
    mastery_status: classifyMasteryStatus({
      selfRating: params.rating,
      objectiveAccuracyAvg: nextAvg,
      objectiveAttemptsCount: count,
      isDueNow: false,
    }),
    self_assessed_score: Number(selfScore.toFixed(2)),
    objective_accuracy_avg: Number(nextAvg.toFixed(3)),
    objective_attempts_count: count,
    last_practiced_at: params.nowIso,
    updated_at: params.nowIso,
  };
}

/** ========================================================================
 *  6. IDEMPOTENT SYNC OUTBOX REDUCER
 *  ======================================================================== */
export function enqueueOutboxEvent(
  queue: SyncOutboxEvent[],
  event: Omit<SyncOutboxEvent, 'retry_count' | 'synced_at'>
): SyncOutboxEvent[] {
  if (queue.some((e) => e.event_id === event.event_id)) return queue;
  return [...queue, { ...event, retry_count: 0, synced_at: null }];
}

export function markOutboxSynced(queue: SyncOutboxEvent[], syncedIds: string[], nowIso: string): SyncOutboxEvent[] {
  const set = new Set(syncedIds);
  return queue.map((e) => (set.has(e.event_id) ? { ...e, synced_at: nowIso } : e));
}

/** ========================================================================
 *  7. MULTILINGUAL UI DICTIONARY (AR PRIMARY, EN & FR READY — ZERO HARDCODED UI)
 *  ======================================================================== */
const AR_STRINGS = {
  'app.name': 'أطلس الآيات',
  'app.tagline': 'احفظ القرآن بفهم هيكله وخرائطه الذهنية',
  'nav.home': 'الرئيسية',
  'nav.surahs': 'السور',
  'nav.memorization': 'حفظي',
  'nav.revision': 'المراجعة',
  'nav.settings': 'المزيد',
  'common.continue': 'متابعة',
  'common.skip': 'تخطي',
  'common.back': 'عودة',
  'common.close': 'إغلاق',
  'common.offline': 'وضع عدم الاتصال — السور المحمّلة متاحة',
  'badge.beta': 'نسخة تجريبية موثقة المصادر',
  'badge.scholar_certified': 'معتمد علميًا',
  'audio.unavailable_no_fallback': 'لا تتوفر تلاوة مطابقة ومراجعة لهذه الرواية حاليًا. لن يستبدل التطبيق رواية أخرى أبدًا.',
  'map.overview': 'نظرة عامة',
  'map.study': 'وضع الدراسة',
  'map.linear': 'عرض متسلسل',
  'map.reset_view': 'إعادة ضبط العرض',
  'hide.full': 'ظاهر',
  'hide.first_words': 'بدايات',
  'hide.theme': 'معنى',
  'hide.hidden': 'مخفي',
  'rating.again': 'إعادة',
  'rating.hard': 'صعب',
  'rating.good': 'جيد',
  'rating.easy': 'متقن',
  'mastery.not_started': 'لم يبدأ بعد',
  'mastery.currently_learning': 'قيد الحفظ',
  'mastery.memorized_self_assessed': 'محفوظ (تقييم ذاتي)',
  'mastery.needs_revision': 'يحتاج مراجعة قريبة',
  'mastery.recently_revised': 'رُوجِع حديثًا',
  'mastery.strongly_retained': 'راسخ بأداء متكرر',
  'rel.sequential': 'تتابعي',
  'rel.thematic': 'موضوعي',
  'rel.parallel': 'متوازٍ',
  'rel.contrast': 'تقابل',
  'rel.cause_consequence': 'سبب ونتيجة',
  'rel.chronological': 'زمني',
  'rel.question_answer': 'سؤال وجواب',
  'rel.intro_conclusion': 'مقدمة وخاتمة',
  'rel.supporting': 'داعم',
} as const;

export type I18nKey = keyof typeof AR_STRINGS;

const EN_STRINGS: Record<I18nKey, string> = {
  'app.name': 'AyahAtlas',
  'app.tagline': 'Memorize the Quran by seeing its thematic structure',
  'nav.home': 'Home',
  'nav.surahs': 'Surahs',
  'nav.memorization': 'My Hifz',
  'nav.revision': 'Revision',
  'nav.settings': 'More',
  'common.continue': 'Continue',
  'common.skip': 'Skip',
  'common.back': 'Back',
  'common.close': 'Close',
  'common.offline': 'Offline Mode — Downloaded Surahs ready',
  'badge.beta': 'Source-grounded Beta',
  'badge.scholar_certified': 'Scholar-Certified',
  'audio.unavailable_no_fallback': 'No verified audio matches this riwaya yet. AyahAtlas never silently falls back to another riwaya.',
  'map.overview': 'Overview',
  'map.study': 'Study',
  'map.linear': 'Linear',
  'map.reset_view': 'Reset View',
  'hide.full': 'Full',
  'hide.first_words': 'First Words',
  'hide.theme': 'Hint',
  'hide.hidden': 'Hidden',
  'rating.again': 'Again',
  'rating.hard': 'Hard',
  'rating.good': 'Good',
  'rating.easy': 'Easy',
  'mastery.not_started': 'Not started',
  'mastery.currently_learning': 'Learning',
  'mastery.memorized_self_assessed': 'Memorized (self-assessed)',
  'mastery.needs_revision': 'Needs revision',
  'mastery.recently_revised': 'Recently revised',
  'mastery.strongly_retained': 'Strongly retained',
  'rel.sequential': 'Sequential',
  'rel.thematic': 'Thematic',
  'rel.parallel': 'Parallel',
  'rel.contrast': 'Contrast',
  'rel.cause_consequence': 'Cause & Effect',
  'rel.chronological': 'Chronological',
  'rel.question_answer': 'Q & A',
  'rel.intro_conclusion': 'Intro & Closing',
  'rel.supporting': 'Supporting',
};

const FR_STRINGS: Record<I18nKey, string> = {
  'app.name': 'AyahAtlas',
  'app.tagline': 'Mémorisez le Coran grâce à sa structure thématique',
  'nav.home': 'Accueil',
  'nav.surahs': 'Sourates',
  'nav.memorization': 'Mon Hifz',
  'nav.revision': 'Révision',
  'nav.settings': 'Plus',
  'common.continue': 'Continuer',
  'common.skip': 'Passer',
  'common.back': 'Retour',
  'common.close': 'Fermer',
  'common.offline': 'Mode hors ligne — Sourates téléchargées prêtes',
  'badge.beta': 'Bêta sourcée',
  'badge.scholar_certified': 'Certifié scientifiquement',
  'audio.unavailable_no_fallback': 'Aucun audio vérifié ne correspond à cette riwaya. Aucune substitution silencieuse.',
  'map.overview': 'Vue globale',
  'map.study': 'Étude',
  'map.linear': 'Linéaire',
  'map.reset_view': 'Réinitialiser',
  'hide.full': 'Complet',
  'hide.first_words': 'Débuts',
  'hide.theme': 'Indice',
  'hide.hidden': 'Masqué',
  'rating.again': 'À revoir',
  'rating.hard': 'Difficile',
  'rating.good': 'Bien',
  'rating.easy': 'Maîtrisé',
  'mastery.not_started': 'Non commencé',
  'mastery.currently_learning': 'En cours',
  'mastery.memorized_self_assessed': 'Mémorisé (auto-évalué)',
  'mastery.needs_revision': 'À réviser',
  'mastery.recently_revised': 'Révisé récemment',
  'mastery.strongly_retained': 'Bien consolidé',
  'rel.sequential': 'Séquentiel',
  'rel.thematic': 'Thématique',
  'rel.parallel': 'Parallèle',
  'rel.contrast': 'Contraste',
  'rel.cause_consequence': 'Cause & effet',
  'rel.chronological': 'Chronologique',
  'rel.question_answer': 'Question / Réponse',
  'rel.intro_conclusion': 'Ouverture & clôture',
  'rel.supporting': 'Preuve / appui',
};

export const I18N_DICTIONARIES: Record<Locale, Record<I18nKey, string>> = {
  ar: AR_STRINGS,
  en: EN_STRINGS,
  fr: FR_STRINGS,
};

export function t(locale: Locale, key: I18nKey): string {
  return I18N_DICTIONARIES[locale][key] ?? AR_STRINGS[key];
}
