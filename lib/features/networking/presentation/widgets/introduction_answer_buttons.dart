import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';

ButtonStyle introductionFilledButtonStyle() => FilledButton.styleFrom(
  minimumSize: const Size(0, 38),
  padding: const EdgeInsets.symmetric(horizontal: 16),
  textStyle: AppTypography.bodySemiBold.copyWith(fontSize: 14),
);

ButtonStyle introductionOutlineButtonStyle() => OutlinedButton.styleFrom(
  minimumSize: const Size(0, 38),
  padding: const EdgeInsets.symmetric(horizontal: 16),
  textStyle: AppTypography.bodySemiBold.copyWith(fontSize: 14),
);

/// Accept or decline an introduction addressed to the owner's company.
class IntroductionAnswerButtons extends StatelessWidget {
  const IntroductionAnswerButtons({super.key, required this.busy, required this.onRespond});
  final bool busy;
  final Future<void> Function(bool accept) onRespond;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      FilledButton(
        style: introductionFilledButtonStyle(),
        onPressed: busy ? null : () => onRespond(true),
        child: const Text('Nhận lời giới thiệu'),
      ),
      OutlinedButton(
        style: introductionOutlineButtonStyle(),
        onPressed: busy ? null : () => onRespond(false),
        child: const Text('Từ chối'),
      ),
    ],
  );
}
