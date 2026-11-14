import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';

import '../../../../app/theme/app_spacing.dart';

import '../../data/community_repository.dart';
import '../../domain/community_messages.dart';
import '../../domain/community_models.dart';
import '../bloc/community_cubits.dart';
import '../community_routes.dart';
import 'community_widgets.dart';

import 'community_notice_block.dart';
import 'community_article_row.dart';

/// "Bản tin" of the association space (design D): the latest notices as quiet filled blocks,
/// then the latest news as rows with a small cover on the right; each list opens in full.
class CommunityBulletin extends StatelessWidget {
  const CommunityBulletin({super.key, required this.tenantId});
  final String tenantId;

  @override
  Widget build(BuildContext context) {
    final repository = context.read<CommunityRepository>();
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              LoadCubit<CommunityPage<MemberNotice>>(() => repository.notices(tenantId, 1))..load(),
        ),
        BlocProvider(
          create: (_) =>
              LoadCubit<CommunityPage<ArticleSummary>>(() => repository.feed(tenantId, 1))..load(),
        ),
      ],
      child: Builder(
        builder: (context) {
          final notices = context.watch<LoadCubit<CommunityPage<MemberNotice>>>().state;
          final news = context.watch<LoadCubit<CommunityPage<ArticleSummary>>>().state;
          final noticeItems = notices.data?.items ?? const <MemberNotice>[];
          final articles = news.data?.items ?? const <ArticleSummary>[];
          return _CommunityBulletinContent(
            notices: notices,
            news: news,
            noticeItems: noticeItems,
            articles: articles,
            tenantId: tenantId,
          );
        },
      ),
    );
  }
}

class _CommunityBulletinContent extends StatelessWidget {
  const _CommunityBulletinContent({
    required this.notices,
    required this.news,
    required this.noticeItems,
    required this.articles,
    required this.tenantId,
  });

  final LoadState<CommunityPage<MemberNotice>> notices;
  final LoadState<CommunityPage<ArticleSummary>> news;
  final List<MemberNotice> noticeItems;
  final List<ArticleSummary> articles;
  final String tenantId;

  @override
  Widget build(BuildContext context) {
    final notices = this.notices;
    final news = this.news;
    final noticeItems = this.noticeItems;
    final articles = this.articles;
    final tenantId = this.tenantId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (notices.loading || news.loading) const LinearProgressIndicator(),
        if (notices.failure != null)
          FailureNotice(
            failure: notices.failure!,
            message: communityMessage(notices.failure!),
            onRetry: context.read<LoadCubit<CommunityPage<MemberNotice>>>().load,
          ),
        for (final notice in noticeItems.take(2))
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: CommunityNoticeBlock(
              notice: notice,
              onTap: () async {
                final reload = context.read<LoadCubit<CommunityPage<MemberNotice>>>().load;
                await context.push(communityNoticePath(notice.noticeId));
                unawaited(reload());
              },
            ),
          ),
        if (noticeItems.length > 2 || (notices.data?.totalCount ?? 0) > 2)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => context.push(communityNoticesPath),
              child: Text('Tất cả ${notices.data!.totalCount} thông báo'),
            ),
          ),
        if (news.failure != null)
          FailureNotice(
            failure: news.failure!,
            message: communityMessage(news.failure!),
            onRetry: context.read<LoadCubit<CommunityPage<ArticleSummary>>>().load,
          ),
        for (final (index, article) in articles.take(6).indexed)
          CommunityArticleRow(
            article: article,
            tenantId: tenantId,
            last: index == articles.take(6).length - 1,
          ),
        if (!news.loading &&
            !notices.loading &&
            news.failure == null &&
            notices.failure == null &&
            articles.isEmpty &&
            noticeItems.isEmpty)
          const EmptyNotice(
            title: 'Chưa có tin mới',
            message: 'Tin tức và thông báo của hiệp hội sẽ xuất hiện tại đây.',
          ),
        if (articles.isNotEmpty || noticeItems.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s3),
          const _CommunityBulletinActions(),
        ],
      ],
    );
  }
}

class _CommunityBulletinActions extends StatelessWidget {
  const _CommunityBulletinActions();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => context.push(communityNewsPath),
            child: const Text('Tất cả tin tức'),
          ),
        ),
        const SizedBox(width: AppSpacing.s3),
        Expanded(
          child: OutlinedButton(
            onPressed: () => context.push(communityNoticesPath),
            child: const Text('Thông báo'),
          ),
        ),
      ],
    );
  }
}
