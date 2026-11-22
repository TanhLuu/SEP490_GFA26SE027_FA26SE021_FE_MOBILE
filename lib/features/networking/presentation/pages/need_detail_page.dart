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
import '../networking_identity.dart';

import '../widgets/need_recommendations_card.dart';
import '../widgets/connect_request_card.dart';

class NeedDetailPage extends StatelessWidget {
  const NeedDetailPage({super.key, required this.needId});
  final String needId;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Bài đăng B2B',
    child: (context, association) => BlocProvider(
      key: ValueKey(association.tenantId),
      create: (_) => LoadBloc<BusinessNeed>(
        () => context.read<NetworkingRepository>().need(association.tenantId, needId),
      )..add(LoadRequested()),
      child: BlocBuilder<LoadBloc<BusinessNeed>, LoadState<BusinessNeed>>(
        builder: (context, state) {
          final need = state.data;
          final companyId = ownCompanyId(context);
          final own = need != null && need.companyId.toLowerCase() == companyId.toLowerCase();
          return Scaffold(
            appBar: AppBar(),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                if (state.loading) const LinearProgressIndicator(),
                if (state.failure != null)
                  FailureNotice(
                    failure: state.failure!,
                    message: networkingMessage(state.failure!, networkingCopy),
                    onRetry: () => context.read<LoadBloc<BusinessNeed>>().add(LoadRequested()),
                  ),
                if (need != null) ...[
                  NeedHeading(need: need),
                  const SizedBox(height: 16),
                  if (own)
                    _OwnNeedNotice(need: need)
                  else
                    DListRow(
                      leading: Icon(Icons.storefront_outlined, color: AppColors.primary),
                      title: 'Xem hồ sơ doanh nghiệp đăng',
                      subtitle: 'Ngành nghề, giới thiệu và các bài đăng khác',
                      last: true,
                      onTap: () => context.push(networkingCompanyPath(need.companyId)),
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
                  if (!own) ...[
                    const DHeading('Liên hệ'),
                    ConnectRequestCard(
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
  const _OwnNeedNotice({required this.need});

  final BusinessNeed need;

  @override
  Widget build(BuildContext context) {
    return DListRow(
      leading: Icon(Icons.edit_note_rounded, color: AppColors.primary),
      title: 'Bài đăng của doanh nghiệp bạn',
      subtitle: 'Sửa nội dung, gia hạn hoặc đóng bài',
      last: true,
      onTap: () =>
          context.push('$networkingMyPostsPath/${Uri.encodeComponent(need.businessNeedId)}'),
    );
  }
}
