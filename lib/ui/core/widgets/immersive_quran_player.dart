import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../features/app_shell/view_models/app_view_model.dart';
import '../design_system/atlas_tokens.dart';
import '../design_system/atlas_typography.dart';
import '../theme.dart';
import 'ayah_rosette.dart';
import 'reciter_picker_sheet.dart';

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
                      textDirection: TextDirection.ltr,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: vm.skipPrevVerse,
                            icon: Icon(Icons.skip_previous_rounded, color: fg, size: 22),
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
                            icon: Icon(Icons.skip_next_rounded, color: fg, size: 22),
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
    with SingleTickerProviderStateMixin {
  late final AnimationController _orbCtrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  );
  bool _isScrubbing = false;
  double _scrubMs = 0;

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.palette;

  @override
  void initState() {
    super.initState();
    if (!vm.isAudioPaused && vm.playingVerse != null) _orbCtrl.repeat();
  }

  @override
  void dispose() {
    _orbCtrl.dispose();
    super.dispose();
  }

  void _syncOrb(bool paused) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce || paused) {
      if (_orbCtrl.isAnimating) _orbCtrl.stop();
    } else if (!_orbCtrl.isAnimating) {
      _orbCtrl.repeat();
    }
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
      listenable: vm,
      builder: (context, _) {
        final playing = vm.playingVerse != null;
        _syncOrb(!playing || vm.isAudioPaused);
        final maxMs = vm.audioDuration.inMilliseconds.toDouble();
        final curMs = _isScrubbing
            ? _scrubMs.clamp(0.0, maxMs > 0 ? maxMs : 1.0)
            : vm.audioPosition.inMilliseconds.toDouble().clamp(0.0, maxMs > 0 ? maxMs : 1.0);
        final liveVerseNum = _isScrubbing
            ? (vm.ayahAtPositionMs(curMs.round()) ?? vm.playingVerse ?? 1)
            : (vm.playingVerse ?? 1);
        final verseObj = vm.verses.where((v) => v.verseNumber == liveVerseNum).firstOrNull;
        final prevObj = vm.verses.where((v) => v.verseNumber == liveVerseNum - 1).firstOrNull;
        final nextObj = vm.verses.where((v) => v.verseNumber == liveVerseNum + 1).firstOrNull;

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            height: MediaQuery.of(context).size.height * 0.90,
            decoration: BoxDecoration(
              color: p.bgCanvas,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
              border: Border.all(color: p.borderStrong.withValues(alpha: 0.6)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 44,
                  height: 4.5,
                  decoration: BoxDecoration(color: p.borderStrong, borderRadius: AtlasRadii.pillBorder),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(Icons.keyboard_arrow_down_rounded, color: p.textPrimary, size: 28),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              vm.playingSurahNameAr ?? vm.activeSurah.nameAr,
                              style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 18),
                            ),
                            Text(
                              '${vm.riwaya.fullLabelAr} • ${vm.riwaya.countingSystemAr}',
                              style: AtlasTypography.caption(p.brandAccent, weight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'تبديل القارئ',
                        onPressed: () => showReciterPickerSheet(
                          context: context,
                          vm: vm,
                          palette: p,
                          switchAndReplay: true,
                        ),
                        icon: Icon(Icons.record_voice_over_outlined, color: p.brandPrimary),
                      ),
                    ],
                  ),
                ),

                // 60 FPS Organic Kairouan Geometric Visualizer + Synced Ayah Stage
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: _orbCtrl,
                          builder: (_, _) => CustomPaint(
                            size: const Size(290, 290),
                            painter: _KairouanOrbPainter(
                              t: _orbCtrl.value,
                              accent: p.brandAccent,
                              primary: p.brandPrimary,
                              active: playing && !vm.isAudioPaused,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (prevObj != null)
                              Text(
                                stripTrailingMarkerForDisplay(prevObj.textUthmani),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: vm.riwaya.fontFamily,
                                  fontSize: 15,
                                  color: p.textMuted.withValues(alpha: 0.45),
                                ),
                              ),
                            const SizedBox(height: 16),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 340),
                              transitionBuilder: (child, anim) => FadeTransition(
                                opacity: anim,
                                child: SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(0, 0.14),
                                    end: Offset.zero,
                                  ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
                                  child: child,
                                ),
                              ),
                              child: Column(
                                key: ValueKey('stage-$liveVerseNum'),
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AyahRosette(
                                    label: formatNum(liveVerseNum),
                                    strokeColor: p.brandAccent,
                                    fillColor: p.bgSurface,
                                    textColor: p.brandAccent,
                                    size: 38,
                                  ),
                                  const SizedBox(height: 14),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(maxHeight: 220),
                                    child: SingleChildScrollView(
                                      child: Text(
                                        verseObj != null
                                            ? stripTrailingMarkerForDisplay(verseObj.textUthmani)
                                            : 'آية ${formatNum(liveVerseNum)}',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: vm.riwaya.fontFamily,
                                          fontSize: 25,
                                          height: 2.0,
                                          color: p.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            if (nextObj != null)
                              Text(
                                stripTrailingMarkerForDisplay(nextObj.textUthmani),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: vm.riwaya.fontFamily,
                                  fontSize: 15,
                                  color: p.textMuted.withValues(alpha: 0.45),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Reciter pill (tap to switch among 43 verified timed reciters!)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: InkWell(
                    borderRadius: AtlasRadii.pillBorder,
                    onTap: () => showReciterPickerSheet(
                      context: context,
                      vm: vm,
                      palette: p,
                      switchAndReplay: true,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: p.bgSurface,
                        borderRadius: AtlasRadii.pillBorder,
                        border: Border.all(color: p.borderSubtle),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          HarmonicWaveBars(color: p.brandAccent, paused: !playing || vm.isAudioPaused, width: 16, height: 12),
                          const SizedBox(width: 8),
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
                const SizedBox(height: 14),

                // Floating Scrub Callout + Precision Seconds Slider
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      if (_isScrubbing)
                        Container(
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
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 4,
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7.5),
                          activeTrackColor: p.brandPrimary,
                          inactiveTrackColor: p.bgElevated,
                          thumbColor: p.brandAccent,
                        ),
                        child: Slider(
                          value: maxMs > 0 ? curMs : 0,
                          min: 0,
                          max: maxMs > 0 ? maxMs : 1,
                          onChangeStart: (v) => setState(() {
                            _isScrubbing = true;
                            _scrubMs = v;
                          }),
                          onChanged: (v) => setState(() => _scrubMs = v),
                          onChangeEnd: (v) {
                            setState(() => _isScrubbing = false);
                            vm.seekAudio(Duration(milliseconds: v.round()));
                          },
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(formatDurationMmSs(Duration(milliseconds: curMs.round())), style: AtlasTypography.caption(p.textMuted)),
                          Text(formatDurationMmSs(vm.audioDuration), style: AtlasTypography.caption(p.textMuted)),
                        ],
                      ),
                    ],
                  ),
                ),

                // Main Transport Row (LTR media convention)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          onPressed: vm.skipPrevVerse,
                          icon: Icon(Icons.skip_previous_rounded, size: 34, color: p.textPrimary),
                        ),
                        const SizedBox(width: 14),
                        GestureDetector(
                          onTap: () => playing ? vm.togglePlayPause() : vm.playSurah(),
                          child: AnimatedContainer(
                            duration: AtlasMotion.fast,
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color: p.brandPrimary,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: p.brandPrimary.withValues(alpha: 0.35),
                                  blurRadius: playing && !vm.isAudioPaused ? 22 : 10,
                                ),
                              ],
                            ),
                            child: Icon(
                              !playing || vm.isAudioPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                              color: p.brandPrimaryText,
                              size: 38,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        IconButton(
                          onPressed: vm.skipNextVerse,
                          icon: Icon(Icons.skip_next_rounded, size: 34, color: p.textPrimary),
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
                      _ctrlPill(Icons.speed_rounded, '${formatNum(vm.playbackRate)}×', vm.cyclePlaybackRate),
                      _ctrlPill(Icons.repeat_rounded, '×${formatNum(vm.repeatCount)}', vm.cycleRepeat),
                      _ctrlPill(
                        Icons.loop_rounded,
                        vm.abStartVerse != null ? '${formatNum(vm.abStartVerse!)}–${formatNum(vm.abEndVerse!)}' : 'أ–ب',
                        _openAbLoopDialog,
                        active: vm.abStartVerse != null,
                      ),
                      _ctrlPill(
                        Icons.bedtime_outlined,
                        vm.sleepMinutesRemaining != null ? '${formatNum(vm.sleepMinutesRemaining!)}د' : 'نوم',
                        () {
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

  Widget _ctrlPill(IconData icon, String label, VoidCallback onTap, {bool active = false}) => InkWell(
        borderRadius: AtlasRadii.pillBorder,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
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
    required this.accent,
    required this.primary,
    required this.active,
  });

  final double t;
  final Color accent;
  final Color primary;
  final bool active;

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
    final pulse = active ? (1.0 + 0.045 * math.sin(t * 2 * math.pi * 4)) : 1.0;

    // Soft radial aura
    canvas.drawCircle(
      c,
      size.width * 0.46 * pulse,
      Paint()..color = accent.withValues(alpha: active ? 0.07 : 0.03),
    );
    // Outer rotating geometric star
    canvas.drawPath(
      _octagram(c, size.width * 0.44 * pulse, t * 2 * math.pi * 0.5),
      Paint()
        ..color = accent.withValues(alpha: active ? 0.16 : 0.08)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    // Counter-rotating inner star
    canvas.drawPath(
      _octagram(c, size.width * 0.34 * (2 - pulse), -t * 2 * math.pi * 0.5),
      Paint()
        ..color = primary.withValues(alpha: active ? 0.13 : 0.06)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _KairouanOrbPainter old) =>
      old.t != t || old.active != active || old.accent != accent;
}
