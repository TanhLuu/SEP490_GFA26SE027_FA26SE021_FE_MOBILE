import '../../domain/package_offer.dart';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/record_widgets.dart';

class MembershipIntakeSection extends StatelessWidget {
  const MembershipIntakeSection({super.key, required this.package});

  final PackageOffer package;

  @override
  Widget build(BuildContext context) {
    final package = this.package;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: const BorderRadius.all(Radius.circular(16)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      package.name,
                      style: AppTypography.bodyLarge.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    factValue('price', package.price),
                    style: AppTypography.bodyLarge.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'Mỗi kỳ · ${factValue('billingCycle', package.billingCycle)}',
                style: AppTypography.caption,
              ),
              if (package.description.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(package.description, style: AppTypography.bodyMedium),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
