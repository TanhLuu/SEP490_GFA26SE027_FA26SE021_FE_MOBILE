import '../../../company/domain/company_record.dart';
import '../../../company/domain/company_profile_snapshot.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/d_list.dart';
import '../../domain/networking_models.dart';

/// Only B2B identity and explicitly public Company fields. Private owner profiles are never read.
class PartnerCompanyDetails extends StatelessWidget {
  const PartnerCompanyDetails({
    super.key,
    required this.company,
    required this.profile,
    this.failed = false,
    required this.onRetry,
  });

  final CompanyProfile company;
  final CompanyProfileSnapshot? profile;
  final bool failed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final public = profile?.company ?? const CompanyRecord();
    String value(String key) => public.text(key).trim();
    final founded = DateTime.tryParse(value('foundedDate'));
    final description = value('description').isNotEmpty
        ? value('description')
        : (company.description ?? '').trim();
    final verified = public.verified == true;
    final contacts = <DFact>[
      if (value('representativeName').isNotEmpty)
        (
          icon: Icons.person_outline_rounded,
          label: 'Người đại diện',
          value: value('representativeName'),
          onTap: null,
        ),
      if (value('phone').isNotEmpty)
        (
          icon: Icons.call_outlined,
          label: 'Điện thoại',
          value: value('phone'),
          onTap: () => launchUrl(
            Uri(scheme: 'tel', path: value('phone').replaceAll(RegExp(r'[^+0-9]'), '')),
          ),
        ),
      if (value('email').isNotEmpty)
        (
          icon: Icons.mail_outline_rounded,
          label: 'Email',
          value: value('email'),
          onTap: () => launchUrl(Uri(scheme: 'mailto', path: value('email'))),
        ),
      if (value('address').isNotEmpty)
        (icon: Icons.place_outlined, label: 'Địa chỉ', value: value('address'), onTap: null),
    ];

    return _PartnerCompanyDetailsContent(
      failed: failed,
      onRetry: onRetry,
      public: public,
      verified: verified,
      description: description,
      founded: founded,
      contacts: contacts,
    );
  }
}

class _PartnerCompanyDetailsContent extends StatelessWidget {
  const _PartnerCompanyDetailsContent({
    required this.failed,
    required this.onRetry,
    required this.public,
    required this.verified,
    required this.description,
    required this.founded,
    required this.contacts,
  });

  final bool failed;
  final void Function() onRetry;
  final CompanyRecord public;
  final bool verified;
  final String description;
  final DateTime? founded;
  final List<({IconData icon, String label, void Function()? onTap, String value})> contacts;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final failed = this.failed;
    final onRetry = this.onRetry;
    final public = this.public;
    final verified = this.verified;
    final description = this.description;
    final founded = this.founded;
    final contacts = this.contacts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (failed) ...[
          const DHeading('Hồ sơ công khai'),
          Text(
            'Chưa tải được thông tin bổ sung của doanh nghiệp.',
            style: AppTypography.bodyMedium,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Thử lại'),
            ),
          ),
        ],
        if (!failed && public.hasValues) _PartnerCompanyDetailsSection(verified: verified),
        const DHeading('Giới thiệu doanh nghiệp'),
        DecoratedBox(
          decoration: BoxDecoration(color: AppColors.subtle, borderRadius: AppRadius.xl),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              description.isEmpty ? 'Doanh nghiệp chưa bổ sung giới thiệu công khai.' : description,
              style: AppTypography.bodyLarge,
            ),
          ),
        ),
        if (!failed && founded != null) ...[
          const DHeading('Thông tin doanh nghiệp'),
          DFactGroup([
            (
              icon: Icons.event_outlined,
              label: 'Ngày thành lập',
              value:
                  '${founded.day.toString().padLeft(2, '0')}/${founded.month.toString().padLeft(2, '0')}/${founded.year}',
              onTap: null,
            ),
          ]),
        ],
        if (!failed) ...[
          const DHeading('Thông tin liên hệ'),
          if (contacts.isEmpty)
            Text('Doanh nghiệp chưa công khai thông tin liên hệ.', style: AppTypography.bodyMedium)
          else ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Thông tin do doanh nghiệp lựa chọn công khai.',
                style: AppTypography.caption,
              ),
            ),
            DFactGroup(contacts),
          ],
        ],
      ],
    );
  }
}

class _PartnerCompanyDetailsSection extends StatelessWidget {
  const _PartnerCompanyDetailsSection({required this.verified});

  final bool verified;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final verified = this.verified;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        children: [
          Icon(
            verified ? Icons.verified_rounded : Icons.info_outline_rounded,
            size: 20,
            color: verified ? AppColors.primary : AppColors.textSecondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              verified ? 'Hồ sơ đã được nền tảng duyệt' : 'Chưa có xác nhận duyệt hồ sơ',
              style: AppTypography.bodySemiBold.copyWith(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
