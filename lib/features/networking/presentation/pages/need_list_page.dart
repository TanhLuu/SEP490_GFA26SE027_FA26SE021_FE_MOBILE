import '../../../../core/bloc/paged_bloc.dart';
import '../../../../core/widgets/app_ui.dart' show SegmentedChoice;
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
import '../widgets/market_post_card.dart';

class NeedListPage extends StatefulWidget {
  const NeedListPage({super.key, this.search = false, this.needType = ''});

  /// Opened from the search box: the keyboard is ready to type.
  final bool search;

  /// 'BUY' or 'SELL' when opened for one kind of post; '' for all.
  final String needType;

  @override
  State<NeedListPage> createState() => _NeedListPageState();
}

class _NeedListPageState extends State<NeedListPage> {
  late bool _focusSearch = widget.search;
  String _keyword = '';
  late String _needType = widget.needType;
  ProductCategoryNode? _category;

  // The list is rebuilt for every filter; only the first one opens the keyboard.
  void _filter(VoidCallback change) => setState(() {
    _focusSearch = false;
    change();
  });

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Bài đăng B2B',
    child: (context, association) => BlocProvider(
      key: ValueKey('${association.tenantId}|$_keyword|$_needType|${_category?.id}'),
      create: (_) => PagedBloc<BusinessNeed>(
        (page) => context.read<NetworkingRepository>().needs(
          association.tenantId,
          page,
          _keyword,
          needType: _needType.isEmpty ? null : _needType,
          productCategoryId: _category?.id,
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
                text: _keyword,
                autofocus: _focusSearch,
                onSearch: (value) => _filter(() => _keyword = value.trim()),
              ),
              SegmentedChoice<String>(
                options: const [('', 'Tất cả'), ('BUY', 'Cần mua'), ('SELL', 'Đang bán')],
                selected: _needType,
                onChanged: (value) => _filter(() => _needType = value),
              ),
              const SizedBox(height: 10),
              FilterPillRow(
                children: [
                  CategoryFilterPill(
                    value: _category,
                    onChanged: (category) => _filter(() => _category = category),
                  ),
                ],
              ),
            ],
          ),
          emptyTitle: 'Chưa có bài đăng phù hợp',
          emptyMessage:
              'Bài đăng đang hiển thị với doanh nghiệp trong hiệp hội sẽ xuất hiện tại đây.',
          itemBuilder: (context, need) => MarketPostCard.need(
            need,
            own: need.companyId == ownCompanyId(context),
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
