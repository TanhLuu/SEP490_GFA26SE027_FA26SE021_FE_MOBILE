import '../../../../core/bloc/paged_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_typography.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

import '../networking_identity.dart';
import '../../../../app/router/business_shell.dart';
import '../widgets/category_filter_pill.dart';
import '../widgets/recommended_post_tile.dart';

class RecommendedPostsPage extends StatefulWidget {
  const RecommendedPostsPage({super.key});
  @override
  State<RecommendedPostsPage> createState() => _RecommendedPostsPageState();
}

class _RecommendedPostsPageState extends State<RecommendedPostsPage> {
  String? _categoryId;
  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Bài đăng phù hợp',
    child: (context, association) => BlocProvider(
      key: ValueKey('${association.tenantId}|$_categoryId'),
      create: (_) => PagedBloc<RecommendedPost>(
        (page) => context.read<NetworkingRepository>().recommendedPosts(
          ownCompanyId(context),
          association.tenantId,
          page,
          productCategoryId: _categoryId,
        ),
      )..add(PageRefreshRequested()),
      child: Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Bài đăng phù hợp'))),
        body: PagedListView<RecommendedPost>(
          copy: networkingCopy,
          describe: networkingMessage,
          emptyTitle: 'Chưa có bài đăng được gợi ý',
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Bài mua hoặc bán phù hợp với bài đang hiển thị của bạn trong hiệp hội.',
                style: AppTypography.bodyMedium.copyWith(fontSize: 14),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: CategoryFilterPill(
                  value: _categoryId,
                  onChanged: (id) => setState(() => _categoryId = id),
                ),
              ),
              const SizedBox(height: 4),
            ],
          ),
          emptyMessage: 'Bạn vẫn có thể tìm bài trong mục Bài đăng B2B.',
          itemBuilder: (context, post) => RecommendedPostTile(
            reload: () => context.read<PagedBloc<RecommendedPost>>().add(PageRefreshRequested()),
            post: post,
            tenantId: association.tenantId,
          ),
        ),
      ),
    ),
  );
}
