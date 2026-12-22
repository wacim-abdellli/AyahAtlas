import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart' show AyahIconStyle;
import 'quran_motif_naqsh_map.dart';

export '../../../domain/models/quran_models.dart' show AyahIconStyle;

part 'quran_motif_brass_ext.dart';
part 'quran_motif_brass_painter.dart';
part 'quran_motif_painters_ext.dart';
part 'quran_motif_storybook_painter.dart';

/// App-wide active icon style (updated by [AppViewModel.setIconStyle] so every
/// motif respects the user's choice immediately without boilerplate prop drilling).
class AtlasIconStyle {
  AtlasIconStyle._();
  static AyahIconStyle current = AyahIconStyle.brassLine;
}

/// 60 dignified, symbolic Quranic memory-anchor motifs covering Juz 'Amma and the full Quran.
/// Strict Islamic visual integrity: zero depictions of Allah, prophets, or human faces.
/// The first 25 enum identifiers match existing `surah_trees.json` packs verbatim.
enum AyahCueKind {
  // Original 25
  question,
  emphasisCheck,
  earthPath,
  mountains,
  pairs,
  sleepRest,
  nightMoon,
  dayDawn,
  heavensLayers,
  sunLamp,
  rainCloud,
  grainSprout,
  gardenTree,
  trumpetHour,
  skyGates,
  mirageWaves,
  warningFlame,
  scalesJustice,
  cupPure,
  ranksMajesty,
  angelStream,
  heartPulse,
  staffSign,
  clockHour,
  waterPasture,
  // 35 new motifs (Milestone 4 — total 60)
  starNight,
  dawnLight,
  seaWaves,
  shipArk,
  oliveFig,
  palmDate,
  penScroll,
  bookKitab,
  mosqueDome,
  kaabaHouse,
  shieldRefuge,
  handsCharity,
  lanternLight,
  pathStraight,
  seedGrowth,
  stormWind,
  honeyBee,
  spiderWeb,
  mountainCave,
  crescentMonth,
  prayerMat,
  waterSpring,
  rockSplit,
  crownKingdom,
  keyOpening,
  compassQibla,
  birdFlock,
  stonePebble,
  camelDesert,
  eclipseShadow,
  echoVoice,
  ropeHold,
  crownHonor,
  hourglassTime,
  gateParadise,
  // 12 new V3 semantic motifs (total 72 — zero living-face depictions)
  nidaCallBanner,
  duaHands,
  familyHome,
  contractScroll,
  covenantSeal,
  oliveBranch,
  lighthouseGuide,
  thunderSign,
  dawnStar,
  mercyDrop,
  truthMirror,
  communityCircle,
  // 12 new V5 Islamic-dignified inanimate motifs (total 84 — zero living eyes/faces)
  lockedSeal,
  warningStop,
  ironForge,
  coinWealth,
  pearlTreasure,
  fruitHarvest,
  floodWave,
  fortressWall,
  tableBounty,
  desertTents,
  openDoorMercy,
  shadowDark,
  // 16 new V6 narrative & Quranic-story motifs (total 100 — zero faces/eyes/living depictions)
  deepWell,
  dreamStars,
  shirtGarment,
  prisonGate,
  throneCouch,
  dustScatter,
  riverStream,
  soundWaveBlock,
  blindVeil,
  brokenIdol,
  fireAsh,
  measureScale,
  giftChest,
  ladderAscend,
  sunMoonOrbit,
  scrollOpen,
}

enum MotifCategory {
  skyWater,
  sunLight,
  garden,
  earthMountain,
  nightCelestial,
  justiceBook,
  warningFire,
  mercyRefuge,
}

class MotifPalette {
  const MotifPalette({
    required this.primary,
    required this.accent,
    required this.halo,
    required this.border,
  });

  final Color primary;
  final Color accent;
  final Color halo;
  final Color border;

