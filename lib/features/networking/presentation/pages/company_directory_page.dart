import '../../../../core/bloc/paged_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_typography.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';
import 'package:bizconnect_mobile/features/company/company_api.dart';
import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

import '../../../../app/router/business_shell.dart';
import '../widgets/discovery_search_header.dart';
import '../widgets/discovery_filter_pill.dart';
import '../widgets/discovery_company_card.dart';

class CompanyDirectoryPage extends StatefulWidget {
  const CompanyDirectoryPage({super.key});

  @override
  State<CompanyDirectoryPage> createState() => _CompanyDirectoryPageState();
}

class _CompanyDirectoryPageState extends State<CompanyDirectoryPage> {
  String _keyword = '';
  String? _industryId;
  String? _industryName;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Danh bạ hội viên',
    child: (context, association) => BlocProvider(
      key: ValueKey('${association.tenantId}|$_keyword|$_industryId'),
      create: (_) => PagedBloc<CompanyProfile>(
        (page) => context.read<NetworkingRepository>().companies(
          association.tenantId,
          page,
          _keyword,
          industryId: _industryId,
        ),
      )..add(PageRefreshRequested()),
      child: Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Danh bạ hội viên'))),
        body: PagedListView<CompanyProfile>(
          copy: networkingCopy,
          describe: networkingMessage,
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'Doanh nghiệp hội viên của ${association.name}.',
                  style: AppTypography.bodyMedium.copyWith(fontSize: 14),
                ),
              ),
              DiscoverySearchHeader(
                label: 'Tên hoặc mô tả doanh nghiệp',
                text: _keyword,
                onSearch: (value) => setState(() => _keyword = value.trim()),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: DiscoveryFilterPill(
                  icon: Icons.work_outline_rounded,
                  label: _industryName == null ? 'Ngành nghề' : 'Ngành: $_industryName',
                  active: _industryId != null,
                  onTap: () async {
                    final industry = await showIndustrySelector(context);
                    if (!mounted || industry == null) return;
                    setState(() {
                      _industryId = industry.industryId;
                      _industryName = industry.name;
                    });
                  },
                  onClear: () => setState(() {
                    _industryId = null;
                    _industryName = null;
                  }),
                ),
              ),
              const SizedBox(height: 4),
            ],
          ),
          emptyTitle: 'Không có doanh nghiệp phù hợp',
          emptyMessage: _keyword.isEmpty && _industryId == null
              ? 'Hiệp hội chưa có doanh nghiệp hội viên khác.'
              : 'Thử từ khóa khác hoặc bỏ lọc ngành nghề.',
          itemBuilder: (context, company) => DiscoveryCompanyCard(
            key: ValueKey((company.companyId, company.connection?.status)),
            company: company,
            tenantId: association.tenantId,
            onProfileClosed: () =>
                context.read<PagedBloc<CompanyProfile>>().add(PageRefreshRequested()),
          ),
        ),
      ),
    ),
  );
}
