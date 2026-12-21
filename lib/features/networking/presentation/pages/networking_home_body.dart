part of 'networking_home_page.dart';

class _NetworkingHomeBody extends StatelessWidget {
  const _NetworkingHomeBody({required this.tools, required this.tenantId});

  final List<({IconData icon, String path, String title})> tools;
  final String tenantId;

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (context) {
        final fits = context.watch<LoadBloc<CommunityPage<NeedRecommendationsSummary>>>().state;
        final latest = context.watch<LoadBloc<CommunityPage<BusinessNeed>>>().state;
        final summaries = fits.data?.items ?? const <NeedRecommendationsSummary>[];
        // Every suggested partner with the own post it was suggested for, best first.
        final partners = _bestFirst(summaries);
        final preparing = summaries.any((s) => s.recommendations.waiting);
        final own = ownCompanyId(context);
        final needs = [
          for (final need in latest.data?.items ?? const <BusinessNeed>[])
            if (need.companyId != own) need,
        ];
        return _NetworkingHomeFeed(
          tools: tools,
          tenantId: tenantId,
          fits: fits,
          partners: partners,
          summaries: summaries,
          preparing: preparing,
          latest: latest,
          needs: needs,
        );
      },
    );
  }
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
