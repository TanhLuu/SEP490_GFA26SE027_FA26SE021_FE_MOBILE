import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/loading_button.dart';

class SettingsSectionLabel extends StatelessWidget {
  const SettingsSectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s3, bottom: AppSpacing.s2),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: AppTypography.caption.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

/// Bordered surface grouping related rows, separated by dividers.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // The surface is a Material (not a colored DecoratedBox) so ListTile ink ripples stay visible.
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: AppRadius.lg,
        boxShadow: [AppColors.cardShadow],
      ),
      child: Material(
        color: AppColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.lg,
          side: BorderSide(color: AppColors.border),
        ),
        child: Column(
          children: [
            for (final (index, child) in children.indexed) ...[
              if (index > 0) const Divider(height: 1, indent: AppSpacing.s4),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

/// Navigation row (≥ 56px tall) with icon, title and optional subtitle.
class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minTileHeight: 56,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
      leading: DecoratedBox(
        decoration: const BoxDecoration(color: AppColors.primarySubtle, borderRadius: AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s2),
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
      ),
      title: Text(title, style: AppTypography.bodySemiBold),
      subtitle: subtitle == null ? null : Text(subtitle!, style: AppTypography.caption),
      trailing: onTap == null ? null : const Icon(Icons.chevron_right, color: AppColors.textMuted),
      onTap: onTap,
    );
  }
}

/// Label/value pair used in detail cards.
class DetailRow extends StatelessWidget {
  const DetailRow({super.key, required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4, vertical: AppSpacing.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.caption),
          const SizedBox(height: AppSpacing.s1),
          Text(value ?? 'Chưa cập nhật', style: AppTypography.bodyLarge),
        ],
      ),
    );
  }
}

/// Loading / error-with-retry / empty states for lists.
class ListStateView extends StatelessWidget {
  const ListStateView.loading({super.key})
    : icon = null,
      message = null,
      onRetry = null,
      loading = true;

  const ListStateView.message({super.key, required this.icon, required this.message, this.onRetry})
    : loading = false;

  final IconData? icon;
  final String? message;
  final VoidCallback? onRetry;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.s10),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s10, horizontal: AppSpacing.s4),
      child: Column(
        children: [
          Icon(icon, size: 40, color: AppColors.textMuted),
          const SizedBox(height: AppSpacing.s3),
          Text(message!, style: AppTypography.bodyMedium, textAlign: TextAlign.center),
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.s4),
            LoadingButton(
              label: 'Thử lại',
              variant: LoadingButtonVariant.outline,
              onPressed: onRetry,
            ),
          ],
        ],
      ),
    );
  }
}
