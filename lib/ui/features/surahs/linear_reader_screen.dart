import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_rosette.dart';
import '../app_shell/view_models/app_view_model.dart';

/// Clean canonical Mushaf reading view for Surahs whose interactive Mind-Map tree
/// is queued for authoring & scholarly review. Preserves exact KFGQPC font,
/// edition-matched numbering, and zero silent audio fallback.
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
  List<CanonicalVerse> _verses = [];
  bool _loading = true;

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.palette;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await vm.loadCanonicalSurahReadOnly(widget.entry.surahNumber);
    if (!mounted) return;
    setState(() {
      _verses = loaded;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final audioRes = vm.audioResolutionFor(widget.entry.surahNumber);
    final vCount = widget.entry.verseCount(vm.isWarsh);

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => Directionality(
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
              icon: Icon(Icons.arrow_forward, color: p.brandPrimary),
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
                  label: '${vm.isWarsh ? 'ورش' : 'حفص'} ${toArabicDigits(vCount)}',
                  backgroundColor: p.bgElevated,
                  textColor: p.brandAccent,
                  borderColor: p.brandAccent.withValues(alpha: 0.55),
                  fontSize: 10,
                ),
              ],
            ),
            actions: [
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
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 10, 14, 28),
                          itemCount: _verses.length,
                          itemBuilder: (_, idx) {
                            final v = _verses[idx];
                            final isPlaying = vm.playingVerse == v.verseNumber &&
                                vm.playingSurahNumber == v.surahNumber;
                            final isFocus = widget.initialFocusVerse == v.verseNumber;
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
                                  AyahRosette(
                                    label: toArabicDigits(v.verseNumber),
                                    strokeColor: p.brandAccent,
                                    fillColor: p.bgCanvas,
                                    textColor: p.brandAccent,
                                    size: 28,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      stripTrailingMarkerForDisplay(v.textUthmani),
                                      textAlign: TextAlign.right,
                                      style: AtlasTypography.quranLinear(
                                        isWarsh: vm.isWarsh,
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
