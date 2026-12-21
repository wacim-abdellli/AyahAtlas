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

/// AyahAtlas Redesigned Dual-Theme Palette: "Royal Lapis & Burnished Brass"
/// (Ottoman / Andalusian Illuminated Manuscript aesthetic — replaces generic green!).
///
/// - Light ("Alabaster Manuscript"): airy warm alabaster paper, deep Royal Lapis primary (`#1D3B63`),
///   burnished antique brass accent (`#C28F2C`), luminous sapphire playing glow.
/// - Dark ("Obsidian Indigo"): calm OLED-friendly midnight indigo (`#0B0F17`), moonlight sapphire primary (`#7AA2F7`),
///   warm candlelight gold accent (`#E5B95C`), high WCAG AA legibility with zero harsh glare.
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

  /// Alabaster Manuscript (Light Theme)
  static const light = AtlasPalette(
    isDark: false,
    bgCanvas: Color(0xFFFBF8F3),
    bgSurface: Color(0xFFFFFFFF),
    bgElevated: Color(0xFFF3EEE5),
    borderSubtle: Color(0xFFE5DDD0),
    borderStrong: Color(0xFFCFC3AE),
    textPrimary: Color(0xFF151E2E),
    textSecondary: Color(0xFF475469),
    textMuted: Color(0xFF68758A),
    brandPrimary: Color(0xFF1D3B63),
    brandPrimaryText: Color(0xFFFFFFFF),
    brandAccent: Color(0xFFC28F2C),
    playingGlow: Color(0xFF2F6DB5),
    success: Color(0xFF2C7A7B),
    warning: Color(0xFFB87314),
    error: Color(0xFFB83B30),
    swatches: {
      // Lapis Slate (Primary opening / narrative branches)
      ThematicColorKey.slateTeal: ThematicSwatch(
        fill: Color(0xFFEDF2F8),
        gradientEnd: Color(0xFFDFE8F3),
        stroke: Color(0xFF2A5280),
        text: Color(0xFF142D4B),
      ),
      // Royal Plum-Indigo (Hereafter / majesty / unseen)
      ThematicColorKey.indigo: ThematicSwatch(
        fill: Color(0xFFF1EFF9),
        gradientEnd: Color(0xFFE5E1F4),
        stroke: Color(0xFF534696),
        text: Color(0xFF2A2156),
      ),
      // Warm Saffron-Ochre (Creation signs / stories / reminders)
      ThematicColorKey.amberOchre: ThematicSwatch(
        fill: Color(0xFFFDF5E6),
        gradientEnd: Color(0xFFF8E8CB),
        stroke: Color(0xFFB87A18),
        text: Color(0xFF5E3B05),
      ),
      // Calm Sea-Teal (Mercy / covenant / worship — replaces loud green!)
      ThematicColorKey.emeraldEarth: ThematicSwatch(
        fill: Color(0xFFEAF3F5),
        gradientEnd: Color(0xFFDCEBF0),
        stroke: Color(0xFF286C78),
        text: Color(0xFF123F47),
      ),
      // Muted Olive-Sage (Reserved semantically for Paradise / gardens)
      ThematicColorKey.sageGarden: ThematicSwatch(
        fill: Color(0xFFEEF5F0),
        gradientEnd: Color(0xFFE0EDE4),
        stroke: Color(0xFF3E7855),
        text: Color(0xFF1E422C),
      ),
      // Terracotta Clay (Warning / contrast accountability)
      ThematicColorKey.terracotta: ThematicSwatch(
        fill: Color(0xFFFCEEEB),
        gradientEnd: Color(0xFFF7E0DB),
        stroke: Color(0xFFB04936),
        text: Color(0xFF602015),
      ),
      // Burnished Manuscript Gold (Theme axis / Quran / conclusion)
      ThematicColorKey.deepGold: ThematicSwatch(
        fill: Color(0xFFFCF6E5),
        gradientEnd: Color(0xFFF5E8C7),
        stroke: Color(0xFFA0741D),
        text: Color(0xFF543A06),
      ),
    },
  );

  /// Obsidian Indigo (Dark Theme — calm, deep midnight sapphire, zero muddy green!)
  static const dark = AtlasPalette(
    isDark: true,
    bgCanvas: Color(0xFF0B0F17),
    bgSurface: Color(0xFF131A26),
    bgElevated: Color(0xFF1B2436),
    borderSubtle: Color(0xFF263248),
    borderStrong: Color(0xFF364766),
    textPrimary: Color(0xFFF4F1EA),
    textSecondary: Color(0xFFB2BDD0),
    textMuted: Color(0xFF7B889E),
    brandPrimary: Color(0xFF7AA2F7),
    brandPrimaryText: Color(0xFF09111F),
    brandAccent: Color(0xFFE5B95C),
    playingGlow: Color(0xFF8AB4F8),
    success: Color(0xFF4FD1C5),
    warning: Color(0xFFEAB354),
    error: Color(0xFFF08070),
    swatches: {
      ThematicColorKey.slateTeal: ThematicSwatch(
        fill: Color(0xFF142033),
        gradientEnd: Color(0xFF1A2942),
        stroke: Color(0xFF76A5E8),
        text: Color(0xFFDCE8FC),
      ),
      ThematicColorKey.indigo: ThematicSwatch(
        fill: Color(0xFF1C1933),
        gradientEnd: Color(0xFF252142),
        stroke: Color(0xFF9F92EC),
        text: Color(0xFFE8E4FD),
      ),
      ThematicColorKey.amberOchre: ThematicSwatch(
        fill: Color(0xFF291F11),
        gradientEnd: Color(0xFF352815),
        stroke: Color(0xFFE9B65B),
        text: Color(0xFFFDF0CE),
      ),
      ThematicColorKey.emeraldEarth: ThematicSwatch(
        fill: Color(0xFF12252A),
        gradientEnd: Color(0xFF183138),
        stroke: Color(0xFF5DC1CE),
        text: Color(0xFFD6F4F7),
      ),
      ThematicColorKey.sageGarden: ThematicSwatch(
        fill: Color(0xFF162621),
        gradientEnd: Color(0xFF1E322C),
        stroke: Color(0xFF78C299),
        text: Color(0xFFDDF5E8),
      ),
      ThematicColorKey.terracotta: ThematicSwatch(
        fill: Color(0xFF2C1918),
        gradientEnd: Color(0xFF3A201F),
        stroke: Color(0xFFEB8976),
        text: Color(0xFFFDE0DA),
      ),
      ThematicColorKey.deepGold: ThematicSwatch(
        fill: Color(0xFF262012),
        gradientEnd: Color(0xFF332B17),
        stroke: Color(0xFFDEB75B),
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
