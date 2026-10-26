import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/auth/access_context.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/record_form.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/company_repository.dart';
import '../bloc/company_cubit.dart';
import '../bloc/verification_cubit.dart';
import '../../data/verification_repository.dart';
import 'verification_page.dart';
import '../company_fields.dart';
import '../company_routes.dart';
import '../widgets/company_standing.dart';
import '../widgets/industry_selector.dart';
import '../widgets/public_profile_settings.dart';
import '../../../../app/router/business_shell.dart';
import '../../../networking/presentation/widgets/company_catalog.dart';

class CompanyPage extends StatelessWidget {
  const CompanyPage({super.key});
  @override
  Widget build(BuildContext context) {
    final access = context.read<AuthBloc>().state.access;
    if (access is! ResolvedAccess ||
        access.role != SystemRole.businessOwner ||
        access.scopeType != 'COMPANY' ||
        access.scopeId == null) {
      return const Scaffold(body: Center(child: Text('Quyền chủ doanh nghiệp đang chờ xác minh.')));
    }
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => CompanyCubit(context.read<CompanyRepository>(), access.scopeId!)..load(),
        ),
        BlocProvider(
          create: (_) =>
              VerificationCubit(context.read<VerificationRepository>(), access.scopeId!)..load(),
        ),
      ],
      child: const _CompanyView(),
    );
  }
}

