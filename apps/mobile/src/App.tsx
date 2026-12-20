import React, { useEffect, useMemo, useRef, useState } from 'react';
import {
  ActivityIndicator,
  I18nManager,
  Platform,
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
  buildClozePrompt,
  buildProgressiveHint,
  createInitialFsrsCard,
  enqueueOutboxEvent,
  resolveAudioForEdition,
  scheduleNextFsrsReview,
  t,
  toArabicIndicDigits,
  updateSectionProgress,
} from '@ayahatlas/domain';
import type { CanonicalVerse, ComplexityLevel, RecallRating } from '@ayahatlas/shared-types';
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

I18nManager.allowRTL(true);

const LOCAL_DATA_API = 'http://localhost:3001';

type TabKey = 'home' | 'surahs' | 'memorization' | 'revision' | 'settings';
type MapViewMode = 'overview' | 'study' | 'linear';
type HideMode = 'full' | 'first_words' | 'theme' | 'hidden';

function formatRangeAr(start: number, end: number): string {
  return `\u2066${toArabicIndicDigits(start)}–${toArabicIndicDigits(end)}\u2069`;
}

function pad3(n: number): string {
  return String(n).padStart(3, '0');
}

export function App() {
  const [snap, setSnap] = useState<LearningStateSnapshot>(() => createDefaultSnapshot());
  const [tab, setTab] = useState<TabKey>('home');
  const [activeSurah, setActiveSurah] = useState<MobileSurahCatalogItem>(PILOT_SURAH_CATALOG[0]!);
  const [mapMode, setMapMode] = useState<MapViewMode>('overview');
  const [activeSection, setActiveSection] = useState<MobileSurahSection>(PILOT_SURAH_CATALOG[0]!.sections[0]!);
  const [hideMode, setHideMode] = useState<HideMode>('full');
  const [revealedVerses, setRevealedVerses] = useState<Record<number, boolean>>({});
  const [clozeMode, setClozeMode] = useState(false);
  const [peekCount, setPeekCount] = useState(0);
  const [verses, setVerses] = useState<CanonicalVerse[]>([]);
  const [loadingVerses, setLoadingVerses] = useState(false);
  const [verseError, setVerseError] = useState<string | null>(null);
  const [playingVerse, setPlayingVerse] = useState<number | null>(null);
  const [repeatCount, setRepeatCount] = useState(1);
  const [parentalUnlocked, setParentalUnlocked] = useState(false);
  const [inMap, setInMap] = useState(false);
  const [toast, setToast] = useState<string | null>(null);
  const audioElRef = useRef<{ pause: () => void } | null>(null);

  const tokens = useMemo(() => getThemeTokens(snap.settings.themeMode), [snap.settings.themeMode]);
  const s = tokens.surfaces;
  const isWarsh = snap.settings.activeEditionId === WARSH_EDITION_ID;
  const quranFontFamily =
    Platform.OS === 'web'
      ? isWarsh
        ? "'KFGQPCWarsh', 'Amiri', 'Traditional Arabic', serif"
        : "'KFGQPCHafs', 'Amiri', 'Traditional Arabic', serif"
      : undefined;

  const audioCheck = useMemo(
    () => resolveAudioForEdition(snap.settings.activeEditionId, AUDIO_REGISTRY),
    [snap.settings.activeEditionId]
  );

  // Inject unaltered KFGQPC fonts + Arabic UI font cleanly on Web preview
  useEffect(() => {
    if (Platform.OS !== 'web' || typeof document === 'undefined') return;
    if (document.getElementById('ayahatlas-fonts')) return;
    const style = document.createElement('style');
    style.id = 'ayahatlas-fonts';
    style.textContent = `
      @import url('https://fonts.googleapis.com/css2?family=IBM+Plex+Sans+Arabic:wght@400;500;600;700&display=swap');
      @font-face {
        font-family: 'KFGQPCHafs';
        src: url('${LOCAL_DATA_API}/api/fonts/hafs') format('truetype');
        font-display: swap;
      }
      @font-face {
        font-family: 'KFGQPCWarsh';
        src: url('${LOCAL_DATA_API}/api/fonts/warsh') format('truetype');
        font-display: swap;
      }
      body { font-family: 'IBM Plex Sans Arabic', system-ui, sans-serif; background: #EAE4D8; }
    `;
    document.head.appendChild(style);
  }, []);

  // Load real verified canonical verses for active Surah & edition (never hardcoded!)
  useEffect(() => {
    let cancelled = false;
    async function load() {
      setLoadingVerses(true);
      setVerseError(null);
      try {
        const res = await fetch(
          `${LOCAL_DATA_API}/api/canonical/${encodeURIComponent(snap.settings.activeEditionId)}/${activeSurah.surahNumber}`
        );
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        const json = await res.json();
        if (!cancelled) setVerses(json.verses ?? []);
      } catch {
        if (!cancelled) {
          setVerses([]);
          setVerseError('تعذّر تحميل حزمة الآيات المحلية من الخادم (localhost:3001). شغّل الاستوديو لتحميل النص الموثق.');
        }
      } finally {
        if (!cancelled) setLoadingVerses(false);
      }
    }
    load();
    return () => {
      cancelled = true;
    };
  }, [snap.settings.activeEditionId, activeSurah.surahNumber]);

  const activeRange = (sec: MobileSurahSection) => (isWarsh ? sec.warshRange : sec.hafsRange);
  const surahVerseCount = (su: MobileSurahCatalogItem) => (isWarsh ? su.warshCount : su.hafsCount);

  const sectionVerses = useMemo(() => {
    const r = activeRange(activeSection);
    return verses.filter((v) => v.verse_number >= r.start && v.verse_number <= r.end);
  }, [verses, activeSection, isWarsh]);

  function flash(msg: string) {
    setToast(msg);
    setTimeout(() => setToast(null), 2600);
  }

  function stopAudio() {
    if (audioElRef.current) {
      audioElRef.current.pause();
      audioElRef.current = null;
    }
    setPlayingVerse(null);
  }

  function playVerseAudio(verseNum: number, autoAdvanceToEnd?: number) {
    stopAudio();
    if (audioCheck.status !== 'available' || !audioCheck.audio_edition) {
      flash(t('ar', 'audio.unavailable_no_fallback'));
      return;
    }
    const url = `${audioCheck.audio_edition.base_url}${pad3(activeSurah.surahNumber)}${pad3(verseNum)}.mp3`;
    if (Platform.OS === 'web' && typeof Audio !== 'undefined') {
      const el = new Audio(url);
      audioElRef.current = el;
      setPlayingVerse(verseNum);
      let playsLeft = repeatCount;
      el.onended = () => {
        if (playsLeft > 1) {
          playsLeft -= 1;
          el.currentTime = 0;
          el.play().catch(() => stopAudio());
        } else if (autoAdvanceToEnd && verseNum < autoAdvanceToEnd) {
          playVerseAudio(verseNum + 1, autoAdvanceToEnd);
        } else {
          setPlayingVerse(null);
        }
      };
      el.onerror = () => {
        setPlayingVerse(null);
        flash('تعذّر تشغيل مقطع الصوت من المصدر.');
      };
      el.play().catch(() => {
        setPlayingVerse(null);
        flash('اضغط تشغيل مرة أخرى للسماح بالصوت.');
      });
    } else {
      flash('التشغيل الأصلي متاح عبر expo-audio على الجهاز.');
    }
  }

  function recordRecall(section: MobileSurahSection, rating: RecallRating) {
    const now = new Date();
    const key = `${snap.settings.activeEditionId}:${section.nodeId}`;
    const prevProg = snap.progress[key];
    const objectiveAccuracy = Math.max(0.25, 1 - peekCount * 0.12);
    const nextProg = updateSectionProgress(prevProg, {
      surahNumber: activeSurah.surahNumber,
      nodeId: section.nodeId,
      editionId: snap.settings.activeEditionId,
      rating,
      objectiveAccuracy,
      nowIso: now.toISOString(),
    });
    const prevCard =
      snap.schedules[section.nodeId] ?? createInitialFsrsCard('section', section.nodeId, now.toISOString());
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
    flash(`حُفظ تقييمك • المراجعة القادمة بعد ${toArabicIndicDigits(nextSched.intervalDays)} يوم`);
  }

  const shellContent = (() => {
    // ===================== ONBOARDING =====================
    if (!snap.settings.onboardingDone) {
      return (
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
              [HAFS_EDITION_ID, 'حفص عن عاصم', `العد الكوفي • ${toArabicIndicDigits(46)} آية في سورة النازعات`],
              [WARSH_EDITION_ID, 'ورش عن نافع', `العد المدني الأخير • ${toArabicIndicDigits(45)} آية في سورة النازعات`],
            ] as const
          ).map(([id, title, sub]) => {
            const active = snap.settings.activeEditionId === id;
            return (
              <Pressable
                key={id}
                onPress={() => setSnap((p) => ({ ...p, settings: { ...p.settings, activeEditionId: id } }))}
                style={[
                  styles.card,
                  {
                    backgroundColor: active ? tokens.thematic.theme_emerald_earth.fill : s.bgSurface,
                    borderColor: active ? s.brandPrimary : s.borderSubtle,
                    borderRightWidth: active ? 5 : 1.5,
                  },
                ]}
              >
                <Text style={[styles.cardTitle, { color: s.textPrimary, textAlign: 'right' }]}>{title}</Text>
                <Text style={[styles.cardSub, { color: s.textSecondary, textAlign: 'right' }]}>{sub}</Text>
              </Pressable>
            );
          })}

          <Text style={[styles.sectionLabel, { color: s.textMuted }]}>مستوى العرض (النص القرآني ثابت للجميع)</Text>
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
      );
    }

    // ===================== MIND MAP EXPERIENCE =====================
    if (inMap) {
      const renderOverview = () => {
        const nodes = activeSurah.sections;
        const elements: React.ReactNode[] = [];
        for (let i = 0; i < nodes.length; i++) {
          const sec = nodes[i]!;
          const next = nodes[i + 1];
          // Side-by-side paired contrast (e.g., Surah 79: Fate of Transgressor vs God-Fearing!)
          if (sec.pairedContrast && next?.pairedContrast && sec.nodeId === 'arc-79-05a') {
            const swA = tokens.thematic[sec.colorToken];
            const swB = tokens.thematic[next.colorToken];
            const rA = activeRange(sec);
            const rB = activeRange(next);
            elements.push(
              <View key="contrast-pair" style={{ gap: 6 }}>
                <View style={styles.contrastRow}>
                  <Pressable
                    onPress={() => {
                      setActiveSection(next);
                      setRevealedVerses({});
                      setMapMode('study');
                    }}
                    style={[styles.card, styles.contrastCard, { backgroundColor: swB.fill, borderColor: swB.stroke }]}
                  >
                    <Text style={{ color: swB.text, fontWeight: '700', fontSize: 13, textAlign: 'right' }}>
                      {next.titleAr}
                    </Text>
                    <Text style={{ color: s.textSecondary, fontSize: 11, textAlign: 'right', marginTop: 4 }}>
                      الآيات {formatRangeAr(rB.start, rB.end)}
                    </Text>
                  </Pressable>
                  <View style={[styles.contrastBadge, { backgroundColor: s.bgSurface, borderColor: s.brandAccent }]}>
                    <Text style={{ color: s.textPrimary, fontSize: 10, fontWeight: '700' }}>⇄ تقابل</Text>
                  </View>
                  <Pressable
                    onPress={() => {
                      setActiveSection(sec);
                      setRevealedVerses({});
                      setMapMode('study');
                    }}
                    style={[styles.card, styles.contrastCard, { backgroundColor: swA.fill, borderColor: swA.stroke }]}
                  >
                    <Text style={{ color: swA.text, fontWeight: '700', fontSize: 13, textAlign: 'right' }}>
                      {sec.titleAr}
                    </Text>
                    <Text style={{ color: s.textSecondary, fontSize: 11, textAlign: 'right', marginTop: 4 }}>
                      الآيات {formatRangeAr(rA.start, rA.end)}
                    </Text>
                  </Pressable>
                </View>
                <Text style={[styles.edgeHint, { color: s.textMuted }]}>↓ {next.relationshipNextLabelAr}</Text>
              </View>
            );
            i += 1;
            continue;
          }

          const swatch = tokens.thematic[sec.colorToken];
          const r = activeRange(sec);
          const prog = snap.progress[`${snap.settings.activeEditionId}:${sec.nodeId}`];
          elements.push(
            <View key={sec.nodeId} style={{ gap: 4 }}>
              <Pressable
                onPress={() => {
                  setActiveSection(sec);
                  setRevealedVerses({});
                  setMapMode('study');
                }}
                style={[
                  styles.card,
                  { backgroundColor: swatch.fill, borderColor: swatch.stroke, borderRightWidth: 5 },
                ]}
              >
                <View style={styles.headerRow}>
                  <View style={[styles.rosettePill, { backgroundColor: s.bgSurface, borderColor: swatch.stroke }]}>
                    <Text style={{ color: swatch.text, fontSize: 11, fontWeight: '700' }}>
                      {formatRangeAr(r.start, r.end)}
                    </Text>
                  </View>
                  <Text style={[styles.cardTitle, { color: swatch.text, flex: 1, textAlign: 'right' }]}>
                    {toArabicIndicDigits(i + 1)}. {sec.titleAr}
                  </Text>
                </View>
                <Text style={{ color: s.textSecondary, fontSize: 12, textAlign: 'right', marginTop: 6 }}>
                  {sec.sharedStemLabelAr ? `✦ محور لفظي: ${sec.sharedStemLabelAr}  •  ` : ''}
                  {prog ? t('ar', `mastery.${prog.mastery_status}`) : t('ar', 'mastery.not_started')}
                </Text>
              </Pressable>
              {i < nodes.length - 1 && (
                <Text style={[styles.edgeHint, { color: s.textMuted }]}>↓ {sec.relationshipNextLabelAr}</Text>
              )}
            </View>
          );
        }
        return <View style={{ gap: 6 }}>{elements}</View>;
      };

      const renderStudy = () => {
        const swatch = tokens.thematic[activeSection.colorToken];
        const r = activeRange(activeSection);
        const idxInSurah = activeSurah.sections.findIndex((x) => x.nodeId === activeSection.nodeId);
        const nextSec = activeSurah.sections[idxInSurah + 1];

        return (
          <View style={{ gap: 12 }}>
            <View style={[styles.card, { backgroundColor: swatch.fill, borderColor: swatch.stroke, borderRightWidth: 5 }]}>
              <Text style={[styles.cardTitle, { color: swatch.text, textAlign: 'right', fontSize: 17 }]}>
                {activeSection.titleAr}
              </Text>
              <Text style={{ color: s.textSecondary, textAlign: 'right', marginTop: 4, fontSize: 12 }}>
                الآيات {formatRangeAr(r.start, r.end)} • {isWarsh ? 'ورش (المدني الأخير)' : 'حفص (الكوفي)'}
              </Text>
              <Text style={{ color: swatch.text, textAlign: 'right', marginTop: 8, fontSize: 13, lineHeight: 21 }}>
                {activeSection.hintAr}
              </Text>
            </View>

            {/* Shared-stem rhetorical hub visualization for Surah An-Naba 78:6-16 (PD-14!) */}
            {activeSurah.surahNumber === 78 && activeSection.nodeId === 'arc-78-02' && (
              <View style={[styles.card, { backgroundColor: s.bgElevated, borderColor: s.brandAccent }]}>
                <Text style={{ color: s.textMuted, fontSize: 11, textAlign: 'center', marginBottom: 8 }}>
                  إسقاط بصري غير مدمّر (PD-14) مستوحى من الخريطة المرجعية
                </Text>
                <View style={{ alignItems: 'center', gap: 6 }}>
                  <View style={[styles.stemPill, { backgroundColor: s.bgSurface, borderColor: s.brandAccent }]}>
                    <Text style={{ fontFamily: quranFontFamily, fontSize: 20, color: s.textPrimary }}>أَلَمْ</Text>
                  </View>
                  <Text style={{ fontSize: 11, color: s.textMuted }}>↙   ↓   ↘</Text>
                  <View style={styles.rowWrap}>
                    {['الْأَرْضَ مِهَادًا (٦)', 'وَالْجِبَالَ أَوْتَادًا (٧)', 'أَزْوَاجًا (٨)'].map((lbl) => (
                      <View key={lbl} style={[styles.branchChip, { backgroundColor: swatch.fill, borderColor: swatch.stroke }]}>
                        <Text style={{ fontSize: 12, color: swatch.text, fontWeight: '600' }}>{lbl}</Text>
                      </View>
                    ))}
                  </View>
                </View>
              </View>
            )}

            {/* Progressive Hide + Cloze Controls */}
            <View style={[styles.segmented, { backgroundColor: s.bgElevated }]}>
              {(['full', 'first_words', 'theme', 'hidden'] as HideMode[]).map((hm) => (
                <Pressable
                  key={hm}
                  onPress={() => {
                    setClozeMode(false);
                    setRevealedVerses({});
                    setHideMode(hm);
                    if (hm === 'hidden') setPeekCount((c) => c + 1);
                  }}
                  style={[styles.segBtn, !clozeMode && hideMode === hm && { backgroundColor: s.bgSurface }]}
                >
                  <Text style={{ fontSize: 11, color: !clozeMode && hideMode === hm ? s.brandPrimary : s.textSecondary, fontWeight: '600' }}>
                    {t('ar', `hide.${hm}`)}
                  </Text>
                </Pressable>
              ))}
              <Pressable
                onPress={() => {
                  setRevealedVerses({});
                  setClozeMode((c) => !c);
                }}
                style={[styles.segBtn, clozeMode && { backgroundColor: s.bgSurface }]}
              >
                <Text style={{ fontSize: 11, color: clozeMode ? s.brandPrimary : s.textSecondary, fontWeight: '600' }}>
                  فراغات
                </Text>
              </Pressable>
            </View>

            {/* REAL Verified KFGQPC Verses */}
            {loadingVerses ? (
              <ActivityIndicator color={s.brandPrimary} style={{ marginVertical: 20 }} />
            ) : verseError ? (
              <View style={[styles.notice, { backgroundColor: tokens.thematic.theme_terracotta.fill, borderColor: tokens.thematic.theme_terracotta.stroke }]}>
                <Text style={{ color: tokens.thematic.theme_terracotta.text, fontSize: 12, textAlign: 'right' }}>
                  {verseError}
                </Text>
              </View>
            ) : (
              <View style={{ gap: 10 }}>
                {sectionVerses.map((v) => {
                  const isRevealed = revealedVerses[v.verse_number];
                  const isPlaying = playingVerse === v.verse_number;
                  const showFull = hideMode === 'full' || isRevealed;
                  return (
                    <Pressable
                      key={v.verse_uid}
                      onPress={() => {
                        if (!showFull || clozeMode) {
                          setRevealedVerses((p) => ({ ...p, [v.verse_number]: !p[v.verse_number] }));
                          setPeekCount((c) => c + 1);
                        }
                      }}
                      style={[
                        styles.verseCard,
                        {
                          backgroundColor: isPlaying ? tokens.thematic.theme_emerald_earth.fill : s.bgSurface,
                          borderColor: isPlaying ? s.brandPrimary : s.borderSubtle,
                        },
                      ]}
                    >
                      <View style={styles.headerRow}>
                        <Pressable
                          onPress={() => (isPlaying ? stopAudio() : playVerseAudio(v.verse_number))}
                          style={[styles.miniPlayBtn, { backgroundColor: s.bgElevated }]}
                        >
                          <Text style={{ fontSize: 11, color: s.brandPrimary, fontWeight: '700' }}>
                            {isPlaying ? '⏸' : '▶'}
                          </Text>
                        </Pressable>
                        <View style={[styles.ayahRosette, { borderColor: s.brandAccent }]}>
                          <Text style={{ fontSize: 12, fontWeight: '700', color: s.brandAccent }}>
                            {toArabicIndicDigits(v.verse_number)}
                          </Text>
                        </View>
                      </View>

                      {clozeMode && !isRevealed ? (
                        <Text
                          style={{
                            fontFamily: quranFontFamily,
                            fontSize: 22,
                            lineHeight: 46,
                            color: s.textPrimary,
                            textAlign: 'right',
                            marginTop: 8,
                          }}
                        >
                          {buildClozePrompt(v.text_uthmani, 2)
                            .tokens.map((tk) => tk.text)
                            .join(' ')}
                        </Text>
                      ) : showFull ? (
                        <Text
                          style={{
                            fontFamily: quranFontFamily,
                            fontSize: 23,
                            lineHeight: 48,
                            color: s.textPrimary,
                            textAlign: 'right',
                            marginTop: 8,
                          }}
                        >
                          {v.text_uthmani}
                        </Text>
                      ) : (
                        <View style={{ paddingVertical: 14, alignItems: 'center' }}>
                          <Text style={{ color: s.textSecondary, fontSize: 15 }}>
                            {hideMode === 'first_words'
                              ? buildProgressiveHint(v.text_uthmani, 'first_words')
                              : '░░░░  اضغط لكشف الآية  ░░░░'}
                          </Text>
                        </View>
                      )}
                    </Pressable>
                  );
                })}
              </View>
            )}

            {/* Audio Range Play + Repeat */}
            <View style={styles.headerRow}>
              <Pressable
                onPress={() => setRepeatCount((c) => (c === 5 ? 1 : c + 2))}
                style={[styles.secondaryBtn, { borderColor: s.borderSubtle }]}
              >
                <Text style={{ color: s.textPrimary, fontSize: 12, fontWeight: '600' }}>
                  ×{toArabicIndicDigits(repeatCount)}
                </Text>
              </Pressable>
              <Pressable
                onPress={() => playVerseAudio(r.start, r.end)}
                style={[
                  styles.primaryBtn,
                  {
                    flex: 1,
                    marginTop: 0,
                    backgroundColor: audioCheck.status === 'available' ? s.brandPrimary : s.bgElevated,
                  },
                ]}
              >
                <Text style={{ color: audioCheck.status === 'available' ? s.brandPrimaryText : s.textMuted, fontWeight: '700', fontSize: 14 }}>
                  {audioCheck.status === 'available'
                    ? `▶ استمع للمقطع (${formatRangeAr(r.start, r.end)})`
                    : 'صوت ورش قيد التدقيق'}
                </Text>
              </Pressable>
            </View>

            {/* Rabt Transition Card */}
            {nextSec && (
              <Pressable
                onPress={() => {
                  setActiveSection(nextSec);
                  setRevealedVerses({});
                  setHideMode('full');
                }}
                style={[styles.card, { backgroundColor: s.bgElevated, borderColor: s.borderSubtle }]}
              >
                <Text style={{ color: s.brandAccent, fontSize: 11, fontWeight: '700', textAlign: 'right' }}>
                  جسر الربط ← المقطع التالي
                </Text>
                <Text style={{ color: s.textPrimary, fontWeight: '700', textAlign: 'right', marginTop: 4 }}>
                  {nextSec.titleAr} ({formatRangeAr(activeRange(nextSec).start, activeRange(nextSec).end)})
                </Text>
              </Pressable>
            )}

            {/* FSRS Self-Rating */}
            <Text style={[styles.sectionLabel, { color: s.textMuted }]}>قيّم استرجاعك لتحديث جدول FSRS</Text>
            <View style={styles.headerRow}>
              {(['again', 'hard', 'good', 'easy'] as RecallRating[]).map((rt) => (
                <Pressable
                  key={rt}
                  onPress={() => recordRecall(activeSection, rt)}
                  style={[styles.chip, { flex: 1, alignItems: 'center', backgroundColor: s.bgSurface, borderColor: s.borderSubtle }]}
                >
                  <Text style={{ color: s.textPrimary, fontWeight: '600', fontSize: 12 }}>{t('ar', `rating.${rt}`)}</Text>
                </Pressable>
              ))}
            </View>
          </View>
        );
      };

      return (
        <ScrollView contentContainerStyle={styles.pad}>
          <View style={styles.headerRow}>
            <Pressable onPress={() => { stopAudio(); setInMap(false); }}>
              <Text style={{ color: s.brandPrimary, fontWeight: '700' }}>← {t('ar', 'common.back')}</Text>
            </Pressable>
            <Text style={[styles.cardTitle, { color: s.textPrimary }]}>{activeSurah.nameAr}</Text>
            <Text style={[styles.badgeTiny, { color: s.brandAccent }]}>
              {isWarsh ? `ورش ${toArabicIndicDigits(activeSurah.warshCount)}` : `حفص ${toArabicIndicDigits(activeSurah.hafsCount)}`}
            </Text>
          </View>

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

          {audioCheck.status === 'unavailable_no_fallback' && (
            <View style={[styles.notice, { backgroundColor: tokens.thematic.theme_amber_ochre.fill, borderColor: tokens.thematic.theme_amber_ochre.stroke }]}>
              <Text style={{ color: tokens.thematic.theme_amber_ochre.text, fontSize: 12, textAlign: 'right' }}>
                {t('ar', 'audio.unavailable_no_fallback')}
              </Text>
            </View>
          )}

          {mapMode === 'overview' && renderOverview()}
          {mapMode === 'study' && renderStudy()}
          {mapMode === 'linear' && (
            <View style={{ gap: 10 }}>
              {activeSurah.sections.map((sec) => {
                const swatch = tokens.thematic[sec.colorToken];
                const r = activeRange(sec);
                const sv = verses.filter((v) => v.verse_number >= r.start && v.verse_number <= r.end);
                return (
                  <View key={sec.nodeId} style={[styles.card, { backgroundColor: s.bgSurface, borderRightWidth: 4, borderRightColor: swatch.stroke, borderColor: s.borderSubtle }]}>
                    <Text style={{ color: swatch.text, fontWeight: '700', textAlign: 'right', marginBottom: 6 }}>
                      {sec.titleAr} ({formatRangeAr(r.start, r.end)})
                    </Text>
                    <Text style={{ fontFamily: quranFontFamily, fontSize: 21, lineHeight: 44, color: s.textPrimary, textAlign: 'right' }}>
                      {sv.map((v) => `${v.text_uthmani} ﴿${toArabicIndicDigits(v.verse_number)}﴾`).join(' ')}
                    </Text>
                  </View>
                );
              })}
            </View>
          )}
        </ScrollView>
      );
    }

    // ===================== MAIN TAB SCREENS =====================
    return (
      <ScrollView contentContainerStyle={styles.pad}>
        {tab === 'home' && (
          <View style={{ gap: 14 }}>
            <View style={styles.headerRow}>
              <View style={[styles.rosettePill, { backgroundColor: s.bgElevated, borderColor: s.borderSubtle }]}>
                <Text style={{ color: s.brandPrimary, fontSize: 11, fontWeight: '700' }}>
                  {isWarsh ? 'ورش • المدني الأخير' : 'حفص • الكوفي'}
                </Text>
              </View>
              <Text style={[styles.displayTitle, { color: s.textPrimary, fontSize: 22 }]}>{t('ar', 'app.name')}</Text>
            </View>

            <View style={[styles.card, { backgroundColor: s.bgSurface, borderColor: s.borderSubtle }]}>
              <Text style={{ color: s.textMuted, fontSize: 12, textAlign: 'right' }}>متابعة التعلّم</Text>
              <Text style={[styles.cardTitle, { color: s.textPrimary, textAlign: 'right', fontSize: 20, marginTop: 4 }]}>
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

            <Text style={[styles.sectionLabel, { color: s.textMuted }]}>السور المتاحة حاليًا</Text>
            <View style={styles.contrastRow}>
              {PILOT_SURAH_CATALOG.map((su) => (
                <Pressable
                  key={su.surahNumber}
                  onPress={() => {
                    setActiveSurah(su);
                    setActiveSection(su.sections[0]!);
                    setMapMode('overview');
                    setInMap(true);
                  }}
                  style={[styles.card, { flex: 1, backgroundColor: s.bgSurface, borderColor: s.borderSubtle }]}
                >
                  <Text style={[styles.cardTitle, { color: s.textPrimary, textAlign: 'right' }]}>{su.nameAr}</Text>
                  <Text style={{ color: s.textMuted, fontSize: 12, textAlign: 'right', marginTop: 4 }}>
                    {toArabicIndicDigits(surahVerseCount(su))} آية
                  </Text>
                </Pressable>
              ))}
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
                <Text style={{ color: s.textMuted, textAlign: 'right' }}>
                  لم تسجل جلسات استرجاع بعد. افتح سورة النازعات واضغط تقييمًا بعد المذاكرة.
                </Text>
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
              onPress={() => {
                stopAudio();
                setSnap((p) => ({
                  ...p,
                  settings: {
                    ...p.settings,
                    activeEditionId: p.settings.activeEditionId === HAFS_EDITION_ID ? WARSH_EDITION_ID : HAFS_EDITION_ID,
                  },
                }));
              }}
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
    );
  })();

  const phoneFrame = (
    <SafeAreaView
      style={[
        styles.root,
        { backgroundColor: s.bgCanvas },
        Platform.OS === 'web' && styles.webPhoneFrame,
      ]}
    >
      <StatusBar style={snap.settings.themeMode === 'dark' ? 'light' : 'dark'} />
      <View style={{ flex: 1 }}>{shellContent}</View>

      {toast && (
        <View style={[styles.toast, { backgroundColor: s.textPrimary }]}>
          <Text style={{ color: s.bgSurface, fontSize: 12, fontWeight: '600', textAlign: 'center' }}>{toast}</Text>
        </View>
      )}

      {playingVerse !== null && audioCheck.status === 'available' && (
        <View style={[styles.miniAudio, { backgroundColor: s.brandPrimary }]}>
          <Pressable onPress={stopAudio}>
            <Text style={{ color: s.brandPrimaryText, fontWeight: '700', fontSize: 14 }}>⏹</Text>
          </Pressable>
          <Text style={{ color: s.brandPrimaryText, fontWeight: '600', fontSize: 12 }}>
            {activeSurah.nameAr} • آية {toArabicIndicDigits(playingVerse)} • {audioCheck.audio_edition?.reciter_name_ar}
          </Text>
        </View>
      )}

      {snap.settings.onboardingDone && (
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
                  stopAudio();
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
      )}
    </SafeAreaView>
  );

  if (Platform.OS === 'web') {
    return <View style={styles.webStage}>{phoneFrame}</View>;
  }
  return phoneFrame;
}

