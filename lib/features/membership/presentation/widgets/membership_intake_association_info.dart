import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/bloc/load_bloc.dart';
import '../../domain/membership_repository.dart';
import '../bloc/association_profile_bloc.dart';

/// The existing read-only association profile, independent of loading its package offers.
class MembershipIntakeAssociationInfo extends StatelessWidget {
  const MembershipIntakeAssociationInfo({super.key, required this.association});

  final AssociationSummary association;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        AssociationProfileBloc(context.read<MembershipRepository>(), association.tenantId)
          ..add(LoadRequested()),
    child: BlocBuilder<AssociationProfileBloc, LoadState<AssociationProfile>>(
      builder: (context, state) {
        final profile = state.data;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (association.shortName.isNotEmpty)
              Text(association.shortName, style: AppTypography.bodyMedium),
            if (association.legalVerifiedAt.isNotEmpty)
              Text('Đã xác minh', style: AppTypography.caption),
            const SizedBox(height: AppSpacing.s3),
            Text('Giới thiệu', style: AppTypography.titleMedium),
            const SizedBox(height: AppSpacing.s2),
            if (state.loading) const LinearProgressIndicator(),
            if (state.failure != null) ...[
              const Text('Chưa tải được thông tin hiệp hội.'),
              TextButton(
                onPressed: state.loading
                    ? null
                    : () => context.read<AssociationProfileBloc>().add(LoadRequested()),
                child: const Text('Thử tải lại thông tin'),
              ),
            ],
            if (profile != null) ...[
              Text(
                profile.description.isEmpty
                    ? 'Hiệp hội chưa cập nhật phần giới thiệu.'
                    : profile.description,
                style: AppTypography.bodyMedium,
              ),
              if (profile.contactEmail.isNotEmpty)
                Text('Email: ${profile.contactEmail}', style: AppTypography.bodyMedium),
              if (profile.contactPhone.isNotEmpty)
                Text('Điện thoại: ${profile.contactPhone}', style: AppTypography.bodyMedium),
              if (profile.addressText.isNotEmpty)
                Text('Địa chỉ: ${profile.addressText}', style: AppTypography.bodyMedium),
            ],
          ],
        );
      },
    ),
  );
}
