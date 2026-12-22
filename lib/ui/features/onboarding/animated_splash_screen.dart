import 'package:flutter/material.dart';

import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_atlas_emblem.dart';

/// Dignified, warm animated splash / landing screen that draws the adaptive
/// Kairouan geometric emblem concurrently with `AppViewModel.init()` (zero wasted delay).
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
    duration: const Duration(milliseconds: 1250),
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
    Future<void>.delayed(const Duration(milliseconds: 180), () {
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

    final textCurve = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.42, 0.92, curve: AtlasMotion.easeOut),
    );
    final emblemCurve = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.0, 0.85, curve: Curves.easeOutCubic),
    );

    return Scaffold(
      backgroundColor: p.bgCanvas,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: AtlasGeometricHeaderBg(
              palette: p,
              opacity: p.isDark ? 0.045 : 0.055,
              child: const SizedBox.expand(),
            ),
          ),
          // Soft warm radial center glow
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.08),
                radius: 0.72,
                colors: [
                  p.brandAccent.withValues(alpha: p.isDark ? 0.10 : 0.11),
                  p.bgCanvas.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
          Center(
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, _) {
                final t = reduceMotion ? 1.0 : emblemCurve.value;
                final textT = reduceMotion ? 1.0 : textCurve.value;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Transform.scale(
                      scale: 0.88 + 0.12 * t,
                      child: AyahAtlasEmblem(
                        primaryColor: p.brandPrimary,
                        accentColor: p.brandAccent,
                        size: 112,
                        drawProgress: t,
                        showAmbientRing: true,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Opacity(
                      opacity: textT,
                      child: Transform.translate(
                        offset: Offset(0, (1 - textT) * 14),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'أطلس الآيات',
                              style: AtlasTypography.displayTitle(p.textPrimary).copyWith(
                                fontSize: 30,
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'افهم البناء • احفظ ببصيرة',
                              style: AtlasTypography.body(
                                p.textSecondary,
                                size: 14,
                                weight: FontWeight.w500,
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
            bottom: 36,
            left: 0,
            right: 0,
            child: Center(
              child: AnimatedOpacity(
                opacity: widget.ready ? 0.0 : 0.7,
                duration: AtlasMotion.normal,
                child: Text(
                  'يعمل بالكامل دون إنترنت',
                  style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
