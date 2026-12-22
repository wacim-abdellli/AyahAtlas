import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../../domain/use_cases/quiz_academy_engine.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_atlas_emblem.dart';
import '../../core/widgets/ayah_visual_cue.dart';
import '../../core/widgets/immersive_quran_player.dart';
import '../../core/widgets/offline_downloads_sheet.dart';
import '../app_shell/view_models/app_view_model.dart';
import '../memorization/surah_mastery_exam_screen.dart';
import '../quizzes/quiz_center_screen.dart';
import '../quizzes/thematic_atlas_screen.dart';

/// Upgraded V3 Kairouan Editorial Home Screen with 6 balanced sections:
/// Masthead, Hero Resume Folio, 2×2 Quick Hub (Quizzes, Player, Review, Nida' Atlas),
/// Memorization Paths, Bookmarks & Ready Surahs Shelf, and Full Mushaf Entry.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  void _openRiwayaSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AtlasRadii.lg)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('اختر الرواية', style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17)),
              const SizedBox(height: 10),
              for (final r in QuranRiwaya.values)
                ListTile(
                  shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
                  tileColor: vm.riwaya == r ? p.swatch(ThematicColorKey.deepGold).fill : null,
                  leading: Icon(
                    vm.riwaya == r ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: p.brandPrimary,
                  ),
                  title: Text(r.fullLabelAr, style: AtlasTypography.body(p.textPrimary, weight: FontWeight.w700)),
                  subtitle: Text(
                    '${r.countingSystemAr} • ${formatNum(r == QuranRiwaya.hafs ? 6236 : 6214)} آية',
                    style: AtlasTypography.caption(p.textMuted),
                  ),
                  onTap: () {
                    vm.setRiwaya(r);
                    Navigator.pop(ctx);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final due = vm.dueBranches;
    final lastSu = vm.lastSurah;
    final lastBr = vm.lastBranch ?? lastSu.branches.first;
    final lastFrac = vm.surahProgressFraction(lastSu);
    final lastDone = vm.completedBranchCount(lastSu);
    final savedPos = vm.readingPositionFor(lastSu.surahNumber);
    final bookmarks = vm.activeEditionBookmarks;
    final recentList = vm.recentSurahs;
    final quizStats = vm.quizAcademyStats;
    final goldSw = p.swatch(ThematicColorKey.deepGold);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
      children: [
        // 1. Minimalist Editorial Masthead
        Row(
          children: [
            Builder(builder: (_) {
              final (logoFill, logoAccent, logoTrunk) = ayahAtlasLogoColors(isDark: p.isDark);
              return AyahAtlasEmblem(
                primaryColor: logoFill,
                accentColor: logoAccent,
                trunkColor: logoTrunk,
                size: 40,
              );
            }),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        'مثاني',
                        style: AtlasTypography.displayTitle(p.textPrimary).copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Mathani',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                          color: p.brandAccent.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'تلاوةٌ بتدبّر، وحفظٌ يثبت في القلب',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            InkWell(
              borderRadius: AtlasRadii.pillBorder,
              onTap: () => _openRiwayaSheet(context),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: p.bgElevated,
                  borderRadius: AtlasRadii.pillBorder,
                  border: Border.all(color: p.borderStrong.withValues(alpha: 0.7)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      vm.riwaya.shortLabelAr,
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: p.brandPrimary),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.swap_horiz_rounded, size: 15, color: p.brandPrimary),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              onPressed: vm.toggleTheme,
              tooltip: vm.isDark ? 'المظهر الفاتح' : 'المظهر الداكن',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                vm.isDark ? Icons.wb_sunny_outlined : Icons.nightlight_outlined,
                color: p.brandAccent,
                size: 21,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // 2. Hero Manuscript Folio
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: p.bgSurface,
            borderRadius: AtlasRadii.xlBorder,
            border: Border.all(color: p.borderStrong.withValues(alpha: 0.75), width: 1.1),
            boxShadow: AtlasShadows.elevated(p.isDark, tint: p.brandPrimary),
          ),
          child: AtlasGeometricHeaderBg(
            palette: p,
            opacity: p.isDark ? 0.16 : 0.12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 3,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        p.brandAccent.withValues(alpha: 0.15),
                        p.brandAccent,
                        p.brandAccent.withValues(alpha: 0.15),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  savedPos != null && savedPos.verseNumber > 1
                                      ? 'أكمل القراءة • توقفت عند الآية ${formatNum(savedPos.verseNumber)}'
                                      : 'أكمل رحلتك القرآنية',
                                  style: AtlasTypography.caption(p.brandAccent, weight: FontWeight.w800),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  lastSu.nameAr,
                                  style: AtlasTypography.displayTitle(p.textPrimary).copyWith(fontSize: 25),
                                ),
                                Text(
                                  lastBr.titleAr,
                                  style: AtlasTypography.body(p.textSecondary, size: 13),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          AtlasProgressRing(
                            progress: lastFrac,
                            activeColor: p.brandPrimary,
                            trackColor: p.bgElevated,
                            size: 60,
                            strokeWidth: 4.8,
                            child: Text(
                              '${formatNum(lastDone)}/${formatNum(lastSu.branches.length)}',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.brandPrimary),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: p.brandPrimary,
                                foregroundColor: p.brandPrimaryText,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
                              ),
                              onPressed: vm.continueLastBranch,
                              icon: const Icon(Icons.account_tree_rounded, size: 18),
                              label: Text(
                                savedPos != null && savedPos.verseNumber > 1
                                    ? 'استأنف من الآية ${formatNum(savedPos.verseNumber)}'
                                    : 'افتح خريطة السورة',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: p.textPrimary,
                              side: BorderSide(color: p.brandAccent.withValues(alpha: 0.7)),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
                            ),
                            onPressed: () async {
                              if (vm.playingVerse == null) {
                                final ok = await vm.playSurah(
                                  fromVerse: savedPos != null && savedPos.verseNumber > 1
                                      ? savedPos.verseNumber
                                      : 1,
                                );
                                if (!ok) return;
                              }
                              if (!context.mounted) return;
                              showImmersiveQuranPlayer(context: context, vm: vm, palette: p);
                            },
                            icon: Icon(Icons.headphones_rounded, size: 17, color: p.brandAccent),
                            label: const Text('استمع', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Full-Surah Mastery Exam button directly on the last-read Surah card
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: p.brandPrimary,
                            backgroundColor: p.bgElevated.withValues(alpha: 0.55),
                            side: BorderSide(color: p.brandAccent.withValues(alpha: 0.5)),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => SurahMasteryExamScreen(
                                vm: vm,
                                palette: p,
                                spec: lastSu,
                              ),
                            ),
                          ),
                          icon: Icon(Icons.fact_check_rounded, size: 17, color: p.brandAccent),
                          label: Text(
                            'الاختبار الشامل للسورة (${formatNum(lastSu.branches.length)} مقاطع)',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Divider(height: 1, color: p.borderSubtle),
                      const SizedBox(height: 6),
                      // Direct Prev / Next Surah navigation strip (RTL-accurate arrows)
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              borderRadius: AtlasRadii.smBorder,
                              onTap: lastSu.surahNumber > 1
                                  ? () => vm.openSurahByNumber(lastSu.surahNumber - 1)
                                  : null,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // RTL: chevron_left_rounded visually points RIGHT (>) = previous
                                    Icon(
                                      Icons.chevron_left_rounded,
                                      size: 17,
                                      color: lastSu.surahNumber > 1
                                          ? p.brandPrimary
                                          : p.textMuted.withValues(alpha: 0.35),
                                    ),
                                    Flexible(
                                      child: Text(
                                        lastSu.surahNumber > 1
                                            ? 'السابقة: ${vm.surahNameForNumber(lastSu.surahNumber - 1)}'
                                            : 'بداية المصحف',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.2,
                                          fontWeight: FontWeight.w700,
                                          color: lastSu.surahNumber > 1
                                              ? p.textSecondary
                                              : p.textMuted.withValues(alpha: 0.45),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Container(width: 1, height: 18, color: p.borderSubtle),
                          Expanded(
                            child: InkWell(
                              borderRadius: AtlasRadii.smBorder,
                              onTap: lastSu.surahNumber < 114
                                  ? () => vm.openSurahByNumber(lastSu.surahNumber + 1)
                                  : null,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        lastSu.surahNumber < 114
                                            ? 'التالية: ${vm.surahNameForNumber(lastSu.surahNumber + 1)}'
                                            : 'نهاية المصحف',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.2,
                                          fontWeight: FontWeight.w800,
                                          color: lastSu.surahNumber < 114
                                              ? p.brandPrimary
                                              : p.textMuted.withValues(alpha: 0.45),
                                        ),
                                      ),
                                    ),
                                    // RTL: chevron_right_rounded visually points LEFT (<) = next
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: 17,
                                      color: lastSu.surahNumber < 114
                                          ? p.brandAccent
                                          : p.textMuted.withValues(alpha: 0.35),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 3. Recent Surahs Shelf («السور الأخيرة») — real SQLite history!
        if (recentList.isNotEmpty) ...[
          Row(
            children: [
              Text('السور الأخيرة', style: AtlasTypography.sectionHeading(p.textMuted)),
              const Spacer(),
              Text(
                'آخر ${formatNum(recentList.length)} سور',
                style: AtlasTypography.caption(p.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 9),
          SizedBox(
            height: 112,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: recentList.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, idx) {
                final rec = recentList[idx];
                return InkWell(
                  borderRadius: AtlasRadii.lgBorder,
                  onTap: () => vm.openSurahByNumber(
                    rec.surahNumber,
                    focusVerse: rec.lastVerseNumber > 1 ? rec.lastVerseNumber : null,
                  ),
                  child: Container(
                    width: 152,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.bgSurface,
                      borderRadius: AtlasRadii.lgBorder,
                      border: Border.all(
                        color: rec.isComplete
                            ? p.brandAccent.withValues(alpha: 0.7)
                            : p.borderSubtle,
                      ),
                      boxShadow: AtlasShadows.soft(p.isDark),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: rec.isComplete ? goldSw.fill : p.bgElevated,
                                borderRadius: AtlasRadii.pillBorder,
                              ),
                              child: Text(
                                rec.isComplete
                                    ? 'مكتملة ✓'
                                    : 'آية ${formatNum(rec.lastVerseNumber)}',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: rec.isComplete ? p.brandAccent : p.textSecondary,
                                ),
                              ),
                            ),
                            const Spacer(),
                            if (rec.totalBranches > 0)
                              Text(
                                '${formatNum(rec.doneBranches)}/${formatNum(rec.totalBranches)}',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: p.textMuted,
                                ),
                              ),
                          ],
                        ),
                        const Spacer(),
                        Text(
                          rec.nameAr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 14.5),
                        ),
                        Text(
                          '${formatNum(rec.totalVerses)} آية • اضغط للاستئناف',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AtlasTypography.caption(p.textMuted).copyWith(fontSize: 10),
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: AtlasRadii.pillBorder,
                          child: LinearProgressIndicator(
                            value: rec.progressFraction.clamp(0.0, 1.0),
                            minHeight: 3.5,
                            backgroundColor: p.bgElevated,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              rec.isComplete ? p.brandAccent : p.brandPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
        ],

        // 4. Upgraded Quiz Academy Live Showcase Card («الاختبارات والتثبيت»)
        _buildQuizAcademyHomeCard(context, quizStats),
        const SizedBox(height: 14),

        // 5. Quick Access Row (Review, Player, Nida' Atlas)
        Row(
          children: [
            Expanded(
              child: _hubCard(
                icon: Icons.psychology_alt_outlined,
                title: 'مراجعة اليوم',
                subtitle: due.isNotEmpty ? '${formatNum(due.length)} فرع مستحق' : 'مُنجز اليوم ✓',
                colorKey: ThematicColorKey.sageGarden,
                onTap: () => due.isNotEmpty ? vm.startDueBranchReview(due.first) : vm.setTab(3),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _hubCard(
                icon: Icons.graphic_eq_rounded,
                title: 'مشغّل التلاوة',
                subtitle: '${vm.activeReciter.nameAr.split(' ').first} • ${formatNum(vm.availableReciters.length)}',
                colorKey: ThematicColorKey.indigo,
                onTap: () async {
                  if (vm.playingVerse == null) {
                    final ok = await vm.playSurah();
                    if (!ok) return;
                  }
                  if (!context.mounted) return;
                  showImmersiveQuranPlayer(context: context, vm: vm, palette: p);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _hubWideCard(
          icon: Icons.campaign_outlined,
          title: 'أطلس النداءات والمواضيع',
          subtitle: 'استكشف نداءات بني آدم والمؤمنين ومواضيع السور في مكان واحد',
          colorKey: ThematicColorKey.deepGold,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => ThematicAtlasScreen(vm: vm, p: p)),
          ),
        ),
        const SizedBox(height: 18),

        // 4. Live Journey Snapshot («ملخّص رحلتك») — real learner progress & offline readiness
        _buildJourneySnapshot(context, due.length),
        const SizedBox(height: 18),

        // 5. Bookmarks Quick Row (when saved)
        if (bookmarks.isNotEmpty) ...[
          Row(
            children: [
              Text('إشاراتك المرجعية', style: AtlasTypography.sectionHeading(p.textMuted)),
              const Spacer(),
              TextButton(
                style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                onPressed: () => vm.setTab(2),
                child: Text(
                  'الكل (${formatNum(bookmarks.length)})',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.brandPrimary),
                ),
              ),
            ],
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: bookmarks.take(8).length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final bm = bookmarks[idx];
                final entryName = vm.surahCatalog
                        .where((e) => e.surahNumber == bm.surahNumber)
                        .map((e) => e.nameAr)
                        .firstOrNull ??
                    'سورة ${formatNum(bm.surahNumber)}';
                return ActionChip(
                  avatar: Icon(Icons.bookmark_rounded, size: 15, color: p.brandAccent),
                  label: Text(
                    '$entryName • ${formatNum(bm.verseNumber)}',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.textPrimary),
                  ),
                  backgroundColor: goldSw.fill,
                  side: BorderSide(color: p.brandAccent.withValues(alpha: 0.45)),
                  onPressed: () => vm.openSurahByNumber(bm.surahNumber, focusVerse: bm.verseNumber),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
        ],

        // 6. Smart Actionable Surahs Shelf («سور تستحق اهتمامك»)
        _buildActionableSurahsShelf(context, due),
        const SizedBox(height: 18),

        // 7. Full 114-Surah Mushaf Entry
        InkWell(
          borderRadius: AtlasRadii.mdBorder,
          onTap: () => vm.setTab(1),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: p.bgElevated.withValues(alpha: 0.7),
              borderRadius: AtlasRadii.mdBorder,
              border: Border.all(color: p.borderSubtle),
            ),
            child: Row(
              children: [
                Icon(Icons.menu_book_rounded, color: p.brandAccent, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'تصفح المصحف الكامل (${formatNum(114)} سورة)',
                        style: AtlasTypography.body(p.textPrimary, size: 13.5, weight: FontWeight.w700),
                      ),
                      Text(
                        'بحث فوري بلا تشكيل في جميع الآيات والنداءات',
                        style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: p.textMuted),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuizAcademyHomeCard(BuildContext context, QuizAcademyStats stats) {
    final emSw = p.swatch(ThematicColorKey.emeraldEarth);
    final modes = const [
      (QuizMode.cloze, Icons.edit_note_rounded, 'إكمال'),
      (QuizMode.nextAyah, Icons.skip_next_rounded, 'التالية'),
      (QuizMode.thematicLink, Icons.account_tree_outlined, 'ربط'),
      (QuizMode.nidaCategory, Icons.campaign_outlined, 'نداءات'),
      (QuizMode.audioRecall, Icons.headphones_rounded, 'سمعي'),
      (QuizMode.ayahOrdering, Icons.format_list_numbered_rtl_rounded, 'ترتيب'),
    ];
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: p.bgSurface,
        borderRadius: AtlasRadii.xlBorder,
        border: Border.all(color: emSw.stroke.withValues(alpha: 0.48), width: 1.15),
        boxShadow: AtlasShadows.soft(p.isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: AtlasRadii.mdBorder,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => QuizCenterScreen(vm: vm, p: p)),
            ),
            child: Row(
              children: [
                AtlasProgressRing(
                  progress: stats.totalQuizzes == 0 ? 0.08 : stats.levelProgress,
                  activeColor: emSw.stroke,
                  trackColor: p.bgElevated,
                  size: 50,
                  strokeWidth: 4.5,
                  child: Text(
                    'م${formatNum(stats.level)}',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: emSw.stroke),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'الاختبارات والتثبيت • ${stats.rankTitleAr}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 14.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        stats.totalQuizzes == 0
                            ? '6 أوضاع × 3 مستويات لجميع السور (114)'
                            : '${formatNum(stats.xp)} نقطة • دقة ${formatNum(stats.avgAccuracyPct)}% • ${formatNum(stats.totalQuizzes)} اختبار',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AtlasTypography.caption(p.textMuted).copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: emSw.stroke),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // 6 compact mode pills
          Row(
            children: [
              for (final (mode, icon, label) in modes)
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => QuizCenterScreen(vm: vm, p: p, initialMode: mode),
                      ),
                    ),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      decoration: BoxDecoration(
                        color: p.bgElevated,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: p.borderSubtle),
                      ),
                      child: Column(
                        children: [
                          Icon(icon, size: 17, color: emSw.stroke),
                          const SizedBox(height: 2),
                          Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (stats.missedCount > 0) ...[
            const SizedBox(height: 10),
            InkWell(
              borderRadius: AtlasRadii.pillBorder,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => QuizCenterScreen(vm: vm, p: p)),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: p.swatch(ThematicColorKey.amberOchre).fill,
                  borderRadius: AtlasRadii.pillBorder,
                  border: Border.all(color: p.swatch(ThematicColorKey.amberOchre).stroke.withValues(alpha: 0.55)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.replay_rounded, size: 15, color: p.swatch(ThematicColorKey.amberOchre).stroke),
                    const SizedBox(width: 6),
                    Text(
                      'بنك أخطائك: ${formatNum(stats.missedCount)} آية تحتاج تثبيتًا',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: p.swatch(ThematicColorKey.amberOchre).text,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _hubWideCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required ThematicColorKey colorKey,
    required VoidCallback onTap,
  }) {
    final sw = p.swatch(colorKey);
    return InkWell(
      borderRadius: AtlasRadii.lgBorder,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: sw.softGradient,
          borderRadius: AtlasRadii.lgBorder,
          border: Border.all(color: sw.stroke.withValues(alpha: 0.42)),
        ),
        child: Row(
          children: [
            Icon(icon, color: sw.stroke, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AtlasTypography.cardTitle(sw.text).copyWith(fontSize: 13.5)),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w500).copyWith(fontSize: 10.5),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: sw.stroke),
          ],
        ),
      ),
    );
  }

  Widget _hubCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required ThematicColorKey colorKey,
    required VoidCallback onTap,
  }) {
    final sw = p.swatch(colorKey);
    return InkWell(
      borderRadius: AtlasRadii.lgBorder,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: sw.softGradient,
          borderRadius: AtlasRadii.lgBorder,
          border: Border.all(color: sw.stroke.withValues(alpha: 0.42)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: sw.stroke, size: 23),
            const SizedBox(height: 10),
            Text(title, style: AtlasTypography.cardTitle(sw.text).copyWith(fontSize: 13.5), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(subtitle, style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w500).copyWith(fontSize: 10.5), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }

  Widget _buildJourneySnapshot(BuildContext context, int dueCount) {
    final completedBranches = vm.activeEditionProgressList.length;
    final touchedSurahs = vm.activeEditionProgressList.map((e) => e.surahNumber).toSet().length;
    final downCount = vm.downloadedSurahCount;
    final downMb = (vm.downloadedTotalBytes / (1024 * 1024)).toStringAsFixed(0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('ملخّص رحلتك', style: AtlasTypography.sectionHeading(p.textMuted)),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _statTile(
                icon: Icons.verified_outlined,
                color: p.brandPrimary,
                value: formatNum(completedBranches),
                label: 'فروع محفوظة',
                hint: touchedSurahs > 0 ? 'في ${formatNum(touchedSurahs)} سور' : 'ابدأ الآن',
                onTap: () => vm.setTab(2),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _statTile(
                icon: Icons.event_available_outlined,
                color: dueCount > 0 ? p.warning : p.success,
                value: formatNum(dueCount),
                label: 'مستحق اليوم',
                hint: dueCount > 0 ? 'للمراجعة' : 'مُنجز',
                onTap: () => vm.setTab(3),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _statTile(
                icon: downCount > 0 ? Icons.offline_pin_rounded : Icons.cloud_download_outlined,
                color: p.brandAccent,
                value: formatNum(downCount),
                label: 'بدون إنترنت',
                hint: downCount > 0 ? '$downMb م.ب' : 'إدارة التحميل',
                onTap: () => showOfflineDownloadsSheet(context: context, vm: vm, palette: p),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _statTile({
    required IconData icon,
    required Color color,
    required String value,
    required String label,
    required String hint,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: AtlasRadii.lgBorder,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: p.bgSurface,
          borderRadius: AtlasRadii.lgBorder,
          border: Border.all(color: p.borderSubtle),
          boxShadow: AtlasShadows.soft(p.isDark),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 17, color: color),
                const Spacer(),
                Text(
                  value,
                  style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 18, height: 1.1),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AtlasTypography.caption(p.textPrimary, weight: FontWeight.w800).copyWith(fontSize: 11),
            ),
            Text(
              hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500).copyWith(fontSize: 9.8),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionableSurahsShelf(BuildContext context, List<FsrsCardState> due) {
    final byNum = <int, SurahTreeSpec>{for (final s in vm.surahTrees) s.surahNumber: s};
    final dueSurahSet = due.map((c) => c.surahNumber).toSet();
    final picked = <(SurahTreeSpec, String, ThematicColorKey)>[];
    final seen = <int>{};

    void addCandidate(int sNum, String reason, ThematicColorKey colorKey) {
      if (picked.length >= 6 || seen.contains(sNum)) return;
      final spec = byNum[sNum];
      if (spec == null) return;
      seen.add(sNum);
      picked.add((spec, reason, colorKey));
    }

    // 1. In-progress Surahs (highest completion first so learner finishes what they started)
    final inProgress = vm.surahTrees
        .where((s) {
          final f = vm.surahProgressFraction(s);
          return f > 0 && f < 1;
        })
        .toList()
      ..sort((a, b) => vm.surahProgressFraction(b).compareTo(vm.surahProgressFraction(a)));
    for (final s in inProgress) {
      addCandidate(s.surahNumber, 'قيد الحفظ', ThematicColorKey.deepGold);
    }

    // 2. Surahs with due reviews today
    for (final sNum in dueSurahSet) {
      addCandidate(sNum, 'مراجعة اليوم', ThematicColorKey.amberOchre);
    }

    // 3. Offline downloaded Surahs not yet finished
    for (final s in vm.surahTrees) {
      if (vm.isSurahDownloaded(s.surahNumber) && vm.surahProgressFraction(s) < 1) {
        addCandidate(s.surahNumber, 'متاحة أوفلاين', ThematicColorKey.emeraldEarth);
      }
    }

    // 4. Essential short & virtuous starter Surahs (only if not yet completed)
    for (final sNum in const [1, 112, 113, 114, 67, 18, 36, 55]) {
      final spec = byNum[sNum];
      if (spec != null && vm.surahProgressFraction(spec) < 1) {
        addCandidate(sNum, 'بداية ميسّرة', ThematicColorKey.slateTeal);
      }
    }

    // Final fallback if everything above is already completed
    for (final s in vm.surahTrees) {
      addCandidate(s.surahNumber, 'للمراجعة', ThematicColorKey.deepGold);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('ابدأ أو واصل من هنا', style: AtlasTypography.sectionHeading(p.textMuted)),
            const Spacer(),
            TextButton(
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
              onPressed: () => vm.setTab(1),
              child: Text(
                'عرض الكل (${formatNum(114)})',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.brandPrimary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 132,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: picked.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final (su, reason, reasonKey) = picked[i];
              final done = vm.completedBranchCount(su);
              final total = su.branches.length;
              final frac = vm.surahProgressFraction(su);
              final badgeSw = p.swatch(reasonKey);
              final vCount = vm.isWarsh ? su.warshCount : su.hafsCount;
              return InkWell(
                borderRadius: AtlasRadii.lgBorder,
                onTap: () => vm.openSurah(su),
                child: Container(
                  width: 158,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: p.bgSurface,
                    borderRadius: AtlasRadii.lgBorder,
                    border: Border.all(
                      color: i == 0 && frac > 0
                          ? p.brandAccent.withValues(alpha: 0.65)
                          : p.borderSubtle,
                    ),
                    boxShadow: AtlasShadows.soft(p.isDark),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                              decoration: BoxDecoration(
                                color: badgeSw.fill,
                                borderRadius: AtlasRadii.pillBorder,
                              ),
                              child: Text(
                                reason,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 9.8,
                                  fontWeight: FontWeight.w800,
                                  color: badgeSw.stroke,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          AyahVisualCue(
                            kind: su.branches.first.headerCue,
                            color: badgeSw.stroke,
                            backgroundColor: badgeSw.fill,
                            size: 24,
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        su.nameAr,
                        style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 15),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${formatNum(vCount)} آية • ${formatNum(done)}/${formatNum(total)} فروع',
                        style: AtlasTypography.caption(p.textMuted).copyWith(fontSize: 10.5),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: AtlasRadii.pillBorder,
                        child: LinearProgressIndicator(
                          value: frac,
                          minHeight: 3.5,
                          backgroundColor: p.bgElevated,
                          valueColor: AlwaysStoppedAnimation<Color>(badgeSw.stroke),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