  static MotifPalette forCategory(MotifCategory category, {required bool isDark}) {
    final (lightP, lightA, darkP, darkA) = switch (category) {
      MotifCategory.skyWater => (
          const Color(0xFF2B6CB0),
          const Color(0xFF93C5FD),
          const Color(0xFF60A5FA),
          const Color(0xFFBFDBFE),
        ),
      MotifCategory.sunLight => (
          const Color(0xFFD97706),
          const Color(0xFFFCD34D),
          const Color(0xFFF59E0B),
          const Color(0xFFFDE68A),
        ),
      MotifCategory.garden => (
          const Color(0xFF2F855A),
          const Color(0xFF86EFAC),
          const Color(0xFF4ADE80),
          const Color(0xFFBBF7D0),
        ),
      MotifCategory.earthMountain => (
          const Color(0xFF8B5E3C),
          const Color(0xFFD6B892),
          const Color(0xFFC89B72),
          const Color(0xFFEBD7BE),
        ),
      MotifCategory.nightCelestial => (
          const Color(0xFF4338CA),
          const Color(0xFFC7D2FE),
          const Color(0xFF818CF8),
          const Color(0xFFE0E7FF),
        ),
      MotifCategory.justiceBook => (
          const Color(0xFFB88A3B),
          const Color(0xFFFDE68A),
          const Color(0xFFE0B45C),
          const Color(0xFFFEF3C7),
        ),
      MotifCategory.warningFire => (
          const Color(0xFFC2410C),
          const Color(0xFFFCA5A5),
          const Color(0xFFFB923C),
          const Color(0xFFFECACA),
        ),
      MotifCategory.mercyRefuge => (
          const Color(0xFF0D9488),
          const Color(0xFF99F6E4),
          const Color(0xFF2DD4BF),
          const Color(0xFFCCFBF1),
        ),
    };

    final p = isDark ? darkP : lightP;
    final a = isDark ? darkA : lightA;
    return MotifPalette(
      primary: p,
      accent: a,
      halo: isDark ? p.withValues(alpha: 0.16) : a.withValues(alpha: 0.28),
      border: p.withValues(alpha: isDark ? 0.50 : 0.44),
    );
  }
}

MotifCategory motifCategoryFor(AyahCueKind kind) => switch (kind) {
      AyahCueKind.rainCloud ||
      AyahCueKind.waterPasture ||
      AyahCueKind.waterSpring ||
      AyahCueKind.seaWaves ||
      AyahCueKind.shipArk ||
      AyahCueKind.mirageWaves ||
      AyahCueKind.stormWind ||
      AyahCueKind.floodWave ||
      AyahCueKind.riverStream ||
      AyahCueKind.deepWell ||
      AyahCueKind.pearlTreasure ||
      AyahCueKind.cupPure =>
        MotifCategory.skyWater,
      AyahCueKind.sunLamp ||
      AyahCueKind.dayDawn ||
      AyahCueKind.dawnLight ||
      AyahCueKind.lanternLight ||
      AyahCueKind.honeyBee ||
      AyahCueKind.lighthouseGuide ||
      AyahCueKind.dawnStar ||
      AyahCueKind.echoVoice =>
        MotifCategory.sunLight,
      AyahCueKind.grainSprout ||
      AyahCueKind.gardenTree ||
      AyahCueKind.oliveFig ||
      AyahCueKind.palmDate ||
      AyahCueKind.seedGrowth ||
      AyahCueKind.gateParadise ||
      AyahCueKind.throneCouch ||
      AyahCueKind.oliveBranch ||
      AyahCueKind.fruitHarvest ||
      AyahCueKind.tableBounty ||
      AyahCueKind.giftChest ||
      AyahCueKind.emphasisCheck =>
        MotifCategory.garden,
      AyahCueKind.mountains ||
      AyahCueKind.earthPath ||
      AyahCueKind.pathStraight ||
      AyahCueKind.mountainCave ||
      AyahCueKind.rockSplit ||
      AyahCueKind.stonePebble ||
      AyahCueKind.camelDesert ||
      AyahCueKind.desertTents ||
      AyahCueKind.fortressWall ||
      AyahCueKind.ironForge ||
      AyahCueKind.brokenIdol ||
      AyahCueKind.dustScatter ||
      AyahCueKind.spiderWeb =>
        MotifCategory.earthMountain,
      AyahCueKind.nightMoon ||
      AyahCueKind.sleepRest ||
      AyahCueKind.starNight ||
      AyahCueKind.dreamStars ||
      AyahCueKind.sunMoonOrbit ||
      AyahCueKind.crescentMonth ||
      AyahCueKind.heavensLayers ||
      AyahCueKind.skyGates ||
      AyahCueKind.eclipseShadow ||
      AyahCueKind.shadowDark ||
      AyahCueKind.blindVeil ||
      AyahCueKind.ladderAscend ||
      AyahCueKind.birdFlock =>
        MotifCategory.nightCelestial,
      AyahCueKind.scalesJustice ||
      AyahCueKind.measureScale ||
      AyahCueKind.penScroll ||
      AyahCueKind.bookKitab ||
      AyahCueKind.scrollOpen ||
      AyahCueKind.clockHour ||
      AyahCueKind.hourglassTime ||
      AyahCueKind.crownKingdom ||
      AyahCueKind.crownHonor ||
      AyahCueKind.coinWealth ||
      AyahCueKind.keyOpening ||
      AyahCueKind.compassQibla ||
      AyahCueKind.ranksMajesty ||
      AyahCueKind.staffSign ||
      AyahCueKind.nidaCallBanner ||
      AyahCueKind.contractScroll ||
      AyahCueKind.covenantSeal ||
      AyahCueKind.truthMirror ||
      AyahCueKind.question =>
        MotifCategory.justiceBook,
      AyahCueKind.warningFlame ||
      AyahCueKind.fireAsh ||
      AyahCueKind.warningStop ||
      AyahCueKind.lockedSeal ||
      AyahCueKind.prisonGate ||
      AyahCueKind.soundWaveBlock ||
      AyahCueKind.thunderSign ||
      AyahCueKind.trumpetHour =>
        MotifCategory.warningFire,
      AyahCueKind.pairs ||
      AyahCueKind.angelStream ||
      AyahCueKind.heartPulse ||
      AyahCueKind.mosqueDome ||
      AyahCueKind.kaabaHouse ||
      AyahCueKind.shieldRefuge ||
      AyahCueKind.handsCharity ||
      AyahCueKind.shirtGarment ||
      AyahCueKind.prayerMat ||
      AyahCueKind.duaHands ||
      AyahCueKind.mercyDrop ||
      AyahCueKind.openDoorMercy ||
      AyahCueKind.communityCircle ||
      AyahCueKind.familyHome ||
      AyahCueKind.ropeHold =>
        MotifCategory.mercyRefuge,
    };

