import React, { useMemo, useState } from 'react';
import {
  I18nManager,
  Pressable,
  SafeAreaView,
  ScrollView,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import { StatusBar } from 'expo-status-bar';
import { getThemeTokens } from '@ayahatlas/design-system';
import {
  createInitialFsrsCard,
  enqueueOutboxEvent,
  resolveAudioForEdition,
  scheduleNextFsrsReview,
  t,
  toArabicIndicDigits,
  updateSectionProgress,
} from '@ayahatlas/domain';
import type { ComplexityLevel, RecallRating } from '@ayahatlas/shared-types';
import {
  AUDIO_REGISTRY,
  createDefaultSnapshot,
  HAFS_EDITION_ID,
  PILOT_SURAH_CATALOG,
  WARSH_EDITION_ID,
  type LearningStateSnapshot,
  type MobileSurahCatalogItem,
  type MobileSurahSection,
} from './data/catalog';

// Enable Arabic RTL natively
I18nManager.allowRTL(true);

type TabKey = 'home' | 'surahs' | 'memorization' | 'revision' | 'settings';
type MapViewMode = 'overview' | 'study' | 'linear';
type HideMode = 'full' | 'first_words' | 'theme' | 'hidden';

export function App() {
  const [snap, setSnap] = useState<LearningStateSnapshot>(() => createDefaultSnapshot());
  const [tab, setTab] = useState<TabKey>('home');
  const [activeSurah, setActiveSurah] = useState<MobileSurahCatalogItem>(PILOT_SURAH_CATALOG[0]!);
  const [mapMode, setMapMode] = useState<MapViewMode>('overview');
  const [activeSection, setActiveSection] = useState<MobileSurahSection>(PILOT_SURAH_CATALOG[0]!.sections[0]!);
  const [hideMode, setHideMode] = useState<HideMode>('full');
  const [peekCount, setPeekCount] = useState(0);
  const [audioActive, setAudioActive] = useState(false);
  const [repeatCount, setRepeatCount] = useState(3);
  const [parentalUnlocked, setParentalUnlocked] = useState(false);
  const [inMap, setInMap] = useState(false);

  const tokens = useMemo(() => getThemeTokens(snap.settings.themeMode), [snap.settings.themeMode]);
  const s = tokens.surfaces;
  const isWarsh = snap.settings.activeEditionId === WARSH_EDITION_ID;
  const audioCheck = useMemo(
    () => resolveAudioForEdition(snap.settings.activeEditionId, AUDIO_REGISTRY),
    [snap.settings.activeEditionId]
  );

  const activeRange = (sec: MobileSurahSection) => (isWarsh ? sec.warshRange : sec.hafsRange);
  const surahVerseCount = (su: MobileSurahCatalogItem) => (isWarsh ? su.warshCount : su.hafsCount);

  function recordRecall(section: MobileSurahSection, rating: RecallRating) {
    const now = new Date();
    const key = `${snap.settings.activeEditionId}:${section.nodeId}`;
    const prevProg = snap.progress[key];
    const objectiveAccuracy = Math.max(0.2, 1 - peekCount * 0.15);
    const nextProg = updateSectionProgress(prevProg, {
      surahNumber: activeSurah.surahNumber,
      nodeId: section.nodeId,
      editionId: snap.settings.activeEditionId,
      rating,
      objectiveAccuracy,
      nowIso: now.toISOString(),
    });
    const prevCard = snap.schedules[section.nodeId] ?? createInitialFsrsCard('section', section.nodeId, now.toISOString());
    const nextSched = scheduleNextFsrsReview(prevCard, rating, now);
    const nextOutbox = enqueueOutboxEvent(snap.outbox, {
      event_id: `evt-${Date.now()}-${section.nodeId}`,
      entity_type: 'attempt',
      operation: 'insert',
      payload: { nodeId: section.nodeId, rating, objectiveAccuracy, peekCount },
      created_at: now.toISOString(),
    });

    setPeekCount(0);
    setSnap((prev) => ({
      ...prev,
      progress: { ...prev.progress, [key]: nextProg },
      schedules: { ...prev.schedules, [section.nodeId]: nextSched.card },
      outbox: nextOutbox,
      lastRating: rating,
    }));
  }

  // ===================== ONBOARDING (Guest-First, Zero Login Wall) =====================
  if (!snap.settings.onboardingDone) {
    return (
      <SafeAreaView style={[styles.root, { backgroundColor: s.bgCanvas }]}>
        <StatusBar style={snap.settings.themeMode === 'dark' ? 'light' : 'dark'} />
        <ScrollView contentContainerStyle={styles.pad}>
          <View style={styles.heroHeader}>
            <View style={[styles.logoBadge, { backgroundColor: s.brandPrimary }]}>
              <Text style={[styles.logoGlyph, { color: s.brandPrimaryText }]}>أ</Text>
            </View>
            <Text style={[styles.displayTitle, { color: s.textPrimary }]}>{t('ar', 'app.name')}</Text>
            <Text style={[styles.bodyMuted, { color: s.textSecondary, textAlign: 'center' }]}>
              {t('ar', 'app.tagline')}
            </Text>
          </View>

          <Text style={[styles.sectionLabel, { color: s.textMuted }]}>اختر الرواية المعتمدة</Text>
          {(
            [
              [HAFS_EDITION_ID, 'حفص عن عاصم', 'العد الكوفي • ٤٦ آية في سورة النازعات'],
              [WARSH_EDITION_ID, 'ورش عن نافع', 'العد المدني الأخير • ٤٥ آية في سورة النازعات'],
            ] as const
          ).map(([id, title, sub]) => {
            const active = snap.settings.activeEditionId === id;
            return (
              <Pressable
                key={id}
                onPress={() =>
                  setSnap((p) => ({ ...p, settings: { ...p.settings, activeEditionId: id } }))
                }
                style={[
                  styles.card,
                  {
                    backgroundColor: active ? tokens.thematic.theme_emerald_earth.fill : s.bgSurface,
                    borderColor: active ? s.brandPrimary : s.borderSubtle,
                  },
                ]}
              >
                <Text style={[styles.cardTitle, { color: s.textPrimary }]}>{title}</Text>
                <Text style={[styles.cardSub, { color: s.textSecondary }]}>{sub}</Text>
              </Pressable>
            );
          })}

          <Text style={[styles.sectionLabel, { color: s.textMuted }]}>مستوى العرض (لا يغيّر النص القرآني)</Text>
          <View style={styles.rowWrap}>
            {(
              [
                ['simple', 'مبسّط (للأطفال والمبتدئين)'],
                ['standard', 'قياسي'],
                ['advanced', 'متقدم (للحفّاظ)'],
              ] as Array<[ComplexityLevel, string]>
            ).map(([lvl, label]) => {
              const active = snap.settings.complexity === lvl;
              return (
                <Pressable
                  key={lvl}
                  onPress={() => setSnap((p) => ({ ...p, settings: { ...p.settings, complexity: lvl } }))}
                  style={[
                    styles.chip,
                    {
                      backgroundColor: active ? s.brandPrimary : s.bgElevated,
                      borderColor: active ? s.brandPrimary : s.borderSubtle,
                    },
                  ]}
                >
                  <Text style={{ color: active ? s.brandPrimaryText : s.textPrimary, fontSize: 13 }}>
                    {label}
                  </Text>
                </Pressable>
              );
            })}
          </View>

          <Pressable
            onPress={() => setSnap((p) => ({ ...p, settings: { ...p.settings, onboardingDone: true } }))}
            style={[styles.primaryBtn, { backgroundColor: s.brandPrimary }]}
          >
            <Text style={[styles.primaryBtnText, { color: s.brandPrimaryText }]}>ابدأ كضيف الآن (بدون حساب)</Text>
          </Pressable>
        </ScrollView>
      </SafeAreaView>
    );
  }

  // ===================== MIND MAP EXPERIENCE (Overview / Study / Linear) =====================
  const renderMindMap = () => (
    <ScrollView contentContainerStyle={styles.pad}>
      <View style={styles.headerRow}>
        <Pressable onPress={() => setInMap(false)}>
          <Text style={{ color: s.brandPrimary, fontWeight: '600' }}>← {t('ar', 'common.back')}</Text>
        </Pressable>
        <Text style={[styles.cardTitle, { color: s.textPrimary }]}>{activeSurah.nameAr}</Text>
        <Text style={[styles.badgeTiny, { color: s.brandAccent }]}>{t('ar', 'badge.beta')}</Text>
      </View>

      {/* Mode Switcher */}
      <View style={[styles.segmented, { backgroundColor: s.bgElevated }]}>
        {(
          [
            ['overview', t('ar', 'map.overview')],
            ['study', t('ar', 'map.study')],
            ['linear', t('ar', 'map.linear')],
          ] as Array<[MapViewMode, string]>
        ).map(([m, label]) => (
          <Pressable
            key={m}
            onPress={() => setMapMode(m)}
            style={[styles.segBtn, mapMode === m && { backgroundColor: s.bgSurface }]}
          >
            <Text style={{ color: mapMode === m ? s.brandPrimary : s.textSecondary, fontWeight: '600', fontSize: 13 }}>
              {label}
            </Text>
          </Pressable>
        ))}
      </View>

      {/* Audio Availability Honesty Guard (Zero Silent Fallback!) */}
      {audioCheck.status === 'unavailable_no_fallback' && (
        <View style={[styles.notice, { backgroundColor: tokens.thematic.theme_amber_ochre.fill, borderColor: tokens.thematic.theme_amber_ochre.stroke }]}>
          <Text style={{ color: tokens.thematic.theme_amber_ochre.text, fontSize: 12, textAlign: 'right' }}>
            {t('ar', 'audio.unavailable_no_fallback')}
          </Text>
        </View>
      )}

      {mapMode === 'overview' && (
        <View style={{ gap: 10 }}>
          {activeSurah.sections.map((sec, idx) => {
            const swatch = tokens.thematic[sec.colorToken];
            const r = activeRange(sec);
            const prog = snap.progress[`${snap.settings.activeEditionId}:${sec.nodeId}`];
            return (
              <View key={sec.nodeId}>
                <Pressable
                  onPress={() => {
                    setActiveSection(sec);
                    setMapMode('study');
                  }}
                  style={[
                    styles.card,
                    {
                      backgroundColor: swatch.fill,
                      borderColor: swatch.stroke,
                      borderRightWidth: 5,
                    },
                  ]}
                >
                  <View style={styles.headerRow}>
                    <Text style={{ color: swatch.text, fontSize: 12, fontWeight: '600' }}>
                      {toArabicIndicDigits(r.start)}–{toArabicIndicDigits(r.end)}
                    </Text>
                    <Text style={[styles.cardTitle, { color: swatch.text, flex: 1, textAlign: 'right' }]}>
                      {toArabicIndicDigits(idx + 1)}. {sec.titleAr}
                    </Text>
                  </View>
                  <Text style={{ color: s.textSecondary, fontSize: 12, textAlign: 'right', marginTop: 4 }}>
                    {sec.sharedStemLabelAr ? `محور مشترك: ${sec.sharedStemLabelAr} • ` : ''}
                    {prog ? t('ar', `mastery.${prog.mastery_status}`) : t('ar', 'mastery.not_started')}
                  </Text>
                </Pressable>
                {idx < activeSurah.sections.length - 1 && (
                  <Text style={{ textAlign: 'center', fontSize: 11, color: s.textMuted, marginTop: 4 }}>
                    {sec.relationshipNextLabelAr}
                  </Text>
                )}
              </View>
            );
          })}
        </View>
      )}

      {mapMode === 'study' && (() => {
        const swatch = tokens.thematic[activeSection.colorToken];
        const r = activeRange(activeSection);
        return (
          <View style={{ gap: 12 }}>
            <View style={[styles.card, { backgroundColor: swatch.fill, borderColor: swatch.stroke }]}>
              <Text style={[styles.cardTitle, { color: swatch.text, textAlign: 'right' }]}>{activeSection.titleAr}</Text>
              <Text style={{ color: s.textSecondary, textAlign: 'right', marginTop: 4, fontSize: 13 }}>
                الآيات {toArabicIndicDigits(r.start)}–{toArabicIndicDigits(r.end)} • {isWarsh ? 'ورش (المدني الأخير)' : 'حفص (الكوفي)'}
              </Text>
              <Text style={{ color: swatch.text, textAlign: 'right', marginTop: 8, lineHeight: 22 }}>
                {activeSection.hintAr}
              </Text>
            </View>

            {/* Progressive Hide Selector */}
            <View style={[styles.segmented, { backgroundColor: s.bgElevated }]}>
              {(['full', 'first_words', 'theme', 'hidden'] as HideMode[]).map((hm) => (
                <Pressable
                  key={hm}
                  onPress={() => {
                    setHideMode(hm);
                    if (hm === 'hidden') setPeekCount((c) => c + 1);
                  }}
                  style={[styles.segBtn, hideMode === hm && { backgroundColor: s.bgSurface }]}
                >
                  <Text style={{ fontSize: 12, color: hideMode === hm ? s.brandPrimary : s.textSecondary }}>
                    {t('ar', `hide.${hm}`)}
                  </Text>
                </Pressable>
              ))}
            </View>

            {/* Verse Pack Placeholder Notice (Zero Hardcoded Quran Text!) */}
            <View style={[styles.card, { backgroundColor: s.bgSurface, borderColor: s.borderSubtle }]}>
              <Text style={{ color: s.brandPrimary, fontWeight: '700', textAlign: 'right', marginBottom: 6 }}>
                عرض الآيات الموثقة (خط مجمع الملك فهد)
              </Text>
              <Text style={{ color: s.textSecondary, textAlign: 'right', lineHeight: 22, fontSize: 13 }}>
                يُحمَّل النص القرآني الرسمي من حزمة SQLite الموقَّعة محليًا ({snap.settings.activeEditionId}) ولا يُضمَّن كنص ثابت داخل الشيفرة البرمجية.
              </Text>
            </View>

            {/* Action Buttons */}
            <View style={styles.headerRow}>
              <Pressable
                onPress={() => setAudioActive(audioCheck.status === 'available')}
                style={[
                  styles.secondaryBtn,
                  {
                    borderColor: audioCheck.status === 'available' ? s.brandPrimary : s.borderSubtle,
                    opacity: audioCheck.status === 'available' ? 1 : 0.55,
                  },
                ]}
              >
                <Text style={{ color: s.brandPrimary, fontWeight: '600' }}>
                  ▶ استمع ×{toArabicIndicDigits(repeatCount)}
                </Text>
              </Pressable>
              <Pressable
                onPress={() => setTab('revision')}
                style={[styles.primaryBtn, { flex: 1, backgroundColor: s.brandPrimary, marginTop: 0 }]}
              >
                <Text style={{ color: s.brandPrimaryText, fontWeight: '700' }}>اختبر حفظك (استرجاع)</Text>
              </Pressable>
            </View>

            {/* Calm Self-Assessment & FSRS Scheduling */}
            <Text style={[styles.sectionLabel, { color: s.textMuted }]}>قيّم استرجاعك لتحديث جدول FSRS</Text>
            <View style={styles.headerRow}>
              {(['again', 'hard', 'good', 'easy'] as RecallRating[]).map((rt) => (
                <Pressable
                  key={rt}
                  onPress={() => recordRecall(activeSection, rt)}
                  style={[styles.chip, { flex: 1, alignItems: 'center', backgroundColor: s.bgElevated, borderColor: s.borderSubtle }]}
                >
                  <Text style={{ color: s.textPrimary, fontWeight: '600', fontSize: 12 }}>{t('ar', `rating.${rt}`)}</Text>
                </Pressable>
              ))}
            </View>
          </View>
        );
      })()}

      {mapMode === 'linear' && (
        <View style={{ gap: 8 }}>
          {activeSurah.sections.map((sec) => {
            const swatch = tokens.thematic[sec.colorToken];
            const r = activeRange(sec);
            return (
              <View key={sec.nodeId} style={[styles.card, { backgroundColor: s.bgSurface, borderRightWidth: 4, borderRightColor: swatch.stroke, borderColor: s.borderSubtle }]}>
                <Text style={{ color: swatch.text, fontWeight: '700', textAlign: 'right' }}>{sec.titleAr}</Text>
                <Text style={{ color: s.textMuted, fontSize: 12, textAlign: 'right' }}>
                  الآيات {toArabicIndicDigits(r.start)}–{toArabicIndicDigits(r.end)} • اضغط للعودة لوضع الدراسة
                </Text>
              </View>
            );
          })}
        </View>
      )}
    </ScrollView>
  );

  // ===================== MAIN TAB SCREENS =====================
  return (
    <SafeAreaView style={[styles.root, { backgroundColor: s.bgCanvas }]}>
      <StatusBar style={snap.settings.themeMode === 'dark' ? 'light' : 'dark'} />

      <View style={{ flex: 1 }}>
        {inMap ? (
          renderMindMap()
        ) : (
          <ScrollView contentContainerStyle={styles.pad}>
            {tab === 'home' && (
              <View style={{ gap: 14 }}>
                <View style={styles.headerRow}>
                  <Text style={[styles.badgeTiny, { color: s.brandPrimary }]}>
                    {isWarsh ? 'ورش • المدني الأخير' : 'حفص • الكوفي'}
                  </Text>
                  <Text style={[styles.displayTitle, { color: s.textPrimary, fontSize: 22 }]}>{t('ar', 'app.name')}</Text>
                </View>

                <View style={[styles.card, { backgroundColor: s.bgSurface, borderColor: s.borderSubtle }]}>
                  <Text style={{ color: s.textMuted, fontSize: 12, textAlign: 'right' }}>متابعة التعلّم</Text>
                  <Text style={[styles.cardTitle, { color: s.textPrimary, textAlign: 'right', fontSize: 19, marginTop: 4 }]}>
                    {activeSurah.nameAr}
                  </Text>
                  <Text style={{ color: s.textSecondary, textAlign: 'right', marginTop: 4 }}>
                    {toArabicIndicDigits(surahVerseCount(activeSurah))} آية • {t('ar', 'badge.beta')}
                  </Text>
                  <Pressable
                    onPress={() => {
                      setMapMode('overview');
                      setInMap(true);
                    }}
                    style={[styles.primaryBtn, { backgroundColor: s.brandPrimary }]}
                  >
                    <Text style={[styles.primaryBtnText, { color: s.brandPrimaryText }]}>افتح الخريطة الذهنية</Text>
                  </Pressable>
                </View>

                <View style={[styles.card, { backgroundColor: tokens.thematic.theme_emerald_earth.fill, borderColor: tokens.thematic.theme_emerald_earth.stroke }]}>
                  <Text style={[styles.cardTitle, { color: tokens.thematic.theme_emerald_earth.text, textAlign: 'right' }]}>
                    مراجعة اليوم الهادئة
                  </Text>
                  <Text style={{ color: s.textSecondary, textAlign: 'right', marginTop: 4, fontSize: 13 }}>
                    {toArabicIndicDigits(Object.keys(snap.schedules).length)} عنصر في جدول FSRS • نحو {toArabicIndicDigits(snap.settings.dailyMinutes)} دقائق
                  </Text>
                </View>
              </View>
            )}

            {tab === 'surahs' && (
              <View style={{ gap: 12 }}>
                <Text style={[styles.displayTitle, { color: s.textPrimary, fontSize: 22, textAlign: 'right' }]}>السور المتاحة</Text>
                {PILOT_SURAH_CATALOG.map((su) => (
                  <Pressable
                    key={su.surahNumber}
                    onPress={() => {
                      setActiveSurah(su);
                      setActiveSection(su.sections[0]!);
                      setMapMode('overview');
                      setInMap(true);
                    }}
                    style={[styles.card, { backgroundColor: s.bgSurface, borderColor: s.borderSubtle }]}
                  >
                    <Text style={[styles.cardTitle, { color: s.textPrimary, textAlign: 'right' }]}>
                      {toArabicIndicDigits(su.surahNumber)}. {su.nameAr}
                    </Text>
                    <Text style={{ color: s.textSecondary, textAlign: 'right', fontSize: 13, marginTop: 4 }}>
                      {su.subtitleAr} • {toArabicIndicDigits(surahVerseCount(su))} آية
                    </Text>
                  </Pressable>
                ))}
              </View>
            )}

            {tab === 'memorization' && (
              <View style={{ gap: 12 }}>
                <Text style={[styles.displayTitle, { color: s.textPrimary, fontSize: 22, textAlign: 'right' }]}>حفظي</Text>
                <Text style={{ color: s.textSecondary, textAlign: 'right', fontSize: 13 }}>
                  يُميّز التطبيق بين الحفظ بالتقييم الذاتي والرسوخ بالأداء المتكرر.
                </Text>
                {Object.values(snap.progress).length === 0 ? (
                  <View style={[styles.card, { backgroundColor: s.bgSurface, borderColor: s.borderSubtle }]}>
                    <Text style={{ color: s.textMuted, textAlign: 'right' }}>لم تسجل جلسات استرجاع بعد. ابدأ بمقطع واحد من سورة النازعات.</Text>
                  </View>
                ) : (
                  Object.values(snap.progress).map((p) => (
                    <View key={`${p.edition_id}:${p.node_id}`} style={[styles.card, { backgroundColor: s.bgSurface, borderColor: s.borderSubtle }]}>
                      <Text style={{ color: s.textPrimary, fontWeight: '700', textAlign: 'right' }}>{p.node_id}</Text>
                      <Text style={{ color: s.textSecondary, textAlign: 'right', fontSize: 12, marginTop: 4 }}>
                        {t('ar', `mastery.${p.mastery_status}`)} • الدقة الموضوعية: {Math.round((p.objective_accuracy_avg ?? 0) * 100)}%
                      </Text>
                    </View>
                  ))
                )}
              </View>
            )}

            {tab === 'revision' && (
              <View style={{ gap: 12 }}>
                <Text style={[styles.displayTitle, { color: s.textPrimary, fontSize: 22, textAlign: 'right' }]}>المراجعة (FSRS)</Text>
                {Object.values(snap.schedules).map((sc) => (
                  <View key={sc.target_id} style={[styles.card, { backgroundColor: s.bgSurface, borderColor: s.borderSubtle }]}>
                    <Text style={{ color: s.textPrimary, fontWeight: '700', textAlign: 'right' }}>{sc.target_id}</Text>
                    <Text style={{ color: s.textSecondary, textAlign: 'right', fontSize: 12, marginTop: 4 }}>
                      الحالة: {sc.state} • التكرارات: {toArabicIndicDigits(sc.reps)} • الثبات: {sc.stability} يوم
                    </Text>
                  </View>
                ))}
                <Text style={{ color: s.textMuted, textAlign: 'right', fontSize: 12 }}>
                  أحداث المزامنة المعلّقة محليًا (Outbox): {toArabicIndicDigits(snap.outbox.filter((e) => !e.synced_at).length)}
                </Text>
              </View>
            )}

            {tab === 'settings' && (
              <View style={{ gap: 12 }}>
                <Text style={[styles.displayTitle, { color: s.textPrimary, fontSize: 22, textAlign: 'right' }]}>الإعدادات والمصادر</Text>
                <Pressable
                  onPress={() =>
                    setSnap((p) => ({
                      ...p,
                      settings: {
                        ...p.settings,
                        activeEditionId: p.settings.activeEditionId === HAFS_EDITION_ID ? WARSH_EDITION_ID : HAFS_EDITION_ID,
                      },
                    }))
                  }
                  style={[styles.card, { backgroundColor: s.bgSurface, borderColor: s.borderSubtle }]}
                >
                  <Text style={{ color: s.textPrimary, fontWeight: '700', textAlign: 'right' }}>
                    تبديل الرواية: {isWarsh ? 'ورش (المدني الأخير)' : 'حفص (الكوفي)'}
                  </Text>
                  <Text style={{ color: s.textSecondary, textAlign: 'right', fontSize: 12, marginTop: 4 }}>
                    {audioCheck.status === 'available' ? 'تلاوة مطابقة ومراجعة متاحة' : 'صوت ورش قيد التدقيق — لا استبدال تلقائي'}
                  </Text>
                </Pressable>

                <Pressable
                  onPress={() =>
                    setSnap((p) => ({
                      ...p,
                      settings: { ...p.settings, themeMode: p.settings.themeMode === 'light' ? 'dark' : 'light' },
                    }))
                  }
                  style={[styles.card, { backgroundColor: s.bgSurface, borderColor: s.borderSubtle }]}
                >
                  <Text style={{ color: s.textPrimary, fontWeight: '700', textAlign: 'right' }}>
                    المظهر: {snap.settings.themeMode === 'light' ? 'فاتح (ورق دافئ)' : 'داكن (ليلي هادئ)'}
                  </Text>
                </Pressable>

                <View style={[styles.card, { backgroundColor: s.bgSurface, borderColor: s.borderSubtle }]}>
                  <Text style={{ color: s.textPrimary, fontWeight: '700', textAlign: 'right' }}>بوابة ولي الأمر (حماية الأطفال)</Text>
                  <Text style={{ color: s.textSecondary, textAlign: 'right', fontSize: 12, marginTop: 4 }}>
                    {parentalUnlocked ? 'مفتوحة' : 'مغلقة لحماية الإعدادات والروابط الخارجية (COPPA / GDPR-K)'}
                  </Text>
                  <Pressable onPress={() => setParentalUnlocked((u) => !u)} style={{ marginTop: 8 }}>
                    <Text style={{ color: s.brandPrimary, fontWeight: '600', textAlign: 'right' }}>
                      {parentalUnlocked ? 'إعادة القفل' : 'تحقق ولي الأمر'}
                    </Text>
                  </Pressable>
                </View>

                <View style={[styles.card, { backgroundColor: s.bgElevated, borderColor: s.borderSubtle }]}>
                  <Text style={{ color: s.textPrimary, fontWeight: '700', textAlign: 'right' }}>المصادر والتراخيص</Text>
                  <Text style={{ color: s.textSecondary, textAlign: 'right', fontSize: 12, marginTop: 4, lineHeight: 20 }}>
                    مجمع الملك فهد لطباعة المصحف الشريف (KFGQPC) • مشروع تنزيل (CC BY 3.0) • بدون إعلانات أو تتبّع.
                  </Text>
                </View>
              </View>
            )}
          </ScrollView>
        )}
      </View>

      {/* Docked Mini Audio Bar (only visible when active) */}
      {audioActive && audioCheck.status === 'available' && (
        <View style={[styles.miniAudio, { backgroundColor: s.brandPrimary }]}>
          <Pressable onPress={() => setAudioActive(false)}>
            <Text style={{ color: s.brandPrimaryText, fontWeight: '700' }}>✕</Text>
          </Pressable>
          <Pressable onPress={() => setRepeatCount((c) => (c === 10 ? 1 : c + 2))}>
            <Text style={{ color: s.brandPrimaryText, fontSize: 12 }}>×{toArabicIndicDigits(repeatCount)}</Text>
          </Pressable>
          <Text style={{ color: s.brandPrimaryText, fontWeight: '600', fontSize: 13 }}>
            {activeSurah.nameAr} • {audioCheck.audio_edition?.reciter_name_ar}
          </Text>
        </View>
      )}

      {/* 5-Tab RTL Bottom Navigation */}
      <View style={[styles.tabBar, { backgroundColor: s.bgSurface, borderTopColor: s.borderSubtle }]}>
        {(
          [
            ['settings', t('ar', 'nav.settings')],
            ['revision', t('ar', 'nav.revision')],
            ['memorization', t('ar', 'nav.memorization')],
            ['surahs', t('ar', 'nav.surahs')],
            ['home', t('ar', 'nav.home')],
          ] as Array<[TabKey, string]>
        ).map(([key, label]) => {
          const active = !inMap && tab === key;
          return (
            <Pressable
              key={key}
              onPress={() => {
                setInMap(false);
                setTab(key);
              }}
              style={styles.tabItem}
            >
              <Text style={{ fontSize: 12, fontWeight: active ? '700' : '500', color: active ? s.brandPrimary : s.textMuted }}>
                {label}
              </Text>
            </Pressable>
          );
        })}
      </View>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  root: { flex: 1 },
  pad: { padding: 16, gap: 12 },
  heroHeader: { alignItems: 'center', marginVertical: 20, gap: 8 },
  logoBadge: { width: 56, height: 56, borderRadius: 16, alignItems: 'center', justifyContent: 'center' },
  logoGlyph: { fontSize: 28, fontWeight: '700' },
  displayTitle: { fontSize: 26, fontWeight: '700' },
  bodyMuted: { fontSize: 14, lineHeight: 22 },
  sectionLabel: { fontSize: 12, fontWeight: '700', textAlign: 'right', marginTop: 8 },
  card: { padding: 14, borderRadius: 16, borderWidth: 1.5 },
  cardTitle: { fontSize: 15, fontWeight: '700' },
  cardSub: { fontSize: 13, marginTop: 4 },
  rowWrap: { flexDirection: 'row-reverse', flexWrap: 'wrap', gap: 8 },
  chip: { paddingVertical: 8, paddingHorizontal: 12, borderRadius: 999, borderWidth: 1 },
  primaryBtn: { marginTop: 14, paddingVertical: 14, borderRadius: 14, alignItems: 'center' },
  primaryBtnText: { fontSize: 15, fontWeight: '700' },
  secondaryBtn: { paddingVertical: 12, paddingHorizontal: 14, borderRadius: 14, borderWidth: 1.5, alignItems: 'center' },
  headerRow: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', gap: 8 },
  badgeTiny: { fontSize: 11, fontWeight: '700' },
  segmented: { flexDirection: 'row-reverse', padding: 4, borderRadius: 12, gap: 4 },
  segBtn: { flex: 1, paddingVertical: 8, borderRadius: 9, alignItems: 'center' },
  notice: { padding: 10, borderRadius: 12, borderWidth: 1 },
  miniAudio: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', paddingHorizontal: 16, paddingVertical: 10 },
  tabBar: { flexDirection: 'row', borderTopWidth: 1, paddingVertical: 10 },
  tabItem: { flex: 1, alignItems: 'center', paddingVertical: 4 },
});
