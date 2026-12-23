import '../../../../core/bloc/paged_bloc.dart';
import '../../../../core/bloc/load_bloc.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import '../../../../core/widgets/d_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/business_shell.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/app_ui.dart';
import '../../domain/community_repository.dart';
import '../../domain/community_messages.dart';
import '../../domain/community_models.dart';
import '../community_routes.dart';
import '../widgets/community_widgets.dart';

/// Important and unread marks as text, so meaning never depends on color alone.
class NoticeBadges extends StatelessWidget {
  const NoticeBadges({super.key, required this.notice});
  final MemberNotice notice;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.s2,
    runSpacing: AppSpacing.s2,
    children: [
      if (notice.important) const StatusBadge(label: 'Quan trọng', tone: StatusTone.danger),
      if (notice.readAt == null) const StatusBadge(label: 'Chưa đọc', tone: StatusTone.info),
    ],
  );
}

/// Notices the association sent to this owner; unread important ones stay on top (Backend order).
class NoticeListPage extends StatelessWidget {
  const NoticeListPage({super.key});

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Thông báo từ hiệp hội',
    child: (context, association) => BlocProvider(
      key: ValueKey(association.tenantId),
      create: (_) => PagedBloc<MemberNotice>(
        (page) => context.read<CommunityRepository>().notices(association.tenantId, page),
      )..add(PageRefreshRequested()),
      child: Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Thông báo từ hiệp hội'))),
        body: PagedListView<MemberNotice>(
          copy: noticeCopy,
          emptyTitle: 'Chưa có thông báo',
          emptyMessage: 'Thông báo hiệp hội gửi tới doanh nghiệp sẽ xuất hiện tại đây.',
          itemBuilder: (context, notice) => Card(
            child: ListTile(
              title: Text(
                notice.title,
                style: notice.readAt == null
                    ? AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w700)
                    : AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w500),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: AppSpacing.s2),
                  NoticeBadges(notice: notice),
                  const SizedBox(height: AppSpacing.s2),
                  Text(notice.body, maxLines: 2, overflow: TextOverflow.ellipsis),
                  Text(when(notice.deliveredAt), style: AppTypography.caption),
                ],
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final list = context.read<PagedBloc<MemberNotice>>();
                await context.push(communityNoticePath(notice.noticeId));
                // Opening marks the notice read; show it without the unread mark.
                list.add(PageRefreshRequested());
              },
            ),
          ),
        ),
      ),
    ),
  );
}

/// Opening a notice records the first reading (a missed receipt is retried on the next opening).
class NoticeDetailPage extends StatelessWidget {
  const NoticeDetailPage({super.key, required this.noticeId, this.tenantId});
  final String noticeId;
  final String? tenantId;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Thông báo từ hiệp hội',
    child: (context, association) {
      final tenant = tenantId ?? association.tenantId;
      return BlocProvider(
        key: ValueKey('$tenant:$noticeId'),
        create: (_) => LoadBloc<MemberNotice>(() async {
          final repository = context.read<CommunityRepository>();
          final notice = await repository.notice(tenant, noticeId);
          if (notice.readAt == null) {
            unawaited(repository.readNotice(tenant, noticeId).catchError((Object _) {}));
          }
          return notice;
        })..add(LoadRequested()),
        child: BlocBuilder<LoadBloc<MemberNotice>, LoadState<MemberNotice>>(
          builder: (context, state) {
            final notice = state.data;
            return Scaffold(
              appBar: dLargeTitleBar('Thông báo từ hiệp hội'),
              body: ListView(
                padding: const EdgeInsets.all(AppSpacing.screen),
                children: [
                  if (state.loading) const LinearProgressIndicator(),
                  if (state.failure != null)
                    FailureNotice(
                      failure: state.failure!,
                      message: communityMessage(state.failure!, noticeCopy),
                      onRetry: () => context.read<LoadBloc<MemberNotice>>().add(LoadRequested()),
                    ),
                  if (notice != null)
                    FadeSlideIn(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (notice.important)
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: StatusBadge(label: 'Quan trọng', tone: StatusTone.danger),
                            ),
                          const SizedBox(height: AppSpacing.s3),
                          Semantics(
                            header: true,
                            child: Text(notice.title, style: AppTypography.brandTitle),
                          ),
                          const SizedBox(height: AppSpacing.s2),
                          Text(when(notice.deliveredAt), style: AppTypography.caption),
                          const SizedBox(height: AppSpacing.s5),
                          SelectableText(
                            notice.body,
                            style: AppTypography.bodyLarge.copyWith(fontSize: 17, height: 28 / 17),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      );
    },
  );
}
