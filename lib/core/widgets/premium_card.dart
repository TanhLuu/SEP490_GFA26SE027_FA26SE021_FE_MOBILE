import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';

/// The app's signature block: deep emerald lit from the top right, a fine gold frame inset from
/// the edge and a soft emerald shadow. Text, icons and buttons inside take the card's own cream
/// and gold, so a page can put its lead block (membership, business card, profile) on it as is.
class PremiumCard extends StatelessWidget {
  const PremiumCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(18, 16, 18, 16),
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;

  /// Inside the gold frame.
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// Read for the whole card when it is tappable.
  final String? semanticLabel;

  static const radius = 22.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cream = AppColors.creamOnCard;
    final framed = Container(
      margin: const EdgeInsets.all(10),
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius - 7),
        border: Border.all(color: AppColors.goldHairline),
      ),
      child: child,
    );
    final card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: RadialGradient(
          center: const Alignment(1, -1),
          radius: 1.5,
          colors: AppColors.memberCardGradient,
          stops: const [0, .55, 1],
        ),
        boxShadow: AppColors.floatingShadow,
      ),
      child: Theme(
        data: theme.copyWith(
          iconTheme: theme.iconTheme.copyWith(color: cream),
          dividerTheme: theme.dividerTheme.copyWith(color: AppColors.goldHairline),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: cream,
              foregroundColor: const Color(0xFF0F3B2E),
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              textStyle: AppTypography.button.copyWith(fontSize: 14.5),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: cream,
              backgroundColor: Colors.transparent,
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              side: const BorderSide(color: AppColors.goldOnCard),
              textStyle: AppTypography.button.copyWith(fontSize: 14.5),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(foregroundColor: AppColors.goldOnCard),
          ),
          iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: cream)),
        ),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: cream),
          child: Material(
            type: MaterialType.transparency,
            child: onTap == null
                ? framed
                : InkWell(
                    borderRadius: BorderRadius.circular(radius),
                    splashColor: AppColors.onBrandHairline,
                    onTap: onTap,
                    child: framed,
                  ),
          ),
        ),
      ),
    );
    if (onTap == null || semanticLabel == null) return card;
    return Semantics(button: true, label: semanticLabel, excludeSemantics: true, child: card);
  }
}
