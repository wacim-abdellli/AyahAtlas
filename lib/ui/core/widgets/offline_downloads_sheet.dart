import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../features/app_shell/view_models/app_view_model.dart';
import '../design_system/atlas_components.dart';
import '../design_system/atlas_tokens.dart';
import '../design_system/atlas_typography.dart';
import '../theme.dart';
import 'ayah_rosette.dart';

/// Full 114-Surah Offline Audio Downloads Manager for the active reciter & riwaya.
/// Shows real downloaded MP3 status, MB size, live byte progress, Cancel & Delete.
Future<void> showOfflineDownloadsSheet({
  required BuildContext context,
  required AppViewModel vm,
  required AtlasPalette palette,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: palette.bgCanvas,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _OfflineDownloadsBody(vm: vm, p: palette),
  );
}

class _OfflineDownloadsBody extends StatefulWidget {
  const _OfflineDownloadsBody({required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  State<_OfflineDownloadsBody> createState() => _OfflineDownloadsBodyState();
}

class _OfflineDownloadsBodyState extends State<_OfflineDownloadsBody> {
  String _query = '';
  int _filter = 0; // 0=All, 1=Downloaded, 2=Not downloaded

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.p;

  String _fmtMb(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (_, _) {
        final edId = 'mp3quran-${vm.activeReciter.readId}';
        final catalog = vm.surahCatalog;
        final downloadedCount = vm.downloadedSurahCount;
        final totalMb = _fmtMb(vm.downloadedTotalBytes);

        final q = _query.trim();
        final filtered = catalog.where((e) {
          final isDown = vm.isSurahDownloaded(e.surahNumber);
          if (_filter == 1 && !isDown) return false;
          if (_filter == 2 && isDown) return false;
          if (q.isEmpty) return true;
          return e.nameAr.contains(q) ||
              e.nameEn.toLowerCase().contains(q.toLowerCase()) ||
              e.surahNumber.toString() == q;
        }).toList();

        return Directionality(
          textDirection: TextDirection.rtl,
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.85,
            minChildSize: 0.55,
            maxChildSize: 0.96,
            builder: (ctx, scrollCtrl) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 4,
                          decoration: BoxDecoration(
                            color: p.borderSubtle,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'التلاوات بدون إنترنت',
                                  style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17.5),
                                ),
                                Text(
                                  '${vm.activeReciter.nameAr} • ${vm.riwaya.shortLabelAr}',
                                  style: AtlasTypography.caption(p.brandAccent, weight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                          AtlasPillBadge(
                            label: '${formatNum(downloadedCount)} / ${formatNum(114)} • ${formatNum(totalMb)} م.ب',
                            backgroundColor: p.bgSurface,
                            textColor: p.textSecondary,
                            fontSize: 10.5,
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(ctx),
                            icon: Icon(Icons.close, color: p.textMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        onChanged: (v) => setState(() => _query = v),
                        decoration: InputDecoration(
                          hintText: 'ابحث باسم السورة أو رقمها...',
                          prefixIcon: const Icon(Icons.search_rounded, size: 19),
                          isDense: true,
                          filled: true,
                          fillColor: p.bgSurface,
                          border: OutlineInputBorder(
                            borderRadius: AtlasRadii.mdBorder,
                            borderSide: BorderSide(color: p.borderSubtle),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: AtlasRadii.mdBorder,
                            borderSide: BorderSide(color: p.borderSubtle),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _filterChip(0, 'الكل (${formatNum(catalog.length)})'),
                          const SizedBox(width: 6),
                          _filterChip(1, 'محمّلة (${formatNum(downloadedCount)})'),
                          const SizedBox(width: 6),
                          _filterChip(2, 'تحتاج إنترنت'),
                        ],
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: p.borderSubtle),
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Text(
                            _filter == 1
                                ? 'لم تحمّل أي سورة لهذا القارئ بعد.'
                                : 'لا توجد سور مطابقة للبحث.',
                            style: AtlasTypography.body(p.textMuted, size: 13),
                          ),
                        )
                      : ListView.separated(
                          controller: scrollCtrl,
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => Divider(height: 1, color: p.borderSubtle),
                          itemBuilder: (_, idx) {
                            final entry = filtered[idx];
                            final key = AppViewModel.packKey(edId, entry.surahNumber);
                            final pack = vm.audioPacks[key];
                            final isDown = pack?.isComplete == true;
                            final isDownloading = vm.downloadingPackKey == key;
                            final progress = (isDownloading && vm.downloadTotal > 0)
                                ? (vm.downloadDone / vm.downloadTotal).clamp(0.0, 1.0)
                                : 0.0;

                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      AyahRosette(
                                        label: formatNum(entry.surahNumber),
                                        strokeColor: isDown ? p.success : p.brandAccent,
                                        fillColor: p.bgSurface,
                                        textColor: isDown ? p.success : p.textPrimary,
                                        size: 32,
                                      ),
                                      const SizedBox(width: 11),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              entry.nameAr,
                                              style: AtlasTypography.body(p.textPrimary, size: 14, weight: FontWeight.w700),
                                            ),
                                            Text(
                                              isDownloading
                                                  ? 'جارٍ التحميل: ${formatNum(_fmtMb(vm.downloadDone))} / ${formatNum(_fmtMb(vm.downloadTotal))} م.ب'
                                                  : (isDown
                                                      ? 'محمّلة • ${formatNum(_fmtMb(pack!.bytes))} م.ب (بدون إنترنت)'
                                                      : '${formatNum(entry.verseCountFor(vm.riwaya))} آية • تتطلب الإنترنت'),
                                              style: AtlasTypography.caption(
                                                isDown ? p.success : p.textMuted,
                                                weight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isDownloading)
                                        IconButton(
                                          tooltip: 'إيقاف التحميل',
                                          onPressed: vm.cancelAudioDownload,
                                          icon: Icon(Icons.stop_circle_outlined, color: p.error, size: 22),
                                        )
                                      else if (isDown)
                                        IconButton(
                                          tooltip: 'حذف الملف الصوتي',
                                          onPressed: () {
                                            HapticFeedback.selectionClick();
                                            vm.deleteSurahAudioByNumber(entry.surahNumber, nameAr: entry.nameAr);
                                          },
                                          icon: Icon(Icons.delete_outline_rounded, color: p.error, size: 20),
                                        )
                                      else
                                        FilledButton.tonalIcon(
                                          style: FilledButton.styleFrom(
                                            backgroundColor: p.bgElevated,
                                            foregroundColor: p.brandPrimary,
                                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                                            minimumSize: Size.zero,
                                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                                          ),
                                          onPressed: vm.downloadingPackKey == null
                                              ? () {
                                                  HapticFeedback.selectionClick();
                                                  vm.downloadSurahByNumber(entry.surahNumber, nameAr: entry.nameAr);
                                                }
                                              : null,
                                          icon: const Icon(Icons.download_rounded, size: 15),
                                          label: const Text('تحميل', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                                        ),
                                    ],
                                  ),
                                  if (isDownloading) ...[
                                    const SizedBox(height: 6),
                                    ClipRRect(
                                      borderRadius: AtlasRadii.pillBorder,
                                      child: LinearProgressIndicator(
                                        value: progress,
                                        minHeight: 4,
                                        backgroundColor: p.bgElevated,
                                        valueColor: AlwaysStoppedAnimation<Color>(p.brandPrimary),
                                      ),
                                    ),
                                  ],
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
      },
    );
  }

  Widget _filterChip(int idx, String label) {
    final active = _filter == idx;
    return InkWell(
      borderRadius: AtlasRadii.pillBorder,
      onTap: () => setState(() => _filter = idx),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: active ? p.brandPrimary : p.bgSurface,
          borderRadius: AtlasRadii.pillBorder,
          border: Border.all(color: active ? p.brandPrimary : p.borderSubtle),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: active ? p.brandPrimaryText : p.textSecondary,
          ),
        ),
      ),
    );
  }
}
