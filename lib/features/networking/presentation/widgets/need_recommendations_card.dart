import 'supply_plan_card.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/inline_alert.dart';

import '../../domain/networking_repository.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';
import '../bloc/networking_blocs.dart';
import '../networking_identity.dart';

import 'need_recommendations_header.dart';
import 'market_post_card.dart';
import '../pages/discovery_pages_helpers.dart';

/// Stored AI partner suggestions for an own need in the selected association (design D): a
/// heading with refresh, the state of the list, then each partner as the shared post card; tap one for the
/// terms compared, the AI's reasons and the way to connect. The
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
    create: (_) => NeedRecommendationsBloc(
      context.read<NetworkingRepository>(),
      ownCompanyId(context),
      needId,
      tenantId,
    )..add(const NeedRecommendationsLoadRequested()),
    child: BlocConsumer<NeedRecommendationsBloc, NeedRecommendationsState>(
      listenWhen: (previous, current) =>
          current.hidden != null && !identical(previous.hidden, current.hidden),
      listener: (context, state) {
        final bloc = context.read<NeedRecommendationsBloc>();
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Đã ẩn ${state.hidden!.company.displayName} khỏi gợi ý của bài này tại tất cả hiệp hội.',
              ),
              action: SnackBarAction(
                label: 'Hoàn tác',
                onPressed: () => bloc.add(const NeedRecommendationsRestoreRequested()),
              ),
            ),
          );
      },
      builder: (context, state) {
        final bloc = context.read<NeedRecommendationsBloc>();
        final data = state.data;
        final items = data?.items ?? const <RecommendedCompany>[];
        return _RecommendationList(
          data: data,
          bloc: bloc,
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

class _RecommendationList extends StatelessWidget {
  const _RecommendationList({
    required this.data,
    required this.bloc,
    required this.items,
    required this.needId,
    required this.needTitle,
    required this.tenantId,
    required this.state,
  });

  final StoredRecommendations? data;
  final NeedRecommendationsBloc bloc;
  final List<RecommendedCompany> items;
  final String needId;
  final String needTitle;
  final String tenantId;
  final NeedRecommendationsState state;

  @override
  Widget build(BuildContext context) {
    final data = this.data;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        NeedRecommendationsHeader(data: data, bloc: bloc, state: state),
        Text(
          'Lấy từ bài mua, bài bán của hội viên trong hiệp hội và tự cập nhật khi có thay đổi.',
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
        if (data?.isBasicFallback == true)
          const InlineAlert(
            tone: AlertTone.warning,
            message:
                'AI đang tạm không dùng được. Danh sách hiện tại chỉ xếp theo từ khóa, chưa được AI xác minh sản phẩm; chưa có phương án ghép nguồn cung.',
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
            data.isBasicFallback
                ? 'Lượt xếp hạng từ khóa hiện tại chưa có gợi ý. Hãy bổ sung tên sản phẩm, quy cách hoặc mô tả để thử lại.'
                : 'Lượt tìm hiện tại chưa có gợi ý. Hãy bổ sung tên sản phẩm, quy cách hoặc quay lại khi có bài đăng mới.',
            style: AppTypography.bodyMedium,
          ),
        if (data != null && !data.pending)
          SupplyPlanCard(
            plan: data.isBasicFallback || items.any((item) => item.isBasic)
                ? null
                : data.supplyPlan,
          ),
        for (final item in items)
          MarketPostCard.suggestion(
            item,
            trailing: PopupMenuButton<int>(
              tooltip: 'Thao tác',
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.more_horiz_rounded),
              enabled: !state.busy,
              onSelected: (_) => bloc.add(NeedRecommendationsDismissRequested(item)),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 0,
                  child: Text('Ẩn ${item.company.displayName} cho bài này ở mọi hiệp hội'),
                ),
              ],
            ),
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
              'AI chỉ gợi ý, không bảo đảm giao dịch. Giá, số lượng và thời gian được so theo thông tin hai bên khai báo.',
              style: AppTypography.caption,
            ),
          ),
      ],
    );
  }
}
