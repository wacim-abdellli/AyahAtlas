import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../theme.dart';
import 'ayah_rosette.dart';
import 'ayah_visual_cue.dart';

/// Opens a dedicated full-screen calm sub-tree study sheet for any long verse
/// split strictly at authoritative KFGQPC Waqf stop signs (100% byte-exact).
Future<void> showAyahSubTreeSheet({
  required BuildContext context,
  required SurahTreeSpec spec,
  required CanonicalVerse verse,
  required List<VerseClauseSegment> clauses,
  required String fontFamily,
  required AtlasPalette palette,
  required ThematicSwatch swatch,
  required VoidCallback onPlayVerse,
  VoidCallback? onOpenTafsir,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: palette.bgCanvas,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _AyahSubTreeBody(
      spec: spec,
      verse: verse,
      clauses: clauses,
      fontFamily: fontFamily,
      palette: palette,
      swatch: swatch,
      onPlayVerse: onPlayVerse,
      onOpenTafsir: onOpenTafsir,
    ),
  );
}

class _AyahSubTreeBody extends StatefulWidget {
  const _AyahSubTreeBody({
    required this.spec,
    required this.verse,
    required this.clauses,
    required this.fontFamily,
    required this.palette,
    required this.swatch,
    required this.onPlayVerse,
    this.onOpenTafsir,
  });

  final SurahTreeSpec spec;
  final CanonicalVerse verse;
  final List<VerseClauseSegment> clauses;
  final String fontFamily;
  final AtlasPalette palette;
  final ThematicSwatch swatch;
  final VoidCallback onPlayVerse;
  final VoidCallback? onOpenTafsir;

  @override
  State<_AyahSubTreeBody> createState() => _AyahSubTreeBodyState();
}

class _AyahSubTreeBodyState extends State<_AyahSubTreeBody> {
  bool _hideMode = false;
  final Set<int> _revealed = {};

  AtlasPalette get p => widget.palette;
  ThematicSwatch get sw => widget.swatch;

  @override
  Widget build(BuildContext context) {
    final full = widget.verse.textUthmani;
    final total = widget.clauses.length;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.86,
        minChildSize: 0.55,
        maxChildSize: 0.96,
        builder: (ctx, scrollCtrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Column(
                children: [
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.borderSubtle,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      AyahRosette(
                        label: formatNum(widget.verse.verseNumber),
                        strokeColor: p.brandAccent,
                        fillColor: p.bgSurface,
                        textColor: p.brandAccent,
                        size: 36,
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'شجرة الآية • ${widget.spec.nameAr}',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: p.textPrimary,
                              ),
                            ),
                            Text(
                              'مقسّمة إلى ${formatNum(total)} مقاطع على مواضع الوقف المعتمدة',
                              style: TextStyle(fontSize: 11.5, color: p.textMuted),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _hideMode = !_hideMode;
                            _revealed.clear();
                          });
                        },
                        tooltip: _hideMode ? 'إظهار المقاطع' : 'وضع الحفظ (مقطع بمقطع)',
                        icon: Icon(
                          _hideMode ? Icons.visibility_rounded : Icons.visibility_off_outlined,
                          color: _hideMode ? p.brandPrimary : p.textSecondary,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: Icon(Icons.close, color: p.textMuted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: p.borderSubtle),
            Expanded(
              child: ListView.builder(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                itemCount: total,
                itemBuilder: (_, idx) {
                  final cl = widget.clauses[idx];
                  final sliceRaw = sliceWordRange(full, cl.startWord, cl.endWord);
                  final cleanSlice = stripTrailingMarkerForDisplay(sliceRaw).trim();
                  final isHidden = _hideMode && !_revealed.contains(idx);

                  return Column(
                    children: [
                      if (idx > 0) ...[
                        Container(
                          width: 1.8,
                          height: 8,
                          color: sw.stroke.withValues(alpha: 0.55),
                        ),
                        if ((cl.edgeFromPrevAr ?? '').trim().isNotEmpty)
                          Container(
                            margin: const EdgeInsets.symmetric(vertical: 2),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: p.bgSurface,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: sw.stroke.withValues(alpha: 0.65),
                              ),
                            ),
                            child: Text(
                              cl.linkKind != null
                                  ? '${cl.linkKind!.shortAr} • ${cl.edgeFromPrevAr!}'
                                  : cl.edgeFromPrevAr!,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: sw.text,
                              ),
                            ),
                          ),
                        Container(
                          width: 1.8,
                          height: 8,
                          color: sw.stroke.withValues(alpha: 0.55),
                        ),
                      ],
                      Material(
                        color: p.bgSurface,
                        borderRadius: BorderRadius.circular(18),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () {
                            if (_hideMode) {
                              HapticFeedback.selectionClick();
                              setState(() {
                                if (!_revealed.remove(idx)) _revealed.add(idx);
                              });
                            } else {
                              widget.onPlayVerse();
                            }
                          },
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: isHidden ? p.borderStrong : sw.stroke.withValues(alpha: 0.65),
                                width: 1.25,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: sw.fill,
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(color: sw.stroke.withValues(alpha: 0.45)),
                                      ),
                                      child: Text(
                                        '${formatNum(idx + 1)}/${formatNum(total)}'
                                        '${cl.cueLabelAr != null && cl.cueLabelAr!.isNotEmpty ? ' • ${cl.cueLabelAr}' : ''}',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: sw.text,
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    if (cl.cueKind != null)
                                      AyahVisualCue(
                                        kind: cl.cueKind!,
                                        color: sw.stroke,
                                        backgroundColor: p.bgCanvas,
                                        size: 28,
                                        stickerMode: true,
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 9),
                                if (isHidden)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    child: Text(
                                      'ردّد هذا المقطع ثم اضغط للكشف والتحقق',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: p.textMuted,
                                      ),
                                    ),
                                  )
                                else
                                  Text(
                                    cleanSlice,
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      fontFamily: widget.fontFamily,
                                      fontSize: 21,
                                      height: 1.9,
                                      color: p.textPrimary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              decoration: BoxDecoration(
                color: p.bgSurface,
                border: Border(top: BorderSide(color: p.borderSubtle)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: p.brandPrimary,
                        foregroundColor: p.brandPrimaryText,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: widget.onPlayVerse,
                      icon: const Icon(Icons.play_arrow_rounded, size: 20),
                      label: const Text('استمع للآية', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                  if (widget.onOpenTafsir != null) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          side: BorderSide(color: p.borderStrong),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          widget.onOpenTafsir?.call();
                        },
                        icon: Icon(Icons.menu_book_rounded, size: 18, color: p.textPrimary),
                        label: Text(
                          'التفسير الكامل',
                          style: TextStyle(fontWeight: FontWeight.w700, color: p.textPrimary),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
