part of 'networking_home_page.dart';

class _NetworkingHomeDetailsContent extends StatelessWidget {
  const _NetworkingHomeDetailsContent({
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
    final tools = this.tools;
    final tenantId = this.tenantId;
    final fits = this.fits;
    final partners = this.partners;
    final summaries = this.summaries;
    final preparing = this.preparing;
    final latest = this.latest;
    final needs = this.needs;
    return RefreshIndicator(
      onRefresh: () => Future.wait([
        context.read<LoadCubit<CommunityPage<NeedRecommendationsSummary>>>().load(),
        context.read<LoadCubit<CommunityPage<BusinessNeed>>>().load(),
      ]),
      child: _NetworkingHomeDetailsContentList(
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
