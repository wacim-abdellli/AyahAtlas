import 'package:flutter/material.dart';

import '../../../data/services/qua_word_timing_service.dart';
import '../../../data/services/word_timing_service.dart';
import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../features/app_shell/view_models/app_view_model.dart';
import '../design_system/atlas_tokens.dart';
import '../design_system/atlas_typography.dart';
import '../theme.dart';

/// Searchable, style-filtered, favorite-enabled Reciter Picker Sheet for the active riwaya.
/// Enforces CD-02 strictly: shows ONLY live-verified timed reciters matching `vm.riwaya`.
Future<void> showReciterPickerSheet({
  required BuildContext context,
  required AppViewModel vm,
  required AtlasPalette palette,
  bool switchAndReplay = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: palette.bgSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AtlasRadii.xl)),
    ),
    builder: (ctx) => _ReciterPickerBody(
      vm: vm,
      p: palette,
      switchAndReplay: switchAndReplay,
    ),
  );
}

class _ReciterPickerBody extends StatefulWidget {
  const _ReciterPickerBody({
    required this.vm,
    required this.p,
    required this.switchAndReplay,
  });

  final AppViewModel vm;
  final AtlasPalette p;
  final bool switchAndReplay;

  @override
  State<_ReciterPickerBody> createState() => _ReciterPickerBodyState();
}

class _ReciterPickerBodyState extends State<_ReciterPickerBody> {
  String _query = '';
  String _styleFilter = 'الكل'; // الكل, في QUA, خارج QUA, المفضلة, مرتل, مجود, معلم

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.p;

  bool _hasExactWordSync(int readId) =>
      kQuaSlugByReadId.containsKey(readId) ||
      kQuaStreamSlugByReadId.containsKey(readId) ||
      kQdcWordTimingIdByReadId.containsKey(readId);

  String _syncLabelFor(int readId) {
    if (kQuaSlugByReadId.containsKey(readId)) return 'دقيق • مباشر وبدون إنترنت';
    if (kQuaStreamSlugByReadId.containsKey(readId) ||
        kQdcWordTimingIdByReadId.containsKey(readId)) {
      return 'دقيق • بث مباشر';
    }
    return 'توقيت عادي للآية';
  }

