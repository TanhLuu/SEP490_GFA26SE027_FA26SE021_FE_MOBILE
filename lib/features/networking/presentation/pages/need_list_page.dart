import '../../../../core/bloc/paged_bloc.dart';
import '../../../../core/widgets/d_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

import '../networking_paths.dart';
import '../networking_identity.dart';
import '../../../../app/router/business_shell.dart';

import '../widgets/discovery_search_header.dart';
import '../widgets/category_filter_pill.dart';
import '../widgets/discovery_latest_row.dart';

class NeedListPage extends StatefulWidget {
  const NeedListPage({super.key});

  @override
  State<NeedListPage> createState() => _NeedListPageState();
}

class _NeedListPageState extends State<NeedListPage> {
  String _keyword = '';
  String _needType = '';
  String? _categoryId;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Bài đăng B2B',
    child: (context, association) => BlocProvider(
      key: ValueKey('${association.tenantId}|$_keyword|$_needType|$_categoryId'),
      create: (_) => PagedBloc<BusinessNeed>(
        (page) => context.read<NetworkingRepository>().needs(
          association.tenantId,
          page,
          _keyword,
          needType: _needType.isEmpty ? null : _needType,
          productCategoryId: _categoryId,
        ),
      )..add(PageRefreshRequested()),
      child: Scaffold(
        appBar: businessAppBar(
          context,
          AppBar(
            title: const Text('Bài đăng B2B'),
            actions: [
              DHeaderPill(label: 'Đăng', onTap: () => context.push('$networkingMyPostsPath/new')),
            ],
          ),
        ),
        body: PagedListView<BusinessNeed>(
          copy: networkingCopy,
          describe: networkingMessage,
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DiscoverySearchHeader(
                label: 'Tìm tiêu đề, mô tả',
                onSearch: (value) => setState(() => _keyword = value.trim()),
              ),
              FilterPillRow(
                children: [
                  ParticipationViewFilter(
                    label: 'Loại bài đăng',
                    value: _needType,
                    options: const {'': 'Tất cả', 'BUY': 'Muốn mua', 'SELL': 'Muốn bán'},
                    standalone: false,
                    onChanged: (value) => setState(() => _needType = value),
                  ),
                  CategoryFilterPill(
                    value: _categoryId,
                    onChanged: (id) => setState(() => _categoryId = id),
                  ),
                ],
              ),
            ],
          ),
          emptyTitle: 'Chưa có bài đăng phù hợp',
          emptyMessage:
              'Bài đăng đang hiển thị với doanh nghiệp trong hiệp hội sẽ xuất hiện tại đây.',
          itemBuilder: (context, need) => DiscoveryLatestRow(
            need: need,
            last: false,
            own: need.companyId == ownCompanyId(context),
            withDescription: true,
            onTap: () async {
              await context.push(
                networkingNeedPath(need.businessNeedId, tenantId: association.tenantId),
              );
              if (context.mounted) {
                context.read<PagedBloc<BusinessNeed>>().add(PageRefreshRequested());
              }
            },
          ),
        ),
      ),
    ),
  );
}
