import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';

/// Unified Arabic UI (`IBMPlexSansArabic`) & Quranic (`KFGQPCHafs` / `KFGQPCWarsh`)
/// typographic scales. Optical line-heights (1.85–2.05) prevent tashkeel, mad, and
/// waqf marks from clipping vertically across Android/iOS renderers.
abstract final class AtlasTypography {
  static const String uiFont = 'IBMPlexSansArabic';
  static const String hafsFont = 'KFGQPCHafs';
  static const String warshFont = 'KFGQPCWarsh';
  static const String qalunFont = 'KFGQPCQaloon';

  static String quranFontFamily({required bool isWarsh, QuranRiwaya? riwaya}) {
    if (riwaya != null) return riwaya.fontFamily;
    return isWarsh ? warshFont : hafsFont;
  }

  static TextStyle displayTitle(Color color) => TextStyle(
        fontFamily: uiFont,
        fontSize: 26,
        fontWeight: FontWeight.w800,
        height: 1.3,
        color: color,
      );

  static TextStyle screenTitle(Color color) => TextStyle(
        fontFamily: uiFont,
        fontSize: 22,
        fontWeight: FontWeight.w800,
        height: 1.35,
        color: color,
      );

  static TextStyle sectionHeading(Color color) => TextStyle(
        fontFamily: uiFont,
        fontSize: 13.5,
        fontWeight: FontWeight.w800,
        height: 1.4,
        color: color,
      );

  static TextStyle cardTitle(Color color) => TextStyle(
        fontFamily: uiFont,
        fontSize: 15.5,
        fontWeight: FontWeight.w700,
        height: 1.4,
        color: color,
      );

  static TextStyle body(Color color, {double size = 13.5, FontWeight weight = FontWeight.w500}) =>
      TextStyle(
        fontFamily: uiFont,
        fontSize: size,
        fontWeight: weight,
        height: 1.55,
        color: color,
      );

  static TextStyle caption(Color color, {FontWeight weight = FontWeight.w600}) => TextStyle(
        fontFamily: uiFont,
        fontSize: 11.5,
        fontWeight: weight,
        height: 1.4,
        color: color,
      );

  static TextStyle quranVerse({
    required bool isWarsh,
    QuranRiwaya? riwaya,
    required Color color,
    double size = 21,
    double height = 1.92,
    FontWeight weight = FontWeight.w400,
  }) =>
      TextStyle(
        fontFamily: quranFontFamily(isWarsh: isWarsh, riwaya: riwaya),
        fontSize: size,
        height: height,
        fontWeight: weight,
        color: color,
      );

  static TextStyle quranLinear({
    required bool isWarsh,
    QuranRiwaya? riwaya,
    required Color color,
    double size = 21,
  }) =>
      quranVerse(
        isWarsh: isWarsh,
        riwaya: riwaya,
        color: color,
        size: size,
        height: 2.02,
      );
}