  @override
  Widget build(BuildContext context) {
    final all = vm.availableReciters;
    final hasStyles = all.any((r) => r.styleAr != 'مرتل');
    final exactTotal = all.where((r) => _hasExactWordSync(r.readId)).length;
    final standardTotal = all.length - exactTotal;
    final normQ = normalizeArabicForSearch(_query);

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final filtered = all.where((r) {
          if (_styleFilter == 'دقيق بالكلمة' && !_hasExactWordSync(r.readId)) return false;
          if (_styleFilter == 'توقيت عادي' && _hasExactWordSync(r.readId)) return false;
          if (_styleFilter == 'المفضلة' && !vm.favoriteReciters.contains(r.readId)) return false;
          if (_styleFilter != 'الكل' &&
              _styleFilter != 'دقيق بالكلمة' &&
              _styleFilter != 'توقيت عادي' &&
              _styleFilter != 'المفضلة' &&
              r.styleAr != _styleFilter) {
            return false;
          }
          if (normQ.isNotEmpty && !normalizeArabicForSearch(r.nameAr).contains(normQ)) return false;
          return true;
        }).toList();

        int byFavThenName(ReciterInfo a, ReciterInfo b) {
          final af = vm.favoriteReciters.contains(a.readId) ? 0 : 1;
          final bf = vm.favoriteReciters.contains(b.readId) ? 0 : 1;
          return af != bf ? af.compareTo(bf) : a.nameAr.compareTo(b.nameAr);
        }

        final quaList = filtered.where((r) => _hasExactWordSync(r.readId)).toList()
          ..sort(byFavThenName);
        final otherList = filtered.where((r) => !_hasExactWordSync(r.readId)).toList()
          ..sort(byFavThenName);

        Widget buildSectionHeader({
          required IconData icon,
          required String title,
          required String subtitle,
          required Color accent,
        }) {
          return Container(
            margin: const EdgeInsets.fromLTRB(4, 10, 4, 6),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: p.isDark ? 0.14 : 0.10),
              borderRadius: AtlasRadii.mdBorder,
              border: Border.all(color: accent.withValues(alpha: 0.28)),
            ),
            child: Row(
              children: [
                Icon(icon, size: 17, color: accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: p.textPrimary),
                      ),
                      Text(
                        subtitle,
                        style: AtlasTypography.caption(p.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        Widget buildReciterTile(BuildContext ctx, ReciterInfo rec) {
          final selected = vm.activeReciter.readId == rec.readId;
          final isFav = vm.favoriteReciters.contains(rec.readId);
          final inQua = _hasExactWordSync(rec.readId);
          final syncColor = inQua ? p.brandAccent : p.textMuted;
          return ListTile(
            shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
            tileColor: selected ? p.swatch(ThematicColorKey.deepGold).fill : null,
            leading: CircleAvatar(
              radius: 19,
              backgroundColor: selected ? p.brandPrimary : p.bgElevated,
              child: Icon(
                selected ? Icons.graphic_eq_rounded : Icons.person_outline_rounded,
                color: selected ? p.brandPrimaryText : (inQua ? p.brandPrimary : p.textMuted),
                size: 19,
              ),
            ),
            title: Text(
              rec.nameAr,
              style: AtlasTypography.body(p.textPrimary, size: 14.5, weight: FontWeight.w700),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Wrap(
                spacing: 6,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${rec.styleAr} • ${vm.riwaya.shortLabelAr}',
                    style: AtlasTypography.caption(p.textMuted),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: syncColor.withValues(alpha: p.isDark ? 0.16 : 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _syncLabelFor(rec.readId),
                      style: TextStyle(
                        fontSize: 9.8,
                        fontWeight: FontWeight.w700,
                        color: inQua ? (p.isDark ? p.brandAccent : const Color(0xFF7A4F0B)) : p.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            trailing: IconButton(
              onPressed: () => vm.toggleFavoriteReciter(rec.readId),
              tooltip: isFav ? 'إزالة من المفضلة' : 'إضافة للمفضلة',
              icon: Icon(
                isFav ? Icons.star_rounded : Icons.star_border_rounded,
                color: isFav ? p.brandAccent : p.textMuted,
                size: 22,
              ),
            ),
            onTap: () {
              final prevVerse = vm.playingVerse;
              vm.setReciter(rec.readId);
              Navigator.pop(ctx);
              if (widget.switchAndReplay && prevVerse != null) {
                vm.playSurah(fromVerse: prevVerse);
              }
            },
          );
        }

        return Directionality(
          textDirection: TextDirection.rtl,
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.72,
            minChildSize: 0.45,
            maxChildSize: 0.92,
            builder: (ctx, scrollCtrl) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.borderSubtle,
                      borderRadius: AtlasRadii.pillBorder,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'قرّاء رواية ${vm.riwaya.shortLabelAr} (${formatNum(all.length)})',
                        style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'دقيق بالكلمة: ${formatNum(exactTotal)} • توقيت عادي: ${formatNum(standardTotal)} • ${formatNum(114)} سورة',
                        style: AtlasTypography.caption(p.textMuted),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        onChanged: (v) => setState(() => _query = v),
                        textDirection: TextDirection.rtl,
                        decoration: InputDecoration(
                          hintText: 'ابحث عن قارئ...',
                          prefixIcon: Icon(Icons.search_rounded, color: p.brandPrimary, size: 20),
                          filled: true,
                          fillColor: p.bgElevated,
                          contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                          border: OutlineInputBorder(
                            borderRadius: AtlasRadii.mdBorder,
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 32,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            for (final f in [
                              'الكل',
                              'دقيق بالكلمة',
                              'توقيت عادي',
                              'المفضلة',
                              if (hasStyles) 'مرتل',
                              if (hasStyles) 'مجود',
                              if (hasStyles) 'معلم',
                            ]) ...[
                              InkWell(
                                borderRadius: AtlasRadii.pillBorder,
                                onTap: () => setState(() => _styleFilter = f),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 13),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: _styleFilter == f ? p.brandPrimary : p.bgElevated,
                                    borderRadius: AtlasRadii.pillBorder,
                                  ),
                                  child: Text(
                                    f,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: _styleFilter == f ? p.brandPrimaryText : p.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: p.borderSubtle),
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Text(
                            _styleFilter == 'المفضلة'
                                ? 'اضغط على النجمة بجانب أي قارئ لحفظه هنا.'
                                : 'لا يوجد قارئ مطابق.',
                            style: AtlasTypography.body(p.textMuted, size: 13),
                          ),
                        )
                      : ListView(
                          controller: scrollCtrl,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          children: [
                            if (quaList.isNotEmpty) ...[
                              buildSectionHeader(
                                icon: Icons.verified_rounded,
                                title: 'مزامنة دقيقة كلمة بكلمة (${formatNum(quaList.length)})',
                                subtitle: 'يتتبع كل كلمة لحظة نطقها حرفًا بحرف',
                                accent: p.brandAccent,
                              ),
                              for (var i = 0; i < quaList.length; i++) ...[
                                buildReciterTile(ctx, quaList[i]),
                                if (i < quaList.length - 1)
                                  Divider(height: 1, indent: 56, color: p.borderSubtle),
                              ],
                            ],
                            if (otherList.isNotEmpty) ...[
                              buildSectionHeader(
                                icon: Icons.schedule_rounded,
                                title: 'مزامنة عادية للآيات (${formatNum(otherList.length)})',
                                subtitle: 'يضبط بداية ونهاية الآية بدقة مع تقدير الكلمات',
                                accent: p.textMuted,
                              ),
                              for (var i = 0; i < otherList.length; i++) ...[
                                buildReciterTile(ctx, otherList[i]),
                                if (i < otherList.length - 1)
                                  Divider(height: 1, indent: 56, color: p.borderSubtle),
                              ],
                            ],
                          ],
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
