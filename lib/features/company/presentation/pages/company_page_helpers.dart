import '../../domain/company_record.dart';
import '../../domain/company_industry.dart';
import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../../core/error/failure_messages.dart';
import '../../../../core/widgets/confirm_sheet.dart';

import '../../../../core/widgets/record_form.dart';

import 'package:bizconnect_mobile/features/auth/auth_api.dart';

import '../bloc/company_bloc.dart';
import '../bloc/verification_bloc.dart';

import '../company_fields.dart';
import '../company_routes.dart';
import '../widgets/company_avatar.dart';

import 'package:file_picker/file_picker.dart';
import '../widgets/industry_selector.dart';
import '../widgets/public_profile_settings.dart';

import 'company_profile_page.dart';
import '../widgets/company_section.dart';
import '../widgets/company_details.dart';
import '../widgets/public_company_preview.dart';

/// Picks a PNG/JPEG (≤ 2 MB) and uploads it as the company logo.
Future<void> companyPickLogo(BuildContext context) async {
  final bloc = context.read<CompanyBloc>();
  final messenger = ScaffoldMessenger.of(context);
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: const ['png', 'jpg', 'jpeg'],
  );
  if (file == null) return;
  final size = await file.length() ?? 0;
  if (size == 0 || size > 2 * 1024 * 1024) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Logo phải có nội dung và không quá 2 MB.')),
    );
    return;
  }
  final bytes = await file.readAsBytes();
  await bloc.ask(CompanySetLogoRequested(file.name, bytes));
  CompanyAvatar.forget(bloc.companyId);
  if (bloc.state.failure == null) {
    messenger.showSnackBar(const SnackBar(content: Text('Đã cập nhật logo.')));
  }
}

/// A plain row of the company page (design D): label and chevron over a hairline.
/// Opens the company's full profile (details, contacts, introduction, industries and the
/// public page settings) on its own page, with the same blocs as the tab.
void companyOpenProfile(BuildContext context) {
  final company = context.read<CompanyBloc>();
  final verification = context.read<VerificationBloc>();
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: company),
          BlocProvider.value(value: verification),
        ],
        child: const CompanyProfilePage(),
      ),
    ),
  );
}

