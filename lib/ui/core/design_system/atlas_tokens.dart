import 'package:flutter/material.dart';

/// Shared spacing scale for AyahAtlas (4dp rhythmic grid).
abstract final class AtlasSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
}

/// Shared corner-radius tokens.
abstract final class AtlasRadii {
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 22;
  static const double xl = 28;
  static const double pill = 999;

  static BorderRadius get smBorder => BorderRadius.circular(sm);
  static BorderRadius get mdBorder => BorderRadius.circular(md);
  static BorderRadius get lgBorder => BorderRadius.circular(lg);
  static BorderRadius get xlBorder => BorderRadius.circular(xl);
  static BorderRadius get pillBorder => BorderRadius.circular(pill);
}

/// Shared motion durations & curves (calm, dignified pacing — never frantic).
abstract final class AtlasMotion {
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration normal = Duration(milliseconds: 320);
  static const Duration calm = Duration(milliseconds: 480);

  static const Curve easeOut = Curves.easeOutCubic;
  static const Curve easeInOut = Curves.easeInOutCubic;
}

/// Subtle warm parchment elevation shadows for Light mode (flat luminous borders in Dark mode).
abstract final class AtlasShadows {
  static List<BoxShadow> soft(bool isDark, {Color? tint}) {
    if (isDark) return const [];
    final base = tint ?? const Color(0xFF4A3D23);
    return [
      BoxShadow(
        color: base.withValues(alpha: 0.06),
        blurRadius: 12,
        offset: const Offset(0, 4),
      ),
      BoxShadow(
        color: base.withValues(alpha: 0.03),
        blurRadius: 3,
        offset: const Offset(0, 1),
      ),
    ];
  }

  static List<BoxShadow> elevated(bool isDark, {Color? tint}) {
    if (isDark) return const [];
    final base = tint ?? const Color(0xFF1D3B63);
    return [
      BoxShadow(
        color: base.withValues(alpha: 0.12),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
    ];
  }
}
