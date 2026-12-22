import 'package:flutter/material.dart';

import '../../domain/models/quran_models.dart';

class ThematicSwatch {
  const ThematicSwatch({
    required this.fill,
    required this.stroke,
    required this.text,
    required this.gradientEnd,
  });

  final Color fill;
  final Color stroke;
  final Color text;
  final Color gradientEnd;

  LinearGradient get softGradient => LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [fill, gradientEnd],
      );
}

/// AyahAtlas V2 Dual-Theme Palette: "Kairouan Vellum" (رقّ القيروان ونسيم الليل)
/// Historic North African / Andalusian manuscript aesthetic — warm vellum parchment,
/// roasted walnut iron-gall ink, antique brass accents, and candlelit cedar dark mode.
/// Zero generic green-wash and zero neon IDE blues.
class AtlasPalette {
  const AtlasPalette({
    required this.isDark,
    required this.bgCanvas,
    required this.bgSurface,
    required this.bgElevated,
    required this.borderSubtle,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.brandPrimary,
    required this.brandPrimaryText,
    required this.brandAccent,
    required this.playingGlow,
    required this.success,
    required this.warning,
    required this.error,
    required this.swatches,
  });

  final bool isDark;
  final Color bgCanvas;
  final Color bgSurface;
  final Color bgElevated;
  final Color borderSubtle;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color brandPrimary;
  final Color brandPrimaryText;
  final Color brandAccent;
  final Color playingGlow;
  final Color success;
  final Color warning;
  final Color error;
  final Map<ThematicColorKey, ThematicSwatch> swatches;

  ThematicSwatch swatch(ThematicColorKey key) => swatches[key]!;

  /// Warm Vellum (Light Theme — Kairouan Manuscript)
  static const light = AtlasPalette(
    isDark: false,
    bgCanvas: Color(0xFFF7F2E8),
    bgSurface: Color(0xFFFFFCF6),
    bgElevated: Color(0xFFEEE6D7),
    borderSubtle: Color(0xFFDDD1BC),
    borderStrong: Color(0xFFC7B79C),
    textPrimary: Color(0xFF231C16),
    textSecondary: Color(0xFF594C3F),
    textMuted: Color(0xFF7B6D5D),
    brandPrimary: Color(0xFF6B3E26),
    brandPrimaryText: Color(0xFFFFFCF6),
    brandAccent: Color(0xFFB58430),
    playingGlow: Color(0xFF8E5434),
    success: Color(0xFF4A6B53),
    warning: Color(0xFFAC711F),
    error: Color(0xFFA23E30),
    swatches: {
      // Weathered Slate Ink (Opening / narrative branches)
      ThematicColorKey.slateTeal: ThematicSwatch(
        fill: Color(0xFFF1EEE8),
        gradientEnd: Color(0xFFE6E0D6),
        stroke: Color(0xFF4A5B6B),
        text: Color(0xFF222D37),
      ),
      // Dusty Fig-Plum (Hereafter / majesty / unseen)
      ThematicColorKey.indigo: ThematicSwatch(
        fill: Color(0xFFF4EFF3),
        gradientEnd: Color(0xFFEAE1E9),
        stroke: Color(0xFF6C4A66),
        text: Color(0xFF392335),
      ),
      // Saffron Parchment Ochre (Creation signs / stories / reminders)
      ThematicColorKey.amberOchre: ThematicSwatch(
        fill: Color(0xFFFBF2E1),
        gradientEnd: Color(0xFFF3E4C6),
        stroke: Color(0xFFA97222),
        text: Color(0xFF563608),
      ),
      // Desaturated Sea Mineral (Mercy / covenant / worship)
      ThematicColorKey.emeraldEarth: ThematicSwatch(
        fill: Color(0xFFECF2F0),
        gradientEnd: Color(0xFFDEE9E6),
        stroke: Color(0xFF3D6B68),
        text: Color(0xFF1D3A38),
      ),
      // Muted Olive-Moss (Reserved strictly for Paradise / gardens)
      ThematicColorKey.sageGarden: ThematicSwatch(
        fill: Color(0xFFF0F3EA),
        gradientEnd: Color(0xFFE3E9D8),
        stroke: Color(0xFF556E44),
        text: Color(0xFF2B3B21),
      ),
      // Terracotta Rubric (Warning / contrast / accountability)
      ThematicColorKey.terracotta: ThematicSwatch(
        fill: Color(0xFFF8EDE8),
        gradientEnd: Color(0xFFF0DDD4),
        stroke: Color(0xFFA24D3A),
        text: Color(0xFF542217),
      ),
      // Burnished Antique Brass (Theme axis / Quran / conclusion)
      ThematicColorKey.deepGold: ThematicSwatch(
        fill: Color(0xFFFAF3E2),
        gradientEnd: Color(0xFFF0E4C5),
        stroke: Color(0xFF9E7124),
        text: Color(0xFF4F3609),
      ),
    },
  );

