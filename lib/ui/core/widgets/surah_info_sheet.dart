import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../design_system/atlas_tokens.dart';
import '../design_system/atlas_typography.dart';
import '../theme.dart';

/// Well-known classical alternate Arabic names attested in Tafsir literature
/// (Ibn Kathir, Qurtubi, Suyuti's Al-Itqan) for prominent Surahs.
const Map<int, List<String>> _kOtherSurahNamesAr = {
  1: ['أمّ الكتاب', 'أمّ القرآن', 'السبع المثاني', 'الشافية', 'الكافية', 'الأساس', 'الوافية'],
  2: ['فسطاط القرآن', 'سنام القرآن', 'الزهراء (مع آل عمران)'],
  3: ['الزهراء (مع البقرة)', 'آل عمران'],
  5: ['العقود', 'المنقذة', 'المبعثرة'],
  9: ['براءة', 'الفاضحة', 'المقشقشة', 'المبعثرة'],
  16: ['النِّعَم'],
  17: ['بنو إسرائيل', 'سبحان'],
  18: ['أصحاب الكهف'],
  20: ['الكليم'],
  24: ['سورة النور'],
  32: ['المضاجع', 'تنزيل السجدة'],
  35: ['الملائكة'],
  36: ['قلب القرآن (مأثورة في التسمية)'],
  40: ['المؤمن', 'الطول'],
  41: ['حم السجدة'],
  45: ['الشريعة', 'الدهر'],
  47: ['القتال'],
  55: ['عروس القرآن (مأثورة في التسمية)'],
  59: ['بنو النضير'],
  61: ['الحواريين'],
  67: ['تبارك', 'المانعة', 'الواقية', 'المجادلة'],
  76: ['الدهر', 'هل أتى'],
  94: ['الشرح', 'ألم نشرح'],
  96: ['اقرأ', 'القلم'],
  98: ['لم يكن', 'القيّمة'],
  107: ['الدين', 'أرأيت'],
  109: ['الكفر', 'الجحد'],
  110: ['التوديع'],
  111: ['تبّت', 'اللهب'],
  112: ['التوحيد', 'التجريد', 'الأساس', 'الصمد'],
  113: ['المعوّذة (مع الناس)'],
  114: ['المعوّذة (مع الفلق)'],
};

class _ChapterApiMeta {
  const _ChapterApiMeta({
    this.revelationOrder,
    this.pageStart,
    this.pageEnd,
    this.bismillahPre,
  });

  final int? revelationOrder;
  final int? pageStart;
  final int? pageEnd;
  final bool? bismillahPre;
}

final Map<int, _ChapterApiMeta> _chapterMetaCache = {};

Future<_ChapterApiMeta?> _fetchChapterMeta(int surahNumber) async {
  if (_chapterMetaCache.containsKey(surahNumber)) return _chapterMetaCache[surahNumber];
  try {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    final req = await client.getUrl(Uri.parse('https://api.quran.com/api/v4/chapters/$surahNumber?language=ar'));
    req.headers.set('User-Agent', 'AyahAtlas/1.0');
    final resp = await req.close().timeout(const Duration(seconds: 6));
    if (resp.statusCode != 200) return null;
    final body = await resp.transform(utf8.decoder).join();
    final json = jsonDecode(body) as Map<String, dynamic>;
    final ch = json['chapter'] as Map<String, dynamic>?;
    if (ch == null) return null;
    final pages = (ch['pages'] as List<dynamic>?)?.map((e) => (e as num).toInt()).toList();
    final meta = _ChapterApiMeta(
      revelationOrder: (ch['revelation_order'] as num?)?.toInt(),
      pageStart: pages != null && pages.isNotEmpty ? pages.first : null,
      pageEnd: pages != null && pages.length > 1 ? pages.last : null,
      bismillahPre: ch['bismillah_pre'] as bool?,
    );
    _chapterMetaCache[surahNumber] = meta;
    return meta;
  } catch (_) {
    return null;
  }
}

/// Bottom sheet showing rich Surah details: revelation place & order (via Quran.com API
/// with instant offline fallback), Hafs/Warsh/Qalun verse counts, classical alternate names,
/// central theme, and tappable list of every story & thematic section inside the Surah.
Future<String?> showSurahInfoSheet({
  required BuildContext context,
  required SurahCatalogEntry entry,
  required SurahTreeSpec? treeSpec,
  required QuranRiwaya riwaya,
  required AtlasPalette palette,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: palette.bgSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AtlasRadii.lg)),
    ),
    builder: (ctx) => _SurahInfoSheetBody(
      entry: entry,
      treeSpec: treeSpec,
      riwaya: riwaya,
      palette: palette,
    ),
  );
}

class _SurahInfoSheetBody extends StatefulWidget {
  const _SurahInfoSheetBody({
    required this.entry,
    required this.treeSpec,
    required this.riwaya,
    required this.palette,
  });