/// 67 strictly vetted, MIT-licensed inanimate Microsoft Fluent UI Emoji 3D
/// illustrations bundled offline inside `assets/motifs/<name>.webp`.
/// Every sprite was visually inspected on a contact sheet: zero depictions of
/// Allah, prophets, angels, human faces/figures, animal eyes, cacti, Greek
/// temples, Western cities, or boxed weather emojis.
const Set<String> kFluentSpriteMotifs = {
  'birdFlock',
  'bookKitab',
  'brokenIdol',
  'clockHour',
  'coinWealth',
  'communityCircle',
  'compassQibla',
  'contractScroll',
  'crownHonor',
  'crownKingdom',
  'dawnStar',
  'deepWell',
  'desertTents',
  'dustScatter',
  'eclipseShadow',
  'emphasisCheck',
  'familyHome',
  'fireAsh',
  'fortressWall',
  'fruitHarvest',
  'gardenTree',
  'giftChest',
  'grainSprout',
  'honeyBee',
  'hourglassTime',
  'ironForge',
  'kaabaHouse',
  'keyOpening',
  'ladderAscend',
  'lighthouseGuide',
  'lockedSeal',
  'measureScale',
  'mercyDrop',
  'mosqueDome',
  'mountainCave',
  'mountains',
  'nightMoon',
  'oliveBranch',
  'openDoorMercy',
  'palmDate',
  'pathStraight',
  'pearlTreasure',
  'penScroll',
  'prisonGate',
  'question',
  'rainCloud',
  'rockSplit',
  'ropeHold',
  'scalesJustice',
  'scrollOpen',
  'seaWaves',
  'seedGrowth',
  'shieldRefuge',
  'shipArk',
  'sleepRest',
  'soundWaveBlock',
  'spiderWeb',
  'starNight',
  'stonePebble',
  'stormWind',
  'sunLamp',
  'sunMoonOrbit',
  'tableBounty',
  'thunderSign',
  'warningFlame',
  'warningStop',
  'waterPasture',
};

/// Multi-color layered vector medallion, delicate brass line-art manuscript seal,
/// or frameless 3D storybook illustration for every Quranic motif.
/// Pass [monochromeOverride] (e.g., `Colors.white`) when rendered on saturated branch headers.
class QuranMotifIcon extends StatelessWidget {
  const QuranMotifIcon({
    super.key,
    required this.kind,
    this.size = 34,
    this.caption,
    this.isDark,
    this.monochromeOverride,
    this.backgroundColor,
    this.stickerMode = false,
    this.style,
  });

  final AyahCueKind kind;
  final double size;
  final String? caption;
  final bool? isDark;
  final Color? monochromeOverride;
  final Color? backgroundColor;

  /// When true, renders a frameless floating illustration (for `fluent3d`) or
  /// the refined manuscript medallion (for `brassLine` / `storybookColor`).
  final bool stickerMode;

  /// Explicit style override (used in live style previews). Defaults to [AtlasIconStyle.current].
  final AyahIconStyle? style;

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = style ?? AtlasIconStyle.current;
    if (effectiveStyle == AyahIconStyle.off && monochromeOverride == null && stickerMode) {
      return const SizedBox.shrink();
    }
    final dark = isDark ?? Theme.of(context).brightness == Brightness.dark;
    final category = motifCategoryFor(kind);
    final bg = backgroundColor ?? (dark ? const Color(0xFF131A26) : Colors.white);