const styles = StyleSheet.create({
  webStage: { flex: 1, alignItems: 'center', justifyContent: 'center', backgroundColor: '#EAE4D8', paddingVertical: 16 },
  webPhoneFrame: {
    width: '100%',
    maxWidth: 420,
    maxHeight: 880,
    borderRadius: 34,
    overflow: 'hidden',
    borderWidth: 6,
    borderColor: '#1A2421',
  },
  root: { flex: 1 },
  pad: { padding: 16, gap: 12 },
  heroHeader: { alignItems: 'center', marginVertical: 20, gap: 8 },
  logoBadge: { width: 58, height: 58, borderRadius: 18, alignItems: 'center', justifyContent: 'center' },
  logoGlyph: { fontSize: 30, fontWeight: '700' },
  displayTitle: { fontSize: 26, fontWeight: '700' },
  bodyMuted: { fontSize: 14, lineHeight: 22 },
  sectionLabel: { fontSize: 12, fontWeight: '700', textAlign: 'right', marginTop: 8 },
  card: { padding: 14, borderRadius: 16, borderWidth: 1.5 },
  verseCard: { padding: 14, borderRadius: 16, borderWidth: 1.5 },
  cardTitle: { fontSize: 15, fontWeight: '700' },
  cardSub: { fontSize: 13, marginTop: 4 },
  rowWrap: { flexDirection: 'row-reverse', flexWrap: 'wrap', gap: 8, justifyContent: 'center' },
  contrastRow: { flexDirection: 'row', alignItems: 'stretch', gap: 6 },
  contrastCard: { flex: 1, padding: 10 },
  contrastBadge: { alignSelf: 'center', paddingHorizontal: 6, paddingVertical: 4, borderRadius: 999, borderWidth: 1 },
  rosettePill: { paddingHorizontal: 9, paddingVertical: 3, borderRadius: 999, borderWidth: 1 },
  ayahRosette: { width: 28, height: 28, borderRadius: 999, borderWidth: 1.5, alignItems: 'center', justifyContent: 'center' },
  miniPlayBtn: { paddingHorizontal: 10, paddingVertical: 5, borderRadius: 999 },
  stemPill: { paddingHorizontal: 20, paddingVertical: 6, borderRadius: 999, borderWidth: 1.5 },
  branchChip: { paddingHorizontal: 10, paddingVertical: 6, borderRadius: 10, borderWidth: 1 },
  edgeHint: { textAlign: 'center', fontSize: 11, marginVertical: 2 },
  chip: { paddingVertical: 8, paddingHorizontal: 12, borderRadius: 999, borderWidth: 1 },
  primaryBtn: { marginTop: 12, paddingVertical: 13, borderRadius: 14, alignItems: 'center' },
  primaryBtnText: { fontSize: 15, fontWeight: '700' },
  secondaryBtn: { paddingVertical: 12, paddingHorizontal: 14, borderRadius: 14, borderWidth: 1.5, alignItems: 'center' },
  headerRow: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', gap: 8 },
  badgeTiny: { fontSize: 11, fontWeight: '700' },
  segmented: { flexDirection: 'row-reverse', padding: 4, borderRadius: 12, gap: 4 },
  segBtn: { flex: 1, paddingVertical: 8, borderRadius: 9, alignItems: 'center' },
  notice: { padding: 10, borderRadius: 12, borderWidth: 1 },
  toast: { marginHorizontal: 16, marginBottom: 8, padding: 10, borderRadius: 12 },
  miniAudio: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', paddingHorizontal: 16, paddingVertical: 10 },
  tabBar: { flexDirection: 'row', borderTopWidth: 1, paddingVertical: 10 },
  tabItem: { flex: 1, alignItems: 'center', paddingVertical: 4 },
});
