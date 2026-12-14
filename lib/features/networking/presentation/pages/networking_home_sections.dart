part of 'networking_home_page.dart';

class _NetworkingHomeSections extends StatelessWidget {
  const _NetworkingHomeSections({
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
    Future<void> open(String path) async {
      await context.push(path);
      if (!context.mounted) return;
      context.read<LoadBloc<CommunityPage<NeedRecommendationsSummary>>>().add(LoadRequested());
      context.read<LoadBloc<CommunityPage<BusinessNeed>>>().add(LoadRequested());
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
      children: [
        // The tools first, in one compact scrollable row without scrolling vertically.
        NetworkingToolGrid(open: open, tools: tools, tenantId: tenantId),
        const SizedBox(height: 18),
        Text('Dành cho bạn', style: discoveryH2),
        const SizedBox(height: 2),
        Text(
          'Đối tác được gợi ý cho các bài đăng của doanh nghiệp.',
          style: AppTypography.bodyMedium.copyWith(fontSize: 14),
        ),
        const SizedBox(height: 12),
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
                : preparing
                ? 'Hệ thống đang chuẩn bị gợi ý cho các bài đăng của bạn.'
                : 'Chưa tìm thấy đối tác phù hợp. Thử bổ sung mô tả sản phẩm, dịch vụ trong bài đăng.',
            style: AppTypography.caption,
          )
        else
          _PartnerCarousel(partners: partners, tenantId: tenantId),
        if (summaries.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => open(networkingRecommendationsPath),
              child: const Text('Xem tất cả gợi ý đối tác'),
            ),
          ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: Text('Mới đăng', style: discoveryH2)),
            TextButton(onPressed: () => open(networkingNeedsPath), child: const Text('Tất cả')),
          ],
        ),
        if (latest.loading && needs.isEmpty) const LinearProgressIndicator(),
        if (latest.failure != null)
          FailureNotice(
            failure: latest.failure!,
            message: networkingMessage(latest.failure!),
            onRetry: () =>
                context.read<LoadBloc<CommunityPage<BusinessNeed>>>().add(LoadRequested()),
          )
        else if (!latest.loading && needs.isEmpty)
          Text('Chưa có bài đăng trong hiệp hội.', style: AppTypography.caption),
        for (final (index, need) in needs.take(5).indexed)
          DiscoveryLatestRow(
            need: need,
            last: index == needs.take(5).length - 1,
            onTap: () => open(networkingNeedPath(need.businessNeedId, tenantId: tenantId)),
          ),
      ],
    );
  }
}