    // Style 1: Rich double-ringed antique-brass manuscript seal (warm tinted parchment wash + crisp ink)
    if (monochromeOverride == null && effectiveStyle == AyahIconStyle.brassLine) {
      final catPalette = MotifPalette.forCategory(category, isDark: dark);
      final brassInk = dark
          ? Color.lerp(const Color(0xFFE5C98E), catPalette.accent, 0.26)!
          : Color.lerp(const Color(0xFF70532A), catPalette.primary, 0.34)!;
      final brassBorder = dark
          ? Color.lerp(const Color(0xFF555E6F), catPalette.primary, 0.35)!
          : Color.lerp(const Color(0xFFC2A36F), catPalette.primary, 0.28)!;
      final medallionBg = dark
          ? Color.alphaBlend(catPalette.primary.withValues(alpha: 0.14), const Color(0xFF1A1E26))
          : Color.alphaBlend(catPalette.halo.withValues(alpha: 0.56), const Color(0xFFFFFCF4));
      final brassPalette = MotifPalette(
        primary: brassInk,
        accent: brassInk.withValues(alpha: dark ? 0.58 : 0.45),
        halo: medallionBg,
        border: brassBorder,
      );
      final lucide = naqshLucideIconFor(kind);
      final badge = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(-0.25, -0.30),
            radius: 0.92,
            colors: [
              dark
                  ? Color.alphaBlend(Colors.white.withValues(alpha: 0.06), medallionBg)
                  : Colors.white.withValues(alpha: 0.92),
              medallionBg,
            ],
          ),
          shape: BoxShape.circle,
          border: Border.all(color: brassBorder, width: size >= 40 ? 1.35 : 1.15),
          boxShadow: dark
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.32),
                    blurRadius: 5,
                    offset: const Offset(0, 1.5),
                  ),
                ]
              : [
                  BoxShadow(
                    color: brassInk.withValues(alpha: 0.16),
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Container(
          margin: const EdgeInsets.all(2.2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: brassBorder.withValues(alpha: dark ? 0.35 : 0.42),
              width: 0.65,
            ),
          ),
          padding: EdgeInsets.all(lucide != null ? 0 : size * 0.11),
          child: lucide != null
              ? Center(child: Icon(lucide, size: size * 0.50, color: brassInk))
              : CustomPaint(
                  painter: _QuranMotifPainter(
                    kind: kind,
                    palette: brassPalette,
                    isDark: dark,
                    brassLineMode: true,
                  ),
                ),
        ),
      );
      if (caption == null || caption!.isEmpty) return badge;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          badge,
          const SizedBox(height: 2),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: size + 24),
            child: Text(
              caption!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: brassInk, height: 1.15),
            ),
          ),
        ],
      );
    }

    final mp = monochromeOverride != null
        ? MotifPalette(
            primary: monochromeOverride!,
            accent: monochromeOverride!.withValues(alpha: 0.55),
            halo: backgroundColor ?? monochromeOverride!.withValues(alpha: 0.16),
            border: monochromeOverride!.withValues(alpha: 0.35),
          )
        : MotifPalette.forCategory(category, isDark: dark);

    // Style 2: Vibrant Microsoft Fluent 3D sprites (only when fluent3d selected)
    final useFluentSprite = stickerMode &&
        monochromeOverride == null &&
        effectiveStyle == AyahIconStyle.fluent3d &&
        kFluentSpriteMotifs.contains(kind.name);

    // Style 3: Unified custom shaded vector medallion (`storybookColor`) — zero external emojis!
    final useStorybookBadge =
        monochromeOverride == null && effectiveStyle == AyahIconStyle.storybookColor;

    final badge = useStorybookBadge
        ? Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  dark ? const Color(0xFF1F1B17) : const Color(0xFFFFFDF8),
                  Color.alphaBlend(mp.halo.withValues(alpha: dark ? 0.5 : 0.72), dark ? const Color(0xFF191512) : Colors.white),
                ],
              ),
              shape: BoxShape.circle,
              border: Border.all(color: mp.border, width: 1.25),
              boxShadow: dark
                  ? null
                  : [
                      BoxShadow(
                        color: mp.primary.withValues(alpha: 0.16),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            padding: EdgeInsets.all(size * 0.16),
            child: CustomPaint(
              painter: _QuranMotifPainter(
                kind: kind,
                palette: mp,
                stickerMode: true,
                isDark: dark,
              ),
            ),
          )
        : stickerMode && monochromeOverride == null
            ? Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      mp.halo.withValues(alpha: dark ? 0.34 : 0.42),
                      mp.halo.withValues(alpha: 0.0),
                    ],
                  ),
                ),
                padding: EdgeInsets.all(useFluentSprite ? size * 0.02 : size * 0.04),
                child: useFluentSprite
                    ? Image.asset(
                        'assets/motifs/${kind.name}.webp',
                        width: size,
                        height: size,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                        errorBuilder: (_, _, _) => CustomPaint(
                          painter: _QuranMotifPainter(
                            kind: kind,
                            palette: mp,
                            stickerMode: true,
                            isDark: dark,
                          ),
                        ),
                      )
                    : CustomPaint(
                        painter: _QuranMotifPainter(
                          kind: kind,
                          palette: mp,
                          stickerMode: true,
                          isDark: dark,
                        ),
                      ),
              )
            : Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  gradient: monochromeOverride != null
                      ? null
                      : LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: [
                            bg,
                            Color.alphaBlend(mp.halo, bg),
                          ],
                        ),
                  color: monochromeOverride != null ? mp.halo : null,
                  shape: BoxShape.circle,
                  border: Border.all(color: mp.border, width: 1.3),
                  boxShadow: dark || monochromeOverride != null
                      ? null
                      : [
                          BoxShadow(
                            color: mp.primary.withValues(alpha: 0.18),
                        blurRadius: 7,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            padding: EdgeInsets.all(size * 0.18),
            child: CustomPaint(
              painter: _QuranMotifPainter(kind: kind, palette: mp, isDark: dark),
            ),
          );

    if (caption == null || caption!.isEmpty) return badge;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        badge,
        const SizedBox(height: 2),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: size + 24),
          child: Text(
            caption!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: mp.primary,
              height: 1.15,
            ),
          ),
        ),
      ],
    );
  }
}

