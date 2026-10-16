import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/auth/access_context.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/record_form.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/company_repository.dart';
import '../bloc/company_cubit.dart';
import '../company_fields.dart';
import '../company_routes.dart';
import '../widgets/company_standing.dart';
import '../widgets/industry_selector.dart';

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
    return BlocProvider(
      create: (_) => CompanyCubit(context.read<CompanyRepository>(), access.scopeId!)..load(),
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
        appBar: AppBar(
          title: const Text('Thông tin doanh nghiệp'),
          actions: [
            IconButton(
              tooltip: 'Tải lại',
              onPressed: state.busy ? null : cubit.load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: cubit.load,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              TextButton(
                onPressed: () => context.push(businessRegistrationsPath),
                child: const Text('Hồ sơ đăng ký và giấy tờ'),
              ),
              if (state.loading || state.busy) const LinearProgressIndicator(),
              if (state.failure != null) RecordError(failure: state.failure!, reload: cubit.load),
              if (state.suspended)
                InlineAlert(
                  tone: AlertTone.danger,
                  message: suspensionMessage(textOf(company, 'statusReason')),
                ),
              if (state.profile != null) ...[
                RecordCard(
                  title: textOf(company, 'displayName'),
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
                                title: 'Sửa thông tin doanh nghiệp',
                                fields: profileFields,
                                initial: company,
                              );
                              if (fields != null) await cubit.save('', null, fields);
                            }
                          : null,
                      child: const Text('Sửa thông tin'),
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
                TextButton(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    builder: (_) => FractionallySizedBox(
                      heightFactor: 0.9,
                      child: PublicCompanyPreview(
                        repository: cubit.repository,
                        companyId: cubit.companyId,
                      ),
                    ),
                  ),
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
                    RecordFacts(
                      row: company,
                      fields: const {'foundedDate': 'Ngày thành lập', 'description': 'Giới thiệu'},
                    ),
                    Text(
                      'Ngành nghề: ${jsonRows(state.profile?['industries'] ?? []).map((x) => textOf(x, 'name')).join(', ')}',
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
