import 'package:flutter/material.dart';

import '../../domain/models/quran_models.dart';

class ThematicSwatch {
  const ThematicSwatch({
    required this.fill,
    required this.stroke,
    required this.text,
  });

  final Color fill;
  final Color stroke;
  final Color text;
}

class AtlasPalette {
  const AtlasPalette({
    required this.isDark,
    required this.bgCanvas,
    required this.bgSurface,
    required this.bgElevated,
    required this.borderSubtle,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.brandPrimary,
    required this.brandPrimaryText,
    required this.brandAccent,
    required this.swatches,
  });

  final bool isDark;
  final Color bgCanvas;
  final Color bgSurface;
  final Color bgElevated;
  final Color borderSubtle;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color brandPrimary;
  final Color brandPrimaryText;
  final Color brandAccent;
  final Map<ThematicColorKey, ThematicSwatch> swatches;

  ThematicSwatch swatch(ThematicColorKey key) => swatches[key]!;

  static const light = AtlasPalette(
    isDark: false,
    bgCanvas: Color(0xFFF9F6F0),
    bgSurface: Color(0xFFFFFFFF),
    bgElevated: Color(0xFFF2ECE1),
    borderSubtle: Color(0xFFE4DDD0),
    textPrimary: Color(0xFF1A2421),
    textSecondary: Color(0xFF4E5B56),
    textMuted: Color(0xFF6E7A75),
    brandPrimary: Color(0xFF1B5E4B),
    brandPrimaryText: Color(0xFFFFFFFF),
    brandAccent: Color(0xFFB88A3B),
    swatches: {
      ThematicColorKey.slateTeal: ThematicSwatch(
        fill: Color(0xFFEAF3F5),
        stroke: Color(0xFF2C6E7E),
        text: Color(0xFF16424D),
      ),
      ThematicColorKey.indigo: ThematicSwatch(
        fill: Color(0xFFEEF0F8),
        stroke: Color(0xFF475890),
        text: Color(0xFF253058),
      ),
      ThematicColorKey.amberOchre: ThematicSwatch(
        fill: Color(0xFFFDF5E6),
        stroke: Color(0xFFB67B1E),
        text: Color(0xFF66410A),
      ),
      ThematicColorKey.emeraldEarth: ThematicSwatch(
        fill: Color(0xFFEAF4EF),
        stroke: Color(0xFF2D7358),
        text: Color(0xFF164231),
      ),
      ThematicColorKey.sageGarden: ThematicSwatch(
        fill: Color(0xFFE8F5E9),
        stroke: Color(0xFF3B7A47),
        text: Color(0xFF1D4424),
      ),
      ThematicColorKey.terracotta: ThematicSwatch(
        fill: Color(0xFFFBECE8),
        stroke: Color(0xFFA84A38),
        text: Color(0xFF622418),
      ),
      ThematicColorKey.deepGold: ThematicSwatch(
        fill: Color(0xFFFBF5E4),
        stroke: Color(0xFF9A7421),
        text: Color(0xFF553D0A),
      ),
    },
  );

  static const dark = AtlasPalette(
    isDark: true,
    bgCanvas: Color(0xFF0F1419),
    bgSurface: Color(0xFF161E26),
    bgElevated: Color(0xFF1E2832),
    borderSubtle: Color(0xFF2A3642),
    textPrimary: Color(0xFFF0ECE3),
    textSecondary: Color(0xFFA9B4B0),
    textMuted: Color(0xFF7E8B86),
    brandPrimary: Color(0xFF4CA98C),
    brandPrimaryText: Color(0xFF0B1613),
    brandAccent: Color(0xFFD9AE5F),
    swatches: {
      ThematicColorKey.slateTeal: ThematicSwatch(
        fill: Color(0xFF14272C),
        stroke: Color(0xFF5CA9BC),
        text: Color(0xFFD6EEF4),
      ),
      ThematicColorKey.indigo: ThematicSwatch(
        fill: Color(0xFF1B2034),
        stroke: Color(0xFF8394CF),
        text: Color(0xFFDFE5FA),
      ),
      ThematicColorKey.amberOchre: ThematicSwatch(
        fill: Color(0xFF2C2212),
        stroke: Color(0xFFDFAC52),
        text: Color(0xFFFBEBC9),
      ),
      ThematicColorKey.emeraldEarth: ThematicSwatch(
        fill: Color(0xFF142820),
        stroke: Color(0xFF60B491),
        text: Color(0xFFD7F0E5),
      ),
      ThematicColorKey.sageGarden: ThematicSwatch(
        fill: Color(0xFF15291A),
        stroke: Color(0xFF6DB87B),
        text: Color(0xFFDAF2DE),
      ),
      ThematicColorKey.terracotta: ThematicSwatch(
        fill: Color(0xFF2E1A16),
        stroke: Color(0xFFDC7A66),
        text: Color(0xFFFADAD3),
      ),
      ThematicColorKey.deepGold: ThematicSwatch(
        fill: Color(0xFF292211),
        stroke: Color(0xFFCEAA52),
        text: Color(0xFFF7EBC8),
      ),
    },
  );
}
