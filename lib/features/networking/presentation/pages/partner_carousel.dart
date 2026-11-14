part of 'networking_home_page.dart';

class _NetworkingHomeContent extends StatelessWidget {
  const _NetworkingHomeContent({required this.partners, required this.tenantId});

  final List<({RecommendedCompany item, NeedRecommendationsSummary need})> partners;
  final String tenantId;

  @override
  Widget build(BuildContext context) {
    final partners = this.partners;
    final tenantId = this.tenantId;
    return SizedBox(
      height: 240 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: partners.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        // The card opens the AI's assessment of this one partner in a sheet.
        itemBuilder: (context, i) => DiscoveryPartnerCard(
          need: partners[i].need,
          item: partners[i].item,
          onTap: () => discoveryShowPartnerAssessment(
            context,
            needId: partners[i].need.businessNeedId,
            needTitle: partners[i].need.title,
            item: partners[i].item,
            tenantId: tenantId,
            generatedAt: partners[i].need.recommendations.generatedAt,
            refreshing: partners[i].need.recommendations.refreshing,
            suggestions: partners[i].need.recommendations.items.length,
          ),
        ),
      ),
    );
  }
}
