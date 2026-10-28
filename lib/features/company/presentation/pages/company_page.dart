import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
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
        appBar: businessAppBar(context, AppBar(title: const Text('Doanh nghiệp'))),
        body: RefreshIndicator(
          onRefresh: cubit.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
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
                AppPanel(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
                  children: [
                    Column(
                      children: [
                        _CompanyShortcut(
                          icon: Icons.inventory_2_outlined,
                          title: 'Sản phẩm & dịch vụ',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => CompanyCatalogPage(companyId: cubit.companyId),
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        _CompanyShortcut(
                          icon: Icons.folder_open_outlined,
                          title: 'Hồ sơ đăng ký & giấy tờ',
                          onTap: () => context.push(businessRegistrationsPath),
                        ),
                        const Divider(height: 1),
                        _CompanyShortcut(
                          icon: Icons.verified_user_outlined,
                          title: 'Xác minh & thay đổi thông tin',
                          onTap: () => _openVerification(context),
                        ),
                      ],
                    ),
                  ],
                ),
                AppPanel(
                  title: 'Thông tin doanh nghiệp',
                  children: [
                    _CompanyDetails(
                      row: {...company, 'representativeName': owner?.displayName ?? 'Không có'},
                      fields: const {
                        'legalName': 'Tên pháp lý',
                        'taxId': 'Mã số thuế',
                        'representativeName': 'Người đại diện trên nền tảng',
                        'foundedDate': 'Ngày thành lập',
                      },
                    ),
                  ],
                ),
                AppPanel(
                  title: 'Liên hệ',
                  children: [
                    _CompanyDetails(
                      row: {
                        ...company,
                        'email': textOf(company, 'email').isEmpty ? 'Không có' : company['email'],
                        'phone': textOf(company, 'phone').isEmpty ? 'Không có' : company['phone'],
                        'address': textOf(company, 'address').isEmpty
                            ? 'Không có'
                            : company['address'],
                      },
                      fields: const {
                        'email': 'Email doanh nghiệp',
                        'phone': 'Số điện thoại doanh nghiệp',
                        'address': 'Địa chỉ doanh nghiệp',
                      },
                    ),
                  ],
                ),
                AppPanel(
                  title: 'Giới thiệu',
                  trailing: IconButton(
                    tooltip: 'Sửa giới thiệu',
                    icon: const Icon(Icons.edit_outlined),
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
                  ),
                  children: [
                    SelectableText(
                      textOf(company, 'description').isEmpty
                          ? 'Chưa có giới thiệu doanh nghiệp.'
                          : textOf(company, 'description'),
                      style: AppTypography.bodyMedium,
                    ),
                  ],
                ),
                AppPanel(
                  title: 'Ngành nghề',
                  trailing: IconButton(
                    tooltip: 'Thêm ngành nghề',
                    icon: const Icon(Icons.add),
                    onPressed: state.writable
                        ? () async {
                            final industry = await showIndustrySelector(context);
                            if (industry != null) {
                              await cubit.save('industries', textOf(industry, 'industryId'), {});
                            }
                          }
                        : null,
                  ),
                  children: [
                    if (industries.isEmpty) const Text('Không có.'),
                    for (final industry in industries)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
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
                  ],
                ),
                PublicProfileSettings(
                  key: ValueKey('public-${company['version']}'),
                  collapsible: true,
                  company: company,
                  writable: state.writable,
                  onSave: cubit.savePublicSettings,
                  onPreview: () => _openPreview(context, cubit),
                ),
              ],
              if (state.profile == null)
                TextButton.icon(
                  onPressed: () => context.push(businessRegistrationsPath),
                  icon: const Icon(Icons.folder_open_outlined),
                  label: const Text('Hồ sơ đăng ký & giấy tờ'),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _CompanyShortcut extends StatelessWidget {
  const _CompanyShortcut({required this.icon, required this.title, required this.onTap});
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.s1),
    leading: Icon(icon, color: AppColors.link),
    title: Text(title, style: AppTypography.bodySemiBold),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}

/// Stack each value below its label so long contact details never compete for row width.
class _CompanyDetails extends StatelessWidget {
  const _CompanyDetails({required this.row, required this.fields});
  final Json row;
  final Map<String, String> fields;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final entry in fields.entries)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(entry.value, style: AppTypography.caption),
              const SizedBox(height: AppSpacing.s1),
              SelectableText(
                textOf(row, entry.key).isEmpty
                    ? 'Chưa cập nhật'
                    : factValue(entry.key, row[entry.key]),
                style: AppTypography.bodySemiBold,
              ),
            ],
          ),
        ),
    ],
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
        margin: const EdgeInsets.only(bottom: AppSpacing.s4),
        padding: const EdgeInsets.all(AppSpacing.s4),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: AppColors.heroGradient,
          ),
          borderRadius: AppRadius.xl,
        ),
        child: Row(
          children: [
            Container(
              width: AppSpacing.s12,
              height: AppSpacing.s12,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.textInverse.withValues(alpha: 0.08),
                borderRadius: AppRadius.md,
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
            const SizedBox(width: AppSpacing.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Doanh nghiệp của bạn',
                    style: AppTypography.caption.copyWith(color: AppColors.textInverseMuted),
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
