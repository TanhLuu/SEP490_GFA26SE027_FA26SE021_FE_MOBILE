import '../../../../core/bloc/paged_bloc.dart';
import 'package:flutter/material.dart';

import '../../../../core/widgets/d_list.dart';
import 'discovery_pages.dart' show CategoryFilterPill;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_messages.dart';

import '../../domain/networking_models.dart';

import '../networking_paths.dart';
import '../networking_identity.dart';
import '../../../../app/router/business_shell.dart';
import 'post_pages_helpers.dart';

class OwnPostsPage extends StatefulWidget {
  const OwnPostsPage({super.key});
  @override
  State<OwnPostsPage> createState() => _OwnPostsPageState();
}

class _OwnPostsPageState extends State<OwnPostsPage> {
  String _status = '';
  ProductCategoryNode? _category;
  bool get _filtered => _status.isNotEmpty || _category != null;
  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey('$_status|${_category?.id}'),
    create: (_) => PagedBloc<BusinessNeed>(
      (page) => context.read<NetworkingRepository>().myPosts(
        ownCompanyId(context),
        page,
        status: _status.isEmpty ? null : _status,
        productCategoryId: _category?.id,
      ),
    )..add(PageRefreshRequested()),
    child: Builder(
      builder: (context) => Scaffold(
        appBar: businessAppBar(
          context,
          AppBar(
            title: const Text('Bài của tôi'),
            actions: [
              DHeaderPill(
                label: 'Đăng',
                onTap: () async {
                  await context.push('$networkingMyPostsPath/new');
                  if (context.mounted) {
                    await context.read<PagedBloc<BusinessNeed>>().ask(PageRefreshRequested());
                  }
                },
              ),
            ],
          ),
        ),
        body: PagedListView<BusinessNeed>(
          copy: networkingCopy,
          header: FilterPillRow(
            children: [
              ParticipationViewFilter(
                label: 'Trạng thái',
                value: _status,
                options: const {'': 'Tất cả', ...postStatuses},
                standalone: false,
                onChanged: (value) => setState(() => _status = value),
              ),
              CategoryFilterPill(
                value: _category,
                onChanged: (category) => setState(() => _category = category),
              ),
            ],
          ),
          describe: networkingMessage,
          emptyTitle: _filtered ? 'Không có bài phù hợp với bộ lọc' : 'Chưa có bài đăng',
          emptyMessage: _filtered
              ? 'Đổi trạng thái hoặc nhóm sản phẩm để xem bài khác.'
              : 'Đăng nhu cầu muốn mua hoặc muốn bán để tìm đối tác.',
          itemBuilder: (context, post) => DListRow(
            title: post.title,
            lead: postStatuses[post.displayStatus] ?? post.displayStatus,
            leadColor: dStatusColor(post.displayStatus),
            subtitle: [
              needTypeLabels[post.needType] ?? post.needType,
              if (post.productCategory != null) post.productCategory!.label,
              if (post.expiresAt != null) 'kết thúc ${when(post.expiresAt)}',
            ].join(' · '),
            onTap: () async {
              await openOwnPost(context, post.businessNeedId);
              if (context.mounted) {
                await context.read<PagedBloc<BusinessNeed>>().ask(PageRefreshRequested());
              }
            },
          ),
        ),
      ),
    ),
  );
}
