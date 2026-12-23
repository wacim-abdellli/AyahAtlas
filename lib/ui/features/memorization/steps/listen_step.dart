import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/services/qua_word_timing_service.dart';
import '../../../../data/services/word_timing_service.dart';
import '../../../../domain/models/quran_models.dart';
import '../../../../domain/use_cases/branch_quiz_engine.dart';
import '../../../../domain/use_cases/fsrs_and_recall.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/ayah_rosette.dart';
import '../../../core/widgets/ayah_visual_cue.dart';
import '../../app_shell/view_models/app_view_model.dart';

/// Step 2 — «استمع» (Immersive Focus Audio Sanctuary).
/// Uses dual coding (audio + Naqsh cue + glowing spotlight), calm dimming of
/// inactive verses, real Play/Pause/Prev/Next/Stop controls, and tactile
/// 3-bead oral-repetition momentum tracking.
class ListenBranchStep extends StatelessWidget {
  const ListenBranchStep({
    super.key,
    required this.vm,
    required this.palette,
    required this.branch,
    required this.branchVerses,
    required this.swatch,
    required this.oralReps,
    required this.onTapOralRep,
  });

  final AppViewModel vm;
  final AtlasPalette palette;
  final TreeBranch branch;
  final List<CanonicalVerse> branchVerses;
  final ThematicSwatch swatch;
  final int oralReps;
  final VoidCallback onTapOralRep;

