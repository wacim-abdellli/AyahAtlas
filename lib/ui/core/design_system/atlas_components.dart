import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'atlas_tokens.dart';

/// Reusable calm elevated surface card with warm parchment depth (Light) or luminous hairline (Dark).
class AtlasSurfaceCard extends StatelessWidget {
  const AtlasSurfaceCard({
    super.key,
    required this.palette,
    required this.child,
    this.padding = const EdgeInsets.all(AtlasSpacing.md),
    this.margin,
    this.borderRadius = AtlasRadii.lg,
    this.color,
    this.gradient,
    this.borderColor,
    this.borderWidth = 1.1,
    this.onTap,
    this.shadowTint,
  });

  final AtlasPalette palette;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final Color? color;
  final Gradient? gradient;
  final Color? borderColor;
  final double borderWidth;
  final VoidCallback? onTap;
  final Color? shadowTint;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? (color ?? palette.bgSurface) : null,
        gradient: gradient,
        borderRadius: radius,
        border: Border.all(color: borderColor ?? palette.borderSubtle, width: borderWidth),
        boxShadow: AtlasShadows.soft(palette.isDark, tint: shadowTint),
      ),
      child: child,
    );

    final wrapped = onTap == null
        ? box
        : Material(
            color: Colors.transparent,
            borderRadius: radius,
            child: InkWell(
              borderRadius: radius,
              onTap: onTap,
              child: box,
            ),
          );

    return margin == null ? wrapped : Padding(padding: margin!, child: wrapped);
  }
}

/// Subtle, dignified low-opacity 8-point Islamic star lattice background painter.
class AtlasGeometricHeaderBg extends StatelessWidget {
  const AtlasGeometricHeaderBg({
    super.key,
    required this.palette,
    required this.child,
    this.opacity,
  });

  final AtlasPalette palette;
  final Widget child;
  final double? opacity;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _StarLatticePainter(
        color: palette.brandAccent.withValues(alpha: opacity ?? (palette.isDark ? 0.16 : 0.13)),
      ),
      child: child,
    );
  }
}

class _StarLatticePainter extends CustomPainter {
  _StarLatticePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    final circlePaint = Paint()
      ..color = color.withValues(alpha: color.a * 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;

    const cell = 56.0;
    final cols = (size.width / cell).ceil() + 1;
    final rows = (size.height / cell).ceil() + 1;
    const r = 16.5;

    for (var gy = 0; gy < rows; gy++) {
      for (var gx = 0; gx < cols; gx++) {
        final cx = gx * cell + (gy.isOdd ? cell / 2 : 0);
        final cy = gy * cell;
        _drawOctagram(canvas, Offset(cx, cy), r, paint);
        canvas.drawCircle(Offset(cx, cy), r * 0.62, circlePaint);
      }
    }
  }

  void _drawOctagram(Canvas canvas, Offset center, double r, Paint paint) {
    final p1 = Path();
    final p2 = Path();
    for (var i = 0; i < 4; i++) {
      final a1 = (i * 90 + 45) * math.pi / 180;
      final a2 = (i * 90) * math.pi / 180;
      final pt1 = Offset(center.dx + math.cos(a1) * r, center.dy + math.sin(a1) * r);
      final pt2 = Offset(center.dx + math.cos(a2) * r, center.dy + math.sin(a2) * r);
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
    canvas.drawPath(p1, paint);
    canvas.drawPath(p2, paint);
  }

  @override
  bool shouldRepaint(covariant _StarLatticePainter oldDelegate) => oldDelegate.color != color;
}

/// Smooth animated circular mastery ring.
class AtlasProgressRing extends StatelessWidget {
  const AtlasProgressRing({
    super.key,
    required this.progress,
    required this.activeColor,
    required this.trackColor,
    this.size = 48,
    this.strokeWidth = 4.5,
    this.child,
  });

  final double progress;
  final Color activeColor;
  final Color trackColor;
  final double size;
  final double strokeWidth;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: clamped),
        duration: AtlasMotion.calm,
        curve: AtlasMotion.easeOut,
        builder: (context, value, _) {
          return CustomPaint(
            painter: _RingPainter(
              progress: value,
              activeColor: activeColor,
              trackColor: trackColor,
              strokeWidth: strokeWidth,
            ),
            child: Center(child: child),
          );
        },
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color activeColor;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    if (progress > 0.001) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..color = activeColor
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = strokeWidth,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.trackColor != trackColor;
}

/// Compact rounded semantic badge pill used across headers, cards, and Surah catalog.
class AtlasPillBadge extends StatelessWidget {
  const AtlasPillBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.borderColor,
    this.icon,
    this.fontSize = 10.5,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;
  final Color? borderColor;
  final IconData? icon;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AtlasRadii.pillBorder,
        border: borderColor == null ? null : Border.all(color: borderColor!, width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 2.5, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: textColor,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
