import 'package:flutter/material.dart';

import 'quran_motif_icon.dart';

export 'quran_motif_icon.dart' show AyahCueKind, MotifCategory, MotifPalette, QuranMotifIcon, motifCategoryFor;

/// Backwards-compatible wrapper delegating cleanly to the upgraded 60-motif
/// multi-color [QuranMotifIcon] engine. When [color] is `Colors.white` (inside
/// saturated branch header pills), preserves crisp white monochrome rendering.
class AyahVisualCue extends StatelessWidget {
  const AyahVisualCue({
    super.key,
    required this.kind,
    required this.color,
    required this.backgroundColor,
    this.size = 32,
    this.caption,
    this.stickerMode = false,
  });

  final AyahCueKind kind;
  final Color color;
  final Color backgroundColor;
  final double size;
  final String? caption;
  final bool stickerMode;

  @override
  Widget build(BuildContext context) {
    final isWhiteHeaderIcon = color == Colors.white;
    return QuranMotifIcon(
      kind: kind,
      size: size,
      caption: caption,
      backgroundColor: backgroundColor,
      stickerMode: stickerMode && !isWhiteHeaderIcon,
      monochromeOverride: isWhiteHeaderIcon ? Colors.white : null,
    );
  }
}
