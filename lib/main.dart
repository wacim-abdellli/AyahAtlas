import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/services/audio_cache_service.dart';
import 'data/services/audio_playback_service.dart';
import 'data/services/canonical_asset_service.dart';
import 'data/services/local_storage_service.dart';
import 'data/services/tree_pack_service.dart';
import 'data/surah_trees.dart';
import 'domain/models/quran_models.dart';
import 'domain/use_cases/fsrs_and_recall.dart';
import 'ui/core/theme.dart';
import 'ui/core/widgets/ayah_rosette.dart';
import 'ui/core/widgets/ayah_visual_cue.dart';
import 'ui/core/widgets/parental_gate_dialog.dart';
import 'ui/core/widgets/surah_mind_map_tree.dart';
import 'ui/core/widgets/verse_study_sheet.dart';
import 'ui/features/app_shell/view_models/app_view_model.dart';
import 'ui/features/memorization/guided_branch_sheet.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final audioCache = AudioCacheService();
  final vm = AppViewModel(
    canonicalService: CanonicalAssetService(),
    audioService: AudioPlaybackService(cacheService: audioCache),
    storageService: SqliteLocalStorageService(),
    cacheService: audioCache,
    treePackService: TreePackService(),
  )..init();
  runApp(AyahAtlasApp(vm: vm));
}

class AyahAtlasApp extends StatelessWidget {
  const AyahAtlasApp({super.key, required this.vm});
  final AppViewModel vm;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final palette = vm.isDark ? AtlasPalette.dark : AtlasPalette.light;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'أطلس الآيات',
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en'), Locale('fr')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ThemeData(
            useMaterial3: true,
            fontFamily: 'IBMPlexSansArabic',
            brightness: vm.isDark ? Brightness.dark : Brightness.light,
            scaffoldBackgroundColor: palette.bgCanvas,
            colorScheme: ColorScheme.fromSeed(
              seedColor: palette.brandPrimary,
              brightness: vm.isDark ? Brightness.dark : Brightness.light,
              surface: palette.bgSurface,
            ),
          ),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: _RootShell(vm: vm, palette: palette),
          ),
        );
      },
    );
  }
}

class _RootShell extends StatelessWidget {
  const _RootShell({required this.vm, required this.palette});
  final AppViewModel vm;
  final AtlasPalette palette;

  @override
  Widget build(BuildContext context) {
    final msg = vm.snackMessage;
    if (msg != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        vm.clearSnack();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg, textAlign: TextAlign.center),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      });
    }

    if (!vm.onboardingDone) {
      return _OnboardingScreen(vm: vm, p: palette);
    }

    return Scaffold(
      backgroundColor: palette.bgCanvas,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: vm.inMap
                  ? _TreeStudyScreen(vm: vm, p: palette)
                  : switch (vm.tabIndex) {
                      0 => _HomeScreen(vm: vm, p: palette),
                      1 => _SurahsScreen(vm: vm, p: palette),
                      2 => _MemorizationScreen(vm: vm, p: palette),
                      3 => _RevisionScreen(vm: vm, p: palette),
                      _ => _SettingsScreen(vm: vm, p: palette),
                    },
            ),
            if (vm.playingVerse != null && vm.audioResolution.available)
              Container(
                color: palette.brandPrimary,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: vm.stopAudio,
                      icon: const Icon(Icons.stop_circle_outlined, color: Colors.white),
                      visualDensity: VisualDensity.compact,
                    ),
                    Expanded(
                      child: Text(
                        '${vm.activeSurah.nameAr} • آية ${toArabicDigits(vm.playingVerse!)} • ${vm.audioResolution.edition!.reciterNameAr}',
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    InkWell(
                      onTap: vm.cyclePlaybackRate,
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${vm.playbackRate}×',
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: vm.cycleRepeat,
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '×${toArabicDigits(vm.repeatCount)}',
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: palette.bgSurface,
        indicatorColor: palette.swatch(ThematicColorKey.emeraldEarth).fill,
        selectedIndex: vm.inMap ? 1 : vm.tabIndex,
        onDestinationSelected: vm.setTab,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.account_tree_outlined), selectedIcon: Icon(Icons.account_tree), label: 'السور'),
          NavigationDestination(icon: Icon(Icons.bookmark_border), selectedIcon: Icon(Icons.bookmark), label: 'حفظي'),
          NavigationDestination(icon: Icon(Icons.refresh), label: 'المراجعة'),
          NavigationDestination(icon: Icon(Icons.tune), label: 'المزيد'),
        ],
      ),
    );
  }
}

