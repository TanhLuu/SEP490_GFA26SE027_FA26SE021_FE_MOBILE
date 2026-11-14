import '../../domain/document_requirement.dart';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import '../bloc/business_registration_cubit.dart';

class BusinessRegistrationRegistrationDetailContent extends StatelessWidget {
  const BusinessRegistrationRegistrationDetailContent({
    super.key,
    required this.type,
    required this.state,
  });

  final DocumentRequirement type;

  final BusinessRegistrationState state;

  @override
  Widget build(BuildContext context) {
    final type = this.type;
    final state = this.state;
    return Builder(
      builder: (context) {
        final missing = state.missingDocumentTypes.any((x) => x.code == type.code);
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Icon(
                missing ? Icons.radio_button_unchecked_rounded : Icons.check_circle_rounded,
                size: 20,
                color: missing ? AppColors.warningText : AppColors.success,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(type.name)),
              Text(
                missing ? 'Chưa tải' : 'Đã tải',
                style: AppTypography.caption.copyWith(
                  color: missing ? AppColors.warningText : AppColors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
