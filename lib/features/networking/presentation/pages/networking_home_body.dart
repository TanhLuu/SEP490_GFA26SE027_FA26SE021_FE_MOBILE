part of 'networking_home_page.dart';

class _NetworkingHomeDetails extends StatelessWidget {
  const _NetworkingHomeDetails({required this.tools, required this.tenantId});

  final List<({IconData icon, String path, String title})> tools;
  final String tenantId;

  @override
  Widget build(BuildContext context) {
    final tools = this.tools;
    final tenantId = this.tenantId;
    return Builder(
      builder: (context) {
        final fits = context.watch<LoadCubit<CommunityPage<NeedRecommendationsSummary>>>().state;
        final latest = context.watch<LoadCubit<CommunityPage<BusinessNeed>>>().state;
        final summaries = fits.data?.items ?? const <NeedRecommendationsSummary>[];
        // Every suggested partner with the own post it was suggested for, best first.
        final partners = [
          for (final summary in summaries)
            for (final item in summary.recommendations.items) (need: summary, item: item),
        ];
        final preparing = summaries.any((s) => s.recommendations.waiting);
        final own = ownCompanyId(context);
        final needs = [
          for (final need in latest.data?.items ?? const <BusinessNeed>[])
            if (need.companyId != own) need,
        ];
        return _NetworkingHomeDetailsContent(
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
