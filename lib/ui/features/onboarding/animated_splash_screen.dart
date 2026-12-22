import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_atlas_emblem.dart';

/// Dignified, warm animated splash / landing screen featuring a rotating
/// Kairouan compass halo and the adaptive geometric emblem drawing concurrently
/// with `AppViewModel.init()` (zero wasted delay).
class AnimatedSplashScreen extends StatefulWidget {
  const AnimatedSplashScreen({
    super.key,
    required this.palette,
    required this.ready,
    required this.onFinished,
  });

  final AtlasPalette palette;
  final bool ready;
  final VoidCallback onFinished;

  @override
  State<AnimatedSplashScreen> createState() => _AnimatedSplashScreenState();
}

class _AnimatedSplashScreenState extends State<AnimatedSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1350),
  );

  bool _minDone = false;
  bool _exited = false;

  @override
  void initState() {
    super.initState();
    _ctrl.forward().whenComplete(() {
      _minDone = true;
      _maybeExit();
    });
  }

  @override
  void didUpdateWidget(covariant AnimatedSplashScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ready && !oldWidget.ready) {
      _maybeExit();
    }
  }

  void _maybeExit() {
    if (_exited || !mounted || !_minDone || !widget.ready) return;
    _exited = true;
    Future<void>.delayed(const Duration(milliseconds: 220), () {
      if (mounted) widget.onFinished();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion && widget.ready && !_exited) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_exited && mounted) {
          _exited = true;
          widget.onFinished();
        }
      });
    }

    final emblemCurve = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.0, 0.80, curve: Curves.easeOutCubic),
    );
    final textCurve = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.36, 0.88, curve: AtlasMotion.easeOut),
    );
    final dividerCurve = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.50, 0.96, curve: Curves.easeOutCubic),
    );

    return Scaffold(
      backgroundColor: p.bgCanvas,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: AtlasGeometricHeaderBg(
              palette: p,
              opacity: p.isDark ? 0.045 : 0.06,
              child: const SizedBox.expand(),
            ),
          ),
          // Warm radial parchment / cedar glow behind emblem
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.10),
                radius: 0.78,
                colors: [
                  p.brandAccent.withValues(alpha: p.isDark ? 0.14 : 0.13),
                  p.brandPrimary.withValues(alpha: p.isDark ? 0.05 : 0.04),
                  p.bgCanvas.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
          // Quiet ornamental corner brackets framing the landing stage
          Positioned.fill(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: CustomPaint(
                  painter: _CornerFramePainter(
                    color: p.brandAccent.withValues(alpha: p.isDark ? 0.24 : 0.28),
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, _) {
                final t = reduceMotion ? 1.0 : emblemCurve.value;
                final textT = reduceMotion ? 1.0 : textCurve.value;
                final divT = reduceMotion ? 1.0 : dividerCurve.value;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 184,
                      height: 184,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Transform.rotate(
                            angle: (1 - t) * -0.45,
                            child: Opacity(
                              opacity: t.clamp(0.0, 1.0),
                              child: CustomPaint(
                                size: const Size(184, 184),
                                painter: _CompassRingPainter(
                                  color: p.brandAccent.withValues(alpha: p.isDark ? 0.34 : 0.38),
                                ),
                              ),
                            ),
                          ),
                          Transform.scale(
                            scale: 0.86 + 0.14 * t,
                            child: Builder(builder: (_) {
                              final (logoFill, logoAccent, logoTrunk) =
                                  ayahAtlasLogoColors(isDark: p.isDark);
                              return AyahAtlasEmblem(
                                primaryColor: logoFill,
                                accentColor: logoAccent,
                                trunkColor: logoTrunk,
                                size: 120,
                                drawProgress: t,
                                showAmbientRing: true,
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Opacity(
                      opacity: textT,
                      child: Transform.translate(
                        offset: Offset(0, (1 - textT) * 14),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'مَثاني',
                              style: AtlasTypography.displayTitle(p.textPrimary).copyWith(
                                fontSize: 34,
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 44 * divT,
                                  height: 1.2,
                                  color: p.brandAccent.withValues(alpha: 0.55),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  child: Transform.rotate(
                                    angle: math.pi / 4,
                                    child: Container(
                                      width: 6,
                                      height: 6,
                                      color: p.brandAccent,
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 44 * divT,
                                  height: 1.2,
                                  color: p.brandAccent.withValues(alpha: 0.55),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text.rich(
                                      TextSpan(
                                        style: TextStyle(
                                          fontFamily: 'KFGQPCHafs',
                                          fontSize: 18.5,
                                          height: 1.95,
                                          color: p.textSecondary,
                                        ),
                                        children: [
                                          const TextSpan(
                                            text: '﴿ٱللَّهُ نَزَّلَ أَحۡسَنَ ٱلۡحَدِيثِ كِتَٰبٗا مُّتَشَٰبِهٗا ',
                                          ),
                                          TextSpan(
                                            text: 'مَّثَانِيَ',
                                            style: TextStyle(
                                              color: p.brandAccent,
                                              fontSize: 21.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                      maxLines: 1,
                                      textAlign: TextAlign.center,
                                      textDirection: TextDirection.rtl,
                                    ),
                                  ),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'تَقۡشَعِرُّ مِنۡهُ جُلُودُ ٱلَّذِينَ يَخۡشَوۡنَ رَبَّهُمۡ﴾',
                                      maxLines: 1,
                                      textAlign: TextAlign.center,
                                      textDirection: TextDirection.rtl,
                                      style: TextStyle(
                                        fontFamily: 'KFGQPCHafs',
                                        fontSize: 18.5,
                                        height: 1.9,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'MATHANI',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 4.0,
                                color: p.brandAccent.withValues(alpha: 0.82),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          Positioned(
            bottom: 34,
            left: 24,
            right: 24,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedOpacity(
                  opacity: widget.ready ? 0.55 : 0.9,
                  duration: AtlasMotion.normal,
                  child: Text(
                    'حفص • ورش • قالون  |  يعمل دون إنترنت',
                    textAlign: TextAlign.center,
                    style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompassRingPainter extends CustomPainter {
  const _CompassRingPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final outer = size.width * 0.46;
    final inner = size.width * 0.415;

    canvas.drawCircle(
      c,
      outer,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.drawCircle(
      c,
      inner,
      Paint()
        ..color = color.withValues(alpha: 0.48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );

    final tickPaint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      final p0 = Offset(c.dx + math.cos(a) * inner, c.dy + math.sin(a) * inner);
      final p1 = Offset(c.dx + math.cos(a) * (outer + 4), c.dy + math.sin(a) * (outer + 4));
      canvas.drawLine(p0, p1, tickPaint);
      if (i.isEven) {
        final dp = Offset(c.dx + math.cos(a) * (outer + 9), c.dy + math.sin(a) * (outer + 9));
        canvas.drawCircle(dp, 2.0, Paint()..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CompassRingPainter oldDelegate) => oldDelegate.color != color;
}

class _CornerFramePainter extends CustomPainter {
  const _CornerFramePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    const len = 24.0;
    // Top-left
    canvas.drawPath(Path()..moveTo(0, len)..lineTo(0, 0)..lineTo(len, 0), paint);
    // Top-right
    canvas.drawPath(
      Path()..moveTo(size.width - len, 0)..lineTo(size.width, 0)..lineTo(size.width, len),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()..moveTo(0, size.height - len)..lineTo(0, size.height)..lineTo(len, size.height),
      paint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, size.height)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width, size.height - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CornerFramePainter oldDelegate) => oldDelegate.color != color;
}
