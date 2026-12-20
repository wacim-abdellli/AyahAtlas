import assert from 'node:assert/strict';
import test from 'node:test';
import {
  buildClozePrompt,
  buildProgressiveHint,
  classifyMasteryStatus,
  createInitialFsrsCard,
  enqueueOutboxEvent,
  markOutboxSynced,
  resolveAudioForEdition,
  scheduleNextFsrsReview,
  t,
  toArabicIndicDigits,
} from './index.js';

test('resolveAudioForEdition NEVER silently falls back to another riwaya or unaudited track', () => {
  const audios = [
    {
      audio_edition_id: 'hafs-husary',
      reciter_id: 'husary',
      reciter_name_ar: 'الحصري',
      reciter_name_en: 'Husary',
      edition_id: 'kfgqpc-hafs-kufi-v1',
      source_id: 'everyayah',
      base_url: 'https://everyayah.com/data/Husary_64kbps/',
      bitrate_kbps: 64,
      format: 'mp3' as const,
      segmentation_mode: 'per_verse' as const,
      bismillah_policy: 'omitted',
      boundary_audit_ok: true,
      offline_allowed: false,
    },
    {
      audio_edition_id: 'warsh-yassin-kufi',
      reciter_id: 'yassin',
      reciter_name_ar: 'ياسين',
      reciter_name_en: 'Yassin',
      edition_id: 'kfgqpc-warsh-madani2-v1',
      source_id: 'everyayah',
      base_url: 'https://everyayah.com/data/warsh/warsh_yassin_al_jazaery_64kbps/',
      bitrate_kbps: 64,
      format: 'mp3' as const,
      segmentation_mode: 'per_verse' as const,
      bismillah_policy: 'omitted',
      boundary_audit_ok: false,
      offline_allowed: false,
    },
  ];
  const warshRes = resolveAudioForEdition('kfgqpc-warsh-madani2-v1', audios);
  assert.equal(warshRes.status, 'unavailable_no_fallback');
  assert.equal(warshRes.reason_key, 'AUDIO_BOUNDARY_AUDIT_PENDING');
  assert.equal(warshRes.audio_edition, null);

  const hafsRes = resolveAudioForEdition('kfgqpc-hafs-kufi-v1', audios);
  assert.equal(hafsRes.status, 'available');
  assert.equal(hafsRes.audio_edition?.reciter_id, 'husary');
});

test('FSRS schedules longer intervals for good/easy and recovers gently on again', () => {
  const start = new Date('2026-12-20T10:00:00.000Z');
  const c0 = createInitialFsrsCard('section', 'arc-79-01', start.toISOString());
  const r1 = scheduleNextFsrsReview(c0, 'good', start);
  assert.equal(r1.intervalDays, 3);
  const later = new Date(start.getTime() + 3 * 86_400_000);
  const r2 = scheduleNextFsrsReview(r1.card, 'good', later);
  assert.ok(r2.intervalDays > r1.intervalDays);
  const lapse = scheduleNextFsrsReview(r2.card, 'again', new Date(later.getTime() + r2.intervalDays * 86_400_000));
  assert.equal(lapse.card.lapses, 1);
  assert.equal(lapse.card.state, 'relearning');
  assert.ok(lapse.card.stability >= 0.5);
});

test('classifyMasteryStatus separates self-assessed from strongly retained', () => {
  assert.equal(
    classifyMasteryStatus({ selfRating: 'easy', objectiveAccuracyAvg: null, objectiveAttemptsCount: 0, isDueNow: false }),
    'memorized_self_assessed'
  );
  assert.equal(
    classifyMasteryStatus({ selfRating: 'good', objectiveAccuracyAvg: 0.92, objectiveAttemptsCount: 3, isDueNow: false }),
    'strongly_retained'
  );
});

test('progressive hide, cloze, digits, outbox idempotency and i18n work cleanly', () => {
  assert.equal(buildProgressiveHint('أَلَمْ نَجْعَلِ الْأَرْضَ مِهَادًا', 'first_words'), 'أَلَمْ نَجْعَلِ ...');
  assert.equal(buildProgressiveHint('أَلَمْ نَجْعَلِ الْأَرْضَ', 'hidden'), '');
  const cloze = buildClozePrompt('أَلَمْ نَجْعَلِ الْأَرْضَ مِهَادًا', 2);
  assert.equal(cloze.tokens[2]?.isBlank, true);
  assert.equal(toArabicIndicDigits(46), '٤٦');
  assert.equal(t('ar', 'nav.home'), 'الرئيسية');
  assert.equal(t('fr', 'nav.revision'), 'Révision');

  const q1 = enqueueOutboxEvent([], { event_id: 'e1', entity_type: 'attempt', operation: 'insert', payload: {}, created_at: '2026-12-20T00:00:00Z' });
  const q2 = enqueueOutboxEvent(q1, { event_id: 'e1', entity_type: 'attempt', operation: 'insert', payload: {}, created_at: '2026-12-20T00:00:00Z' });
  assert.equal(q2.length, 1);
  const q3 = markOutboxSynced(q2, ['e1'], '2026-12-20T00:01:00Z');
  assert.ok(q3[0]?.synced_at);
});