  void _openReciterPicker(BuildContext context, bool isBranchPlaying) {
    final p = palette;
    final reciters = vm.availableReciters;
    var query = '';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final q = query.trim();
          final filtered = q.isEmpty
              ? reciters
              : reciters
                  .where((r) => r.nameAr.contains(q) || r.styleAr.contains(q))
                  .toList();
          bool hasExactSync(int id) =>
              kQuaSlugByReadId.containsKey(id) ||
              kQuaStreamSlugByReadId.containsKey(id) ||
              kQdcWordTimingIdByReadId.containsKey(id);
          String syncText(int id) {
            if (kQuaSlugByReadId.containsKey(id)) return 'دقيق • مباشر وبدون إنترنت';
            if (kQuaStreamSlugByReadId.containsKey(id) ||
                kQdcWordTimingIdByReadId.containsKey(id)) {
              return 'دقيق • بث مباشر';
            }
            return 'توقيت عادي للآية';
          }
          final quaList = filtered.where((r) => hasExactSync(r.readId)).toList();
          final otherList = filtered.where((r) => !hasExactSync(r.readId)).toList();

          Widget tile(ReciterInfo r) {
            final selected = r.readId == vm.activeReciter.readId;
            final isQ = hasExactSync(r.readId);
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 6),
              leading: Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? p.brandPrimary : (isQ ? p.brandAccent : p.textMuted),
              ),
              title: Text(
                r.nameAr,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
              subtitle: Text(
                '${r.styleAr} • ${syncText(r.readId)}',
                style: TextStyle(
                  fontSize: 10.5,
                  color: isQ ? (p.isDark ? p.brandAccent : const Color(0xFF7A4F0B)) : p.textMuted,
                ),
              ),
              onTap: () {
                HapticFeedback.selectionClick();
                vm.setReciter(r.readId);
                Navigator.pop(ctx);
                if (isBranchPlaying) {
                  vm.playBranch(branch);
                }
              },
            );
          }

          Widget header(String label, Color accent, IconData icon) => Container(
                margin: const EdgeInsets.only(top: 10, bottom: 4),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: p.isDark ? 0.14 : 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(icon, size: 15, color: accent),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: p.textPrimary),
                    ),
                  ],
                ),
              );

          return Directionality(
            textDirection: TextDirection.rtl,
            child: DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.65,
              minChildSize: 0.42,
              maxChildSize: 0.90,
              builder: (_, scrollCtrl) => Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: p.borderSubtle,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'اختر القارئ (${vm.riwaya.shortLabelAr} • ${formatNum(reciters.length)})',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: p.textPrimary),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      onChanged: (v) => setSheetState(() => query = v),
                      decoration: InputDecoration(
                        hintText: 'ابحث باسم القارئ...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 19),
                        isDense: true,
                        filled: true,
                        fillColor: p.bgElevated,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView(
                        controller: scrollCtrl,
                        children: [
                          if (quaList.isNotEmpty) ...[
                            header(
                              'مزامنة دقيقة كلمة بكلمة (${formatNum(quaList.length)})',
                              p.brandAccent,
                              Icons.verified_rounded,
                            ),
                            for (final r in quaList) tile(r),
                          ],
                          if (otherList.isNotEmpty) ...[
                            header(
                              'مزامنة عادية للآيات (${formatNum(otherList.length)})',
                              p.textMuted,
                              Icons.schedule_rounded,
                            ),
                            for (final r in otherList) tile(r),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final audioRes = vm.audioResolution;
    final range = vm.isWarsh ? branch.warshRange : branch.hafsRange;
    final cueMap = extractBranchCueMap(branch, isWarsh: vm.isWarsh);
    final playingNum = vm.playingVerse;
    final isBranchPlaying =
        playingNum != null && playingNum >= range.$1 && playingNum <= range.$2;
    final activeIdx = isBranchPlaying
        ? branchVerses.indexWhere((v) => v.verseNumber == playingNum).clamp(0, branchVerses.length - 1)
        : 0;
    final focusVerse = branchVerses.isNotEmpty ? branchVerses[activeIdx] : null;
    final progressFrac = branchVerses.isEmpty
        ? 0.0
        : (isBranchPlaying ? (activeIdx + 1) / branchVerses.length : 0.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!audioRes.available)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.swatch(ThematicColorKey.amberOchre).fill,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.swatch(ThematicColorKey.amberOchre).stroke),
            ),
            child: Text(
              audioRes.reasonAr,
              style: TextStyle(
                fontSize: 12.5,
                color: p.swatch(ThematicColorKey.amberOchre).text,
              ),
            ),
          ),

        // Hero Focus Listening Sanctuary Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.alphaBlend(
                  Colors.white.withValues(alpha: p.isDark ? 0.05 : 0.65),
                  isBranchPlaying ? swatch.fill : p.bgSurface,
                ),
                isBranchPlaying ? swatch.fill : p.bgSurface,
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isBranchPlaying ? p.brandAccent : p.borderSubtle,
              width: isBranchPlaying ? 1.8 : 1.1,
            ),
            boxShadow: isBranchPlaying
                ? [
                    BoxShadow(
                      color: p.brandAccent.withValues(alpha: 0.22),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            children: [
              // Status header with circular verse-progress ring
              Row(
                children: [
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: progressFrac > 0 ? progressFrac : 0.06,
                          strokeWidth: 3.2,
                          backgroundColor: p.bgElevated,
                          color: isBranchPlaying ? p.brandAccent : swatch.stroke.withValues(alpha: 0.5),
                        ),
                        Text(
                          focusVerse != null ? formatNum(focusVerse.verseNumber) : '—',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: p.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isBranchPlaying
                              ? (vm.isAudioPaused
                                  ? 'تلاوة متوقفة مؤقتًا'
                                  : 'تلاوة مركّزة • آية ${formatNum(activeIdx + 1)} من ${formatNum(branchVerses.length)}')
                              : 'جاهز للاستماع والتركيز',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: p.textPrimary,
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => _openReciterPicker(context, isBranchPlaying),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.record_voice_over_rounded, size: 12.5, color: p.brandAccent),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    vm.activeReciter.nameAr,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: p.brandAccent,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Icon(Icons.expand_more_rounded, size: 15, color: p.brandAccent),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (focusVerse != null && cueMap[focusVerse.verseNumber] != null)
                    AyahVisualCue(
                      kind: cueMap[focusVerse.verseNumber]!,
                      color: swatch.stroke,
                      backgroundColor: p.bgSurface,
                      size: 36,
                      stickerMode: true,
                    ),
                ],
              ),

              if (focusVerse != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: p.bgSurface.withValues(alpha: p.isDark ? 0.55 : 0.78),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: (isBranchPlaying ? p.brandAccent : swatch.stroke).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    stripTrailingMarkerForDisplay(focusVerse.textUthmani),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: vm.riwaya.fontFamily,
                      fontSize: 22.5 * vm.fontScale,
                      height: 1.95,
                      color: p.textPrimary,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 14),

              // Transport controls (Prev / Play-Pause / Next / Stop)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.outlined(
                    tooltip: 'الآية السابقة',
                    onPressed: focusVerse != null && activeIdx > 0
                        ? () => vm.playVerse(branchVerses[activeIdx - 1].verseNumber)
                        : null,
                    icon: const Icon(Icons.chevron_left_rounded, size: 22),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: isBranchPlaying ? p.brandPrimary : swatch.stroke,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    ),
                    onPressed: () {
                      if (isBranchPlaying) {
                        vm.togglePlayPause();
                      } else {
                        vm.playBranch(branch);
                      }
                    },
                    icon: Icon(
                      isBranchPlaying
                          ? (vm.isAudioPaused ? Icons.play_arrow_rounded : Icons.pause_rounded)
                          : Icons.play_arrow_rounded,
                      size: 22,
                    ),
                    label: Text(
                      isBranchPlaying
                          ? (vm.isAudioPaused ? 'استئناف' : 'إيقاف مؤقت')
                          : 'استمع للفرع',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton.outlined(
                    tooltip: 'الآية التالية',
                    onPressed: focusVerse != null && activeIdx < branchVerses.length - 1
                        ? () => vm.playVerse(branchVerses[activeIdx + 1].verseNumber)
                        : null,
                    icon: const Icon(Icons.chevron_right_rounded, size: 22),
                  ),
                  if (isBranchPlaying) ...[
                    const SizedBox(width: 6),
                    IconButton.outlined(
                      tooltip: 'إيقاف التلاوة',
                      style: IconButton.styleFrom(
                        foregroundColor: p.swatch(ThematicColorKey.terracotta).stroke,
                        side: BorderSide(
                          color: p.swatch(ThematicColorKey.terracotta).stroke.withValues(alpha: 0.6),
                        ),
                      ),
                      onPressed: vm.stopAudio,
                      icon: const Icon(Icons.stop_rounded, size: 20),
                    ),
                  ],
                ],
              ),

              const SizedBox(height: 10),

              // Compact Speed & Repeat controls
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _pillControl(
                    icon: Icons.speed_rounded,
                    label: 'السرعة ${vm.playbackRate}×',
                    onTap: vm.cyclePlaybackRate,
                    p: p,
                  ),
                  const SizedBox(width: 8),
                  _pillControl(
                    icon: Icons.repeat_rounded,
                    label: 'التكرار ×${formatNum(vm.repeatCount)}',
                    onTap: vm.cycleRepeat,
                    p: p,
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Tactile Oral-Repetition Beads (Production Effect!)
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            HapticFeedback.selectionClick();
            onTapOralRep();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: oralReps >= 3 ? swatch.fill : p.bgSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: oralReps >= 3 ? swatch.stroke : p.borderSubtle,
                width: oralReps >= 3 ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  oralReps >= 3 ? Icons.check_circle_rounded : Icons.record_voice_over_outlined,
                  size: 18,
                  color: swatch.stroke,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    oralReps >= 3
                        ? 'أتممت 3 تلاوات جهرية • جاهز للاسترجاع!'
                        : 'ردّدتُ المقطع بصوتي (${formatNum(oralReps)}/${formatNum(3)})',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: swatch.text),
                  ),
                ),
                const SizedBox(width: 10),
                for (var d = 0; d < 3; d++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: d < oralReps ? 12 : 9,
                    height: d < oralReps ? 12 : 9,
                    margin: const EdgeInsets.symmetric(horizontal: 2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: d < oralReps ? p.brandAccent : p.borderSubtle,
                    ),
                  ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),
        Text(
          'آيات المقطع (اضغط أي آية للاستماع إليها)',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.textMuted),
        ),
        const SizedBox(height: 8),

        // Spotlight Ayah List (inactive verses gently dimmed when audio plays!)
        for (final v in branchVerses)
          Builder(builder: (context) {
            final isPlaying = playingNum == v.verseNumber;
            final dim = isBranchPlaying && !isPlaying;
            final cue = cueMap[v.verseNumber];
            return AnimatedOpacity(
              duration: const Duration(milliseconds: 220),
              opacity: dim ? 0.56 : 1.0,
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: isPlaying ? swatch.fill : p.bgSurface,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => vm.playVerse(v.verseNumber),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isPlaying ? p.brandAccent : p.borderSubtle,
                          width: isPlaying ? 1.8 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          AyahRosette(
                            label: formatNum(v.verseNumber),
                            strokeColor: isPlaying ? p.brandAccent : p.brandAccent.withValues(alpha: 0.7),
                            fillColor: p.bgCanvas,
                            textColor: p.brandAccent,
                            size: 27,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              stripTrailingMarkerForDisplay(v.textUthmani),
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontFamily: vm.riwaya.fontFamily,
                                fontSize: 19.5 * vm.fontScale,
                                height: 1.85,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                          if (cue != null) ...[
                            const SizedBox(width: 8),
                            AyahVisualCue(
                              kind: cue,
                              color: swatch.stroke,
                              backgroundColor: p.bgSurface,
                              size: 28,
                              stickerMode: true,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _pillControl({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required AtlasPalette p,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: p.bgElevated,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: p.borderSubtle),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: p.textSecondary),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}
