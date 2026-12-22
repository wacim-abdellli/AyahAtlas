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

/// Subtle, dignified Islamic rounded arabesque arch-and-quatrefoil lattice background painter.
/// Uses smooth rounded scallops and concentric circles (zero pointed-star polygons).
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
      painter: _ArabesqueArchPainter(
        color: palette.brandAccent.withValues(alpha: opacity ?? (palette.isDark ? 0.14 : 0.12)),
      ),
      child: child,
    );
  }
}

class _ArabesqueArchPainter extends CustomPainter {
  _ArabesqueArchPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.05;

    final innerPaint = Paint()
      ..color = color.withValues(alpha: color.a * 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    const cell = 56.0;
    final cols = (size.width / cell).ceil() + 1;
    final rows = (size.height / cell).ceil() + 1;
    const r = 18.0;

    for (var gy = 0; gy < rows; gy++) {
      for (var gx = 0; gx < cols; gx++) {
        final cx = gx * cell + (gy.isOdd ? cell / 2 : 0);
        final cy = gy * cell;
        // Overlapping Moroccan/Andalusian rounded quatrefoil rosette (zero sharp star points)
        final path = Path();
        for (var i = 0; i <= 64; i++) {
          final theta = (i / 64) * 2 * math.pi;
          final rr = r * (0.86 + 0.14 * math.cos(4 * theta));
          final x = cx + math.cos(theta) * rr;
          final y = cy + math.sin(theta) * rr;
          if (i == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        path.close();
        canvas.drawPath(path, paint);
        canvas.drawCircle(Offset(cx, cy), r * 0.44, innerPaint);
        canvas.drawCircle(
          Offset(cx + cell / 2, cy + cell / 2),
          r * 0.22,
          innerPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ArabesqueArchPainter oldDelegate) => oldDelegate.color != color;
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