List<Widget> companyProfileSections(BuildContext context, CompanyState state) {
  final bloc = context.read<CompanyBloc>();
  final company = state.profile?.company ?? const CompanyRecord();
  final industries = state.profile?.industries ?? const <CompanyIndustry>[];
  final owner = context.watch<AuthBloc>().state.account;
  final hasLogo = company.logoObjectKey.isNotEmpty;
  return [
    CompanySection(
      title: 'Logo',
      children: [
        Row(
          children: [
            CompanyAvatar(
              key: ValueKey('logo:${company.logoObjectKey}'),
              companyId: bloc.companyId,
              name: company.displayName,
              size: 72,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: state.writable ? () => companyPickLogo(context) : null,
                    child: Text(hasLogo ? 'Đổi logo' : 'Thêm logo'),
                  ),
                  if (hasLogo)
                    OutlinedButton(
                      onPressed: state.writable
                          ? () async {
                              final confirmed = await showConfirmSheet(
                                context,
                                title: 'Xóa logo?',
                                message: 'Đối tác và hiệp hội sẽ thấy chữ viết tắt thay cho logo.',
                                confirmLabel: 'Xóa logo',
                              );
                              if (!confirmed || !context.mounted) return;
                              await bloc.ask(CompanySetLogoRequested(null, null));
                              CompanyAvatar.forget(bloc.companyId);
                            }
                          : null,
                      child: const Text('Xóa'),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Ảnh PNG hoặc JPEG, tối đa 2 MB. Logo hiện ở danh bạ, kết nối, tin nhắn và gợi ý đối tác.',
          style: AppTypography.caption,
        ),
      ],
    ),
    CompanySection(
      title: 'Thông tin doanh nghiệp',
      children: [
        CompanyDetails(
          row: company.withDisplay(representativeName: owner?.displayName ?? 'Không có'),
          fields: const {
            'legalName': 'Tên pháp lý',
            'taxId': 'Mã số thuế',
            'representativeName': 'Người đại diện trên nền tảng',
            'foundedDate': 'Ngày thành lập',
          },
        ),
      ],
    ),
    CompanySection(
      title: 'Liên hệ',
      children: [
        CompanyDetails(
          row: company.withDisplay(
            email: company.email.isEmpty ? 'Không có' : company.email,
            phone: company.phone.isEmpty ? 'Không có' : company.phone,
            address: company.address.isEmpty ? 'Không có' : company.address,
          ),
          fields: const {
            'email': 'Email doanh nghiệp',
            'phone': 'Số điện thoại doanh nghiệp',
            'address': 'Địa chỉ doanh nghiệp',
          },
        ),
      ],
    ),
    CompanySection(
      title: 'Giới thiệu',
      trailing: IconButton(
        tooltip: 'Sửa giới thiệu',
        icon: const Icon(Icons.edit_outlined),
        onPressed: state.writable
            ? () async {
                await showRecordForm(
                  context,
                  title: 'Sửa giới thiệu doanh nghiệp',
                  fields: freeProfileFields,
                  initial: company.formValues(),
                  note:
                      'Tên, mã số thuế, thông tin liên hệ và ngày thành lập được quản trị nền tảng xác minh. Muốn thay đổi, hãy gửi yêu cầu thay đổi thông tin.',
                  onSubmit: (fields) => _saveIntroduction(bloc, fields['description']),
                );
              }
            : null,
      ),
      children: [
        SelectableText(
          company.description.isEmpty ? 'Chưa có giới thiệu doanh nghiệp.' : company.description,
          style: AppTypography.bodyMedium,
        ),
      ],
    ),
    CompanySection(
      title: 'Ngành nghề',
      trailing: IconButton(
        tooltip: 'Thêm ngành nghề',
        icon: const Icon(Icons.add),
        onPressed: state.writable
            ? () async {
                final industry = await showIndustrySelector(context);
                if (industry != null) {
                  await bloc.ask(CompanySaveRequested('industries', industry.industryId, {}));
                }
              }
            : null,
      ),
      children: [
        if (industries.isEmpty) const Text('Không có.'),
        for (final industry in industries)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(industry.name),
            trailing: IconButton(
              tooltip: 'Bỏ ngành nghề',
              icon: const Icon(Icons.remove_circle_outline),
              onPressed: state.writable
                  ? () async {
                      if (await showConfirmSheet(
                        context,
                        title: 'Bỏ ngành nghề',
                        message: 'Bỏ ngành ${industry.name} khỏi doanh nghiệp?',
                        confirmLabel: 'Bỏ ngành nghề',
                      )) {
                        await bloc.ask(CompanyRemoveRequested('industries', industry.industryId));
                      }
                    }
                  : null,
            ),
          ),
      ],
    ),
    PublicProfileSettings(
      key: const ValueKey('public-settings'),
      collapsible: true,
      company: company,
      writable: state.writable,
      onSave: (value) => bloc.ask(CompanySavePublicSettingsRequested(value)),
      onPreview: () => companyOpenPreview(context, bloc),
    ),
  ];
}

/// Null when saved, otherwise what to tell the user. After a failure the profile is read again
/// first, because Company only accepts a change made on the newest version.
Future<String?> _saveIntroduction(CompanyBloc bloc, Object? description) async {
  if (bloc.state.reloadRequired) await bloc.ask(CompanyLoadRequested());
  if (bloc.state.failure == null) {
    if (!bloc.state.writable) return 'Hồ sơ đang được cập nhật. Vui lòng thử lại.';
    await bloc.ask(CompanySaveRequested('', null, {'description': description}));
  }
  final failure = bloc.state.failure;
  return failure == null ? null : failureMessage(failure);
}

Future<void> companyOpenVerification(BuildContext context) async {
  final verification = context.read<VerificationBloc>();
  final company = context.read<CompanyBloc>();
  await context.push(companyVerificationPath);
  await verification.ask(VerificationLoadRequested());
  await company.ask(CompanyLoadRequested());
}

void companyOpenPreview(BuildContext context, CompanyBloc bloc) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => FractionallySizedBox(
    heightFactor: 0.9,
    child: PublicCompanyPreview(repository: bloc.repository, companyId: bloc.companyId),
  ),
);
