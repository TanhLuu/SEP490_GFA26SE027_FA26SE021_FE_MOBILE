import '../../../../core/bloc/paged_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

import '../networking_paths.dart';
import '../networking_identity.dart';
import '../../../../app/router/business_shell.dart';
import '../widgets/discovery_need_suggestions_card.dart';

/// `/networking/recommendations`: AI partner suggestions for each of the Company's active needs
/// in the selected association, kept current by the Backend.
class RecommendationsOverviewPage extends StatelessWidget {
  const RecommendationsOverviewPage({super.key});

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Gợi ý đối tác (AI)',
    child: (context, association) {
      final companyId = ownCompanyId(context);
      return BlocProvider(
        key: ValueKey('${association.tenantId}|$companyId'),
        create: (_) => PagedBloc<NeedRecommendationsSummary>(
          (page) => context.read<NetworkingRepository>().recommendationOverview(
            companyId,
            association.tenantId,
            page,
          ),
        )..add(PageRefreshRequested()),
        child: Scaffold(
          appBar: businessAppBar(
            context,
            AppBar(
              title: const Text('Gợi ý đối tác (AI)'),
              actions: [
                TextButton(
                  onPressed: () => context.push(networkingRecommendedPostsPath),
                  child: const Text('Bài đăng phù hợp'),
                ),
              ],
            ),
          ),
          body: PagedListView<NeedRecommendationsSummary>(
            copy: networkingCopy,
            describe: networkingMessage,
            header: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s3),
              child: Text(
                'Doanh nghiệp hội viên ${association.name} phù hợp với các bài đăng đang công bố của '
                'bạn. Danh sách tự cập nhật khi bài đăng hoặc hội viên thay đổi.',
                style: AppTypography.caption,
              ),
            ),
            emptyTitle: 'Chưa có bài đăng đang công bố',
            emptyMessage:
                'Công bố bài muốn mua hoặc muốn bán để nhận gợi ý đối tác trong hiệp hội.',
            itemBuilder: (context, summary) => DiscoveryNeedSuggestionsCard(summary: summary),
          ),
        ),
      );
    },
  );
}
