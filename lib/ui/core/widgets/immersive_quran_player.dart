import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/services/word_timing_service.dart';
import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../features/app_shell/view_models/app_view_model.dart';
import '../design_system/atlas_tokens.dart';
import '../design_system/atlas_typography.dart';
import '../theme.dart';
import 'ayah_rosette.dart';
import 'reciter_picker_sheet.dart';
import 'word_sync_text.dart';

/// 5-bar fluid harmonic wave visualizer painted at 60 FPS while audio plays.
class HarmonicWaveBars extends StatefulWidget {
  const HarmonicWaveBars({
    super.key,
    required this.color,
    required this.paused,
    this.width = 24,
    this.height = 18,
  });

  final Color color;
  final bool paused;
  final double width;
  final double height;

  @override
  State<HarmonicWaveBars> createState() => _HarmonicWaveBarsState();
}

class _HarmonicWaveBarsState extends State<HarmonicWaveBars> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void initState() {
    super.initState();
    if (!widget.paused) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(covariant HarmonicWaveBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.paused && _ctrl.isAnimating) {
      _ctrl.stop();
    } else if (!widget.paused && !_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, _) {
            final t = _ctrl.value * 2 * math.pi;
            return CustomPaint(
              painter: _WaveBarsPainter(
                phase: t,
                color: widget.color,
                paused: widget.paused,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _WaveBarsPainter extends CustomPainter {
  _WaveBarsPainter({required this.phase, required this.color, required this.paused});
  final double phase;
  final Color color;
  final bool paused;

  @override
  void paint(Canvas canvas, Size size) {
    const bars = 5;
    final barW = size.width / (bars * 2 - 1);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    for (var i = 0; i < bars; i++) {
      final amp = paused
          ? 0.28 + (i == 2 ? 0.14 : 0.0)
          : 0.24 + 0.72 * (0.5 + 0.5 * math.sin(phase + i * 0.95));
      final h = size.height * amp;
      final x = i * barW * 2;
      final y = (size.height - h) / 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, barW, h), Radius.circular(barW)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveBarsPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.paused != paused || oldDelegate.color != color;
}

/// Floating elevated Mini-Player dock above NavigationBar.
/// Tap to expand smoothly into [showImmersiveQuranPlayer].
class QuranMiniPlayerDock extends StatelessWidget {
  const QuranMiniPlayerDock({
    super.key,
    required this.vm,
    required this.palette,
  });

  final AppViewModel vm;
  final AtlasPalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final fg = p.brandPrimaryText;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
      child: Material(
        color: p.brandPrimary,
        elevation: p.isDark ? 0 : 8,
        shadowColor: p.brandPrimary.withValues(alpha: 0.32),
        borderRadius: AtlasRadii.lgBorder,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => showImmersiveQuranPlayer(context: context, vm: vm, palette: p),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Thin top progress hairline
              LinearProgressIndicator(
                value: vm.audioProgressFraction,
                minHeight: 2.5,
                backgroundColor: fg.withValues(alpha: 0.18),
                valueColor: AlwaysStoppedAnimation<Color>(p.brandAccent),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                child: Row(
                  children: [
                    HarmonicWaveBars(
                      color: p.brandAccent,
                      paused: vm.isAudioPaused,
                      width: 22,
                      height: 16,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${vm.playingSurahNameAr ?? vm.activeSurah.nameAr} • آية ${formatNum(vm.playingVerse ?? 1)}',
                            style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w800),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${vm.activeReciter.nameAr} • ${vm.riwaya.shortLabelAr}',
                            style: TextStyle(color: fg.withValues(alpha: 0.78), fontSize: 10.5, fontWeight: FontWeight.w500),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: vm.skipPrevVerse,
                            tooltip: 'الآية السابقة',
                            icon: Icon(Icons.skip_next_rounded, color: fg, size: 22),
                            visualDensity: VisualDensity.compact,
                          ),
                          IconButton(
                            onPressed: vm.togglePlayPause,
                            icon: Icon(
                              vm.isAudioPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                              color: fg,
                              size: 27,
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                          IconButton(
                            onPressed: vm.skipNextVerse,
                            tooltip: 'الآية التالية',
                            icon: Icon(Icons.skip_previous_rounded, color: fg, size: 22),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: vm.stopAudio,
                      icon: Icon(Icons.close_rounded, color: fg.withValues(alpha: 0.8), size: 19),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the full expandable Immersive Quran Player sheet with 60 FPS Kairouan
/// geometric visualizer, live synced canonical ayah stage, floating scrub callout,
/// A–B loop controls, sleep timer, and in-player reciter switching.
Future<void> showImmersiveQuranPlayer({
  required BuildContext context,
  required AppViewModel vm,
  required AtlasPalette palette,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ImmersivePlayerSheet(vm: vm, palette: palette),
  );
}

class _ImmersivePlayerSheet extends StatefulWidget {
  const _ImmersivePlayerSheet({required this.vm, required this.palette});
  final AppViewModel vm;
  final AtlasPalette palette;

  @override
  State<_ImmersivePlayerSheet> createState() => _ImmersivePlayerSheetState();
}

class _ImmersivePlayerSheetState extends State<_ImmersivePlayerSheet>
    with TickerProviderStateMixin {
  late final AnimationController _orbCtrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  );
  late final AnimationController _pulseCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  bool _isScrubbing = false;
  double _scrubMs = 0;
  double _anchorMs = 0;
  int _anchorWallMs = 0;
  int _lastSeenVmPosMs = -1;
  bool _wasPlayingActive = false;
  Timer? _smoothTimer;

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.palette;

  @override
  void initState() {
    super.initState();
    _anchorMs = vm.audioPosition.inMilliseconds.toDouble();
    _anchorWallMs = DateTime.now().millisecondsSinceEpoch;
    _lastSeenVmPosMs = vm.audioPosition.inMilliseconds;
    _wasPlayingActive = !vm.isAudioPaused && vm.playingVerse != null;
    if (_wasPlayingActive) {
      _orbCtrl.repeat();
      _pulseCtrl.repeat(reverse: true);
    }
    _smoothTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted || _isScrubbing) return;
      final active = vm.playingVerse != null && !vm.isAudioPaused;
      if (active) setState(() {});
    });
  }

  @override
  void dispose() {
    _smoothTimer?.cancel();
    _orbCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  double _computeSmoothMs(double maxMs, bool isActive) {
    final vmMs = vm.audioPosition.inMilliseconds.toDouble();
    final nowWall = DateTime.now().millisecondsSinceEpoch;
    final projected = _wasPlayingActive
        ? _anchorMs + (nowWall - _anchorWallMs) * vm.playbackRate
        : _anchorMs;

    // Resync anchor only when playback state changed, jumped significantly (>650ms),
    // or a fresh seek occurred — avoids tiny jitter/backward rubber-banding!
    final vmChanged = vmMs.round() != _lastSeenVmPosMs;
    if (isActive != _wasPlayingActive ||
        (vmChanged && (vmMs - projected).abs() > 650) ||
        (vmMs < 200 && projected > 1000)) {
      _anchorMs = vmMs;
      _anchorWallMs = nowWall;
    } else if (vmChanged && vmMs >= projected) {
      // Gently nudge forward to stay perfectly locked with the real audio clock.
      _anchorMs = vmMs;
      _anchorWallMs = nowWall;
    }
    _lastSeenVmPosMs = vmMs.round();
    _wasPlayingActive = isActive;

    final out = isActive
        ? _anchorMs + (nowWall - _anchorWallMs) * vm.playbackRate
        : vmMs;
    return maxMs > 0 ? out.clamp(0.0, maxMs) : 0.0;
  }

  void _syncOrb(bool paused) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce || paused) {
      if (_orbCtrl.isAnimating) _orbCtrl.stop();
      if (_pulseCtrl.isAnimating) _pulseCtrl.stop();
    } else {
      if (!_orbCtrl.isAnimating) _orbCtrl.repeat();
      if (!_pulseCtrl.isAnimating) _pulseCtrl.repeat(reverse: true);
    }
  }

  String? _branchTitleForVerse(int vNum) {
    for (final b in vm.activeSurah.branches) {
      final r = vm.isWarsh ? b.warshRange : b.hafsRange;
      if (vNum >= r.$1 && vNum <= r.$2) return b.titleAr;
    }
    return null;
  }

  void _openAbLoopDialog() {
    final maxV = vm.isWarsh ? vm.activeSurah.warshCount : vm.activeSurah.hafsCount;
    var start = (vm.abStartVerse ?? vm.playingVerse ?? 1).clamp(1, maxV);
    var end = (vm.abEndVerse ?? (start + 4).clamp(1, maxV)).clamp(start, maxV);
    var reps = vm.repeatCount;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AtlasRadii.lg)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('تكرار مقطع (أ–ب)', style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _counterBox('من آية', start, () {
                        if (start > 1) setSheet(() => start--);
                      }, () {
                        if (start < end) setSheet(() => start++);
                      }),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _counterBox('إلى آية', end, () {
                        if (end > start) setSheet(() => end--);
                      }, () {
                        if (end < maxV) setSheet(() => end++);
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final r in [1, 3, 5, 10])
                      ChoiceChip(
                        label: Text('×${formatNum(r)}'),
                        selected: reps == r,
                        selectedColor: p.brandPrimary,
                        labelStyle: TextStyle(
                          color: reps == r ? p.brandPrimaryText : p.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setSheet(() => reps = r),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (vm.abStartVerse != null)
                      TextButton(
                        onPressed: () {
                          vm.clearAbLoop();
                          Navigator.pop(ctx);
                        },
                        child: Text('إلغاء', style: TextStyle(color: p.error)),
                      ),
                    const Spacer(),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: p.brandPrimary,
                        foregroundColor: p.brandPrimaryText,
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        vm.playAbLoop(start, end, repeats: reps);
                      },
                      child: const Text('بدء التكرار', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _counterBox(String label, int val, VoidCallback dec, VoidCallback inc) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: p.bgElevated,
          borderRadius: AtlasRadii.mdBorder,
          border: Border.all(color: p.borderSubtle),
        ),
        child: Column(
          children: [
            Text(label, style: AtlasTypography.caption(p.textMuted)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(onPressed: dec, icon: const Icon(Icons.remove_circle_outline), visualDensity: VisualDensity.compact),
                Text(formatNum(val), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.textPrimary)),
                IconButton(onPressed: inc, icon: const Icon(Icons.add_circle_outline), visualDensity: VisualDensity.compact),
              ],
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([vm, vm.audioProgressNotifier]),
      builder: (context, _) {
        final playing = vm.playingVerse != null;
        final isActive = playing && !vm.isAudioPaused;
        _syncOrb(!isActive);
        final maxMs = vm.audioDuration.inMilliseconds.toDouble();
        final curMs = _isScrubbing
            ? _scrubMs.clamp(0.0, maxMs > 0 ? maxMs : 1.0)
            : _computeSmoothMs(maxMs, isActive);
        final liveVerseNum = _isScrubbing
            ? (vm.ayahAtPositionMs(curMs.round()) ?? vm.playingVerse ?? 1)
            : (vm.playingVerse ?? 1);
        final verseObj = vm.verses.where((v) => v.verseNumber == liveVerseNum).firstOrNull;
        final prevObj = vm.verses.where((v) => v.verseNumber == liveVerseNum - 1).firstOrNull;
        final nextObj = vm.verses.where((v) => v.verseNumber == liveVerseNum + 1).firstOrNull;
        final branchTitle = _branchTitleForVerse(liveVerseNum);
        final progressFrac = maxMs > 0 ? (curMs / maxMs).clamp(0.0, 1.0) : 0.0;

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            height: MediaQuery.of(context).size.height * 0.91,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: p.isDark
                    ? const [Color(0xFF1A1510), Color(0xFF110F10), Color(0xFF09090B)]
                    : [
                        Color.alphaBlend(p.brandAccent.withValues(alpha: 0.06), p.bgCanvas),
                        p.bgCanvas,
                        p.bgSurface,
                      ],
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
              border: Border.all(color: p.borderStrong.withValues(alpha: 0.55)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 44,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: p.borderStrong.withValues(alpha: 0.8),
                    borderRadius: AtlasRadii.pillBorder,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 2),
                  child: Row(
                    children: [
                      _circleHeaderBtn(
                        icon: Icons.keyboard_arrow_down_rounded,
                        size: 26,
                        tooltip: 'إغلاق',
                        onTap: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              vm.playingSurahNameAr ?? vm.activeSurah.nameAr,
                              style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 19),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              vm.hasWordSync
                                  ? '${vm.riwaya.fullLabelAr} • مزامنة بالكلمة'
                                  : '${vm.riwaya.fullLabelAr} • ${vm.riwaya.countingSystemAr}',
                              style: AtlasTypography.caption(p.brandAccent, weight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      _circleHeaderBtn(
                        icon: Icons.record_voice_over_outlined,
                        size: 21,
                        tooltip: 'تبديل القارئ',
                        onTap: () => showReciterPickerSheet(
                          context: context,
                          vm: vm,
                          palette: p,
                          switchAndReplay: true,
                        ),
                      ),
                    ],
                  ),
                ),
                if (branchTitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      child: Container(
                        key: ValueKey('br-$branchTitle'),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: p.bgSurface.withValues(alpha: p.isDark ? 0.78 : 0.85),
                          borderRadius: AtlasRadii.pillBorder,
                          border: Border.all(color: p.borderSubtle),
                        ),
                        child: Text(
                          branchTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: p.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),

                // 60 FPS Organic Kairouan Geometric Visualizer + Synced Ayah Stage
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: Listenable.merge([_orbCtrl, _pulseCtrl]),
                          builder: (_, _) => CustomPaint(
                            size: const Size(310, 310),
                            painter: _KairouanOrbPainter(
                              t: _orbCtrl.value,
                              pulsePhase: _pulseCtrl.value,
                              progress: progressFrac,
                              accent: p.brandAccent,
                              primary: p.brandPrimary,
                              active: isActive,
                              isDark: p.isDark,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              height: 26,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 300),
                                child: prevObj != null
                                    ? Text(
                                        stripTrailingMarkerForDisplay(prevObj.textUthmani),
                                        key: ValueKey('prev-${prevObj.verseNumber}'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: vm.riwaya.fontFamily,
                                          fontSize: 14.5,
                                          color: p.textMuted.withValues(alpha: isActive ? 0.44 : 0.34),
                                        ),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            GestureDetector(
                              onHorizontalDragEnd: (details) {
                                final v = details.primaryVelocity ?? 0;
                                if (v > 260) {
                                  HapticFeedback.selectionClick();
                                  vm.skipNextVerse();
                                } else if (v < -260) {
                                  HapticFeedback.selectionClick();
                                  vm.skipPrevVerse();
                                }
                              },
                              child: RepaintBoundary(
                                child: AnimatedSize(
                                  duration: const Duration(milliseconds: 320),
                                  curve: Curves.easeOutCubic,
                                  alignment: Alignment.center,
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 340),
                                    switchInCurve: Curves.easeOutCubic,
                                    switchOutCurve: Curves.easeInCubic,
                                    transitionBuilder: (child, anim) {
                                      return FadeTransition(
                                        opacity: anim,
                                        child: ScaleTransition(
                                          scale: Tween<double>(begin: 0.965, end: 1.0).animate(anim),
                                          child: SlideTransition(
                                            position: Tween<Offset>(
                                              begin: const Offset(0, 0.08),
                                              end: Offset.zero,
                                            ).animate(anim),
                                            child: child,
                                          ),
                                        ),
                                      );
                                    },
                                    child: Container(
                                      key: ValueKey('stage-$liveVerseNum'),
                                      width: double.infinity,
                                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                                      decoration: BoxDecoration(
                                        color: p.bgSurface.withValues(alpha: p.isDark ? 0.78 : 0.82),
                                        borderRadius: BorderRadius.circular(24),
                                        border: Border.all(
                                          color: isActive
                                              ? p.brandAccent.withValues(alpha: p.isDark ? 0.36 : 0.42)
                                              : p.borderSubtle.withValues(alpha: 0.85),
                                          width: 1.15,
                                        ),
                                        boxShadow: p.isDark
                                            ? null
                                            : [
                                                BoxShadow(
                                                  color: p.brandAccent.withValues(alpha: isActive ? 0.10 : 0.04),
                                                  blurRadius: 18,
                                                  offset: const Offset(0, 6),
                                                ),
                                              ],
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          AyahRosette(
                                            label: formatNum(liveVerseNum),
                                            strokeColor: p.brandAccent,
                                            fillColor: p.bgCanvas,
                                            textColor: p.brandAccent,
                                            size: 36,
                                          ),
                                          const SizedBox(height: 12),
                                          ConstrainedBox(
                                            constraints: const BoxConstraints(maxHeight: 215),
                                            child: SingleChildScrollView(
                                              physics: const BouncingScrollPhysics(),
                                              child: verseObj == null
                                                  ? Text(
                                                      'آية ${formatNum(liveVerseNum)}',
                                                      textAlign: TextAlign.center,
                                                      style: TextStyle(
                                                        fontFamily: vm.riwaya.fontFamily,
                                                        fontSize: 24.5,
                                                        height: 2.0,
                                                        color: p.textPrimary,
                                                      ),
                                                    )
                                                  : ValueListenableBuilder<WordSyncState?>(
                                                      valueListenable: vm.activeWordSyncNotifier,
                                                      builder: (_, sync, _) {
                                                        final cleanText =
                                                            stripTrailingMarkerForDisplay(verseObj.textUthmani)
                                                                .trim();
                                                        if (!vm.hasWordSync || sync == null) {
                                                          return Text(
                                                            cleanText,
                                                            textAlign: TextAlign.center,
                                                            textDirection: TextDirection.rtl,
                                                            style: TextStyle(
                                                              fontFamily: vm.riwaya.fontFamily,
                                                              fontSize: 24.5,
                                                              height: 2.0,
                                                              color: p.textPrimary,
                                                            ),
                                                          );
                                                        }
                                                        return WordSyncText(
                                                          text: cleanText,
                                                          sync: sync,
                                                          palette: p,
                                                          fontFamily: vm.riwaya.fontFamily,
                                                          fontSize: 24.5,
                                                          textColor: p.textPrimary,
                                                          fontWeight: FontWeight.w600,
                                                        );
                                                      },
                                                    ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 26,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 300),
                                child: nextObj != null
                                    ? Text(
                                        stripTrailingMarkerForDisplay(nextObj.textUthmani),
                                        key: ValueKey('next-${nextObj.verseNumber}'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: vm.riwaya.fontFamily,
                                          fontSize: 14.5,
                                          color: p.textMuted.withValues(alpha: isActive ? 0.44 : 0.34),
                                        ),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Reciter pill (tap to switch among verified timed reciters!)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: InkWell(
                    borderRadius: AtlasRadii.pillBorder,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      showReciterPickerSheet(
                        context: context,
                        vm: vm,
                        palette: p,
                        switchAndReplay: true,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: p.bgSurface,
                        borderRadius: AtlasRadii.pillBorder,
                        border: Border.all(
                          color: isActive ? p.brandAccent.withValues(alpha: 0.45) : p.borderSubtle,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          HarmonicWaveBars(color: p.brandAccent, paused: !isActive, width: 18, height: 13),
                          const SizedBox(width: 9),
                          Flexible(
                            child: Text(
                              '${vm.activeReciter.nameAr} (${vm.activeReciter.styleAr})',
                              style: AtlasTypography.body(p.textPrimary, size: 13, weight: FontWeight.w700),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.arrow_drop_down_rounded, color: p.textMuted, size: 20),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Floating Scrub Callout + Precision RTL Seconds Slider (starts from right!)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      AnimatedOpacity(
                        duration: const Duration(milliseconds: 160),
                        opacity: _isScrubbing ? 1.0 : 0.0,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: p.brandPrimary,
                            borderRadius: AtlasRadii.pillBorder,
                          ),
                          child: Text(
                            'آية ${formatNum(liveVerseNum)} • ${formatDurationMmSs(Duration(milliseconds: curMs.round()))}',
                            style: TextStyle(color: p.brandPrimaryText, fontSize: 11.5, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                      Directionality(
                        textDirection: TextDirection.rtl,
                        child: Column(
                          children: [
                            SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                trackHeight: 4.5,
                                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                                overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
                                activeTrackColor: p.brandPrimary,
                                inactiveTrackColor: p.bgElevated,
                                thumbColor: p.brandAccent,
                                overlayColor: p.brandAccent.withValues(alpha: 0.16),
                              ),
                              child: Slider(
                                value: maxMs > 0 ? curMs : 0,
                                min: 0,
                                max: maxMs > 0 ? maxMs : 1,
                                onChangeStart: (v) {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _isScrubbing = true;
                                    _scrubMs = v;
                                  });
                                },
                                onChanged: (v) => setState(() => _scrubMs = v),
                                onChangeEnd: (v) {
                                  _anchorMs = v;
                                  _anchorWallMs = DateTime.now().millisecondsSinceEpoch;
                                  _lastSeenVmPosMs = v.round();
                                  setState(() => _isScrubbing = false);
                                  vm.seekAudio(Duration(milliseconds: v.round()));
                                },
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Text(
                                      formatDurationMmSs(Duration(milliseconds: curMs.round())),
                                      style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w700).copyWith(
                                        fontFeatures: const [FontFeature.tabularFigures()],
                                      ),
                                    ),
                                  ),
                                  Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Text(
                                      formatDurationMmSs(vm.audioDuration),
                                      style: AtlasTypography.caption(p.textMuted).copyWith(
                                        fontFeatures: const [FontFeature.tabularFigures()],
                                      ),
                                    ),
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

                // Main Transport Row (RTL: right = previous, left = next + breathing halo play button)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            vm.skipPrevVerse();
                          },
                          tooltip: 'الآية السابقة',
                          icon: Icon(Icons.skip_next_rounded, size: 36, color: p.textPrimary),
                        ),
                        const SizedBox(width: 18),
                        AnimatedBuilder(
                          animation: _pulseCtrl,
                          builder: (_, child) {
                            final glow = isActive ? (0.28 + 0.16 * _pulseCtrl.value) : 0.14;
                            final scale = isActive ? (1.0 + 0.03 * _pulseCtrl.value) : 1.0;
                            return Transform.scale(
                              scale: scale,
                              child: Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  color: p.brandPrimary,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: (p.isDark ? p.brandAccent : p.brandPrimary).withValues(alpha: glow),
                                      blurRadius: isActive ? 26 : 12,
                                      spreadRadius: isActive ? 2 : 0,
                                    ),
                                  ],
                                ),
                                child: child,
                              ),
                            );
                          },
                          child: Material(
                            color: Colors.transparent,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () {
                                HapticFeedback.lightImpact();
                                if (playing) {
                                  vm.togglePlayPause();
                                } else {
                                  vm.playSurah();
                                }
                              },
                              child: Center(
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 220),
                                  transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                                  child: Icon(
                                    !isActive ? Icons.play_arrow_rounded : Icons.pause_rounded,
                                    key: ValueKey('pp-$isActive'),
                                    color: p.brandPrimaryText,
                                    size: 40,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 18),
                        IconButton(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            vm.skipNextVerse();
                          },
                          tooltip: 'الآية التالية',
                          icon: Icon(Icons.skip_previous_rounded, size: 36, color: p.textPrimary),
                        ),
                      ],
                    ),
                  ),
                ),

                // Hifz Controls Strip (Speed, Repeat, A-B Loop, Sleep Timer)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _ctrlPill(Icons.speed_rounded, '${formatNum(vm.playbackRate)}×', () {
                        HapticFeedback.selectionClick();
                        vm.cyclePlaybackRate();
                      }),
                      _ctrlPill(Icons.repeat_rounded, '×${formatNum(vm.repeatCount)}', () {
                        HapticFeedback.selectionClick();
                        vm.cycleRepeat();
                      }),
                      _ctrlPill(
                        Icons.loop_rounded,
                        vm.abStartVerse != null ? '${formatNum(vm.abStartVerse!)}–${formatNum(vm.abEndVerse!)}' : 'أ–ب',
                        () {
                          HapticFeedback.selectionClick();
                          _openAbLoopDialog();
                        },
                        active: vm.abStartVerse != null,
                      ),
                      _ctrlPill(
                        Icons.bedtime_outlined,
                        vm.sleepMinutesRemaining != null ? '${formatNum(vm.sleepMinutesRemaining!)}د' : 'نوم',
                        () {
                          HapticFeedback.selectionClick();
                          const opts = <int?>[null, 10, 20, 30];
                          final i = opts.indexOf(vm.sleepMinutesRemaining);
                          vm.setSleepTimerMinutes(opts[(i + 1) % opts.length]);
                        },
                        active: vm.sleepMinutesRemaining != null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _circleHeaderBtn({
    required IconData icon,
    required double size,
    required String tooltip,
    required VoidCallback onTap,
  }) =>
      Tooltip(
        message: tooltip,
        child: Material(
          color: p.bgSurface.withValues(alpha: p.isDark ? 0.9 : 0.85),
          shape: CircleBorder(side: BorderSide(color: p.borderSubtle)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 40,
              height: 40,
              child: Icon(icon, size: size, color: p.textPrimary),
            ),
          ),
        ),
      );

  Widget _ctrlPill(IconData icon, String label, VoidCallback onTap, {bool active = false}) => InkWell(
        borderRadius: AtlasRadii.pillBorder,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7.5),
          decoration: BoxDecoration(
            color: active ? p.swatch(ThematicColorKey.deepGold).fill : p.bgSurface,
            borderRadius: AtlasRadii.pillBorder,
            border: Border.all(color: active ? p.brandAccent : p.borderSubtle),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: active ? p.brandAccent : p.textSecondary),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: active ? p.brandAccent : p.textPrimary,
                ),
              ),
            ],
          ),
        ),
      );
}

class _KairouanOrbPainter extends CustomPainter {
  _KairouanOrbPainter({
    required this.t,
    required this.pulsePhase,
    required this.progress,
    required this.accent,
    required this.primary,
    required this.active,
    required this.isDark,
  });

  final double t;
  final double pulsePhase;
  final double progress;
  final Color accent;
  final Color primary;
  final bool active;
  final bool isDark;

  Path _octagram(Offset c, double r, double rot) {
    final p1 = Path();
    final p2 = Path();
    for (var i = 0; i < 4; i++) {
      final a1 = rot + (i * 90 + 45) * math.pi / 180;
      final a2 = rot + (i * 90) * math.pi / 180;
      final pt1 = Offset(c.dx + math.cos(a1) * r, c.dy + math.sin(a1) * r);
      final pt2 = Offset(c.dx + math.cos(a2) * r, c.dy + math.sin(a2) * r);
      if (i == 0) {
        p1.moveTo(pt1.dx, pt1.dy);
        p2.moveTo(pt2.dx, pt2.dy);
      } else {
        p1.lineTo(pt1.dx, pt1.dy);
        p2.lineTo(pt2.dx, pt2.dy);
      }
    }
    p1.close();
    p2.close();
    return Path.combine(PathOperation.union, p1, p2);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final breathe = active ? (1.0 + 0.04 * math.sin(pulsePhase * math.pi)) : 1.0;
    final outerR = size.width * 0.46;

    // 1. Soft multi-stop radial breathing aura
    final auraPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          accent.withValues(alpha: active ? (isDark ? 0.14 : 0.16) : 0.06),
          accent.withValues(alpha: active ? 0.04 : 0.015),
          accent.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: c, radius: outerR * 1.15 * breathe));
    canvas.drawCircle(c, outerR * 1.15 * breathe, auraPaint);

    // 2. Subtle outer track ring + live Surah progress arc
    canvas.drawCircle(
      c,
      outerR,
      Paint()
        ..color = accent.withValues(alpha: isDark ? 0.14 : 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
    if (progress > 0.005) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: outerR),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..color = accent.withValues(alpha: active ? 0.58 : 0.36)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round,
      );
    }

    // 3. Outer rotating octagram star
    canvas.drawPath(
      _octagram(c, outerR * 0.90 * breathe, t * 2 * math.pi * 0.4),
      Paint()
        ..color = accent.withValues(alpha: active ? 0.22 : 0.11)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25,
    );

    // 4. Counter-rotating inner octagram star + inscribed circle
    canvas.drawPath(
      _octagram(c, outerR * 0.70 * (2 - breathe), -t * 2 * math.pi * 0.5),
      Paint()
        ..color = primary.withValues(alpha: active ? 0.16 : 0.08)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.drawCircle(
      c,
      outerR * 0.52 * breathe,
      Paint()
        ..color = accent.withValues(alpha: active ? 0.13 : 0.06)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    // 5. Eight orbital accent dots drifting smoothly along the star ring
    final dotPaint = Paint()..color = accent.withValues(alpha: active ? 0.42 : 0.18);
    final dotRot = t * 2 * math.pi * 0.35;
    for (var i = 0; i < 8; i++) {
      final a = dotRot + i * (math.pi / 4);
      final pt = Offset(c.dx + math.cos(a) * outerR * 0.90 * breathe, c.dy + math.sin(a) * outerR * 0.90 * breathe);
      canvas.drawCircle(pt, active ? 2.1 : 1.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _KairouanOrbPainter old) =>
      old.t != t ||
      old.pulsePhase != pulsePhase ||
      old.progress != progress ||
      old.active != active ||
      old.accent != accent ||
      old.isDark != isDark;
}
