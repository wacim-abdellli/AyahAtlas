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

  /// Midnight Slate (Dark Theme — deep sapphire-obsidian, distinct rich swatches & luminous antique gold)
  static const dark = AtlasPalette(
    isDark: true,
    bgCanvas: Color(0xFF0A0E14),
    bgSurface: Color(0xFF121824),
    bgElevated: Color(0xFF1A2232),
    borderSubtle: Color(0xFF283348),
    borderStrong: Color(0xFF3C4B68),
    textPrimary: Color(0xFFF3F5FA),
    textSecondary: Color(0xFFB7C2D6),
    textMuted: Color(0xFF8492AA),
    brandPrimary: Color(0xFFE0C07A),
    brandPrimaryText: Color(0xFF0E131D),
    brandAccent: Color(0xFFE4C684),
    playingGlow: Color(0xFFF0D493),
    success: Color(0xFF6ECBA0),
    warning: Color(0xFFECB865),
    error: Color(0xFFEB8073),
    swatches: {
      ThematicColorKey.slateTeal: ThematicSwatch(
        fill: Color(0xFF141D2A),
        gradientEnd: Color(0xFF1A2636),
        stroke: Color(0xFF7CAFD4),
        text: Color(0xFFE5F0FA),
      ),
      ThematicColorKey.indigo: ThematicSwatch(
        fill: Color(0xFF1B192B),
        gradientEnd: Color(0xFF242138),
        stroke: Color(0xFFB09CE0),
        text: Color(0xFFEEE8FC),
      ),
      ThematicColorKey.amberOchre: ThematicSwatch(
        fill: Color(0xFF1E1E24),
        gradientEnd: Color(0xFF282730),
        stroke: Color(0xFFE2BA6B),
        text: Color(0xFFF9EED7),
      ),
      ThematicColorKey.emeraldEarth: ThematicSwatch(
        fill: Color(0xFF112124),
        gradientEnd: Color(0xFF162C30),
        stroke: Color(0xFF5DC4B9),
        text: Color(0xFFDCF6F3),
      ),
      ThematicColorKey.sageGarden: ThematicSwatch(
        fill: Color(0xFF13221C),
        gradientEnd: Color(0xFF192D25),
        stroke: Color(0xFF7BC899),
        text: Color(0xFFE0F6E8),
      ),
      ThematicColorKey.terracotta: ThematicSwatch(
        fill: Color(0xFF24181E),
        gradientEnd: Color(0xFF311F27),
        stroke: Color(0xFFE28578),
        text: Color(0xFFFCE4E0),
      ),
      ThematicColorKey.deepGold: ThematicSwatch(
        fill: Color(0xFF1D1D24),
        gradientEnd: Color(0xFF272630),
        stroke: Color(0xFFE4C684),
        text: Color(0xFFFAF0DA),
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
