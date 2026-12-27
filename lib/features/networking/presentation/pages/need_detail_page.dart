import '../../../../core/bloc/load_bloc.dart';
import 'need_heading.dart';
import '../widgets/business_trade_details.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/d_list.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

import '../networking_paths.dart';
import 'post_pages_helpers.dart';
import '../networking_identity.dart';

import '../widgets/need_recommendations_card.dart';
import '../widgets/connect_request_card.dart';

class NeedDetailPage extends StatelessWidget {
  const NeedDetailPage({super.key, required this.needId, this.tenantId});
  final String? tenantId;
  final String needId;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    tenantId: tenantId,
    title: 'Bài đăng B2B',
    child: (context, association) => BlocProvider(
      key: ValueKey(association.tenantId),
      create: (_) => LoadBloc<BusinessNeed>(
        () => context.read<NetworkingRepository>().need(association.tenantId, needId),
      )..add(LoadRequested()),
      child: BlocBuilder<LoadBloc<BusinessNeed>, LoadState<BusinessNeed>>(
        builder: (context, state) {
          void reload() => context.read<LoadBloc<BusinessNeed>>().add(LoadRequested());
          final need = state.failure == null ? state.data : null;
          final companyId = ownCompanyId(context);
          final own = need != null && need.companyId.toLowerCase() == companyId.toLowerCase();
          return Scaffold(
            appBar: dLargeTitleBar('Bài đăng'),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                if (state.loading) const LinearProgressIndicator(),
                if (state.failure != null)
                  FailureNotice(
                    failure: state.failure!,
                    message: state.failure?.code == 'BUSINESS_NEED_NOT_FOUND'
                        ? 'Bài đăng đã ngừng hiển thị hoặc bạn không còn quyền xem trong hiệp hội này.'
                        : networkingMessage(state.failure!, networkingCopy),
                    onRetry: () => context.read<LoadBloc<BusinessNeed>>().add(LoadRequested()),
                  ),
                if (need != null) ...[
                  NeedHeading(need: need),
                  const SizedBox(height: 16),
                  if (own)
                    _OwnNeedNotice(need: need, reload: reload)
                  else
                    DListRow(
                      leading: Icon(Icons.storefront_outlined, color: AppColors.primary),
                      title: need.companyName ?? 'Xem hồ sơ doanh nghiệp đăng',
                      subtitle: 'Xem hồ sơ, ngành nghề và các bài đăng khác',
                      last: true,
                      onTap: () async {
                        await context.push(
                          networkingCompanyPath(need.companyId, tenantId: association.tenantId),
                        );
                        if (context.mounted) reload();
                      },
                    ),
                  if (need.description.isNotEmpty) ...[
                    const DHeading('Mô tả'),
                    Text(need.description, style: AppTypography.bodyLarge),
                  ],
                  BusinessTradeDetails(need: need),
                  // On one's own post the AI partners follow the post, as short rows.
                  if (own) ...[
                    const SizedBox(height: 16),
                    NeedRecommendationsCard(
                      tenantId: association.tenantId,
                      needId: need.businessNeedId,
                      needTitle: need.title,
                    ),
                  ],
                  if (!own && !state.loading) ...[
                    const DHeading('Liên hệ'),
                    ConnectRequestCard(
                      connection: need.connection,
                      postTitle: need.title,
                      reload: reload,
                      tenantId: association.tenantId,
                      targetCompanyId: need.companyId,
                      sourceType: 'BUSINESS_NEED',
                      sourceRefId: need.businessNeedId,
                    ),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    ),
  );
}

class _OwnNeedNotice extends StatelessWidget {
  const _OwnNeedNotice({required this.need, required this.reload});
  final VoidCallback reload;

  final BusinessNeed need;

  @override
  Widget build(BuildContext context) {
    return DListRow(
      leading: Icon(Icons.edit_note_rounded, color: AppColors.primary),
      title: 'Bài đăng của doanh nghiệp bạn',
      subtitle: 'Sửa nội dung, gia hạn hoặc đóng bài',
      last: true,
      onTap: () async {
        await openOwnPost(context, need.businessNeedId);
        if (context.mounted) reload();
      },
    );
  }
}
