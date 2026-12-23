part of 'networking_home_page.dart';

/// How many cards the home shows before "Xem tất cả".
const _homeCards = 5;

class _HomeListHeading extends StatelessWidget {
  const _HomeListHeading({required this.text, required this.onAll, this.badge});
  final String text;
  final VoidCallback onAll;
  final Widget? badge;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(text, style: AppTypography.caption)),
      ?badge,
      TextButton(onPressed: onAll, child: const Text('Xem tất cả')),
    ],
  );
}

/// The best partner posts suggested for all own posts.
class _HomeSuggestions extends StatelessWidget {
  const _HomeSuggestions({required this.tenantId, required this.posts, required this.open});
  final String tenantId;
  final LoadBloc<CommunityPage<BusinessNeed>> posts;
  final ValueChanged<String> open;

  @override
  Widget build(BuildContext context) {
    final fits = context.watch<LoadBloc<CommunityPage<NeedRecommendationsSummary>>>().state;
    final summaries = fits.data?.items ?? const <NeedRecommendationsSummary>[];
    final partners = _bestFirst(summaries);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _HomeListHeading(
          text: 'Hợp với các bài đăng của bạn',
          badge: DiscoveryNewRecommendationsBadge(tenantId: tenantId),
          onAll: () => open(networkingRecommendationsPath),
        ),
        if (fits.loading && partners.isEmpty) const LinearProgressIndicator(),
        if (fits.failure != null)
          FailureNotice(
            failure: fits.failure!,
            message: networkingMessage(fits.failure!),
            onRetry: () => context.read<LoadBloc<CommunityPage<NeedRecommendationsSummary>>>().add(
              LoadRequested(),
            ),
          )
        else if (!fits.loading && partners.isEmpty)
          Text(
            summaries.isEmpty
                ? 'Đăng nhu cầu mua hoặc bán để nhận gợi ý đối tác phù hợp.'
                : summaries.any((s) => s.recommendations.waiting)
                ? 'Hệ thống đang chuẩn bị gợi ý cho các bài đăng của bạn.'
                : 'Chưa tìm thấy đối tác phù hợp. Thử bổ sung mô tả sản phẩm, dịch vụ trong bài đăng.',
            style: AppTypography.bodyMedium.copyWith(fontSize: 14),
          ),
        for (final partner in partners.take(_homeCards))
          MarketPostCard.suggestion(
            partner.item,
            forPost: partner.need.title,
            onTap: () => discoveryShowPartnerAssessment(
              context,
              needId: partner.need.businessNeedId,
              needTitle: partner.need.title,
              item: partner.item,
              tenantId: tenantId,
              generatedAt: partner.need.recommendations.generatedAt,
              refreshing: partner.need.recommendations.refreshing,
              suggestions: partner.need.recommendations.items.length,
            ),
          ),
        // Nothing suggested yet: the association's newest posts instead of an empty page.
        if (!fits.loading && partners.isEmpty) ...[
          const SizedBox(height: 12),
          _HomePosts(tenantId: tenantId, posts: posts, needType: '', open: open),
        ],
      ],
    );
  }
}

/// The newest posts of other companies.
class _HomePosts extends StatelessWidget {
  const _HomePosts({
    required this.tenantId,
    required this.posts,
    required this.needType,
    required this.open,
  });
  final String tenantId, needType;
  final LoadBloc<CommunityPage<BusinessNeed>> posts;
  final ValueChanged<String> open;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<LoadBloc<CommunityPage<BusinessNeed>>, LoadState<CommunityPage<BusinessNeed>>>(
        bloc: posts,
        builder: (context, state) {
          final own = ownCompanyId(context);
          final needs = [
            for (final need in state.data?.items ?? const <BusinessNeed>[])
              if (need.companyId != own) need,
          ];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HomeListHeading(
                text: switch (needType) {
                  'BUY' => 'Doanh nghiệp khác đang cần mua',
                  'SELL' => 'Doanh nghiệp khác đang bán',
                  _ => 'Bài mới trong hiệp hội',
                },
                onAll: () => open(
                  needType.isEmpty ? networkingNeedsPath : '$networkingNeedsPath?type=$needType',
                ),
              ),
              if (state.loading && needs.isEmpty) const LinearProgressIndicator(),
              if (state.failure != null)
                FailureNotice(
                  failure: state.failure!,
                  message: networkingMessage(state.failure!),
                  onRetry: () => posts.add(LoadRequested()),
                )
              else if (!state.loading && needs.isEmpty)
                Text(
                  'Chưa có bài mới từ doanh nghiệp khác.',
                  style: AppTypography.bodyMedium.copyWith(fontSize: 14),
                ),
              for (final need in needs.take(_homeCards))
                MarketPostCard.need(
                  need,
                  onTap: () => open(networkingNeedPath(need.businessNeedId, tenantId: tenantId)),
                ),
            ],
          );
        },
      );
}

/// Suggestions of all own posts in one list. Each post keeps the server's order (relevance, then trade terms met),
/// and the posts' lists are merged by the relevance of their next suggestion.
List<({NeedRecommendationsSummary need, RecommendedCompany item})> _bestFirst(
  List<NeedRecommendationsSummary> summaries,
) {
  final queues = [
    for (final summary in summaries)
      [
        for (final item in [
          ...summary.recommendations.items,
        ]..sort((a, b) => a.rank.compareTo(b.rank)))
          (need: summary, item: item),
      ],
  ];
  final heads = List.filled(queues.length, 0);
  final merged = <({NeedRecommendationsSummary need, RecommendedCompany item})>[];
  while (true) {
    var best = -1;
    for (var i = 0; i < queues.length; i++) {
      if (heads[i] >= queues[i].length) continue;
      if (best < 0) {
        best = i;
        continue;
      }
      final candidate = queues[i][heads[i]].item, current = queues[best][heads[best]].item;
      final byScore = candidate.score.compareTo(current.score);
      if (byScore > 0 || byScore == 0 && candidate.rank < current.rank) best = i;
    }
    if (best < 0) return merged;
    merged.add(queues[best][heads[best]++]);
  }
}
