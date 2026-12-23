import '../../../../core/bloc/paged_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

import '../networking_identity.dart';
import '../../../../app/router/business_shell.dart';
import '../widgets/discovery_need_suggestions_card.dart';

/// `/networking/recommendations`: AI partner suggestions for each of the Company's active needs
/// in the selected association, kept current by the Backend.
class RecommendationsOverviewPage extends StatelessWidget {
  const RecommendationsOverviewPage({super.key, required this.tabs});

  /// Switches between the parts of "Gợi ý".
  final Widget tabs;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Gợi ý',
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
          appBar: businessAppBar(context, AppBar(title: const Text('Gợi ý'))),
          body: PagedListView<NeedRecommendationsSummary>(
            copy: networkingCopy,
            describe: networkingMessage,
            header: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                tabs,
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.s3),
                  child: Text(
                    'Đối tác được tìm thấy cho từng bài đang hiển thị của bạn trong ${association.name}.',
                    style: AppTypography.caption,
                  ),
                ),
              ],
            ),
            emptyTitle: 'Chưa có bài đăng đang công bố',
            emptyMessage:
                'Công bố bài muốn mua hoặc muốn bán để nhận gợi ý đối tác trong hiệp hội.',
            itemBuilder: (context, summary) =>
                DiscoveryNeedSuggestionsCard(summary: summary, tenantId: association.tenantId),
          ),
        ),
      );
    },
  );
}
