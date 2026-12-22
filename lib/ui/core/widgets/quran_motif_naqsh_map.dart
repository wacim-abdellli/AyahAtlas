import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import 'quran_motif_icon.dart' show AyahCueKind;

/// Designer-crafted, uniform thin-stroke Lucide (`LucideIcons300`, MIT)
/// vector glyphs powering `AyahIconStyle.brassLine` (نقش نحاسي).
///
/// Any vague, hollow, or uniquely Quranic motif intentionally returns `null`
/// so it renders via our bespoke double-toned manuscript engravings in
/// `quran_motif_brass_painter.dart` / `quran_motif_brass_ext.dart`.
IconData? naqshLucideIconFor(AyahCueKind kind) => switch (kind) {
      AyahCueKind.mountains => LucideIcons300.mountain,
      AyahCueKind.dayDawn => LucideIcons300.sunrise,
      AyahCueKind.rainCloud => LucideIcons300.cloudRain,
      AyahCueKind.grainSprout => LucideIcons300.wheat,
      AyahCueKind.gardenTree => LucideIcons300.trees,
      AyahCueKind.warningFlame => LucideIcons300.flame,
      AyahCueKind.scalesJustice => LucideIcons300.scale,
      AyahCueKind.cupPure => LucideIcons300.glassWater,
      AyahCueKind.heartPulse => LucideIcons300.heartPulse,
      AyahCueKind.clockHour => LucideIcons300.clock,
      AyahCueKind.waterPasture => LucideIcons300.droplet,
      AyahCueKind.starNight => LucideIcons300.star,
      AyahCueKind.seaWaves => LucideIcons300.waves,
      AyahCueKind.shipArk => LucideIcons300.sailboat,
      AyahCueKind.palmDate => LucideIcons300.treePalm,
      AyahCueKind.penScroll => LucideIcons300.feather,
      AyahCueKind.bookKitab => LucideIcons300.bookOpen,
      AyahCueKind.shieldRefuge => LucideIcons300.shield,
      AyahCueKind.handsCharity => LucideIcons300.handHeart,
      AyahCueKind.lanternLight => LucideIcons300.lamp,
      AyahCueKind.pathStraight => LucideIcons300.route,
      AyahCueKind.seedGrowth => LucideIcons300.sprout,
      AyahCueKind.stormWind => LucideIcons300.wind,
      AyahCueKind.mountainCave => LucideIcons300.mountainSnow,
      AyahCueKind.crescentMonth => LucideIcons300.moonStar,
      AyahCueKind.crownKingdom => LucideIcons300.crown,
      AyahCueKind.keyOpening => LucideIcons300.keyRound,
      AyahCueKind.compassQibla => LucideIcons300.compass,
      AyahCueKind.hourglassTime => LucideIcons300.hourglass,
      AyahCueKind.familyHome => LucideIcons300.house,
      AyahCueKind.contractScroll => LucideIcons300.scrollText,
      AyahCueKind.oliveBranch => LucideIcons300.leaf,
      AyahCueKind.thunderSign => LucideIcons300.cloudLightning,
      AyahCueKind.coinWealth => LucideIcons300.coins,
      AyahCueKind.pearlTreasure => LucideIcons300.shell,
      AyahCueKind.fruitHarvest => LucideIcons300.grape,
      AyahCueKind.fortressWall => LucideIcons300.brickWall,
      AyahCueKind.tableBounty => LucideIcons300.utensils,
      AyahCueKind.desertTents => LucideIcons300.tent,
      AyahCueKind.openDoorMercy => LucideIcons300.doorOpen,
      AyahCueKind.measureScale => LucideIcons300.ruler,
      AyahCueKind.giftChest => LucideIcons300.gift,
      AyahCueKind.sunMoonOrbit => LucideIcons300.orbit,
      AyahCueKind.scrollOpen => LucideIcons300.fileText,
      AyahCueKind.ironForge => LucideIcons300.hammer,
      _ => null,
    };
