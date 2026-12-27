import '../../domain/company_record.dart';
import '../../domain/company_industry.dart';
import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import 'package:bizconnect_mobile/features/networking/networking_api.dart';

import '../../../../app/theme/app_typography.dart';
import '../../../../core/auth/access_context.dart';

import 'package:bizconnect_mobile/features/auth/auth_api.dart';

import 'company_card_header.dart';

/// The company as its business card (design D): name, industry and address, the QR of the
/// digital card, the representative and the ways to share or scan a card.
class CompanyCard extends StatelessWidget {
  const CompanyCard({
    super.key,
    required this.company,
    required this.industries,
    required this.ownerName,
    required this.ownerEmail,
    required this.suspended,
  });
  final CompanyRecord company;
  final List<CompanyIndustry> industries;
  final String? ownerName;
  final String? ownerEmail;
  final bool suspended;

  @override
  Widget build(BuildContext context) {
    final companyId = (context.read<AuthBloc>().state.access as ResolvedAccess).scopeId!;
    final name = company.displayName;
    final place = [
      if (industries.isNotEmpty) industries.first.name,
      if (company.address.isNotEmpty) company.address.split(',').last.trim(),
    ].where((part) => part.isNotEmpty).join(' · ');
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(color: AppColors.card, borderRadius: AppRadius.xxl),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CompanyCardHeader(
                company: company,
                companyId: companyId,
                name: name,
                place: place,
                suspended: suspended,
              ),
              const SizedBox(height: 22),
              Text(
                ownerName ?? 'Chủ doanh nghiệp',
                style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 3),
              Text(
                [
                  'Người đại diện trên nền tảng',
                  if (company.email.isNotEmpty)
                    company.email
                  else if ((ownerEmail ?? '').isNotEmpty)
                    ownerEmail!,
                ].join(' · '),
                style: AppTypography.bodyMedium.copyWith(fontSize: 14),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () => showPersonalBusinessCard(context, companyId),
                      // Shrinks with large text instead of being cut in the pill.
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Chia sẻ danh thiếp'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(backgroundColor: AppColors.surface),
                    onPressed: () => context.push('$networkingCardsPath?scan=1'),
                    child: const Text('Quét mã'),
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
