import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

/// Centered, safe-area aware informational state (icon, title, message, actions). Used for neutral
/// states that are not errors, so it uses the primary/info palette rather than danger colors.
class StatusMessageView extends StatelessWidget {
  const StatusMessageView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actions = const [],
  });

  final IconData icon;
  final String title;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSpacing.maxFormWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.s6),
                Center(
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: AppColors.primarySubtle,
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.s4),
                      child: Icon(icon, size: 32, color: AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s6),
                Semantics(
                  header: true,
                  child: Text(title, style: AppTypography.titleMedium, textAlign: TextAlign.center),
                ),
                const SizedBox(height: AppSpacing.s3),
                Text(message, style: AppTypography.bodyMedium, textAlign: TextAlign.center),
                if (actions.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.s8),
                  for (final (index, action) in actions.indexed) ...[
                    if (index > 0) const SizedBox(height: AppSpacing.s3),
                    action,
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
