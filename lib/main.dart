import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:quranlab_tajweedformer/quranlab_tajweedformer.dart';

import 'data/services/audio_cache_service.dart';
import 'data/services/audio_playback_service.dart';
import 'data/services/canonical_asset_service.dart';
import 'data/services/local_storage_service.dart';
import 'data/services/tree_pack_service.dart';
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

const String _kQuranLabKey = String.fromEnvironment('QURANLAB_KEY');

Future<void> _initQuranLab() async {
  try {
    await TajweedClient.create(_kQuranLabKey);
  } catch (e) {
    debugPrint('QuranLab init warning: $e');
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (_kQuranLabKey.isNotEmpty) {
    // Initialize Quran Lab TajweedFormer SDK once per process so the app
    // registers cleanly with the configured git-ignored key.
    unawaited(_initQuranLab());
  }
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
          title: 'مَثاني',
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
        final messenger = ScaffoldMessenger.of(context);
        messenger.clearSnackBars();
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              msg,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: palette.isDark ? const Color(0xFF000000) : Colors.white,
              ),
            ),
            backgroundColor: palette.isDark ? const Color(0xFFEDEDED) : const Color(0xFF2B1E17),
            duration: const Duration(milliseconds: 2200),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            elevation: 4,
          ),
        );
      });
    }

    if (!vm.onboardingDone) {
      return OnboardingScreen(vm: vm, p: palette);
    }

    return PopScope(
      canPop: !vm.inMap && vm.tabIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (vm.inMap) {
          vm.closeMap();
        } else if (vm.tabIndex != 0) {
          vm.setTab(0);
        }
      },
      child: Scaffold(
      backgroundColor: palette.bgCanvas,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, anim) {
                  final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
                  if (reduce) return child;
                  return FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.022),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  );
                },
                child: vm.inMap
                    ? KeyedSubtree(
                        key: ValueKey('surah-${vm.activeSurah.surahNumber}'),
                        child: TreeStudyScreen(vm: vm, p: palette),
                      )
                    : KeyedSubtree(
                        key: ValueKey('tab-${vm.tabIndex}'),
                        child: switch (vm.tabIndex) {
                          0 => HomeScreen(vm: vm, p: palette),
                          1 => SurahsScreen(vm: vm, p: palette),
                          2 => MemorizationScreen(vm: vm, p: palette),
                          3 => RevisionScreen(vm: vm, p: palette),
                          _ => SettingsScreen(vm: vm, p: palette),
                        },
                      ),
              ),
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
      bottomNavigationBar: _ManuscriptBottomNav(
        palette: palette,
        selectedIndex: vm.inMap ? 1 : vm.tabIndex,
        onSelected: vm.setTab,
      ),
    ),
    );
  }
}

/// Refined manuscript bottom navigation bar inspired by the Kairouan parchment
/// design: warm cream surface, delicate hairline border, dark-espresso pill
/// behind the active white icon, and calm taupe inactive icons.
class _ManuscriptBottomNav extends StatelessWidget {
  const _ManuscriptBottomNav({
    required this.palette,
    required this.selectedIndex,
    required this.onSelected,
  });

  final AtlasPalette palette;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final barBg = palette.isDark ? const Color(0xFF100F12) : const Color(0xFFFBF7F0);
    final hairline = palette.isDark ? const Color(0xFF2C2722) : const Color(0xFFE0D5C2);
    final activePill = palette.isDark ? const Color(0xFFD9A95C) : const Color(0xFF3E281C);
    final activeIcon = palette.isDark ? const Color(0xFF130E07) : Colors.white;
    final activeLabel = palette.isDark ? const Color(0xFFEDCB85) : const Color(0xFF2B1C14);
    final inactiveColor = palette.isDark ? const Color(0xFF8C8274) : const Color(0xFF736557);

    const items = [
      (Icons.home_outlined, Icons.home_rounded, 'الرئيسية'),
      (Icons.menu_book_outlined, Icons.menu_book_rounded, 'السور'),
      (Icons.bookmark_outline_rounded, Icons.bookmark_rounded, 'حفظي'),
      (Icons.sync_rounded, Icons.sync_rounded, 'المراجعة'),
      (Icons.menu_rounded, Icons.menu_rounded, 'المزيد'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: barBg,
        border: Border(top: BorderSide(color: hairline, width: 1.0)),
        boxShadow: palette.isDark
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF3E281C).withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 7, 6, 7),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      if (selectedIndex != i) {
                        HapticFeedback.selectionClick();
                      }
                      onSelected(i);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            width: selectedIndex == i ? 56 : 36,
                            height: 30,
                            decoration: BoxDecoration(
                              color: selectedIndex == i ? activePill : Colors.transparent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            alignment: Alignment.center,
                            child: AnimatedScale(
                              scale: selectedIndex == i ? 1.12 : 1.0,
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutBack,
                              child: Icon(
                                selectedIndex == i ? items[i].$2 : items[i].$1,
                                size: 21,
                                color: selectedIndex == i ? activeIcon : inactiveColor,
                              ),
                            ),
                          ),
                          const SizedBox(height: 3),
                          AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 200),
                            style: TextStyle(
                              fontFamily: 'IBMPlexSansArabic',
                              fontSize: 11,
                              fontWeight: selectedIndex == i ? FontWeight.w800 : FontWeight.w600,
                              color: selectedIndex == i ? activeLabel : inactiveColor,
                              height: 1.1,
                            ),
                            child: Text(
                              items[i].$3,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
