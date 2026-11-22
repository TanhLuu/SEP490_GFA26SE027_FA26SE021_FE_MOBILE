import '../../domain/company_record.dart';
import '../../domain/company_industry.dart';
import 'package:flutter/material.dart';
import '../../../../core/widgets/d_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';

import '../../../../core/widgets/record_widgets.dart';

import '../../domain/company_repository.dart';
import '../bloc/company_bloc.dart';
import '../bloc/public_company_bloc.dart';

class PublicCompanyPreview extends StatelessWidget {
  const PublicCompanyPreview({super.key, required this.repository, required this.companyId});
  final CompanyRepository repository;
  final String companyId;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        PublicCompanyBloc(repository, companyId)..add(const PublicCompanyLoadRequested()),
    child: BlocBuilder<PublicCompanyBloc, CompanyState>(
      builder: (context, state) {
        final company = state.profile?.company ?? const CompanyRecord();
        return Scaffold(
          appBar: dLargeTitleBar('Giới thiệu doanh nghiệp'),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              if (state.loading) const LinearProgressIndicator(),
              if (state.failure != null)
                RecordError(
                  failure: state.failure!,
                  reload: () =>
                      context.read<PublicCompanyBloc>().add(const PublicCompanyLoadRequested()),
                ),
              if (state.profile != null)
                RecordCard(
                  title: company.displayName,
                  children: [
                    if (company.verified == true)
                      const StatusBadge(
                        label: 'Hồ sơ đã được nền tảng duyệt',
                        tone: StatusTone.success,
                      ),
                    if (company.representativeName.isNotEmpty)
                      RecordFacts(
                        row: company.formValues(),
                        fields: const {'representativeName': 'Người đại diện trên nền tảng'},
                      ),
                    RecordFacts(
                      row: company.formValues(),
                      fields: const {
                        'foundedDate': 'Ngày thành lập',
                        'description': 'Giới thiệu',
                        'email': 'Email doanh nghiệp',
                        'phone': 'Số điện thoại doanh nghiệp',
                        'address': 'Địa chỉ doanh nghiệp',
                      },
                    ),
                    Text(
                      'Ngành nghề: ${(state.profile?.industries ?? const <CompanyIndustry>[]).map((x) => x.name).join(', ')}',
                    ),
                    OutlinedButton(
                      onPressed: state.loading
                          ? null
                          : () => context.read<PublicCompanyBloc>().add(
                              const PublicCompanyLoadRequested(),
                            ),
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
