import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

enum LoadingButtonVariant { primary, outline }

/// Full-width button that shows an inline spinner and ignores taps while [loading].
class LoadingButton extends StatelessWidget {
  const LoadingButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.variant = LoadingButtonVariant.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final LoadingButtonVariant variant;

  @override
  Widget build(BuildContext context) {
    final style = variant == LoadingButtonVariant.primary
        ? Theme.of(context).filledButtonTheme.style
        : Theme.of(context).outlinedButtonTheme.style;
    final color =
        style?.foregroundColor?.resolve(loading ? {WidgetState.disabled} : <WidgetState>{}) ??
        (loading ? AppColors.textPlaceholder : AppColors.onPrimary);
    const progressSize = 18.0;
    const progressGap = 12.0;
    // Reserve the same space in both states so long labels keep their height and alignment.
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: progressSize,
          child: loading ? CircularProgressIndicator(strokeWidth: 2, color: color) : null,
        ),
        const SizedBox(width: progressGap),
        Flexible(child: Text(label, textAlign: TextAlign.center)),
        const SizedBox(width: progressSize + progressGap),
      ],
    );
    final onTap = loading ? null : onPressed;

    return Semantics(
      button: true,
      enabled: onTap != null,
      liveRegion: loading,
      label: loading ? '$label, đang xử lý' : null,
      excludeSemantics: loading,
      child: variant == LoadingButtonVariant.primary
          ? FilledButton(onPressed: onTap, child: child)
          : OutlinedButton(onPressed: onTap, child: child),
    );
  }
}