  final SurahCatalogEntry entry;
  final SurahTreeSpec? treeSpec;
  final QuranRiwaya riwaya;
  final AtlasPalette palette;

  @override
  State<_SurahInfoSheetBody> createState() => _SurahInfoSheetBodyState();
}

class _SurahInfoSheetBodyState extends State<_SurahInfoSheetBody> {
  _ChapterApiMeta? _apiMeta;
  bool _loadingApi = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final m = await _fetchChapterMeta(widget.entry.surahNumber);
    if (!mounted) return;
    setState(() {
      _apiMeta = m;
      _loadingApi = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final e = widget.entry;
    final spec = widget.treeSpec;
    final otherNames = _kOtherSurahNamesAr[e.surahNumber];
    final qalunCount = e.qalunCount ?? e.warshCount;
    final pageText = _apiMeta?.pageStart != null && _apiMeta?.pageEnd != null
        ? '${formatNum(_apiMeta!.pageStart!)}–${formatNum(_apiMeta!.pageEnd!)}'
        : formatNum(e.pageStart);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.84),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: p.swatch(ThematicColorKey.deepGold).fill,
                        shape: BoxShape.circle,
                        border: Border.all(color: p.brandAccent.withValues(alpha: 0.65)),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        formatNum(e.surahNumber),
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: p.brandAccent),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.nameAr, style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 19)),
                          Text(
                            '${e.nameEn} • ${e.isMadani ? 'مدنية' : 'مكية'} • الجزء ${formatNum(e.juzStart)}',
                            style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close_rounded, color: p.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Quick factual stats grid
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _statChip(p, 'مكان النزول', e.isMadani ? 'المدينة المنورة' : 'مكة المكرمة'),
                            _statChip(p, 'عدد الآيات', 'حفص ${formatNum(e.hafsCount)} • ورش/قالون ${formatNum(qalunCount)}'),
                            _statChip(p, 'الصفحات', pageText),
                            if (_apiMeta?.revelationOrder != null)
                              _statChip(p, 'ترتيب النزول', 'السورة ${formatNum(_apiMeta!.revelationOrder!)}')
                            else if (_loadingApi)
                              _statChip(p, 'ترتيب النزول', 'جارٍ التحميل...'),
                          ],
                        ),
                        if (otherNames != null && otherNames.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Text('أسماء أخرى للسورة', style: AtlasTypography.sectionHeading(p.textMuted)),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final n in otherNames)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: p.bgElevated,
                                    borderRadius: AtlasRadii.pillBorder,
                                    border: Border.all(color: p.borderSubtle),
                                  ),
                                  child: Text(n, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.textPrimary)),
                                ),
                            ],
                          ),
                        ],
                        if (spec != null) ...[
                          const SizedBox(height: 16),
                          Text('المحور الجامع', style: AtlasTypography.sectionHeading(p.textMuted)),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: p.swatch(ThematicColorKey.deepGold).fill,
                              borderRadius: AtlasRadii.mdBorder,
                              border: Border.all(color: p.brandAccent.withValues(alpha: 0.45)),
                            ),
                            child: Text(
                              spec.centralThemeAr,
                              style: AtlasTypography.body(p.swatch(ThematicColorKey.deepGold).text, size: 14, weight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'أبرز القصص والمحاور (${formatNum(spec.branches.length)})',
                            style: AtlasTypography.sectionHeading(p.textMuted),
                          ),
                          const SizedBox(height: 6),
                          for (var i = 0; i < spec.branches.length; i++)
                            Builder(builder: (_) {
                              final b = spec.branches[i];
                              final r = widget.riwaya.usesMadani2 ? b.warshRange : b.hafsRange;
                              return InkWell(
                                borderRadius: AtlasRadii.mdBorder,
                                onTap: () => Navigator.pop(context, b.branchId),
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 7),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: p.bgElevated.withValues(alpha: 0.55),
                                    borderRadius: AtlasRadii.mdBorder,
                                    border: Border.all(color: p.borderSubtle),
                                  ),
                                  child: Row(
                                    children: [
                                      Text(
                                        formatNum(i + 1),
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.brandPrimary),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(b.titleAr, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: p.textPrimary)),
                                            if (b.hintAr.isNotEmpty)
                                              Text(b.hintAr, style: TextStyle(fontSize: 11.5, color: p.textSecondary)),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Directionality(
                                        textDirection: TextDirection.ltr,
                                        child: Text(
                                          '${formatNum(r.$1)}–${formatNum(r.$2)}',
                                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.brandAccent),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                        ],
                        const SizedBox(height: 8),
                        Text(
                          'بيانات النزول والصفحات: api.quran.com • المحاور والقصص: أطلس الآيات (محليًا دون إنترنت)',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 10, color: p.textMuted),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statChip(AtlasPalette p, String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: p.bgElevated,
          borderRadius: AtlasRadii.smBorder,
          border: Border.all(color: p.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: p.textMuted)),
            const SizedBox(height: 1),
            Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.textPrimary)),
          ],
        ),
      );
}
