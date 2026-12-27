import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';

import '../../../../core/error/app_failure.dart';

import '../../../../core/widgets/inline_alert.dart';

class FailureNotice extends StatelessWidget {
  const FailureNotice({super.key, required this.failure, required this.message, this.onRetry});
  final AppFailure failure;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      InlineAlert(tone: failure.standing ? AlertTone.warning : AlertTone.danger, message: message),
      if (onRetry != null && !failure.standing)
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s2),
          child: OutlinedButton(onPressed: onRetry, child: const Text('Thử lại')),
        ),
    ],
  );
}
