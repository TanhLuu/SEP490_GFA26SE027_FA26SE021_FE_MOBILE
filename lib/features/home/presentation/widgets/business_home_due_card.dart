import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../membership/domain/membership_record.dart';

import 'package:bizconnect_mobile/features/payment/payment_api.dart';

/// The fee waiting for payment, on an ink card: association, package, and the way to pay.
class BusinessHomeDueCard extends StatelessWidget {
  const BusinessHomeDueCard({super.key, required this.member, required this.others});
  final MembershipRecord member;
  final int others;

  @override
  Widget build(BuildContext context) {
    final tenant = member.tenantName;
    final package = member.packageName;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s5),
      child: DecoratedBox(
        decoration: BoxDecoration(color: AppColors.inverse, borderRadius: AppRadius.xxl),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: AppColors.warning, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: AppSpacing.s2),
                  Expanded(
                    child: Text(
                      others > 0
                          ? 'Hội phí chờ thanh toán · và $others khoản khác'
                          : 'Hội phí chờ thanh toán',
                      style: AppTypography.caption.copyWith(color: AppColors.textInverseMuted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s3),
              Text(
                tenant.isEmpty ? 'Hiệp hội' : tenant,
                style: AppTypography.display.copyWith(color: AppColors.textInverse),
              ),
              if (package.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s1),
                Text(
                  package,
                  style: AppTypography.bodyMedium.copyWith(color: AppColors.textInverseMuted),
                ),
              ],
              const SizedBox(height: AppSpacing.s5),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.textInverse,
                        foregroundColor: AppColors.inverse,
                      ),
                      onPressed: () => context.go(paymentsPath),
                      child: const Text('Thanh toán'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s2),
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: AppColors.textInverse),
                    onPressed: () => context.push('/memberships/detail/${member.membershipId}'),
                    child: const Text('Chi tiết'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
