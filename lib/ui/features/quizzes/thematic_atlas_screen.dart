import 'package:flutter/material.dart';

import '../../../data/services/canonical_asset_service.dart';
import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_rosette.dart';
import '../app_shell/view_models/app_view_model.dart';

/// Thematic Quran Explorer («أطلس النداءات والمواضيع»):
/// Lets learners browse direct Quranic Nida' calls (`يا بني آدم`, `يا أيها الذين آمنوا`,
/// `يا أيها الناس`, `يا أهل الكتاب`, `يا بني إسرائيل`), Creation signs, Paradise, Warning,
/// and Prayer — tapping any verse jumps straight into its Surah mind map!
class ThematicAtlasScreen extends StatefulWidget {
  const ThematicAtlasScreen({super.key, required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  State<ThematicAtlasScreen> createState() => _ThematicAtlasScreenState();
}

class _ThematicAtlasScreenState extends State<ThematicAtlasScreen> {
  final CanonicalAssetService _canon = CanonicalAssetService();
  int _selected = 0;
  List<CanonicalVerse> _hits = [];
  bool _loading = true;

  static const _topics = <(String label, String query, AyahCategory cat)>[
    ('يا بني آدم', 'يا بني ادم', AyahCategory.nidaCall),
    ('يا أيها الذين آمنوا', 'يا ايها الذين امنوا', AyahCategory.nidaCall),
    ('يا أيها الناس', 'يا ايها الناس', AyahCategory.nidaCall),
    ('يا أهل الكتاب', 'يا اهل الكتاب', AyahCategory.nidaCall),
    ('يا بني إسرائيل', 'يا بني اسرايل', AyahCategory.nidaCall),
    ('آيات الخلق والكون', 'خلق السموات', AyahCategory.tawhidCreation),
    ('الجنة والنعيم', 'جنات تجري', AyahCategory.paradiseMercy),
    ('الإنذار والوعيد', 'ويل يومئذ', AyahCategory.warningHell),
    ('الصلاة والزكاة', 'الصلاه', AyahCategory.legislationEthics),
  ];

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.p;

  @override
  void initState() {
    super.initState();
    _loadTopic(0);
  }

  Future<void> _loadTopic(int idx) async {
    setState(() {
      _selected = idx;
      _loading = true;
    });
    final res = await _canon.searchVerses(vm.activeEditionId, _topics[idx].$2, limit: 60);
    if (!mounted) return;
    setState(() {
      _hits = res;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final topic = _topics[_selected];
    final sw = p.swatch(topic.$3.colorKey);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: p.bgCanvas,
        appBar: AppBar(
          backgroundColor: p.bgSurface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.arrow_back, color: p.brandPrimary),
          ),
          title: Text('أطلس النداءات والمواضيع', style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17)),
        ),
        body: Column(
          children: [
            SizedBox(
              height: 46,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                itemCount: _topics.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final t = _topics[idx];
                  final active = idx == _selected;
                  final tsw = p.swatch(t.$3.colorKey);
                  return InkWell(
                    borderRadius: AtlasRadii.pillBorder,
                    onTap: () => _loadTopic(idx),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 13),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: active ? tsw.stroke : tsw.fill,
                        borderRadius: AtlasRadii.pillBorder,
                        border: Border.all(color: tsw.stroke.withValues(alpha: 0.6)),
                      ),
                      child: Text(
                        t.$1,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: active ? (tsw.stroke.computeLuminance() > 0.45 ? const Color(0xFF1A140F) : Colors.white) : tsw.text,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              child: Row(
                children: [
                  AtlasPillBadge(
                    label: '${topic.$3.labelAr} • ${formatNum(_hits.length)} آية',
                    backgroundColor: sw.fill,
                    textColor: sw.text,
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                      itemCount: _hits.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final v = _hits[i];
                        final sName = vm.surahCatalog
                                .where((e) => e.surahNumber == v.surahNumber)
                                .map((e) => e.nameAr)
                                .firstOrNull ??
                            'سورة ${formatNum(v.surahNumber)}';
                        return AtlasSurfaceCard(
                          palette: p,
                          padding: const EdgeInsets.all(14),
                          borderRadius: AtlasRadii.md,
                          borderColor: sw.stroke.withValues(alpha: 0.5),
                          onTap: () {
                            Navigator.pop(context);
                            vm.openSurahByNumber(v.surahNumber, focusVerse: v.verseNumber);
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  AyahRosette(
                                    label: formatNum(v.verseNumber),
                                    strokeColor: sw.stroke,
                                    fillColor: sw.fill,
                                    textColor: sw.stroke,
                                    size: 28,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(sName, style: AtlasTypography.caption(p.brandPrimary, weight: FontWeight.w800)),
                                  const Spacer(),
                                  Text(
                                    'افتح في الشجرة',
                                    style: TextStyle(fontSize: 10.5, color: p.textMuted, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                stripTrailingMarkerForDisplay(v.textUthmani),
                                textAlign: TextAlign.right,
                                style: AtlasTypography.quranVerse(
                                  isWarsh: vm.isWarsh,
                                  riwaya: vm.riwaya,
                                  color: p.textPrimary,
                                  size: 19,
                                  height: 1.9,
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
    );
  }
}
