import '../bloc/industry_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/auth/access_context.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/record_form.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/company_repository.dart';
import '../bloc/company_cubit.dart';
import '../company_fields.dart';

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

class _CompanyView extends StatefulWidget {
  const _CompanyView();
  @override
  State<_CompanyView> createState() => _CompanyViewState();
}

class _CompanyViewState extends State<_CompanyView> {
  String _section = '';
  @override
  Widget build(BuildContext context) => BlocBuilder<CompanyCubit, CompanyState>(
    builder: (context, state) {
      final cubit = context.read<CompanyCubit>();
      return Scaffold(
        appBar: AppBar(
          title: const Text('Doanh nghiệp'),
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
              if (state.loading || state.busy) const LinearProgressIndicator(),
              if (state.failure != null) RecordError(failure: state.failure!, reload: cubit.load),
              if (state.profile != null) ...[
                DropdownButtonFormField<String>(
                  initialValue: _section,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Thông tin doanh nghiệp'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('Hồ sơ doanh nghiệp')),
                    for (final section in companySections.entries)
                      DropdownMenuItem(value: section.key, child: Text(section.value.$1)),
                  ],
                  onChanged: (value) => setState(() => _section = value!),
                ),
                const SizedBox(height: AppSpacing.s4),
                if (_section.isEmpty)
                  _ProfileCard(state: state)
                else
                  _CompanySection(resource: _section, state: state),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.state});
  final CompanyState state;
  @override
  Widget build(BuildContext context) {
    final company = jsonObject(state.profile!['company']);
    final cubit = context.read<CompanyCubit>();
    return RecordCard(
      title: textOf(company, 'displayName'),
      status: textOf(company, 'status'),
      children: [
        RecordFacts(
          row: company,
          fields: const {
            'legalName': 'Tên pháp lý',
            'taxId': 'Mã số thuế',
            'foundedDate': 'Ngày thành lập',
            'websiteUrl': 'Website',
            'description': 'Giới thiệu',
            'companySize': 'Quy mô',
          },
        ),
        FilledButton(
          onPressed: !state.writable
              ? null
              : () async {
                  final fields = await showRecordForm(
                    context,
                    title: 'Sửa hồ sơ',
                    fields: profileFields,
                    initial: company,
                    note:
                        'Tên pháp lý và mã số thuế được giữ theo hồ sơ đã xác minh. Logo chỉ nhận tham chiếu đối tượng đã lưu.',
                  );
                  if (fields != null) await cubit.save('', null, fields);
                },
          child: const Text('Sửa hồ sơ'),
        ),
      ],
    );
  }
}

class _CompanySection extends StatelessWidget {
  const _CompanySection({required this.resource, required this.state});
  final String resource;
  final CompanyState state;

  Future<void> _edit(BuildContext context, Json? row) async {
    final cubit = context.read<CompanyCubit>();
    final spec = companySections[resource]!;
    final extra = resource == 'industries'
        ? const [
            RecordField(
              'industryId',
              'Mã ngành từ danh mục',
              required: true,
              kind: FieldKind.reference,
            ),
          ]
        : resource == 'visibility-policies'
        ? const [
            RecordField(
              'resourceType',
              'Nhóm thông tin',
              required: true,
              options: {
                'PROFILE': 'Hồ sơ',
                'CONTACT': 'Liên hệ',
                'PRODUCT_SERVICE': 'Sản phẩm dịch vụ',
                'CAPABILITY': 'Năng lực',
              },
            ),
          ]
        : <RecordField>[];
    final fields = await showRecordForm(
      context,
      title: spec.$1,
      fields: [...(row == null ? extra : <RecordField>[]), ...spec.$3],
      initial: row ?? {},
      note: resource == 'representatives' ? 'Thông tin đại diện không cấp quyền IAM.' : null,
    );
    if (fields == null) return;
    final id = row == null
        ? (extra.isEmpty ? null : fields.remove(spec.$2) as String?)
        : textOf(row, spec.$2);
    await cubit.save(resource, id, fields);
  }

  @override
  Widget build(BuildContext context) {
    final spec = companySections[resource]!;
    final key =
        const {
          'products-services': 'productsServices',
          'visibility-policies': 'visibilityPolicies',
        }[resource] ??
        resource;
    final rows = jsonRows(state.profile![key]);
    final cubit = context.read<CompanyCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed: state.writable ? () => _edit(context, null) : null,
          child: Text('Thêm ${spec.$1.toLowerCase()}'),
        ),
        if (resource == 'industries') const _IndustryCatalog(),
        if (rows.isEmpty) const RecordCard(title: 'Chưa có thông tin'),
        for (final row in rows)
          RecordCard(
            title: textOf(row, 'name').isNotEmpty
                ? textOf(row, 'name')
                : textOf(row, spec.$3.first.key),
            status: row['status'] as String?,
            children: [
              RecordFacts(
                row: row,
                fields: {
                  ...(resource == 'industries'
                      ? {'name': 'Tên ngành', 'code': 'Mã ngành', 'industryId': 'Mã tham chiếu'}
                      : <String, String>{}),
                  for (final f in spec.$3) f.key: f.label,
                },
              ),
              OutlinedButton(
                onPressed: state.writable && row['status'] != 'ARCHIVED'
                    ? () => _edit(context, row)
                    : null,
                child: const Text('Sửa'),
              ),
              TextButton(
                onPressed: !state.writable || row['status'] == 'ARCHIVED'
                    ? null
                    : () async {
                        final archive =
                            resource == 'products-services' || resource == 'capabilities';
                        if (await showConfirmSheet(
                          context,
                          title: archive ? 'Lưu trữ thông tin?' : 'Xóa thông tin?',
                          message: 'Thao tác áp dụng cho ${spec.$1.toLowerCase()} này.',
                          confirmLabel: archive ? 'Lưu trữ' : 'Xóa',
                        )) {
                          await cubit.remove(resource, textOf(row, spec.$2), archive: archive);
                        }
                      },
                child: Text(
                  resource == 'products-services' || resource == 'capabilities' ? 'Lưu trữ' : 'Xóa',
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _IndustryCatalog extends StatefulWidget {
  const _IndustryCatalog();
  @override
  State<_IndustryCatalog> createState() => _IndustryCatalogState();
}

class _IndustryCatalogState extends State<_IndustryCatalog> {
  String _search = '';
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => IndustryCubit(context.read<CompanyRepository>()),
    child: BlocBuilder<IndustryCubit, IndustryState>(
      builder: (context, state) {
        final cubit = context.read<IndustryCubit>();
        final rows = state.rows;
        final page = state.page;
        final busy = state.busy;
        final error = state.failed ? 'Không thể tải danh mục ngành.' : null;
        return ExpansionTile(
          title: const Text('Tra cứu danh mục ngành'),
          children: [
            TextField(
              decoration: const InputDecoration(labelText: 'Tên hoặc mã ngành'),
              onChanged: (v) => _search = v,
              onSubmitted: (_) => cubit.load(_search),
            ),
            TextButton(
              onPressed: busy ? null : () => cubit.load(_search),
              child: const Text('Tìm ngành'),
            ),
            if (busy) const LinearProgressIndicator(),
            if (error != null) Text(error),
            for (final row in rows)
              ListTile(
                title: Text(textOf(row, 'name')),
                subtitle: SelectableText('${textOf(row, 'code')}\n${textOf(row, 'industryId')}'),
              ),
            if (rows.isNotEmpty && rows.length >= page * 20)
              TextButton(
                onPressed: busy ? null : () => cubit.load(_search, more: true),
                child: const Text('Tải thêm'),
              ),
          ],
        );
      },
    ),
  );
}