class _QuranMotifPainter extends CustomPainter {
  _QuranMotifPainter({
    required this.kind,
    required this.palette,
    this.stickerMode = false,
    this.isDark = false,
    this.brassLineMode = false,
  });

  final AyahCueKind kind;
  final MotifPalette palette;
  final bool stickerMode;
  final bool isDark;
  final bool brassLineMode;

  Paint _stroke([double w = 1.55, Color? c]) => Paint()
    ..color = c ?? palette.primary
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint _fill([Color? c, double alpha = 1.0]) => Paint()
    ..color = (c ?? palette.primary).withValues(alpha: alpha)
    ..style = PaintingStyle.fill;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final p = palette.primary;
    final a = palette.accent;

    if (brassLineMode && _paintBrassLineGlyph(canvas, size, kind, p)) {
      return;
    }

    if (stickerMode && _paintStorybookScene(canvas, size, kind, palette, isDark)) {
      return;
    }

    switch (kind) {
      case AyahCueKind.question:
        final path = Path()
          ..moveTo(w * 0.30, h * 0.32)
          ..cubicTo(w * 0.30, h * 0.08, w * 0.72, h * 0.08, w * 0.70, h * 0.34)
          ..cubicTo(w * 0.68, h * 0.50, w * 0.50, h * 0.48, w * 0.50, h * 0.64);
        canvas.drawPath(path, _stroke(1.9));
        canvas.drawCircle(Offset(cx, h * 0.84), w * 0.09, _fill(a));
        canvas.drawCircle(Offset(cx, h * 0.84), w * 0.09, _stroke(1.1));

      case AyahCueKind.emphasisCheck:
        canvas.drawCircle(Offset(cx, cy), w * 0.42, _fill(a, 0.38));
        final path = Path()
          ..moveTo(w * 0.20, h * 0.54)
          ..lineTo(w * 0.42, h * 0.76)
          ..lineTo(w * 0.82, h * 0.26);
        canvas.drawPath(path, _stroke(2.1));

      case AyahCueKind.earthPath:
        final hill = Path()
          ..moveTo(w * 0.06, h * 0.84)
          ..quadraticBezierTo(cx, h * 0.48, w * 0.94, h * 0.84)
          ..close();
        canvas.drawPath(hill, _fill(a, 0.55));
        canvas.drawLine(Offset(w * 0.06, h * 0.84), Offset(w * 0.94, h * 0.84), _stroke(1.3));
        final road = Path()
          ..moveTo(w * 0.46, h * 0.22)
          ..quadraticBezierTo(w * 0.64, h * 0.48, w * 0.28, h * 0.84);
        final road2 = Path()
          ..moveTo(w * 0.56, h * 0.22)
          ..quadraticBezierTo(w * 0.78, h * 0.50, w * 0.60, h * 0.84);
        canvas.drawPath(road, _stroke(1.65));
        canvas.drawPath(road2, _stroke(1.4));

      case AyahCueKind.mountains:
        final m1 = Path()
          ..moveTo(w * 0.06, h * 0.80)
          ..lineTo(w * 0.38, h * 0.18)
          ..lineTo(w * 0.68, h * 0.80)
          ..close();
        canvas.drawPath(m1, _fill(a, 0.65));
        canvas.drawPath(m1, _stroke(1.45));
        final m2 = Path()
          ..moveTo(w * 0.42, h * 0.80)
          ..lineTo(w * 0.68, h * 0.34)
          ..lineTo(w * 0.94, h * 0.80)
          ..close();
        canvas.drawPath(m2, _fill(p, 0.36));
        canvas.drawPath(m2, _stroke(1.45));
        canvas.drawLine(Offset(w * 0.14, h * 0.90), Offset(w * 0.86, h * 0.90), _stroke(1.2));

      case AyahCueKind.pairs:
        canvas.drawCircle(Offset(w * 0.36, cy), w * 0.24, _fill(a, 0.50));
        canvas.drawCircle(Offset(w * 0.36, cy), w * 0.24, _stroke(1.5));
        canvas.drawCircle(Offset(w * 0.64, cy), w * 0.24, _fill(p, 0.26));
        canvas.drawCircle(Offset(w * 0.64, cy), w * 0.24, _stroke(1.5));

      case AyahCueKind.sleepRest:
        canvas.drawCircle(Offset(w * 0.68, h * 0.28), w * 0.09, _fill(a, 0.8));
        final z = Path()
          ..moveTo(w * 0.16, h * 0.30)
          ..lineTo(w * 0.48, h * 0.30)
          ..lineTo(w * 0.16, h * 0.62)
          ..lineTo(w * 0.48, h * 0.62);
        canvas.drawPath(z, _stroke(1.7));
        final z2 = Path()
          ..moveTo(w * 0.56, h * 0.52)
          ..lineTo(w * 0.82, h * 0.52)
          ..lineTo(w * 0.56, h * 0.78)
          ..lineTo(w * 0.82, h * 0.78);
        canvas.drawPath(z2, _stroke(1.35, a));

      case AyahCueKind.nightMoon:
        final outer = Path()..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: w * 0.36));
        final cut = Path()..addOval(Rect.fromCircle(center: Offset(w * 0.62, h * 0.38), radius: w * 0.30));
        final crescent = Path.combine(PathOperation.difference, outer, cut);
        canvas.drawPath(crescent, _fill(p, 0.88));
        canvas.drawCircle(Offset(w * 0.76, h * 0.24), w * 0.08, _fill(a));

      case AyahCueKind.dayDawn:
        canvas.drawLine(Offset(w * 0.06, h * 0.76), Offset(w * 0.94, h * 0.76), _stroke(1.55));
        final arc = Rect.fromCircle(center: Offset(cx, h * 0.76), radius: w * 0.27);
        canvas.drawArc(arc, math.pi, math.pi, true, _fill(a, 0.85));
        canvas.drawArc(arc, math.pi, math.pi, false, _stroke(1.55));
        for (final deg in [205, 238, 270, 302, 335]) {
          final rad = deg * math.pi / 180;
          canvas.drawLine(
            Offset(cx + math.cos(rad) * w * 0.34, h * 0.76 + math.sin(rad) * w * 0.34),
            Offset(cx + math.cos(rad) * w * 0.45, h * 0.76 + math.sin(rad) * w * 0.45),
            _stroke(1.4, p),
          );
        }

      case AyahCueKind.heavensLayers:
        for (var i = 0; i < 4; i++) {
          final pad = i * w * 0.095;
          final rect = Rect.fromLTRB(pad, h * 0.14 + i * h * 0.15, w - pad, h * 1.15);
          canvas.drawArc(rect, math.pi * 1.1, math.pi * 0.8, false, _stroke(1.55, i.isEven ? p : a));
        }

      case AyahCueKind.sunLamp:
        canvas.drawCircle(Offset(cx, cy), w * 0.23, _fill(a, 0.90));
        canvas.drawCircle(Offset(cx, cy), w * 0.23, _stroke(1.55));
        for (var i = 0; i < 8; i++) {
          final rad = (i * 45) * math.pi / 180;
          canvas.drawLine(
            Offset(cx + math.cos(rad) * w * 0.31, cy + math.sin(rad) * w * 0.31),
            Offset(cx + math.cos(rad) * w * 0.46, cy + math.sin(rad) * w * 0.46),
            _stroke(1.5, i.isEven ? p : a),
          );
        }

      case AyahCueKind.rainCloud:
        final cloud = Path()
          ..moveTo(w * 0.22, h * 0.56)
          ..cubicTo(w * 0.04, h * 0.56, w * 0.06, h * 0.30, w * 0.28, h * 0.30)
          ..cubicTo(w * 0.34, h * 0.12, w * 0.64, h * 0.12, w * 0.68, h * 0.30)
          ..cubicTo(w * 0.90, h * 0.28, w * 0.94, h * 0.56, w * 0.76, h * 0.56)
          ..close();
        canvas.drawPath(cloud, _fill(a, 0.78));
        canvas.drawPath(cloud, _stroke(1.5));
        for (final x in [0.28, 0.50, 0.70]) {
          canvas.drawLine(Offset(w * x, h * 0.68), Offset(w * (x - 0.09), h * 0.88), _stroke(1.75, p));
        }

      case AyahCueKind.grainSprout:
        canvas.drawLine(Offset(cx, h * 0.88), Offset(cx, h * 0.34), _stroke(1.7));
        final left = Path()
          ..moveTo(cx, h * 0.68)
          ..quadraticBezierTo(w * 0.14, h * 0.60, w * 0.18, h * 0.36)
          ..quadraticBezierTo(w * 0.42, h * 0.42, cx, h * 0.68);
        final right = Path()
          ..moveTo(cx, h * 0.54)
          ..quadraticBezierTo(w * 0.86, h * 0.46, w * 0.82, h * 0.24)
          ..quadraticBezierTo(w * 0.58, h * 0.28, cx, h * 0.54);
        canvas.drawPath(left, _fill(a, 0.75));
        canvas.drawPath(left, _stroke(1.35));
        canvas.drawPath(right, _fill(p, 0.35));
        canvas.drawPath(right, _stroke(1.35));

      case AyahCueKind.gardenTree:
        canvas.drawLine(Offset(cx, h * 0.90), Offset(cx, h * 0.54), _stroke(2.0, const Color(0xFF7C5535)));
        canvas.drawCircle(Offset(w * 0.32, h * 0.46), w * 0.20, _fill(a, 0.78));
        canvas.drawCircle(Offset(w * 0.68, h * 0.46), w * 0.20, _fill(a, 0.78));
        canvas.drawCircle(Offset(cx, h * 0.28), w * 0.23, _fill(p, 0.55));
        canvas.drawCircle(Offset(cx, h * 0.38), w * 0.27, _stroke(1.25));

      case AyahCueKind.trumpetHour:
        canvas.drawCircle(Offset(w * 0.20, cy), w * 0.11, _fill(p, 0.85));
        for (final entry in [(0.26, p), (0.44, a), (0.62, p)]) {
          final rect = Rect.fromCircle(center: Offset(w * 0.20, cy), radius: w * entry.$1);
          canvas.drawArc(rect, -0.82, 1.64, false, _stroke(1.55, entry.$2));
        }

      case AyahCueKind.skyGates:
        final gate = Path()
          ..moveTo(w * 0.16, h * 0.86)
          ..lineTo(w * 0.16, h * 0.44)
          ..quadraticBezierTo(cx, h * 0.08, w * 0.84, h * 0.44)
          ..lineTo(w * 0.84, h * 0.86);
        canvas.drawPath(gate, _fill(a, 0.48));
        canvas.drawPath(gate, _stroke(1.6));
        canvas.drawLine(Offset(cx, h * 0.22), Offset(cx, h * 0.86), _stroke(1.3));

      case AyahCueKind.mirageWaves:
        for (var i = 0; i < 3; i++) {
          final y = 0.28 + i * 0.22;
          final path = Path()
            ..moveTo(w * 0.08, h * y)
            ..quadraticBezierTo(w * 0.30, h * (y - 0.11), cx, h * y)
            ..quadraticBezierTo(w * 0.70, h * (y + 0.11), w * 0.92, h * y);
          canvas.drawPath(path, _stroke(1.55, i == 1 ? a : p));
        }

      case AyahCueKind.warningFlame:
        final outer = Path()
          ..moveTo(cx, h * 0.10)
          ..cubicTo(w * 0.86, h * 0.40, w * 0.82, h * 0.86, cx, h * 0.88)
          ..cubicTo(w * 0.18, h * 0.86, w * 0.14, h * 0.42, cx, h * 0.10);
        canvas.drawPath(outer, _fill(p, 0.38));
        canvas.drawPath(outer, _stroke(1.55));
        final inner = Path()
          ..moveTo(cx, h * 0.40)
          ..cubicTo(w * 0.66, h * 0.56, w * 0.64, h * 0.82, cx, h * 0.84)
          ..cubicTo(w * 0.36, h * 0.82, w * 0.34, h * 0.56, cx, h * 0.40);
        canvas.drawPath(inner, _fill(a, 0.85));

      case AyahCueKind.scalesJustice:
        canvas.drawLine(Offset(cx, h * 0.18), Offset(cx, h * 0.84), _stroke(1.65));
        canvas.drawLine(Offset(w * 0.16, h * 0.30), Offset(w * 0.84, h * 0.30), _stroke(1.65));
        canvas.drawLine(Offset(w * 0.22, h * 0.30), Offset(w * 0.12, h * 0.56), _stroke(1.1));
        canvas.drawLine(Offset(w * 0.22, h * 0.30), Offset(w * 0.32, h * 0.56), _stroke(1.1));
        canvas.drawLine(Offset(w * 0.78, h * 0.30), Offset(w * 0.68, h * 0.56), _stroke(1.1));
        canvas.drawLine(Offset(w * 0.78, h * 0.30), Offset(w * 0.88, h * 0.56), _stroke(1.1));
        canvas.drawArc(Rect.fromLTRB(w * 0.08, h * 0.50, w * 0.36, h * 0.68), 0, math.pi, true, _fill(a, 0.72));
        canvas.drawArc(Rect.fromLTRB(w * 0.64, h * 0.50, w * 0.92, h * 0.68), 0, math.pi, true, _fill(a, 0.72));
        canvas.drawArc(Rect.fromLTRB(w * 0.08, h * 0.50, w * 0.36, h * 0.68), 0, math.pi, false, _stroke(1.4));
        canvas.drawArc(Rect.fromLTRB(w * 0.64, h * 0.50, w * 0.92, h * 0.68), 0, math.pi, false, _stroke(1.4));

      case AyahCueKind.cupPure:
        final cup = Path()
          ..moveTo(w * 0.22, h * 0.20)
          ..lineTo(w * 0.78, h * 0.20)
          ..quadraticBezierTo(w * 0.74, h * 0.62, cx, h * 0.62)
          ..quadraticBezierTo(w * 0.26, h * 0.62, w * 0.22, h * 0.20);
        canvas.drawPath(cup, _fill(a, 0.70));
        canvas.drawPath(cup, _stroke(1.5));
        canvas.drawLine(Offset(cx, h * 0.62), Offset(cx, h * 0.84), _stroke(1.5));
        canvas.drawLine(Offset(w * 0.30, h * 0.84), Offset(w * 0.70, h * 0.84), _stroke(1.5));

      case AyahCueKind.ranksMajesty:
        for (var i = 0; i < 4; i++) {
          final x = 0.20 + i * 0.20;
          canvas.drawCircle(Offset(w * x, h * 0.24), w * 0.07, _fill(i.isEven ? p : a, 0.9));
          canvas.drawLine(Offset(w * x, h * 0.38), Offset(w * x, h * 0.84), _stroke(1.55));
        }

      case AyahCueKind.angelStream:
        for (var i = 0; i < 2; i++) {
          final off = i * 0.24;
          final path = Path()
            ..moveTo(w * 0.14, h * (0.76 - off))
            ..cubicTo(
              w * 0.38,
              h * (0.70 - off),
              w * 0.52,
              h * (0.34 - off * 0.6),
              w * 0.86,
              h * (0.28 - off * 0.4),
            );
          canvas.drawPath(path, _stroke(1.75, i == 0 ? p : a));
        }

      case AyahCueKind.heartPulse:
        final pulse = Path()
          ..moveTo(w * 0.06, cy)
          ..lineTo(w * 0.26, cy)
          ..lineTo(w * 0.40, h * 0.20)
          ..lineTo(w * 0.56, h * 0.80)
          ..lineTo(w * 0.68, h * 0.36)
          ..lineTo(w * 0.78, cy)
          ..lineTo(w * 0.94, cy);
        canvas.drawPath(pulse, _stroke(1.8));

      case AyahCueKind.staffSign:
        canvas.drawLine(Offset(w * 0.26, h * 0.88), Offset(w * 0.74, h * 0.18), _stroke(2.1));
        canvas.drawCircle(Offset(w * 0.26, h * 0.28), w * 0.10, _fill(a, 0.9));
        canvas.drawCircle(Offset(w * 0.26, h * 0.28), w * 0.10, _stroke(1.0));

      case AyahCueKind.clockHour:
        canvas.drawCircle(Offset(cx, cy), w * 0.39, _fill(a, 0.42));
        canvas.drawCircle(Offset(cx, cy), w * 0.39, _stroke(1.6));
        canvas.drawLine(Offset(cx, cy), Offset(cx, h * 0.26), _stroke(1.65));
        canvas.drawLine(Offset(cx, cy), Offset(w * 0.72, cy), _stroke(1.65));

      case AyahCueKind.waterPasture:
        final drop = Path()
          ..moveTo(cx, h * 0.12)
          ..cubicTo(w * 0.78, h * 0.46, w * 0.74, h * 0.68, cx, h * 0.68)
          ..cubicTo(w * 0.26, h * 0.68, w * 0.22, h * 0.46, cx, h * 0.12);
        canvas.drawPath(drop, _fill(a, 0.80));
        canvas.drawPath(drop, _stroke(1.5));
        final wave = Path()
          ..moveTo(w * 0.10, h * 0.84)
          ..quadraticBezierTo(w * 0.32, h * 0.72, cx, h * 0.84)
          ..quadraticBezierTo(w * 0.68, h * 0.94, w * 0.90, h * 0.84);
        canvas.drawPath(wave, _stroke(1.5, p));

      default:
        _paintExtendedMotif(canvas, size, kind, palette);
    }
  }

  @override
  bool shouldRepaint(covariant _QuranMotifPainter oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.palette.primary != palette.primary ||
      oldDelegate.brassLineMode != brassLineMode ||
      oldDelegate.stickerMode != stickerMode ||
      oldDelegate.isDark != isDark;
}
