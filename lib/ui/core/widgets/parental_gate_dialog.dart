import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../theme.dart';

class ParentalChallenge {
  const ParentalChallenge({
    required this.a,
    required this.b,
    required this.questionAr,
    required this.answer,
    required this.choices,
  });

  final int a;
  final int b;
  final String questionAr;
  final int answer;
  final List<int> choices;

  static const _arabicNums = {
    2: 'اثنين',
    3: 'ثلاثة',
    4: 'أربعة',
    5: 'خمسة',
    6: 'ستة',
    7: 'سبعة',
    8: 'ثمانية',
    9: 'تسعة',
  };

  factory ParentalChallenge.generate({math.Random? rng}) {
    final r = rng ?? math.Random();
    final a = 3 + r.nextInt(7); // 3..9
    final b = 4 + r.nextInt(6); // 4..9
    final ans = a * b;
    final set = <int>{ans};
    while (set.length < 4) {
      final delta = (r.nextInt(5) + 1) * (r.nextBool() ? 1 : -1) * (r.nextBool() ? 1 : 2);
      final candidate = ans + delta;
      if (candidate > 4 && candidate != ans) set.add(candidate);
    }
    final list = set.toList()..shuffle(r);
    return ParentalChallenge(
      a: a,
      b: b,
      questionAr: 'كم حاصل ضرب ${_arabicNums[a]} في ${_arabicNums[b]}؟',
      answer: ans,
      choices: list,
    );
  }
}

/// Real COPPA / GDPR-K friendly math Parental Gate dialog before unlocking
/// sensitive settings, destructive resets, or external links.
Future<bool> showParentalGateDialog({
  required BuildContext context,
  required AtlasPalette palette,
  math.Random? rng,
}) async {
  var challenge = ParentalChallenge.generate(rng: rng);
  String? errorMsg;

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: palette.bgSurface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Row(
            children: [
              Icon(Icons.shield_outlined, color: palette.brandPrimary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'بوابة ولي الأمر',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: palette.textPrimary),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'للمتابعة وتأكيد أنك بالغ، أجب عن السؤال التالي:',
                style: TextStyle(fontSize: 13, color: palette.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: palette.bgElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.borderSubtle),
                ),
                child: Text(
                  challenge.questionAr,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: palette.textPrimary),
                ),
              ),
              const SizedBox(height: 14),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var row = 0; row < 2; row++) ...[
                    if (row > 0) const SizedBox(height: 8),
                    Row(
                      children: [
                        for (var col = 0; col < 2; col++) ...[
                          if (col > 0) const SizedBox(width: 8),
                          Expanded(
                            child: Builder(builder: (_) {
                              final opt = challenge.choices[row * 2 + col];
                              return FilledButton.tonal(
                                style: FilledButton.styleFrom(
                                  backgroundColor: palette.bgCanvas,
                                  foregroundColor: palette.brandPrimary,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(color: palette.borderSubtle),
                                  ),
                                ),
                                onPressed: () {
                                  if (opt == challenge.answer) {
                                    Navigator.pop(ctx, true);
                                  } else {
                                    setState(() {
                                      errorMsg = 'إجابة غير صحيحة — جرّب سؤالًا آخر.';
                                      challenge = ParentalChallenge.generate(rng: rng);
                                    });
                                  }
                                },
                                child: Text(
                                  formatNum(opt),
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                                ),
                              );
                            }),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
              if (errorMsg != null) ...[
                const SizedBox(height: 10),
                Text(
                  errorMsg!,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.red.shade700),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('إلغاء', style: TextStyle(color: palette.textMuted)),
            ),
          ],
        ),
      ),
    ),
  );
  return ok == true;
}
