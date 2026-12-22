import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_rosette.dart';
import '../../core/widgets/go_to_ayah_sheet.dart';
import '../app_shell/view_models/app_view_model.dart';

/// Clean canonical Mushaf reading view for Surahs whose interactive Mind-Map tree
/// is queued for authoring & scholarly review. Preserves exact KFGQPC font,
/// edition-matched numbering, exact verse resume, bookmarks, and zero silent audio fallback.
class LinearSurahReaderScreen extends StatefulWidget {
  const LinearSurahReaderScreen({
    super.key,
    required this.vm,
    required this.palette,
    required this.entry,
    this.initialFocusVerse,
  });

  final AppViewModel vm;
  final AtlasPalette palette;
  final SurahCatalogEntry entry;
  final int? initialFocusVerse;

  @override
  State<LinearSurahReaderScreen> createState() => _LinearSurahReaderScreenState();
}

class _LinearSurahReaderScreenState extends State<LinearSurahReaderScreen> {
  final ScrollController _scrollCtrl = ScrollController();
  List<CanonicalVerse> _verses = [];
  bool _loading = true;
  int? _focusedVerse;
  bool _resumeDismissed = false;

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.palette;

  @override
  void initState() {
    super.initState();
    _focusedVerse = widget.initialFocusVerse;
    _load();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final loaded = await vm.loadCanonicalSurahReadOnly(widget.entry.surahNumber);
    if (!mounted) return;
    setState(() {
      _verses = loaded;
      _loading = false;
    });
    if (widget.initialFocusVerse != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToVerse(widget.initialFocusVerse!));
    }
  }

  void _jumpToVerse(int verseNum) {
    setState(() {
      _focusedVerse = verseNum;
      _resumeDismissed = true;
    });
    vm.recordReadingPosition(
      surahNumber: widget.entry.surahNumber,
      verseNumber: verseNum,
      mode: MapViewMode.linear,
    );
    if (!_scrollCtrl.hasClients || _verses.isEmpty) return;
    final idx = (verseNum - 1).clamp(0, _verses.length - 1);
    final est = idx * 108.0;
    _scrollCtrl.animateTo(
      est.clamp(0.0, _scrollCtrl.position.maxScrollExtent),
      duration: AtlasMotion.normal,
      curve: AtlasMotion.easeOut,
    );
  }

  Future<void> _openGoToAyah() async {
    final vCount = widget.entry.verseCount(vm.isWarsh);
    final saved = vm.readingPositionFor(widget.entry.surahNumber)?.verseNumber;
    final chosen = await showGoToAyahSheet(
      context: context,
      palette: p,
      surahNameAr: widget.entry.nameAr,
      maxVerse: vCount,
      savedVerse: saved,
      surahBookmarks: vm.bookmarksForSurah(widget.entry.surahNumber),
    );
    if (chosen != null && mounted) _jumpToVerse(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final audioRes = vm.audioResolutionFor(widget.entry.surahNumber);
    final vCount = widget.entry.verseCount(vm.isWarsh);

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final savedPos = vm.readingPositionFor(widget.entry.surahNumber);
        final showResume = !_resumeDismissed && savedPos != null && savedPos.verseNumber > 1;
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: p.bgCanvas,
            appBar: AppBar(
              backgroundColor: p.bgSurface,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                onPressed: () {
                  vm.stopAudio();
                  Navigator.pop(context);
                },
                icon: Icon(Icons.arrow_back, color: p.brandPrimary),
              ),
              title: Row(
                children: [
                  Flexible(
                    child: Text(
                      widget.entry.nameAr,
                      overflow: TextOverflow.ellipsis,
                      style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 16.5),
                    ),
                  ),
                  const SizedBox(width: 6),
                  AtlasPillBadge(
                    label: '${vm.riwaya.shortLabelAr} ${formatNum(vCount)}',
                    backgroundColor: p.bgElevated,
                    textColor: p.brandAccent,
                    borderColor: p.brandAccent.withValues(alpha: 0.55),
                    fontSize: 10,
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'انتقال إلى آية',
                  onPressed: _openGoToAyah,
                  icon: Icon(Icons.numbers_rounded, color: p.brandPrimary, size: 22),
                ),
                IconButton(
                  tooltip: 'تشغيل السورة',
                  onPressed: () => vm.playCatalogSurah(widget.entry),
                  icon: Icon(Icons.play_circle_filled_rounded, color: p.brandPrimary, size: 26),
                ),
              ],
            ),
            body: SafeArea(
              child: Column(
                children: [
                  if (showResume)
                    Container(
                      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: p.swatch(ThematicColorKey.deepGold).fill,
                        borderRadius: AtlasRadii.mdBorder,
                        border: Border.all(color: p.brandAccent.withValues(alpha: 0.55)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.history_rounded, size: 17, color: p.brandAccent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'توقفت عند الآية ${formatNum(savedPos.verseNumber)}',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.swatch(ThematicColorKey.deepGold).text),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _jumpToVerse(savedPos.verseNumber),
                            child: Text('استأنف', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.brandPrimary)),
                          ),
                          InkWell(
                            onTap: () => setState(() => _resumeDismissed = true),
                            child: Icon(Icons.close, size: 16, color: p.textMuted),
                          ),
                        ],
                      ),
                    ),
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: p.swatch(ThematicColorKey.deepGold).fill,
                      borderRadius: AtlasRadii.smBorder,
                      border: Border.all(color: p.brandAccent.withValues(alpha: 0.45)),
                    ),
                    child: Text(
                      'مصحف وتلاوة • الخريطة الشجرية لهذه السورة قيد الإعداد والمراجعة العلمية.'
                      '${!audioRes.available ? '\n${audioRes.reasonAr}' : ''}',
                      style: AtlasTypography.caption(p.swatch(ThematicColorKey.deepGold).text, weight: FontWeight.w600),
                    ),
                  ),
                  Expanded(
                    child: _loading
                        ? const Center(child: CircularProgressIndicator())
                        : NotificationListener<ScrollEndNotification>(
                            onNotification: (n) {
                              if (_verses.isNotEmpty) {
                                final estIdx = (n.metrics.pixels / 108.0).round().clamp(0, _verses.length - 1);
                                vm.recordReadingPosition(
                                  surahNumber: widget.entry.surahNumber,
                                  verseNumber: _verses[estIdx].verseNumber,
                                  mode: MapViewMode.linear,
                                );
                              }
                              return false;
                            },
                            child: ListView.builder(
                              controller: _scrollCtrl,
                              padding: const EdgeInsets.fromLTRB(14, 10, 14, 28),
                              itemCount: _verses.length,
                              itemBuilder: (_, idx) {
                                final v = _verses[idx];
                                final isPlaying = vm.playingVerse == v.verseNumber &&
                                    vm.playingSurahNumber == v.surahNumber;
                                final isFocus = _focusedVerse == v.verseNumber;
                                final bookmarked = vm.isBookmarked(v.surahNumber, v.verseNumber);
                                return AtlasSurfaceCard(
                                  palette: p,
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  borderRadius: AtlasRadii.md,
                                  color: isPlaying
                                      ? p.swatch(ThematicColorKey.emeraldEarth).fill
                                      : p.bgSurface,
                                  borderColor: isPlaying
                                      ? p.playingGlow
                                      : (isFocus ? p.brandAccent : p.borderSubtle),
                                  borderWidth: isPlaying || isFocus ? 1.8 : 1.0,
                                  onTap: () => vm.playCatalogVerse(widget.entry, v.verseNumber),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          AyahRosette(
                                            label: formatNum(v.verseNumber),
                                            strokeColor: p.brandAccent,
                                            fillColor: p.bgCanvas,
                                            textColor: p.brandAccent,
                                            size: 28,
                                          ),
                                          const SizedBox(height: 6),
                                          InkWell(
                                            onTap: () => vm.toggleBookmark(
                                              surahNumber: v.surahNumber,
                                              verseNumber: v.verseNumber,
                                            ),
                                            child: Icon(
                                              bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                                              size: 18,
                                              color: bookmarked ? p.brandAccent : p.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          stripTrailingMarkerForDisplay(v.textUthmani),
                                          textAlign: TextAlign.right,
                                          style: AtlasTypography.quranLinear(
                                            isWarsh: vm.isWarsh,
                                            riwaya: vm.riwaya,
                                            color: p.textPrimary,
                                            size: 21 * vm.fontScale,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