class _OnboardingScreen extends StatelessWidget {
  const _OnboardingScreen({required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: p.bgCanvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 18),
            Center(
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: p.brandPrimary,
                  borderRadius: BorderRadius.circular(20),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'أ',
                  style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'أطلس الآيات',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: p.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              'اقرأ السورة كاملة في هيئة شجرة بصرية، واحفظها بالربط والفهم',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14.5, color: p.textSecondary, height: 1.5),
            ),
            const SizedBox(height: 24),
            Text('اختر الرواية المعتمدة', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.textMuted)),
            const SizedBox(height: 10),
            _editionTile(kHafsEditionId, 'حفص عن عاصم', 'العد الكوفي • ٤٦ آية في سورة النازعات • ٤٠ في النبأ'),
            const SizedBox(height: 10),
            _editionTile(kWarshEditionId, 'ورش عن نافع', 'العد المدني الأخير • ٤٥ آية في سورة النازعات • ٤٠ في النبأ'),
            const SizedBox(height: 20),
            Text('مستوى العرض (النص القرآني ثابت للجميع)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.textMuted)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _complexityChip(ComplexityLevel.simple, 'مبسّط (أطفال ومبتدئين)'),
                _complexityChip(ComplexityLevel.standard, 'قياسي'),
                _complexityChip(ComplexityLevel.advanced, 'متقدم (حفّاظ)'),
              ],
            ),
            const SizedBox(height: 28),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: p.brandPrimary,
                foregroundColor: p.brandPrimaryText,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: vm.finishOnboarding,
              child: const Text('ابدأ كضيف الآن (بدون حساب)', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _editionTile(String id, String title, String sub) {
    final active = vm.activeEditionId == id;
    return Material(
      color: active ? p.swatch(ThematicColorKey.emeraldEarth).fill : p.bgSurface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => vm.setEdition(id),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: active ? p.brandPrimary : p.borderSubtle, width: active ? 2 : 1.2),
          ),
          child: Row(
            children: [
              Icon(active ? Icons.radio_button_checked : Icons.radio_button_off, color: p.brandPrimary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: p.textPrimary)),
                    const SizedBox(height: 2),
                    Text(sub, style: TextStyle(fontSize: 12, color: p.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _complexityChip(ComplexityLevel lvl, String label) {
    final active = vm.complexity == lvl;
    return ChoiceChip(
      label: Text(label),
      selected: active,
      onSelected: (_) => vm.setComplexity(lvl),
      selectedColor: p.brandPrimary,
      labelStyle: TextStyle(color: active ? p.brandPrimaryText : p.textPrimary, fontWeight: FontWeight.w600),
    );
  }
}

class _HomeScreen extends StatelessWidget {
  const _HomeScreen({required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('أطلس الآيات', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: p.textPrimary)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: p.bgElevated,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: p.borderSubtle),
              ),
              child: Text(
                vm.isWarsh ? 'ورش • المدني الأخير' : 'حفص • الكوفي',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.brandPrimary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: p.bgSurface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: p.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ابدأ بشجرة السورة', style: TextStyle(fontSize: 12, color: p.textMuted, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(vm.activeSurah.nameAr, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.brandPrimary)),
              const SizedBox(height: 4),
              Text(
                '${toArabicDigits(vm.isWarsh ? vm.activeSurah.warshCount : vm.activeSurah.hafsCount)} آية • نسخة تجريبية موثقة المصادر',
                style: TextStyle(fontSize: 13, color: p.textSecondary),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.brandPrimary,
                    foregroundColor: p.brandPrimaryText,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => vm.openSurah(vm.activeSurah),
                  icon: const Icon(Icons.account_tree),
                  label: const Text('افتح شجرة السورة الكاملة', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Builder(
          builder: (context) {
            final due = vm.dueBranches;
            final upcoming = vm.upcomingBranches;
            final emSwatch = p.swatch(ThematicColorKey.emeraldEarth);
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: emSwatch.fill,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: emSwatch.stroke),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'مراجعة اليوم الهادئة',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: emSwatch.text),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: emSwatch.stroke.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          due.isNotEmpty
                              ? '${toArabicDigits(due.length)} مستحق'
                              : 'مُنجز اليوم',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: emSwatch.text),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (due.isNotEmpty) ...[
                    Text(
                      'الفرع التالي: ${due.first.titleAr}',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.textPrimary),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'يُفتح في وضع الإخفاء لتثبيت الحفظ بالاسترجاع النشط • بلا ضغط أو استعجال',
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: emSwatch.stroke,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () => vm.startDueBranchReview(due.first),
                        icon: const Icon(Icons.visibility_off_outlined, size: 18),
                        label: const Text('ابدأ المراجعة', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ] else
                    Text(
                      upcoming.isNotEmpty
                          ? 'أحسنت! لا فروع مستحقة الآن • المراجعة القادمة بعد ${toArabicDigits(vm.daysUntilDue(upcoming.first))} يوم.'
                          : 'افتح أي فرع من شجرة السورة وقيّم حفظك لبدء جدول المراجعة (FSRS).',
                      style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                    ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 18),
        Text('السور المتاحة حاليًا', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.textMuted)),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < vm.surahTrees.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: Builder(
                  builder: (context) {
                    final su = vm.surahTrees[i];
                    final done = vm.completedBranchCount(su);
                    final total = su.branches.length;
                    final frac = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
                    return Material(
                      color: p.bgSurface,
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => vm.openSurah(su),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: p.borderSubtle),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(su.nameAr, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: p.textPrimary)),
                              const SizedBox(height: 4),
                              Text(
                                '${toArabicDigits(vm.isWarsh ? su.warshCount : su.hafsCount)} آية • ${toArabicDigits(done)}/${toArabicDigits(total)} فروع',
                                style: TextStyle(fontSize: 11.5, color: p.textMuted),
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: frac,
                                  minHeight: 5,
                                  backgroundColor: p.bgElevated,
                                  valueColor: AlwaysStoppedAnimation<Color>(p.brandPrimary),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _SurahsScreen extends StatefulWidget {
  const _SurahsScreen({required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  State<_SurahsScreen> createState() => _SurahsScreenState();
}

class _SurahsScreenState extends State<_SurahsScreen> {
  late final TextEditingController _controller = TextEditingController(text: widget.vm.searchQuery);

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.p;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasQuery = vm.searchQuery.trim().isNotEmpty;
    final surahs = vm.matchingSurahs;
    final branches = vm.matchingBranches;
    final verseHits = vm.matchingVerses;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('السور والبحث', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.textPrimary)),
        const SizedBox(height: 10),
        TextField(
          controller: _controller,
          onChanged: vm.setSearchQuery,
          textDirection: TextDirection.rtl,
          decoration: InputDecoration(
            hintText: 'ابحث باسم سورة، موضوع، أو لفظ من آية (بلا تشكيل)...',
            hintStyle: TextStyle(fontSize: 13, color: p.textMuted),
            prefixIcon: Icon(Icons.search_rounded, color: p.brandPrimary),
            suffixIcon: hasQuery
                ? IconButton(
                    icon: Icon(Icons.close, color: p.textMuted),
                    onPressed: () {
                      _controller.clear();
                      vm.setSearchQuery('');
                    },
                  )
                : null,
            filled: true,
            fillColor: p.bgSurface,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: p.borderSubtle),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: p.borderSubtle),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: p.brandPrimary, width: 1.6),
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (!hasQuery || surahs.isNotEmpty) ...[
          if (hasQuery)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('السور (${toArabicDigits(surahs.length)})', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: p.textMuted)),
            ),
          for (final su in surahs) ...[
            Builder(
              builder: (context) {
                final done = vm.completedBranchCount(su);
                final total = su.branches.length;
                final frac = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
                return Material(
                  color: p.bgSurface,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => vm.openSurah(su),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: p.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: p.swatch(ThematicColorKey.deepGold).fill,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: p.brandAccent),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              toArabicDigits(su.surahNumber),
                              style: TextStyle(fontWeight: FontWeight.w800, color: p.brandAccent),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(su.nameAr, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.textPrimary)),
                                Text(
                                  '${su.subtitleAr} • ${toArabicDigits(done)}/${toArabicDigits(total)} فروع',
                                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: frac,
                                    minHeight: 5,
                                    backgroundColor: p.bgElevated,
                                    valueColor: AlwaysStoppedAnimation<Color>(p.brandPrimary),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Icon(Icons.account_tree_outlined, color: p.brandPrimary),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
          ],
        ],
        if (hasQuery && branches.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 8),
            child: Text('فروع موضوعية مطابقة (${toArabicDigits(branches.length)})', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: p.textMuted)),
          ),
          for (final hit in branches)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: p.bgSurface,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => vm.openSurah(hit.surah, focusBranch: hit.branch.branchId),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.swatch(hit.branch.colorKey).stroke.withValues(alpha: 0.45)),
                    ),
                    child: Row(
                      children: [
                        AyahVisualCue(
                          kind: hit.branch.headerCue,
                          color: p.swatch(hit.branch.colorKey).stroke,
                          backgroundColor: p.bgCanvas,
                          size: 30,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${hit.surah.nameAr} • ${hit.branch.titleAr}', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: p.textPrimary)),
                              Text(hit.branch.hintAr, style: TextStyle(fontSize: 11.5, color: p.textSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
        if (hasQuery && verseHits.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 8),
            child: Text(
              'آيات مطابقة (${vm.isWarsh ? 'ورش' : 'حفص'} • ${toArabicDigits(verseHits.length)})',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: p.textMuted),
            ),
          ),
          for (final hit in verseHits)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: p.bgSurface,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => vm.openSurah(hit.surah, focusBranch: hit.branch.branchId),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            AyahRosette(
                              label: toArabicDigits(hit.verse.verseNumber),
                              strokeColor: p.brandAccent,
                              fillColor: p.bgCanvas,
                              textColor: p.brandAccent,
                              size: 24,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${hit.surah.nameAr} • ${hit.branch.titleAr}',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.brandPrimary),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          stripTrailingMarkerForDisplay(hit.verse.textUthmani),
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontFamily: vm.isWarsh ? 'KFGQPCWarsh' : 'KFGQPCHafs',
                            fontSize: 18,
                            height: 1.8,
                            color: p.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
        if (hasQuery && surahs.isEmpty && branches.isEmpty && verseHits.isEmpty)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: p.bgSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.borderSubtle),
            ),
            child: Text(
              'لا توجد نتائج مطابقة داخل السور المحمّلة حاليًا.',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.textMuted),
            ),
          ),
      ],
    );
  }
}

class _TreeStudyScreen extends StatefulWidget {
  const _TreeStudyScreen({required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  State<_TreeStudyScreen> createState() => _TreeStudyScreenState();
}

class _TreeStudyScreenState extends State<_TreeStudyScreen> {
  final TransformationController _txController = TransformationController();
  bool _isZoomed = false;

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.p;

  @override
  void initState() {
    super.initState();
    _txController.addListener(() {
      final zoomed = _txController.value.getMaxScaleOnAxis() > 1.03 ||
          _txController.value.getMaxScaleOnAxis() < 0.97;
      if (zoomed != _isZoomed && mounted) {
        setState(() => _isZoomed = zoomed);
      }
    });
  }

  @override
  void dispose() {
    _txController.dispose();
    super.dispose();
  }

  void _openDisplaySheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('إعدادات العرض', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.textPrimary)),
              const SizedBox(height: 14),
              Text('حجم الخط القرآني', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.textMuted)),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final entry in [(0.86, 'صغير'), (1.0, 'وسط'), (1.16, 'كبير')])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Center(child: Text(entry.$2)),
                          selected: (vm.fontScale - entry.$1).abs() < 0.05,
                          selectedColor: p.brandPrimary,
                          labelStyle: TextStyle(
                            color: (vm.fontScale - entry.$1).abs() < 0.05 ? p.brandPrimaryText : p.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                          onSelected: (_) {
                            vm.setFontScale(entry.$1);
                            Navigator.pop(ctx);
                          },
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text('مستوى الأيقونات والبساطة', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.textMuted)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final entry in [
                    (ComplexityLevel.simple, 'مبسّط (مع أسماء الأيقونات)'),
                    (ComplexityLevel.standard, 'قياسي'),
                    (ComplexityLevel.advanced, 'متقدم (بدون أيقونات)'),
                  ])
                    ChoiceChip(
                      label: Text(entry.$2),
                      selected: vm.complexity == entry.$1,
                      selectedColor: p.brandPrimary,
                      labelStyle: TextStyle(
                        color: vm.complexity == entry.$1 ? p.brandPrimaryText : p.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) {
                        vm.setComplexity(entry.$1);
                        Navigator.pop(ctx);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final audioRes = vm.audioResolution;
    return Stack(
      children: [
        Column(
          children: [
            // 1. ULTRA-SLEEK SINGLE TOP BAR (saves ~140dp for the Surah Tree!)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                color: p.bgSurface,
                border: Border(bottom: BorderSide(color: p.borderSubtle, width: 0.8)),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: vm.closeMap,
                    icon: Icon(Icons.arrow_forward, color: p.brandPrimary),
                    visualDensity: VisualDensity.compact,
                  ),
                  Expanded(
                    child: Row(
                      children: [
                        Text(
                          vm.activeSurah.nameAr,
                          style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: p.textPrimary),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: p.bgElevated,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: p.brandAccent.withValues(alpha: 0.65)),
                          ),
                          child: Text(
                            vm.isWarsh
                                ? 'ورش ${toArabicDigits(vm.activeSurah.warshCount)}'
                                : 'حفص ${toArabicDigits(vm.activeSurah.hafsCount)}',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: p.brandAccent),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Compact View-Mode Popup Pill (شجرة / مخطط / متسلسل)
                  PopupMenuButton<MapViewMode>(
                    initialValue: vm.viewMode,
                    onSelected: vm.setViewMode,
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: MapViewMode.tree, child: Text('شجرة السورة')),
                      PopupMenuItem(value: MapViewMode.overview, child: Text('المخطط العام')),
                      PopupMenuItem(value: MapViewMode.linear, child: Text('عرض متسلسل')),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: p.swatch(ThematicColorKey.emeraldEarth).fill,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            switch (vm.viewMode) {
                              MapViewMode.tree => 'شجرة',
                              MapViewMode.overview => 'مخطط',
                              MapViewMode.linear => 'متسلسل',
                            },
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.brandPrimary),
                          ),
                          Icon(Icons.arrow_drop_down, size: 16, color: p.brandPrimary),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _openDisplaySheet,
                    tooltip: 'إعدادات العرض',
                    icon: Text('Aa', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: p.brandPrimary)),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),

            // 2. COMPACT HIDE / RECALL STRIP (tree mode only!)
            if (vm.viewMode == MapViewMode.tree)
              Container(
                margin: const EdgeInsets.fromLTRB(12, 6, 12, 4),
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: p.bgElevated,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    _hideBtn(TreeHideMode.full, 'ظاهر'),
                    _hideBtn(TreeHideMode.firstWords, 'أول كلمة'),
                    _hideBtn(TreeHideMode.cloze, 'فراغات'),
                    _hideBtn(TreeHideMode.hidden, 'مخفي'),
                  ],
                ),
              ),

            if (!audioRes.available)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: p.swatch(ThematicColorKey.amberOchre).fill,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.swatch(ThematicColorKey.amberOchre).stroke),
                ),
                child: Text(
                  audioRes.reasonAr,
                  style: TextStyle(fontSize: 11, color: p.swatch(ThematicColorKey.amberOchre).text),
                ),
              ),

            // 3. MAIN SCROLLABLE + REAL PINCH-ZOOMABLE SURAH TREE (~80% of screen!)
            Expanded(
              child: vm.loadingVerses
                  ? const Center(child: CircularProgressIndicator())
                  : vm.loadError != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(vm.loadError!, textAlign: TextAlign.center, style: TextStyle(color: p.swatch(ThematicColorKey.terracotta).text)),
                          ),
                        )
                      : vm.viewMode == MapViewMode.tree
                          ? InteractiveViewer(
                              transformationController: _txController,
                              minScale: 0.55,
                              maxScale: 2.2,
                              panEnabled: true,
                              scaleEnabled: true,
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.fromLTRB(10, 8, 10, 28),
                                child: Column(
                                  children: [
                                    SurahMindMapTree(
                                      spec: vm.activeSurah,
                                      verses: vm.verses,
                                      isWarsh: vm.isWarsh,
                                      palette: p,
                                      complexity: vm.complexity,
                                      hideMode: vm.hideMode,
                                      fontScale: vm.fontScale,
                                      playingVerse: vm.playingVerse,
                                      revealedVerses: vm.revealedVerses,
                                      revealedClozeWords: vm.revealedClozeWords,
                                      branchProgress: vm.activeSurahBranchProgress,
                                      focusBranchId: vm.focusBranchId,
                                      onPlayVerse: vm.playVerse,
                                      onPlayBranch: vm.playBranch,
                                      onPeekVerse: vm.peekVerse,
                                      onRevealClozeWord: vm.revealClozeWord,
                                      onInspectVerse: (verse, sw) => showVerseStudySheet(
                                        context: context,
                                        spec: vm.activeSurah,
                                        verse: verse,
                                        isWarsh: vm.isWarsh,
                                        palette: p,
                                        swatch: sw,
                                        isPlaying: vm.playingVerse == verse.verseNumber,
                                        isHiddenInTree: vm.hideMode != TreeHideMode.full &&
                                            !vm.revealedVerses.contains(verse.verseNumber),
                                        onPlayToggle: () => vm.playVerse(verse.verseNumber),
                                        onRevealOrFocus: () => vm.peekVerse(verse.verseNumber),
                                      ),
                                      onStartGuidedBranch: (branchIdx) {
                                        Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) => GuidedBranchSessionScreen(
                                              vm: vm,
                                              palette: p,
                                              branchIndex: branchIdx,
                                            ),
                                          ),
                                        );
                                      },
                                      onRateBranch: vm.rateBranchRecall,
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ListView(
                              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                              children: vm.viewMode == MapViewMode.overview
                                  ? [
                                      for (var i = 0; i < vm.activeSurah.branches.length; i++)
                                        Builder(builder: (context) {
                                          final b = vm.activeSurah.branches[i];
                                          final sw = p.swatch(b.colorKey);
                                          final r = vm.isWarsh ? b.warshRange : b.hafsRange;
                                          return Container(
                                            margin: const EdgeInsets.symmetric(vertical: 5),
                                            padding: const EdgeInsets.all(14),
                                            decoration: BoxDecoration(
                                              color: sw.fill,
                                              borderRadius: BorderRadius.circular(18),
                                              border: Border.all(color: sw.stroke, width: 1.5),
                                            ),
                                            child: Row(
                                              children: [
                                                AyahVisualCue(
                                                  kind: b.headerCue,
                                                  color: sw.stroke,
                                                  backgroundColor: p.bgSurface,
                                                  size: 36,
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Row(
                                                        children: [
                                                          Flexible(
                                                            child: Text(
                                                              '${toArabicDigits(i + 1)}. ${b.titleAr}',
                                                              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: sw.text),
                                                            ),
                                                          ),
                                                          const SizedBox(width: 6),
                                                          Directionality(
                                                            textDirection: TextDirection.ltr,
                                                            child: Text(
                                                              '(${toArabicDigits(r.$1)}–${toArabicDigits(r.$2)})',
                                                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: sw.stroke),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                      const SizedBox(height: 3),
                                                      Text(b.hintAr, style: TextStyle(fontSize: 12, color: p.textSecondary)),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        }),
                                    ]
                                  : [
                                      for (final b in vm.activeSurah.branches)
                                        Builder(builder: (context) {
                                          final sw = p.swatch(b.colorKey);
                                          final r = vm.isWarsh ? b.warshRange : b.hafsRange;
                                          final list = vm.verses
                                              .where((v) => v.verseNumber >= r.$1 && v.verseNumber <= r.$2)
                                              .toList();
                                          return Container(
                                            margin: const EdgeInsets.symmetric(vertical: 6),
                                            padding: const EdgeInsets.all(14),
                                            decoration: BoxDecoration(
                                              color: p.bgSurface,
                                              borderRadius: BorderRadius.circular(16),
                                              border: Border(
                                                right: BorderSide(color: sw.stroke, width: 4),
                                                top: BorderSide(color: p.borderSubtle),
                                                left: BorderSide(color: p.borderSubtle),
                                                bottom: BorderSide(color: p.borderSubtle),
                                              ),
                                            ),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.stretch,
                                              children: [
                                                Row(
                                                  children: [
                                                    Text(b.titleAr, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: sw.text)),
                                                    const SizedBox(width: 6),
                                                    Directionality(
                                                      textDirection: TextDirection.ltr,
                                                      child: Text(
                                                        '(${toArabicDigits(r.$1)}–${toArabicDigits(r.$2)})',
                                                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: sw.stroke),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 8),
                                                Text(
                                                  list.map((v) => '${stripTrailingMarkerForDisplay(v.textUthmani)} ﴿${toArabicDigits(v.verseNumber)}﴾').join(' '),
                                                  textAlign: TextAlign.right,
                                                  style: TextStyle(
                                                    fontFamily: vm.isWarsh ? 'KFGQPCWarsh' : 'KFGQPCHafs',
                                                    fontSize: 21 * vm.fontScale,
                                                    height: 2.0,
                                                    color: p.textPrimary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        }),
                                    ],
                            ),
            ),
          ],
        ),

        // Floating Reset Zoom Pill — appears ONLY when pinched/zoomed!
        if (_isZoomed && vm.viewMode == MapViewMode.tree)
          Positioned(
            bottom: 14,
            left: 14,
            child: FloatingActionButton.extended(
              heroTag: 'resetZoom',
              backgroundColor: p.brandPrimary,
              foregroundColor: p.brandPrimaryText,
              onPressed: () => _txController.value = Matrix4.identity(),
              icon: const Icon(Icons.fit_screen, size: 18),
              label: const Text('إعادة ضبط', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ),
      ],
    );
  }

  Widget _hideBtn(TreeHideMode mode, String label) {
    final active = vm.hideMode == mode;
    return Expanded(
      child: GestureDetector(
        onTap: () => vm.setHideMode(mode),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: active ? p.bgSurface : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: active && !p.isDark
                ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4)]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? p.brandPrimary : p.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _MemorizationScreen extends StatelessWidget {
  const _MemorizationScreen({required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  Widget build(BuildContext context) {
    final items = vm.activeEditionProgressList;
    final retained = items.where((i) => i.status == MasteryStatus.stronglyRetained).length;
    final learning = items.where((i) => i.status == MasteryStatus.currentlyLearning || i.status == MasteryStatus.needsRevision).length;
    final avgAcc = items.isEmpty
        ? 0
        : ((items.fold<double>(0, (s, e) => s + e.objectiveAccuracyAvg) / items.length) * 100).round();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('حفظي', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.textPrimary)),
        const SizedBox(height: 6),
        Text(
          'محفوظ محليًا في SQLite • يفرّق النظام بين التقييم الذاتي والرسوخ بالأداء المتكرر.',
          style: TextStyle(fontSize: 12.5, color: p.textSecondary),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            _statPill('راسخ', toArabicDigits(retained), ThematicColorKey.sageGarden),
            const SizedBox(width: 8),
            _statPill('قيد الحفظ', toArabicDigits(learning), ThematicColorKey.amberOchre),
            const SizedBox(width: 8),
            _statPill('الدقة', '${toArabicDigits(avgAcc)}%', ThematicColorKey.emeraldEarth),
          ],
        ),
        const SizedBox(height: 14),
        if (items.isEmpty)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: p.bgSurface, borderRadius: BorderRadius.circular(18), border: Border.all(color: p.borderSubtle)),
            child: Text(
              'لم تسجل فروعًا بعد لهذه الرواية. افتح شجرة سورة النبأ أو النازعات وقيّم كل فرع أسفل فقاعاته.',
              style: TextStyle(color: p.textMuted),
            ),
          )
        else
          for (final item in items)
            Builder(
              builder: (context) {
                final colorKey = switch (item.status) {
                  MasteryStatus.stronglyRetained => ThematicColorKey.sageGarden,
                  MasteryStatus.recentlyRevised => ThematicColorKey.emeraldEarth,
                  MasteryStatus.memorizedSelfAssessed => ThematicColorKey.slateTeal,
                  MasteryStatus.needsRevision => ThematicColorKey.terracotta,
                  _ => ThematicColorKey.amberOchre,
                };
                final sw = p.swatch(colorKey);
                final surah = vm.surahTrees.firstWhere(
                  (s) => s.surahNumber == item.surahNumber,
                  orElse: () => kSurah78Tree,
                );
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: p.bgSurface,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => vm.openSurah(surah, focusBranch: item.branchId),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: sw.stroke.withValues(alpha: 0.45)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(item.titleAr, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: p.textPrimary)),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: sw.fill,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    masteryLabelAr(item.status),
                                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: sw.text),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'المحاولات: ${toArabicDigits(item.attempts)} • الدقة الموضوعية: ${toArabicDigits((item.objectiveAccuracyAvg * 100).round())}%',
                              style: TextStyle(fontSize: 12, color: p.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
      ],
    );
  }

  Widget _statPill(String label, String value, ThematicColorKey key) {
    final sw = p.swatch(key);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: sw.fill,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: sw.stroke.withValues(alpha: 0.45)),
        ),
        child: Column(
          children: [
            Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: sw.text)),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: p.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class _RevisionScreen extends StatelessWidget {
  const _RevisionScreen({required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  Widget build(BuildContext context) {
    final due = vm.dueBranches;
    final upcoming = vm.upcomingBranches;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('المراجعة (FSRS)', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.textPrimary)),
        const SizedBox(height: 6),
        Text(
          'اضغط أي فرع مستحق لفتحه مباشرةً في وضع الإخفاء والاسترجاع النشط.',
          style: TextStyle(fontSize: 12.5, color: p.textSecondary),
        ),
        const SizedBox(height: 16),
        Text('مستحق الآن (${toArabicDigits(due.length)})', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: p.brandPrimary)),
        const SizedBox(height: 8),
        if (due.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: p.bgSurface, borderRadius: BorderRadius.circular(16), border: Border.all(color: p.borderSubtle)),
            child: Text('لا توجد فروع مستحقة للمراجعة الآن. عمل متزن وهادئ!', style: TextStyle(fontSize: 13, color: p.textMuted)),
          )
        else
          for (final sc in due)
            _scheduleCard(sc, isDue: true),
        const SizedBox(height: 18),
        Text('مراجعات قادمة (${toArabicDigits(upcoming.length)})', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: p.textMuted)),
        const SizedBox(height: 8),
        if (upcoming.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: p.bgSurface, borderRadius: BorderRadius.circular(16), border: Border.all(color: p.borderSubtle)),
            child: Text('بعد تقييم الفروع، ستظهر مواعيد مراجعتها القادمة هنا.', style: TextStyle(fontSize: 13, color: p.textMuted)),
          )
        else
          for (final sc in upcoming)
            _scheduleCard(sc, isDue: false),
      ],
    );
  }

  Widget _scheduleCard(FsrsCardState sc, {required bool isDue}) {
    final sw = p.swatch(isDue ? ThematicColorKey.emeraldEarth : ThematicColorKey.slateTeal);
    final days = vm.daysUntilDue(sc);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: isDue ? sw.fill : p.bgSurface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => vm.startDueBranchReview(sc),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isDue ? sw.stroke : p.borderSubtle),
            ),
            child: Row(
              children: [
                Icon(
                  isDue ? Icons.visibility_off_outlined : Icons.schedule_rounded,
                  color: isDue ? sw.stroke : p.textMuted,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(sc.titleAr, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: p.textPrimary)),
                      const SizedBox(height: 4),
                      Text(
                        isDue
                            ? 'مستحق الآن • التكرارات: ${toArabicDigits(sc.reps)} • الثبات: ${sc.stability} يوم'
                            : 'بعد ${toArabicDigits(days)} يوم • التكرارات: ${toArabicDigits(sc.reps)} • الثبات: ${sc.stability} يوم',
                        style: TextStyle(fontSize: 12, color: p.textSecondary),
                      ),
                    ],
                  ),
                ),
                if (isDue)
                  Text('ابدأ', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: sw.text)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsScreen extends StatelessWidget {
  const _SettingsScreen({required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('الإعدادات والمصادر', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.textPrimary)),
        const SizedBox(height: 14),
        _cardTap(
          title: 'الرواية: ${vm.isWarsh ? 'ورش عن نافع (المدني الأخير)' : 'حفص عن عاصم (الكوفي)'}',
          sub: vm.audioResolution.available ? 'تلاوة الحصري مطابقة ومعتمدة' : vm.audioResolution.reasonAr,
          icon: Icons.swap_horiz,
          onTap: () => vm.setEdition(vm.isWarsh ? kHafsEditionId : kWarshEditionId),
        ),
        _cardTap(
          title: 'المظهر: ${vm.isDark ? 'داكن (ليلي هادئ)' : 'فاتح (ورق دافئ)'}',
          sub: 'اضغط للتبديل الفوري',
          icon: vm.isDark ? Icons.dark_mode : Icons.light_mode,
          onTap: vm.toggleTheme,
        ),
        _cardTap(
          title: 'بوابة ولي الأمر (حماية الأطفال)',
          sub: vm.parentalUnlocked ? 'مفتوحة الآن — اضغط لإعادة القفل' : 'مغلقة بسؤال حسابي لحماية الإعدادات والبيانات (COPPA / GDPR-K)',
          icon: vm.parentalUnlocked ? Icons.lock_open : Icons.lock_outline,
          onTap: () async {
            if (vm.parentalUnlocked) {
              vm.toggleParentalLock();
              return;
            }
            final passed = await showParentalGateDialog(context: context, palette: p);
            if (passed) vm.toggleParentalLock();
          },
        ),
        _cardTap(
          title: 'إعادة ضبط التقدم المحلي',
          sub: 'يمسح سجل الحفظ وجدول المراجعة المحلي مع الإبقاء على الرواية والمظهر.',
          icon: Icons.restart_alt_rounded,
          onTap: () async {
            if (!vm.parentalUnlocked) {
              final passed = await showParentalGateDialog(context: context, palette: p);
              if (!passed) return;
              vm.toggleParentalLock();
            }
            if (!context.mounted) return;
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (ctx) => Directionality(
                textDirection: TextDirection.rtl,
                child: AlertDialog(
                  backgroundColor: p.bgSurface,
                  title: Text('إعادة ضبط التقدم؟', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w800)),
                  content: Text(
                    'سيتم حذف بيانات التقدم المحلي ومواعيد مراجعة الفروع نهائيًا من هذا الجهاز.',
                    style: TextStyle(color: p.textSecondary, height: 1.5),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text('إلغاء', style: TextStyle(color: p.textMuted)),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: p.swatch(ThematicColorKey.terracotta).stroke,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('مسح التقدم'),
                    ),
                  ],
                ),
              ),
            );
            if (confirmed == true) {
              await vm.resetAllProgress();
            }
          },
        ),
        const SizedBox(height: 16),
        Text(
          'التحميلات الصوتية (بدون إنترنت)',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: p.textMuted),
        ),
        const SizedBox(height: 8),
        for (final su in vm.surahTrees)
          Builder(
            builder: (context) {
              final res = vm.audioResolutionFor(su.surahNumber);
              final total = vm.isWarsh ? su.warshCount : su.hafsCount;
              final key = res.edition != null ? AppViewModel.packKey(res.edition!.audioEditionId, su.surahNumber) : '';
              final pack = res.edition != null ? vm.audioPacks[key] : null;
              final isDownloading = res.edition != null && vm.downloadingPackKey == key;
              final mb = pack != null ? (pack.bytes / (1024 * 1024)).toStringAsFixed(1) : '0.0';

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.bgSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: p.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          !res.available
                              ? Icons.lock_clock_outlined
                              : (pack?.isComplete == true ? Icons.offline_pin_rounded : Icons.cloud_download_outlined),
                          color: !res.available
                              ? p.swatch(ThematicColorKey.amberOchre).stroke
                              : p.brandPrimary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${su.nameAr} (${vm.isWarsh ? 'ورش' : 'حفص'})',
                                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: p.textPrimary),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                !res.available
                                    ? res.reasonAr
                                    : isDownloading
                                        ? 'جارٍ التحميل ${toArabicDigits(vm.downloadDone)}/${toArabicDigits(vm.downloadTotal)}...'
                                        : (pack?.isComplete == true
                                            ? 'محمّل بالكامل (${toArabicDigits(pack!.cachedCount)}/${toArabicDigits(total)} آية • $mb م.ب)'
                                            : '${res.edition!.reciterNameAr} • ${toArabicDigits(pack?.cachedCount ?? 0)}/${toArabicDigits(total)} محفوظ'),
                                style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        if (res.available && !isDownloading)
                          pack?.isComplete == true
                              ? IconButton(
                                  tooltip: 'حذف الملفات الصوتية',
                                  onPressed: () => vm.deleteSurahAudio(su),
                                  icon: Icon(Icons.delete_outline, color: p.swatch(ThematicColorKey.terracotta).stroke),
                                )
                              : FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: p.brandPrimary,
                                    foregroundColor: p.brandPrimaryText,
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                  onPressed: vm.downloadingPackKey == null ? () => vm.downloadSurahAudio(su) : null,
                                  child: const Text('تحميل', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                                ),
                        if (isDownloading)
                          TextButton(
                            onPressed: vm.cancelAudioDownload,
                            child: Text('إيقاف', style: TextStyle(fontSize: 12, color: p.swatch(ThematicColorKey.terracotta).stroke, fontWeight: FontWeight.w700)),
                          ),
                      ],
                    ),
                    if (isDownloading && vm.downloadTotal > 0) ...[
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: vm.downloadDone / vm.downloadTotal,
                          minHeight: 5,
                          backgroundColor: p.bgElevated,
                          valueColor: AlwaysStoppedAnimation<Color>(p.brandPrimary),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: p.bgElevated, borderRadius: BorderRadius.circular(18), border: Border.all(color: p.borderSubtle)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('المصادر والتراخيص', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: p.textPrimary)),
              const SizedBox(height: 6),
              Text(
                '• النصوص والخطوط الرسمية: مجمع الملك فهد لطباعة المصحف الشريف (KFGQPC) — دون أي تعديل.\n• التحقق الثانوي لحفص: مشروع تنزيل (CC BY 3.0).\n• خالٍ تمامًا من الإعلانات أو أدوات التتبع.',
                style: TextStyle(fontSize: 12.5, color: p.textSecondary, height: 1.6),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _cardTap({required String title, required String sub, required IconData icon, required VoidCallback onTap}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: p.bgSurface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: p.borderSubtle)),
            child: Row(
              children: [
                Icon(icon, color: p.brandPrimary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: p.textPrimary)),
                      const SizedBox(height: 3),
                      Text(sub, style: TextStyle(fontSize: 12, color: p.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
