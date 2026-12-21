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

/// AyahAtlas Dual-Theme Luxury-Calm Islamic Color System:
/// - Light ("Illuminated Parchment"): warm cream canvas, hairline gold-sand borders, deep emerald & antique brass.
/// - Dark ("Night Qiyam Ink"): deep slate-teal midnight, soft jade primary, warm gold accent.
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

  /// Illuminated Parchment (Light Theme)
  static const light = AtlasPalette(
    isDark: false,
    bgCanvas: Color(0xFFFAF6EE),
    bgSurface: Color(0xFFFFFFFF),
    bgElevated: Color(0xFFF3ECE0),
    borderSubtle: Color(0xFFE7DEC9),
    borderStrong: Color(0xFFD4C5A3),
    textPrimary: Color(0xFF17231F),
    textSecondary: Color(0xFF475752),
    textMuted: Color(0xFF667570),
    brandPrimary: Color(0xFF155745),
    brandPrimaryText: Color(0xFFFFFFFF),
    brandAccent: Color(0xFFC49234),
    playingGlow: Color(0xFF28A47E),
    success: Color(0xFF267347),
    warning: Color(0xFFB67617),
    error: Color(0xFFB03A2E),
    swatches: {
      ThematicColorKey.slateTeal: ThematicSwatch(
        fill: Color(0xFFEAF3F5),
        gradientEnd: Color(0xFFDCEBF0),
        stroke: Color(0xFF2A6B7B),
        text: Color(0xFF143F4A),
      ),
      ThematicColorKey.indigo: ThematicSwatch(
        fill: Color(0xFFEEF0F9),
        gradientEnd: Color(0xFFE2E6F5),
        stroke: Color(0xFF455792),
        text: Color(0xFF222E56),
      ),
      ThematicColorKey.amberOchre: ThematicSwatch(
        fill: Color(0xFFFDF5E5),
        gradientEnd: Color(0xFFF7E9CB),
        stroke: Color(0xFFB47819),
        text: Color(0xFF5F3B06),
      ),
      ThematicColorKey.emeraldEarth: ThematicSwatch(
        fill: Color(0xFFE8F4EE),
        gradientEnd: Color(0xFFD9ECE3),
        stroke: Color(0xFF226D52),
        text: Color(0xFF123F2F),
      ),
      ThematicColorKey.sageGarden: ThematicSwatch(
        fill: Color(0xFFE8F5E9),
        gradientEnd: Color(0xFFD8ECD9),
        stroke: Color(0xFF357642),
        text: Color(0xFF1A4221),
      ),
      ThematicColorKey.terracotta: ThematicSwatch(
        fill: Color(0xFFFCECE8),
        gradientEnd: Color(0xFFF6DFD9),
        stroke: Color(0xFFA94735),
        text: Color(0xFF5E2015),
      ),
      ThematicColorKey.deepGold: ThematicSwatch(
        fill: Color(0xFFFCF6E4),
        gradientEnd: Color(0xFFF5E9C9),
        stroke: Color(0xFF9E741E),
        text: Color(0xFF523A07),
      ),
    },
  );

  /// Night Qiyam Ink (Dark Theme)
  static const dark = AtlasPalette(
    isDark: true,
    bgCanvas: Color(0xFF0C1317),
    bgSurface: Color(0xFF141F26),
    bgElevated: Color(0xFF1B2932),
    borderSubtle: Color(0xFF263844),
    borderStrong: Color(0xFF354D5C),
    textPrimary: Color(0xFFF2EDE4),
    textSecondary: Color(0xFFACB9B5),
    textMuted: Color(0xFF7D8F8B),
    brandPrimary: Color(0xFF4EB596),
    brandPrimaryText: Color(0xFF071511),
    brandAccent: Color(0xFFE0B45C),
    playingGlow: Color(0xFF5ED4B1),
    success: Color(0xFF5DC488),
    warning: Color(0xFFE8B04A),
    error: Color(0xFFE47B68),
    swatches: {
      ThematicColorKey.slateTeal: ThematicSwatch(
        fill: Color(0xFF12272D),
        gradientEnd: Color(0xFF17323A),
        stroke: Color(0xFF63B4C7),
        text: Color(0xFFD9F1F6),
      ),
      ThematicColorKey.indigo: ThematicSwatch(
        fill: Color(0xFF1A2036),
        gradientEnd: Color(0xFF212944),
        stroke: Color(0xFF8A9CD8),
        text: Color(0xFFE2E8FC),
      ),
      ThematicColorKey.amberOchre: ThematicSwatch(
        fill: Color(0xFF2B2111),
        gradientEnd: Color(0xFF362915),
        stroke: Color(0xFFE6B45A),
        text: Color(0xFFFDF0CE),
      ),
      ThematicColorKey.emeraldEarth: ThematicSwatch(
        fill: Color(0xFF122821),
        gradientEnd: Color(0xFF17332A),
        stroke: Color(0xFF60BF9D),
        text: Color(0xFFD9F3E9),
      ),
      ThematicColorKey.sageGarden: ThematicSwatch(
        fill: Color(0xFF142A1B),
        gradientEnd: Color(0xFF1A3522),
        stroke: Color(0xFF72C382),
        text: Color(0xFFDCF5E0),
      ),
      ThematicColorKey.terracotta: ThematicSwatch(
        fill: Color(0xFF2E1A16),
        gradientEnd: Color(0xFF3B211C),
        stroke: Color(0xFFE3836E),
        text: Color(0xFFFCDED7),
      ),
      ThematicColorKey.deepGold: ThematicSwatch(
        fill: Color(0xFF292110),
        gradientEnd: Color(0xFF352B15),
        stroke: Color(0xFFD9B25B),
        text: Color(0xFFFAF0CE),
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
      );
}
