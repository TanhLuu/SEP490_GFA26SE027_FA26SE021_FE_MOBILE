import '../../../../core/bloc/paged_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_typography.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

import '../networking_identity.dart';
import '../networking_paths.dart';
import '../../../../app/router/business_shell.dart';
import '../widgets/category_filter_pill.dart';
import '../widgets/market_post_card.dart';

class RecommendedPostsPage extends StatefulWidget {
  const RecommendedPostsPage({super.key, required this.tabs});

  /// Switches between the parts of "Gợi ý".
  final Widget tabs;
  @override
  State<RecommendedPostsPage> createState() => _RecommendedPostsPageState();
}

class _RecommendedPostsPageState extends State<RecommendedPostsPage> {
  ProductCategoryNode? _category;
  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Gợi ý',
    child: (context, association) => BlocProvider(
      key: ValueKey('${association.tenantId}|${_category?.id}'),
      create: (_) => PagedBloc<RecommendedPost>(
        (page) => context.read<NetworkingRepository>().recommendedPosts(
          ownCompanyId(context),
          association.tenantId,
          page,
          productCategoryId: _category?.id,
        ),
      )..add(PageRefreshRequested()),
      child: Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Gợi ý'))),
        body: PagedListView<RecommendedPost>(
          copy: networkingCopy,
          describe: networkingMessage,
          emptyTitle: 'Chưa có bài đăng được gợi ý',
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              widget.tabs,
              Text(
                'Bài của doanh nghiệp khác đang hợp với bài của bạn. Bạn nên chủ động liên hệ.',
                style: AppTypography.bodyMedium.copyWith(fontSize: 14),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: CategoryFilterPill(
                  value: _category,
                  onChanged: (category) => setState(() => _category = category),
                ),
              ),
              const SizedBox(height: 4),
            ],
          ),
          emptyMessage: 'Bạn vẫn có thể tìm bài trong mục Bài đăng B2B.',
          itemBuilder: (context, post) => MarketPostCard.recommended(
            post,
            onTap: () async {
              await context.push(
                networkingNeedPath(post.businessNeedId, tenantId: association.tenantId),
              );
              if (context.mounted) {
                context.read<PagedBloc<RecommendedPost>>().add(PageRefreshRequested());
              }
            },
          ),
        ),
      ),
    ),
  );
}
