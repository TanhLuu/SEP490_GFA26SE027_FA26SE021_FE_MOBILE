part of 'networking_home_page.dart';

class _NetworkingHomeDetailsContentList extends StatelessWidget {
  const _NetworkingHomeDetailsContentList({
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
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        DiscoveryMarketSearch(onTap: () => context.push(networkingNeedsPath)),
        const SizedBox(height: 18),
        // The tools first, in reach without scrolling.
        DiscoveryNetworkingHomeContent(tools: tools, tenantId: tenantId),
        const SizedBox(height: 28),
        Text('Dành cho bạn', style: discoveryH2),
        const SizedBox(height: 2),
        Text(
          'Đối tác AI gợi ý cho các bài đăng của doanh nghiệp.',
          style: AppTypography.bodyMedium.copyWith(fontSize: 14),
        ),
        const SizedBox(height: 12),
        if (fits.loading && partners.isEmpty) const LinearProgressIndicator(),
        if (fits.failure != null)
          FailureNotice(
            failure: fits.failure!,
            message: networkingMessage(fits.failure!),
            onRetry: context.read<LoadCubit<CommunityPage<NeedRecommendationsSummary>>>().load,
          )
        else if (!fits.loading && partners.isEmpty)
          Text(
            summaries.isEmpty
                ? 'Đăng nhu cầu mua hoặc bán để AI gợi ý đối tác phù hợp.'
                : preparing
                ? 'AI đang chuẩn bị gợi ý cho các bài đăng của bạn.'
                : 'Chưa tìm thấy đối tác phù hợp. Thử bổ sung mô tả sản phẩm, dịch vụ trong bài đăng.',
            style: AppTypography.caption,
          )
        else
          _NetworkingHomeContent(partners: partners, tenantId: tenantId),
        if (summaries.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => context.push(networkingRecommendationsPath),
              child: const Text('Xem tất cả gợi ý của AI'),
            ),
          ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: Text('Mới đăng', style: discoveryH2)),
            TextButton(
              onPressed: () => context.push(networkingNeedsPath),
              child: const Text('Tất cả'),
            ),
          ],
        ),
        if (latest.loading && needs.isEmpty) const LinearProgressIndicator(),
        if (latest.failure != null)
          FailureNotice(
            failure: latest.failure!,
            message: networkingMessage(latest.failure!),
            onRetry: context.read<LoadCubit<CommunityPage<BusinessNeed>>>().load,
          )
        else if (!latest.loading && needs.isEmpty)
          Text('Chưa có bài đăng trong hiệp hội.', style: AppTypography.caption),
        for (final (index, need) in needs.take(5).indexed)
          DiscoveryLatestRow(
            need: need,
            last: index == needs.take(5).length - 1,
            onTap: () => context.push(networkingNeedPath(need.businessNeedId)),
          ),
      ],
    );
  }
}
