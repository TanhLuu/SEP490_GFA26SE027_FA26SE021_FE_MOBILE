import 'package:flutter/material.dart';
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(details.companyDisplayName, style: AppTypography.titleSmall),
        Text(
          details.verified ? 'Đã xác minh doanh nghiệp' : 'Chưa xác minh doanh nghiệp',
          style: AppTypography.caption,
        ),
        for (final field in fields)
          if (field.$2 != null && field.$2!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(field.$1, style: AppTypography.caption),
                  Text(field.$2!),
                ],
              ),
            ),
        if (details.description?.isNotEmpty == true)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s3),
            child: Text(details.description!),
          ),
      ],
    );
  }
}
