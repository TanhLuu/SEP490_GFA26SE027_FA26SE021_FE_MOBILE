import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import 'app_ui_helpers.dart';
import 'fade_slide_in.dart';

/// A section of a page (design D): its heading (title, description, trailing action) stands
/// on the page, the content sits below on one quiet fill with rounded corners.
class AppPanel extends StatelessWidget {
  const AppPanel({
    super.key,
    this.title,
    this.description,
    this.trailing,
    this.actions = const [],
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(18, 16, 18, 18),
    this.onTap,
  });

  final String? title;
  final String? description;
  final Widget? trailing;
  final List<Widget> actions;
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final hasHeader = title != null || trailing != null;
    final hasBody = children.isNotEmpty || actions.isNotEmpty;
    final body = Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ...spaced(children, AppSpacing.s3),
          if (actions.isNotEmpty) ...[
            if (children.isNotEmpty) const SizedBox(height: AppSpacing.s4),
            Wrap(spacing: AppSpacing.s2, runSpacing: AppSpacing.s2, children: actions),
          ],
        ],
      ),
    );
    return FadeSlideIn(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasHeader)
              Padding(
                padding: EdgeInsets.only(top: 10, bottom: hasBody ? 8 : 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (title != null)
                            Semantics(
                              header: true,
                              child: Text(title!, style: AppTypography.sectionTitle),
                            ),
                          if (description != null && description!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                description!,
                                style: AppTypography.bodyMedium.copyWith(fontSize: 14),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (trailing != null) ...[const SizedBox(width: AppSpacing.s3), trailing!],
                  ],
                ),
              ),
            if (hasBody)
              DecoratedBox(
                decoration: BoxDecoration(color: AppColors.card, borderRadius: AppRadius.xl),
                child: Material(
                  type: MaterialType.transparency,
                  borderRadius: AppRadius.xl,
                  clipBehavior: Clip.antiAlias,
                  child: onTap == null ? body : InkWell(onTap: onTap, child: body),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
