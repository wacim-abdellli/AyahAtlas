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
import 'ui/core/widgets/immersive_quran_player.dart';
import 'ui/features/app_shell/view_models/app_view_model.dart';
import 'ui/features/home/home_screen.dart';
import 'ui/features/memorization/memorization_screen.dart';
import 'ui/features/onboarding/animated_splash_screen.dart';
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

class AyahAtlasApp extends StatefulWidget {
  const AyahAtlasApp({super.key, required this.vm});
  final AppViewModel vm;

  @override
  State<AyahAtlasApp> createState() => _AyahAtlasAppState();
}

class _AyahAtlasAppState extends State<AyahAtlasApp> {
  bool _splashDone = false;

  AppViewModel get vm => widget.vm;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        AtlasDigits.style = vm.numeralStyle;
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
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 420),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: !_splashDone
                  ? AnimatedSplashScreen(
                      key: const ValueKey('splash'),
                      palette: palette,
                      ready: vm.initialized,
                      onFinished: () {
                        if (mounted) setState(() => _splashDone = true);
                      },
                    )
                  : _RootShell(key: const ValueKey('shell'), vm: vm, palette: palette),
            ),
          ),
        );
      },
    );
  }
}

class _RootShell extends StatelessWidget {
  const _RootShell({super.key, required this.vm, required this.palette});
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
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, anim) => SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.35),
                  end: Offset.zero,
                ).animate(anim),
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: vm.playingVerse != null
                  ? QuranMiniPlayerDock(key: const ValueKey('mini-player'), vm: vm, palette: palette)
                  : const SizedBox.shrink(key: ValueKey('mini-empty')),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: palette.bgSurface,
        indicatorColor: palette.swatch(ThematicColorKey.deepGold).fill,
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
