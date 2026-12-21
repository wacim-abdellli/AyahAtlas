import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/services/audio_cache_service.dart';
import 'data/services/audio_playback_service.dart';
import 'data/services/canonical_asset_service.dart';
import 'data/services/local_storage_service.dart';
import 'data/services/tree_pack_service.dart';
import 'domain/models/quran_models.dart';
import 'domain/use_cases/fsrs_and_recall.dart';
import 'ui/core/theme.dart';
import 'ui/features/app_shell/view_models/app_view_model.dart';
import 'ui/features/home/home_screen.dart';
import 'ui/features/memorization/memorization_screen.dart';
import 'ui/features/onboarding/onboarding_screen.dart';
import 'ui/features/revision/revision_screen.dart';
import 'ui/features/settings/settings_screen.dart';
import 'ui/features/surahs/surahs_screen.dart';
import 'ui/features/tree_study/tree_study_screen.dart';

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
          theme: palette.toThemeData(),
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
      return OnboardingScreen(vm: vm, p: palette);
    }

    return Scaffold(
      backgroundColor: palette.bgCanvas,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: vm.inMap
                  ? TreeStudyScreen(vm: vm, p: palette)
                  : switch (vm.tabIndex) {
                      0 => HomeScreen(vm: vm, p: palette),
                      1 => SurahsScreen(vm: vm, p: palette),
                      2 => MemorizationScreen(vm: vm, p: palette),
                      3 => RevisionScreen(vm: vm, p: palette),
                      _ => SettingsScreen(vm: vm, p: palette),
                    },
            ),
            if (vm.playingVerse != null && vm.audioResolution.available)
              Container(
                color: palette.brandPrimary,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    LinearProgressIndicator(
                      value: vm.audioProgressFraction,
                      minHeight: 3,
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      valueColor: AlwaysStoppedAnimation<Color>(palette.brandAccent),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: vm.skipPrevVerse,
                            icon: const Icon(Icons.skip_next_rounded, color: Colors.white, size: 22),
                            visualDensity: VisualDensity.compact,
                            tooltip: 'الآية السابقة',
                          ),
                          IconButton(
                            onPressed: vm.togglePlayPause,
                            icon: Icon(
                              vm.isAudioPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                            visualDensity: VisualDensity.compact,
                            tooltip: vm.isAudioPaused ? 'استئناف' : 'إيقاف مؤقت',
                          ),
                          IconButton(
                            onPressed: vm.skipNextVerse,
                            icon: const Icon(Icons.skip_previous_rounded, color: Colors.white, size: 22),
                            visualDensity: VisualDensity.compact,
                            tooltip: 'الآية التالية',
                          ),
                          Expanded(
                            child: Text(
                              '${vm.activeSurah.nameAr} • آية ${toArabicDigits(vm.playingVerse!)}${vm.audioEndVerse != null ? '/${toArabicDigits(vm.audioEndVerse!)}' : ''}',
                              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          _miniChip('${vm.playbackRate}×', vm.cyclePlaybackRate),
                          const SizedBox(width: 4),
                          _miniChip('×${toArabicDigits(vm.repeatCount)}', vm.cycleRepeat),
                          IconButton(
                            onPressed: vm.stopAudio,
                            icon: const Icon(Icons.close_rounded, color: Colors.white, size: 19),
                            visualDensity: VisualDensity.compact,
                            tooltip: 'إغلاق المشغل',
                          ),
                        ],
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

  Widget _miniChip(String label, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
        ),
      );
}
