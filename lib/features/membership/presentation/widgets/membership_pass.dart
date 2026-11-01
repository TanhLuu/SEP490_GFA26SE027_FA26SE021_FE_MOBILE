import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

/// Membership identity, status, facts and existing actions on one quiet surface.
class MembershipPass extends StatelessWidget {
  const MembershipPass({
    super.key,
    required this.associationName,
    required this.statusLabel,
    required this.active,
    this.band = const [],
    required this.stub,
    this.stubOnBrand = false,
    this.onTap,
  });

  final String associationName;
  final String statusLabel;
  final bool active;
  final List<Widget> band;
  final Widget stub;
  final bool stubOnBrand;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pass = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpacing.s3,
                runSpacing: AppSpacing.s2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('HỘI VIÊN', style: AppTypography.eyebrow),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: active ? AppColors.successSurface : AppColors.subtle,
                      borderRadius: AppRadius.xs,
                    ),
                    child: Text(
                      statusLabel,
                      style: AppTypography.caption.copyWith(
                        fontWeight: FontWeight.w600,
                        color: active ? AppColors.successText : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s2),
              Text(associationName, style: AppTypography.titleMedium),
              ...band,
            ],
          ),
        ),
        if (stubOnBrand)
          ColoredBox(
            color: AppColors.membershipFooter,
            child: DefaultTextStyle.merge(
              style: TextStyle(color: AppColors.membershipInk),
              child: IconTheme.merge(
                data: IconThemeData(color: AppColors.membershipInk),
                child: stub,
              ),
            ),
          )
        else
          stub,
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s3),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.xl,
          side: BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? pass : InkWell(onTap: onTap, child: pass),
      ),
    );
  }
}

/// Facts wrap on small screens and at large text sizes without losing their labels.
class PassFacts extends StatelessWidget {
  const PassFacts(this.facts, {super.key});
  final List<(String label, String value)> facts;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.s4),
    child: LayoutBuilder(
      builder: (context, bounds) {
        final stacked = bounds.maxWidth < 280 || MediaQuery.textScalerOf(context).scale(14) > 18;
        return Wrap(
          spacing: AppSpacing.s4,
          runSpacing: AppSpacing.s3,
          children: [
            for (final (label, value) in facts)
              SizedBox(
                width: stacked ? bounds.maxWidth : (bounds.maxWidth - AppSpacing.s4) / 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppTypography.caption),
                    const SizedBox(height: AppSpacing.s1),
                    Text(
                      value,
                      style: AppTypography.bodySemiBold.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    ),
  );
}
