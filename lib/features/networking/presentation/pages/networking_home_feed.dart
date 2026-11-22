part of 'networking_home_page.dart';

class _NetworkingHomeFeed extends StatelessWidget {
  const _NetworkingHomeFeed({
    required this.tools,
    required this.tenantId,
    required this.fits,
    required this.partners,
    required this.summaries,
    required this.preparing,
    required this.latest,
    required this.needs,
  });

  final List<({IconData icon, String path, String title})> tools;
  final String tenantId;
  final LoadState<CommunityPage<NeedRecommendationsSummary>> fits;
  final List<({RecommendedCompany item, NeedRecommendationsSummary need})> partners;
  final List<NeedRecommendationsSummary> summaries;
  final bool preparing;
  final LoadState<CommunityPage<BusinessNeed>> latest;
  final List<BusinessNeed> needs;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => Future.wait([
        context.read<LoadBloc<CommunityPage<NeedRecommendationsSummary>>>().ask(LoadRequested()),
        context.read<LoadBloc<CommunityPage<BusinessNeed>>>().ask(LoadRequested()),
      ]),
      child: _NetworkingHomeSections(
        tools: tools,
        tenantId: tenantId,
        fits: fits,
        partners: partners,
        summaries: summaries,
        preparing: preparing,
        latest: latest,
        needs: needs,
      ),
    );
  }
}
