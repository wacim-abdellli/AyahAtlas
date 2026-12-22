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
  3: ['الزهراء (مع البقرة)', 'المجادلة'],
  4: ['النساء الكبرى'],
  5: ['العقود', 'المنقذة', 'المبعثرة'],
  9: ['براءة', 'الفاضحة', 'المقشقشة', 'المبعثرة', 'التوبة'],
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
  49: ['الأخلاق', 'الآداب'],
  55: ['عروس القرآن (مأثورة في التسمية)'],
  59: ['بنو النضير'],
  61: ['الحواريين'],
  67: ['تبارك', 'المانعة', 'الواقية', 'المُلك'],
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

/// The 29 canonical Surahs opening with Al-Huruf Al-Muqatta'at (الحروف المقطعة).
const Map<int, String> _kMuqattaatBySurah = {
  2: 'الم',
  3: 'الم',
  7: 'المص',
  10: 'الر',
  11: 'الر',
  12: 'الر',
  13: 'المر',
  14: 'الر',
  15: 'الر',
  19: 'كهيعص',
  20: 'طه',
  26: 'طسم',
  27: 'طس',
  28: 'طسم',
  29: 'الم',
  30: 'الم',
  31: 'الم',
  32: 'الم',
  36: 'يس',
  38: 'ص',
  40: 'حم',
  41: 'حم',
  42: 'حم • عسق',
  43: 'حم',
  44: 'حم',
  45: 'حم',
  46: 'حم',
  50: 'ق',
  68: 'ن',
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
    final req = await client.getUrl(
      Uri.parse('https://api.quran.com/api/v4/chapters/$surahNumber?language=ar'),
    );
    req.headers.set('User-Agent', 'Mathani/1.0');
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

/// Computes real structural insights directly from the Surah's offline V12 tree pack.
class _SurahInsights {
  const _SurahInsights({
    required this.nidaCounts,
    required this.categoryCounts,
    required this.totalNida,
    required this.refrainCount,
    required this.splitLongCount,
  });

  final Map<NidaKind, int> nidaCounts;
  final Map<AyahCategory, int> categoryCounts;
  final int totalNida;
  final int refrainCount;
  final int splitLongCount;

  static _SurahInsights fromSpec(SurahTreeSpec spec) {
    final nidas = <NidaKind, int>{};
    final cats = <AyahCategory, int>{};
    var refrains = 0;
    var splitLong = 0;

    void inspectSlot(TreeVerseSlot s) {
      if (s.nidaKind != null) {
        nidas[s.nidaKind!] = (nidas[s.nidaKind!] ?? 0) + 1;
      }
      if (s.category != null) {
        cats[s.category!] = (cats[s.category!] ?? 0) + 1;
      }
      if (s.refrainGroup != null) refrains++;
      if (s.clauses.length > 1 || s.warshClauses.length > 1) splitLong++;
    }

    for (final b in spec.branches) {
      for (final blk in b.blocks) {
        switch (blk) {
          case SingleBlock(:final slot):
            inspectSlot(slot);
          case ForkRowBlock(:final slots, :final leadSlot):
            if (leadSlot != null) inspectSlot(leadSlot);
            for (final s in slots) {
              inspectSlot(s);
            }
          case ContrastColumnsBlock():
            break;
        }
      }
    }

    final totalNida = nidas.values.fold<int>(0, (a, b) => a + b);
    return _SurahInsights(
      nidaCounts: nidas,
      categoryCounts: cats,
      totalNida: totalNida,
      refrainCount: refrains,
      splitLongCount: splitLong,
    );
  }
}

/// Rich editorial bottom sheet showcasing complete verified Surah details:
/// - Revelation place, order (via Quran.com numeric metadata with instant offline fallback)
/// - Basmalah & Huruf Muqatta'at status
/// - Exact 3-riwaya verse counts (Hafs, Warsh, Qalun) & page span
/// - Classical attested alternate names
/// - Central theme plaque & live thematic category breakdown
/// - Live divine calls (`النداءات`) found in the Surah
/// - Tappable story & thematic sections with summaries & exact verse ranges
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
      borderRadius: BorderRadius.vertical(top: Radius.circular(AtlasRadii.xl)),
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
    final insights = spec != null ? _SurahInsights.fromSpec(spec) : null;
    final otherNames = _kOtherSurahNamesAr[e.surahNumber];
    final muqattaat = _kMuqattaatBySurah[e.surahNumber];
    final qalunCount = e.qalunCount ?? e.warshCount;
    final countsDiffer = e.hafsCount != e.warshCount || e.hafsCount != qalunCount;
    final pageCount = (_apiMeta?.pageStart != null && _apiMeta?.pageEnd != null)
        ? (_apiMeta!.pageEnd! - _apiMeta!.pageStart! + 1)
        : null;
    final pageText = _apiMeta?.pageStart != null && _apiMeta?.pageEnd != null
        ? (pageCount == 1
            ? 'صفحة ${formatNum(_apiMeta!.pageStart!)}'
            : 'ص ${formatNum(_apiMeta!.pageStart!)}–${formatNum(_apiMeta!.pageEnd!)} (${formatNum(pageCount!)} ص)')
        : 'بداية ص ${formatNum(e.pageStart)}';

    final topCategories = insights == null
        ? const <MapEntry<AyahCategory, int>>[]
        : (insights.categoryCounts.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value)))
            .take(6)
            .toList();

    final topNidas = insights == null
        ? const <MapEntry<NidaKind, int>>[]
        : (insights.nidaCounts.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value)));

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          minChildSize: 0.55,
          maxChildSize: 0.94,
          builder: (ctx, scrollCtrl) => Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.borderStrong,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 18, 12),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: p.swatch(ThematicColorKey.deepGold).fill,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: p.brandAccent.withValues(alpha: 0.7),
                          width: 1.3,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        formatNum(e.surahNumber),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: p.brandAccent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  e.nameAr,
                                  overflow: TextOverflow.ellipsis,
                                  style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 20),
                                ),
                              ),
                              if (muqattaat != null) ...[
                                const SizedBox(width: 7),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: p.brandAccent.withValues(alpha: 0.14),
                                    borderRadius: AtlasRadii.pillBorder,
                                  ),
                                  child: Text(
                                    muqattaat,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: p.brandAccent,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 1),
                          Text(
                            spec != null && spec.subtitleAr.isNotEmpty
                                ? '${e.nameEn} • ${spec.subtitleAr}'
                                : '${e.nameEn} • ${e.isMadani ? 'سورة مدنية' : 'سورة مكية'} • الجزء ${formatNum(e.juzStart)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: Icon(Icons.close_rounded, color: p.textMuted),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: p.borderSubtle),
              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
                  children: [
                    // 1. Rich 2-column factual identity grid
                    _sectionTitle(p, 'بطاقة السورة التعريفية'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _infoTile(
                            p,
                            Icons.location_on_outlined,
                            'مكان النزول',
                            e.isMadani ? 'المدينة المنورة (مدنية)' : 'مكة المكرمة (مكية)',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _infoTile(
                            p,
                            Icons.format_list_numbered_rtl_rounded,
                            'الترتيب',
                            _apiMeta?.revelationOrder != null
                                ? 'المصحف ${formatNum(e.surahNumber)} • النزول ${formatNum(_apiMeta!.revelationOrder!)}'
                                : (_loadingApi
                                    ? 'المصحف ${formatNum(e.surahNumber)} • ...'
                                    : 'رقمها في المصحف ${formatNum(e.surahNumber)}'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _infoTile(
                            p,
                            Icons.menu_book_outlined,
                            'عدد الآيات (3 روايات)',
                            countsDiffer
                                ? 'حفص ${formatNum(e.hafsCount)} • ورش/قالون ${formatNum(qalunCount)}'
                                : '${formatNum(e.hafsCount)} آية في جميع الروايات',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _infoTile(
                            p,
                            Icons.auto_stories_outlined,
                            'الجزء والصفحات',
                            'الجزء ${formatNum(e.juzStart)} • $pageText',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _infoTile(
                            p,
                            Icons.wb_sunny_outlined,
                            'البسملة في بدايتها',
                            e.surahNumber == 9
                                ? 'بدون بسملة (سورة التوبة)'
                                : e.surahNumber == 1
                                    ? 'آية من السورة عند حفص'
                                    : 'مبدوءة بالبسملة',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _infoTile(
                            p,
                            Icons.account_tree_outlined,
                            'بناء الخريطة',
                            spec != null
                                ? '${formatNum(spec.branches.length)} مقاطع رئيسية'
                                : 'قيد التجهيز',
                          ),
                        ),
                      ],
                    ),

                    // 2. Attested classical alternate names
                    if (otherNames != null && otherNames.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _sectionTitle(p, 'أسماء أخرى مأثورة للسورة'),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: [
                          for (final n in otherNames)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5.5),
                              decoration: BoxDecoration(
                                color: p.bgElevated,
                                borderRadius: AtlasRadii.pillBorder,
                                border: Border.all(color: p.borderSubtle),
                              ),
                              child: Text(
                                n,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: p.textPrimary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],

                    // 3. Central Theme Manuscript Plaque
                    if (spec != null) ...[
                      const SizedBox(height: 18),
                      _sectionTitle(p, 'المحور الجامع وقصة السورة'),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: p.swatch(ThematicColorKey.deepGold).fill,
                          borderRadius: AtlasRadii.lgBorder,
                          border: Border.all(
                            color: p.brandAccent.withValues(alpha: p.isDark ? 0.42 : 0.52),
                            width: 1.1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              spec.centralThemeAr,
                              style: AtlasTypography.body(
                                p.swatch(ThematicColorKey.deepGold).text,
                                size: 14,
                                weight: FontWeight.w800,
                              ).copyWith(height: 1.6),
                            ),
                            if (insights != null &&
                                (insights.totalNida > 0 ||
                                    insights.refrainCount > 0 ||
                                    insights.splitLongCount > 0)) ...[
                              const SizedBox(height: 10),
                              Divider(height: 1, color: p.brandAccent.withValues(alpha: 0.25)),
                              const SizedBox(height: 9),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  if (insights.totalNida > 0)
                                    _miniStatPill(
                                      p,
                                      Icons.campaign_outlined,
                                      '${formatNum(insights.totalNida)} نداء إلهي',
                                    ),
                                  if (insights.refrainCount > 0)
                                    _miniStatPill(
                                      p,
                                      Icons.repeat_rounded,
                                      '${formatNum(insights.refrainCount)} موضع تكرار/فاصلة',
                                    ),
                                  if (insights.splitLongCount > 0)
                                    _miniStatPill(
                                      p,
                                      Icons.splitscreen_rounded,
                                      '${formatNum(insights.splitLongCount)} آيات طويلة مقسمة',
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],

                    // 4. Divine Calls (`النداءات`) inside this Surah
                    if (topNidas.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _sectionTitle(p, 'النداءات الإلهية في السورة'),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: [
                          for (final n in topNidas)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
                              decoration: BoxDecoration(
                                color: p.swatch(ThematicColorKey.amberOchre).fill,
                                borderRadius: AtlasRadii.pillBorder,
                                border: Border.all(
                                  color: p.swatch(ThematicColorKey.amberOchre).stroke.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Text(
                                '${n.key.labelAr} (${formatNum(n.value)})',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: p.swatch(ThematicColorKey.amberOchre).text,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],

                    // 5. Thematic Category Breakdown
                    if (topCategories.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _sectionTitle(p, 'توزيع الموضوعات داخل السورة'),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: [
                          for (final c in topCategories)
                            Builder(builder: (_) {
                              final sw = p.swatch(c.key.colorKey);
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: sw.fill,
                                  borderRadius: AtlasRadii.pillBorder,
                                  border: Border.all(color: sw.stroke.withValues(alpha: 0.42)),
                                ),
                                child: Text(
                                  '${c.key.labelAr} • ${formatNum(c.value)}',
                                  style: TextStyle(
                                    fontSize: 11.2,
                                    fontWeight: FontWeight.w800,
                                    color: sw.stroke,
                                  ),
                                ),
                              );
                            }),
                        ],
                      ),
                    ],

                    // 6. Tappable Stories & Sections Breakdown
                    if (spec != null) ...[
                      const SizedBox(height: 20),
                      _sectionTitle(
                        p,
                        'أبرز القصص والمقاطع (${formatNum(spec.branches.length)}) — اضغط للانتقال',
                      ),
                      const SizedBox(height: 8),
                      for (var i = 0; i < spec.branches.length; i++)
                        Builder(builder: (_) {
                          final b = spec.branches[i];
                          final r = widget.riwaya.usesMadani2 ? b.warshRange : b.hafsRange;
                          final vCount = (r.$2 - r.$1 + 1).clamp(1, 999);
                          final sw = p.swatch(b.colorKey);
                          return InkWell(
                            borderRadius: AtlasRadii.mdBorder,
                            onTap: () => Navigator.pop(ctx, b.branchId),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                              decoration: BoxDecoration(
                                color: p.bgElevated.withValues(alpha: p.isDark ? 0.55 : 0.65),
                                borderRadius: AtlasRadii.mdBorder,
                                border: Border.all(color: sw.stroke.withValues(alpha: 0.35)),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 26,
                                    height: 26,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: sw.fill,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: sw.stroke.withValues(alpha: 0.55)),
                                    ),
                                    child: Text(
                                      formatNum(i + 1),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: sw.stroke,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          b.titleAr,
                                          style: AtlasTypography.body(
                                            p.textPrimary,
                                            size: 13.5,
                                            weight: FontWeight.w800,
                                          ),
                                        ),
                                        if (b.hintAr.isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            b.hintAr,
                                            style: AtlasTypography.caption(
                                              p.textSecondary,
                                              weight: FontWeight.w500,
                                            ).copyWith(fontSize: 11.5, height: 1.45),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Directionality(
                                        textDirection: TextDirection.ltr,
                                        child: Text(
                                          '${formatNum(r.$1)}–${formatNum(r.$2)}',
                                          style: TextStyle(
                                            fontSize: 11.2,
                                            fontWeight: FontWeight.w800,
                                            color: p.brandAccent,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${formatNum(vCount)} آيات',
                                        style: TextStyle(
                                          fontSize: 9.8,
                                          fontWeight: FontWeight.w600,
                                          color: p.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                    ],

                    const SizedBox(height: 10),
                    Text(
                      'ترتيب النزول والصفحات: api.quran.com • المحاور والنداءات والقصص: مَثاني (محليًا دون إنترنت)',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 10, color: p.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(AtlasPalette p, String text) => Padding(
        padding: const EdgeInsets.only(right: 2),
        child: Text(text, style: AtlasTypography.sectionHeading(p.textMuted)),
      );

  Widget _infoTile(AtlasPalette p, IconData icon, String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
        decoration: BoxDecoration(
          color: p.bgElevated.withValues(alpha: p.isDark ? 0.55 : 0.68),
          borderRadius: AtlasRadii.mdBorder,
          border: Border.all(color: p.borderSubtle),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 16, color: p.brandPrimary),
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 9.8, fontWeight: FontWeight.w600, color: p.textMuted),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 11.4,
                      fontWeight: FontWeight.w800,
                      color: p.textPrimary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _miniStatPill(AtlasPalette p, IconData icon, String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: p.bgSurface.withValues(alpha: 0.72),
          borderRadius: AtlasRadii.pillBorder,
          border: Border.all(color: p.brandAccent.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12.5, color: p.brandAccent),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
          ],
        ),
      );
}