  /// Calm Obsidian (Dark Theme — neutral charcoal slate & muted antique gold, zero muddy brown)
  static const dark = AtlasPalette(
    isDark: true,
    bgCanvas: Color(0xFF0F1115),
    bgSurface: Color(0xFF171A21),
    bgElevated: Color(0xFF1F242D),
    borderSubtle: Color(0xFF2A303C),
    borderStrong: Color(0xFF3B4352),
    textPrimary: Color(0xFFEEF0F4),
    textSecondary: Color(0xFFB3BAC7),
    textMuted: Color(0xFF7D8696),
    brandPrimary: Color(0xFFD4AF6A),
    brandPrimaryText: Color(0xFF111318),
    brandAccent: Color(0xFFC9A55F),
    playingGlow: Color(0xFFE3C483),
    success: Color(0xFF7FBE99),
    warning: Color(0xFFE0B15E),
    error: Color(0xFFE07A6E),
    swatches: {
      ThematicColorKey.slateTeal: ThematicSwatch(
        fill: Color(0xFF1B1F27),
        gradientEnd: Color(0xFF222731),
        stroke: Color(0xFF8FA7BE),
        text: Color(0xFFE6EDF4),
      ),
      ThematicColorKey.indigo: ThematicSwatch(
        fill: Color(0xFF1E1C26),
        gradientEnd: Color(0xFF262331),
        stroke: Color(0xFFB6A0C9),
        text: Color(0xFFEEE8F5),
      ),
      ThematicColorKey.amberOchre: ThematicSwatch(
        fill: Color(0xFF1D2024),
        gradientEnd: Color(0xFF25282E),
        stroke: Color(0xFFD4B06A),
        text: Color(0xFFF3ECDD),
      ),
      ThematicColorKey.emeraldEarth: ThematicSwatch(
        fill: Color(0xFF172022),
        gradientEnd: Color(0xFF1E292C),
        stroke: Color(0xFF79B4AE),
        text: Color(0xFFE2F1EF),
      ),
      ThematicColorKey.sageGarden: ThematicSwatch(
        fill: Color(0xFF18201D),
        gradientEnd: Color(0xFF1F2A25),
        stroke: Color(0xFF8DB58B),
        text: Color(0xFFE5F0E4),
      ),
      ThematicColorKey.terracotta: ThematicSwatch(
        fill: Color(0xFF221B1D),
        gradientEnd: Color(0xFF2C2225),
        stroke: Color(0xFFD68576),
        text: Color(0xFFF7E4E0),
      ),
      ThematicColorKey.deepGold: ThematicSwatch(
        fill: Color(0xFF1E1E22),
        gradientEnd: Color(0xFF27262A),
        stroke: Color(0xFFD4AF6A),
        text: Color(0xFFF5ECD6),
      ),
    },
  );

  ThemeData toThemeData() => ThemeData(
        useMaterial3: true,
        fontFamily: 'IBMPlexSansArabic',
        brightness: isDark ? Brightness.dark : Brightness.light,
        scaffoldBackgroundColor: bgCanvas,
        colorScheme: ColorScheme.fromSeed(
          seedColor: brandPrimary,
          brightness: isDark ? Brightness.dark : Brightness.light,
          surface: bgSurface,
        ),
        dividerColor: borderSubtle,
      );
}