class _CompanyView extends StatelessWidget {
  const _CompanyView();
  @override
  Widget build(BuildContext context) => BlocBuilder<CompanyCubit, CompanyState>(
    builder: (context, state) {
      final cubit = context.read<CompanyCubit>();
      final company = jsonObject(state.profile?['company'] ?? {});
      final industries = jsonRows(state.profile?['industries'] ?? []);
      final owner = context.watch<AuthBloc>().state.account;
      return Scaffold(
        appBar: businessAppBar(
          context,
          AppBar(
            title: const Text('Thông tin doanh nghiệp'),
            actions: [
              IconButton(
                tooltip: 'Tải lại',
                onPressed: state.busy ? null : cubit.load,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
        body: RefreshIndicator(
          onRefresh: cubit.load,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              if (state.profile != null)
                OutlinedButton.icon(
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: const Text('Sản phẩm & dịch vụ'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CompanyCatalogPage(companyId: cubit.companyId),
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () => context.push(businessRegistrationsPath),
                  icon: const Icon(Icons.folder_open_outlined, size: 18),
                  label: const Text('Hồ sơ đăng ký và giấy tờ'),
                ),
              ),
              const SizedBox(height: AppSpacing.s3),
              if (state.loading || state.busy) const LinearProgressIndicator(),
              if (state.failure != null) RecordError(failure: state.failure!, reload: cubit.load),
              if (state.suspended)
                InlineAlert(
                  tone: AlertTone.danger,
                  message: suspensionMessage(textOf(company, 'statusReason')),
                ),
              if (state.profile != null) ...[
                _CompanyIdentity(name: textOf(company, 'displayName'), suspended: state.suspended),
                BlocBuilder<VerificationCubit, VerificationState>(
                  builder: (context, verification) => VerificationBanner(
                    state: verification,
                    onOpen: () => _openVerification(context),
                  ),
                ),
                RecordCard(
                  title: 'Thông tin pháp lý & liên hệ',
                  children: [
                    RecordFacts(
                      row: {
                        ...company,
                        'representativeName': owner?.displayName ?? 'Không có',
                        'email': textOf(company, 'email').isEmpty ? 'Không có' : company['email'],
                        'phone': textOf(company, 'phone').isEmpty ? 'Không có' : company['phone'],
                        'address': textOf(company, 'address').isEmpty
                            ? 'Không có'
                            : company['address'],
                      },
                      fields: const {
                        'legalName': 'Tên pháp lý',
                        'taxId': 'Mã số thuế',
                        'representativeName': 'Tên người đại diện',
                        'email': 'Email doanh nghiệp',
                        'phone': 'Số điện thoại doanh nghiệp',
                        'address': 'Địa chỉ doanh nghiệp',
                        'foundedDate': 'Ngày thành lập',
                        'description': 'Giới thiệu',
                      },
                    ),
                    FilledButton(
                      onPressed: state.writable
                          ? () async {
                              final fields = await showRecordForm(
                                context,
                                title: 'Sửa giới thiệu doanh nghiệp',
                                fields: freeProfileFields,
                                initial: company,
                                note:
                                    'Tên, mã số thuế, thông tin liên hệ và ngày thành lập được quản trị nền tảng xác minh. Muốn thay đổi, hãy gửi yêu cầu thay đổi thông tin.',
                              );
                              if (fields != null) {
                                await cubit.save('', null, {
                                  'description': fields['description'],
                                  'logoObjectKey': company['logoObjectKey'],
                                });
                              }
                            }
                          : null,
                      child: const Text('Sửa giới thiệu'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _openVerification(context),
                      icon: const Icon(Icons.verified_user_outlined, size: 18),
                      label: const Text('Xác minh & thay đổi thông tin'),
                    ),
                  ],
                ),
                RecordCard(
                  title: 'Ngành nghề',
                  children: [
                    if (industries.isEmpty) const Text('Không có.'),
                    for (final industry in industries)
                      ListTile(
                        title: Text(textOf(industry, 'name')),
                        trailing: IconButton(
                          tooltip: 'Bỏ ngành nghề',
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: state.writable
                              ? () async {
                                  if (await showConfirmSheet(
                                    context,
                                    title: 'Bỏ ngành nghề',
                                    message:
                                        'Bỏ ngành ${textOf(industry, 'name')} khỏi doanh nghiệp?',
                                    confirmLabel: 'Bỏ ngành nghề',
                                  )) {
                                    await cubit.remove(
                                      'industries',
                                      textOf(industry, 'industryId'),
                                    );
                                  }
                                }
                              : null,
                        ),
                      ),
                    OutlinedButton(
                      onPressed: state.writable
                          ? () async {
                              final industry = await showIndustrySelector(context);
                              if (industry != null) {
                                await cubit.save('industries', textOf(industry, 'industryId'), {});
                              }
                            }
                          : null,
                      child: const Text('Thêm ngành nghề'),
                    ),
                  ],
                ),
                PublicProfileSettings(
                  key: ValueKey('public-${company['version']}'),
                  company: company,
                  writable: state.writable,
                  onSave: cubit.savePublicSettings,
                  onPreview: () => _openPreview(context, cubit),
                ),
                TextButton(
                  onPressed: () => _openPreview(context, cubit),
                  child: const Text('Xem giới thiệu doanh nghiệp'),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

// Opens the verification page and refreshes the banner and profile on return.
Future<void> _openVerification(BuildContext context) async {
  final verification = context.read<VerificationCubit>();
  final company = context.read<CompanyCubit>();
  await context.push(companyVerificationPath);
  await verification.load();
  await company.load();
}

void _openPreview(BuildContext context, CompanyCubit cubit) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => FractionallySizedBox(
    heightFactor: 0.9,
    child: PublicCompanyPreview(repository: cubit.repository, companyId: cubit.companyId),
  ),
);

class PublicCompanyPreview extends StatelessWidget {
  const PublicCompanyPreview({super.key, required this.repository, required this.companyId});
  final CompanyRepository repository;
  final String companyId;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => PublicCompanyCubit(repository, companyId)..load(),
    child: BlocBuilder<PublicCompanyCubit, CompanyState>(
      builder: (context, state) {
        final company = jsonObject(state.profile?['company'] ?? {});
        return Scaffold(
          appBar: AppBar(title: const Text('Giới thiệu doanh nghiệp')),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              if (state.loading) const LinearProgressIndicator(),
              if (state.failure != null)
                RecordError(
                  failure: state.failure!,
                  reload: context.read<PublicCompanyCubit>().load,
                ),
              if (state.profile != null)
                RecordCard(
                  title: textOf(company, 'displayName'),
                  children: [
                    if (company['verified'] == true)
                      const StatusBadge(
                        label: 'Hồ sơ đã được nền tảng duyệt',
                        tone: StatusTone.success,
                      ),
                    if (textOf(company, 'representativeName').isNotEmpty)
                      RecordFacts(
                        row: company,
                        fields: const {'representativeName': 'Người đại diện trên nền tảng'},
                      ),
                    RecordFacts(
                      row: company,
                      fields: const {
                        'foundedDate': 'Ngày thành lập',
                        'description': 'Giới thiệu',
                        'email': 'Email doanh nghiệp',
                        'phone': 'Số điện thoại doanh nghiệp',
                        'address': 'Địa chỉ doanh nghiệp',
                      },
                    ),
                    Text(
                      'Ngành nghề: ${jsonRows(state.profile?['industries'] ?? []).map((x) => textOf(x, 'name')).join(', ')}',
                    ),
                    OutlinedButton(
                      onPressed: state.loading ? null : context.read<PublicCompanyCubit>().load,
                      child: const Text('Tải lại bản xem trước'),
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    ),
  );
}

/// Navy identity card: monogram, the company's display name and its standing on the platform.
class _CompanyIdentity extends StatelessWidget {
  const _CompanyIdentity({required this.name, required this.suspended});
  final String name;
  final bool suspended;

  @override
  Widget build(BuildContext context) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final initials = words.isEmpty
        ? 'DN'
        : words.take(2).map((w) => w.characters.first.toUpperCase()).join();
    return FadeSlideIn(
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: AppColors.heroGradient,
          ),
          borderRadius: const BorderRadius.all(Radius.circular(24)),
          boxShadow: [AppColors.overlayShadow],
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0x14FFFFFF),
                borderRadius: const BorderRadius.all(Radius.circular(18)),
                border: Border.all(color: AppColors.accent.withValues(alpha: 0.6)),
              ),
              child: Text(
                initials,
                style: AppTypography.brandTitle.copyWith(
                  fontSize: 22,
                  color: AppColors.accentOnDark,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'HỒ SƠ DOANH NGHIỆP',
                    style: AppTypography.eyebrow.copyWith(color: AppColors.accentOnDark),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    name.isEmpty ? 'Doanh nghiệp' : name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleMedium.copyWith(color: AppColors.textInverse),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: suspended ? AppColors.danger : AppColors.success,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        suspended ? 'Đang bị đình chỉ' : 'Đang hoạt động',
                        style: AppTypography.caption.copyWith(color: AppColors.textInverseMuted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
