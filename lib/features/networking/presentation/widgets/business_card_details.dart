import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/date_format.dart' show displayValue;
import '../../domain/networking_models.dart';

class BusinessCardDetails extends StatelessWidget {
  const BusinessCardDetails({super.key, required this.details});
  final CardPreview details;
  @override
  Widget build(BuildContext context) {
    final fields = <(String, String?)>[
      ('Người đại diện', details.representativeName),
      ('Tên pháp lý', details.legalName),
      ('Mã số thuế', details.taxId),
      ('Ngành nghề', details.industries.isEmpty ? null : details.industries.join(', ')),
      ('Email doanh nghiệp', details.email),
      ('Điện thoại doanh nghiệp', details.phone),
      ('Địa chỉ', details.address),
      ('Ngày thành lập', details.foundedDate == null ? null : displayValue(details.foundedDate!)),
    ];
    final shown = [
      for (final field in fields)
        if (field.$2 != null && field.$2!.isNotEmpty) field,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(color: AppColors.inverse, borderRadius: AppRadius.xl),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DANH THIẾP DOANH NGHIỆP',
                  style: AppTypography.eyebrow.copyWith(color: AppColors.textInverseMuted),
                ),
                const SizedBox(height: AppSpacing.s2),
                Text(
                  details.companyDisplayName,
                  style: AppTypography.display.copyWith(color: AppColors.textInverse),
                ),
                const SizedBox(height: AppSpacing.s1),
                Text(
                  details.verified ? 'Đã xác minh doanh nghiệp' : 'Chưa xác minh doanh nghiệp',
                  style: AppTypography.caption.copyWith(
                    color: details.verified ? AppColors.accentOnDark : AppColors.textInverseMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s3),
        for (final (index, field) in shown.indexed) ...[
          if (index > 0) Divider(height: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(field.$1, style: AppTypography.caption),
                const SizedBox(height: 2),
                Text(field.$2!, style: AppTypography.bodyLarge),
              ],
            ),
          ),
        ],
        if (details.description?.isNotEmpty == true)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s3),
            child: Text(details.description!, style: AppTypography.bodyMedium),
          ),
      ],
    );
  }
}
