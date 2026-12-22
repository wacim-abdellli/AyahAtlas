import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../design_system/atlas_components.dart';
import '../design_system/atlas_tokens.dart';
import '../design_system/atlas_typography.dart';
import '../theme.dart';

/// Live animated mini mind-map preview for Onboarding:
/// cycles calmly through 3 phases (Structure → Hide → Recall) with glowing colored pills
/// linked by an animated Bezier fork. Communicates the AyahAtlas method in under 3 seconds.
class MiniTreePreview extends StatefulWidget {
  const MiniTreePreview({super.key, required this.palette});
  final AtlasPalette palette;

  @override
  State<MiniTreePreview> createState() => _MiniTreePreviewState();
}

class _MiniTreePreviewState extends State<MiniTreePreview> with SingleTickerProviderStateMixin {
  late final AnimationController _flowCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat();

  Timer? _phaseTimer;
  int _phase = 0; // 0=Structure, 1=Hide, 2=Recall

  @override
  void initState() {
    super.initState();
    _phaseTimer = Timer.periodic(const Duration(milliseconds: 2600), (_) {
      if (mounted) setState(() => _phase = (_phase + 1) % 3);
    });
  }

  @override
  void dispose() {
    _phaseTimer?.cancel();
    _flowCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final hubSw = p.swatch(ThematicColorKey.deepGold);
    final s1 = p.swatch(ThematicColorKey.slateTeal);
    final s2 = p.swatch(ThematicColorKey.amberOchre);
    final s3 = p.swatch(ThematicColorKey.emeraldEarth);

    final phaseLabels = [
      '${formatNum(1)}. افهم البناء',
      '${formatNum(2)}. أخفِ النص',
      '${formatNum(3)}. استرجع بثقة',
    ];
    final labels = switch (_phase) {
      1 => ['؟  ؟  ؟', '؟  ؟', '؟  ؟  ؟'],
      2 => ['التساؤل ✓', 'القدرة ✓', 'الجزاء ✓'],
      _ => ['التساؤل والإنذار', 'براهين القدرة', 'يوم الفصل'],
    };

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: p.bgSurface,
        borderRadius: AtlasRadii.xlBorder,
        border: Border.all(color: p.borderSubtle, width: 1.2),
        boxShadow: AtlasShadows.soft(p.isDark),
      ),
      child: AtlasGeometricHeaderBg(
        palette: p,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Animated phase pills
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < phaseLabels.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    AnimatedContainer(
                      duration: AtlasMotion.normal,
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: i == _phase ? p.brandPrimary : p.bgElevated,
                        borderRadius: AtlasRadii.pillBorder,
                      ),
                      child: Text(
                        phaseLabels[i],
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: i == _phase ? p.brandPrimaryText : p.textMuted,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              // Central hub node
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
                decoration: BoxDecoration(
                  gradient: hubSw.softGradient,
                  borderRadius: AtlasRadii.pillBorder,
                  border: Border.all(color: p.brandAccent, width: 1.8),
                  boxShadow: AtlasShadows.soft(p.isDark, tint: p.brandAccent),
                ),
                child: Text(
                  'محور السورة',
                  style: AtlasTypography.caption(hubSw.text, weight: FontWeight.w800).copyWith(fontSize: 12),
                ),
              ),
              // Animated Bezier fork
              SizedBox(
                width: double.infinity,
                height: 30,
                child: AnimatedBuilder(
                  animation: _flowCtrl,
                  builder: (_, _) => CustomPaint(
                    painter: _MiniForkFlowPainter(
                      progress: _flowCtrl.value,
                      lineColor: p.brandAccent.withValues(alpha: 0.55),
                      pulseColor: p.playingGlow,
                    ),
                  ),
                ),
              ),
              // 3 child branch pills
              Row(
                textDirection: TextDirection.rtl,
                children: [
                  Expanded(child: _node(labels[0], s1, _phase == 2)),
                  const SizedBox(width: 6),
                  Expanded(child: _node(labels[1], s2, _phase == 2)),
                  const SizedBox(width: 6),
                  Expanded(child: _node(labels[2], s3, _phase == 2)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _node(String label, ThematicSwatch sw, bool glow) {
    return AnimatedContainer(
      duration: AtlasMotion.normal,
      curve: AtlasMotion.easeOut,
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
      decoration: BoxDecoration(
        gradient: sw.softGradient,
        borderRadius: AtlasRadii.smBorder,
        border: Border.all(
          color: glow ? widget.palette.playingGlow : sw.stroke,
          width: glow ? 1.8 : 1.3,
        ),
      ),
      alignment: Alignment.center,
      child: AnimatedSwitcher(
        duration: AtlasMotion.fast,
        child: Text(
          label,
          key: ValueKey('$_phase-$label'),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: sw.text),
        ),
      ),
    );
  }
}

class _MiniForkFlowPainter extends CustomPainter {
  _MiniForkFlowPainter({
    required this.progress,
    required this.lineColor,
    required this.pulseColor,
  });

  final double progress;
  final Color lineColor;
  final Color pulseColor;

  @override
  void paint(Canvas canvas, Size size) {
    final midX = size.width / 2;
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 3; i++) {
      final frac = (i + 0.5) / 3;
      final endX = size.width * frac;
      final path = Path()
        ..moveTo(midX, 0)
        ..cubicTo(midX, size.height * 0.55, endX, size.height * 0.35, endX, size.height);
      canvas.drawPath(path, linePaint);

      final metrics = path.computeMetrics().toList();
      if (metrics.isNotEmpty) {
        final metric = metrics.first;
        final t = ((progress + i * 0.25) % 1.0);
        final tangent = metric.getTangentForOffset(metric.length * t);
        if (tangent != null) {
          canvas.drawCircle(tangent.position, 3.2, Paint()..color = pulseColor.withValues(alpha: 0.9));
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MiniForkFlowPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.lineColor != lineColor;
}
