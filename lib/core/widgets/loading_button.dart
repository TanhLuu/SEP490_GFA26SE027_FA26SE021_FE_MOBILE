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
    final color = variant == LoadingButtonVariant.primary
        ? Theme.of(context).filledButtonTheme.style?.foregroundColor?.resolve({}) ??
              AppColors.onPrimary
        : AppColors.primary;
    final child = loading
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: color),
              ),
              const SizedBox(width: 12),
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          )
        : Text(label, textAlign: TextAlign.center);
    final onTap = loading ? null : onPressed;

    return Semantics(
      button: true,
      enabled: onTap != null,
      label: loading ? '$label, đang xử lý' : null,
      excludeSemantics: loading,
      child: variant == LoadingButtonVariant.primary
          ? FilledButton(onPressed: onTap, child: child)
          : OutlinedButton(onPressed: onTap, child: child),
    );
  }
}
