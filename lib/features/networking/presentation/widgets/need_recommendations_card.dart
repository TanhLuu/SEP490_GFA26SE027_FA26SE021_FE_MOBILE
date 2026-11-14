import 'supply_plan_card.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/inline_alert.dart';

import '../../data/networking_repository.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';
import '../bloc/networking_cubits.dart';
import '../networking_paths.dart';

import 'discovery_need_recommendations_card_actions.dart';
import 'discovery_partner_row.dart';
import '../pages/discovery_pages_helpers.dart';

/// Stored AI partner suggestions for an own need in the selected association (design D): a
/// heading with refresh, the state of the list, then each partner as a card — who it is, how well
/// it matches, the related post and trade terms, the AI's reasons and the way to the company. The
/// Backend keeps only eligible member companies and refreshes the list; results are advisory.
class NeedRecommendationsCard extends StatelessWidget {
  const NeedRecommendationsCard({
    super.key,
    required this.tenantId,
    required this.needId,
    this.needTitle = '',
  });
  final String tenantId;
  final String needId;
  final String needTitle;

  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey('$tenantId:$needId:${ownCompanyId(context)}'),
    create: (_) => NeedRecommendationsCubit(
      context.read<NetworkingRepository>(),
      ownCompanyId(context),
      needId,
      tenantId,
    )..load(),
    child: BlocConsumer<NeedRecommendationsCubit, NeedRecommendationsState>(
      listenWhen: (previous, current) =>
          current.hidden != null && !identical(previous.hidden, current.hidden),
      listener: (context, state) {
        final cubit = context.read<NeedRecommendationsCubit>();
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Đã ẩn ${state.hidden!.company.displayName} khỏi gợi ý.'),
              action: SnackBarAction(label: 'Hoàn tác', onPressed: cubit.restore),
            ),
          );
      },
      builder: (context, state) {
        final cubit = context.read<NeedRecommendationsCubit>();
        final data = state.data;
        final items = data?.items ?? const <RecommendedCompany>[];
        return _NeedRecommendationsCardContent(
          data: data,
          cubit: cubit,
          items: items,
          needId: needId,
          needTitle: needTitle,
          tenantId: tenantId,
          state: state,
        );
      },
    ),
  );
}

class _NeedRecommendationsCardContent extends StatelessWidget {
  const _NeedRecommendationsCardContent({
    required this.data,
    required this.cubit,
    required this.items,
    required this.needId,
    required this.needTitle,
    required this.tenantId,
    required this.state,
  });

  final StoredRecommendations? data;
  final NeedRecommendationsCubit cubit;
  final List<RecommendedCompany> items;
  final String needId;
  final String needTitle;
  final String tenantId;

  final NeedRecommendationsState state;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final data = this.data;
    final cubit = this.cubit;
    final items = this.items;
    final needId = this.needId;
    final needTitle = this.needTitle;
    final tenantId = this.tenantId;
    final state = this.state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        DiscoveryNeedRecommendationsCardActions(data: data, cubit: cubit, state: state),
        Text(
          'Doanh nghiệp hội viên có hồ sơ phù hợp với bài đăng này; danh sách tự cập nhật khi '
          'bài đăng hoặc hội viên thay đổi.',
          style: AppTypography.bodyMedium.copyWith(fontSize: 14),
        ),
        const SizedBox(height: 12),
        if (state.failure != null)
          InlineAlert(tone: AlertTone.danger, message: networkingMessage(state.failure!)),
        if (data == null && state.loading) const LinearProgressIndicator(),
        if (data != null && data.pending)
          const InlineAlert(
            message: 'Hệ thống đang chuẩn bị gợi ý đối tác cho bài đăng này và sẽ tự cập nhật.',
          ),
        if (data?.lastErrorCode case final code?)
          InlineAlert(
            tone: AlertTone.warning,
            message:
                '${networkingCodeMessage(code)}${items.isNotEmpty ? ' Đang hiển thị gợi ý gần nhất còn hợp lệ.' : ''}',
          ),
        if (data != null && !data.pending && data.refreshing && data.lastErrorCode == null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('Đang cập nhật gợi ý mới…', style: AppTypography.caption),
          ),
        if (data != null &&
            !data.pending &&
            !data.refreshing &&
            data.lastErrorCode == null &&
            items.isEmpty)
          Text(
            'Chưa tìm thấy bài đăng mua/bán đối ứng phù hợp trong hiệp hội. Bạn có thể bổ sung '
            'thông tin sản phẩm hoặc quay lại khi có bài đăng mới.',
            style: AppTypography.bodyMedium,
          ),
        if (data != null && !data.pending) SupplyPlanCard(plan: data.supplyPlan),
        for (final (index, item) in items.indexed)
          DiscoveryPartnerRow(
            item: item,
            last: index == items.length - 1,
            busy: state.busy,
            onDismiss: () => cubit.dismiss(item),
            onTap: () => discoveryShowPartnerAssessment(
              context,
              needId: needId,
              needTitle: needTitle,
              item: item,
              tenantId: tenantId,
              generatedAt: data?.generatedAt,
              refreshing: data?.refreshing == true,
            ),
          ),
        if (data != null && !data.pending)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Xếp hạng theo độ liên quan nội dung (nếu gói hỗ trợ) hoặc mức trùng khớp từ khóa '
              'với hồ sơ doanh nghiệp. Đây là gợi ý tham khảo.',
              style: AppTypography.caption,
            ),
          ),
      ],
    );
  }
}
