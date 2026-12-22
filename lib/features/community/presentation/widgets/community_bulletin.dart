import '../../../../core/bloc/load_bloc.dart';
import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';

import '../../domain/community_repository.dart';
import '../../domain/community_messages.dart';
import '../../domain/community_models.dart';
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
              LoadBloc<CommunityPage<MemberNotice>>(() => repository.notices(tenantId, 1))
                ..add(LoadRequested()),
        ),
        BlocProvider(
          create: (_) =>
              LoadBloc<CommunityPage<ArticleSummary>>(() => repository.feed(tenantId, 1))
                ..add(LoadRequested()),
        ),
      ],
      child: Builder(
        builder: (context) {
          final notices = context.watch<LoadBloc<CommunityPage<MemberNotice>>>().state;
          final news = context.watch<LoadBloc<CommunityPage<ArticleSummary>>>().state;
          final noticeItems = notices.data?.items ?? const <MemberNotice>[];
          final articles = news.data?.items ?? const <ArticleSummary>[];
          return _BulletinFeed(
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

class _BulletinFeed extends StatelessWidget {
  const _BulletinFeed({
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (notices.loading || news.loading) const LinearProgressIndicator(),
        if (notices.failure != null)
          FailureNotice(
            failure: notices.failure!,
            message: communityMessage(notices.failure!),
            onRetry: () =>
                context.read<LoadBloc<CommunityPage<MemberNotice>>>().add(LoadRequested()),
          ),
        for (final notice in noticeItems.take(2))
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: CommunityNoticeBlock(
              notice: notice,
              onTap: () async {
                final notices = context.read<LoadBloc<CommunityPage<MemberNotice>>>();
                await context.push(communityNoticePath(notice.noticeId));
                notices.add(LoadRequested());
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
            onRetry: () =>
                context.read<LoadBloc<CommunityPage<ArticleSummary>>>().add(LoadRequested()),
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
          const _BulletinLinks(),
        ],
      ],
    );
  }
}

class _BulletinLinks extends StatelessWidget {
  const _BulletinLinks();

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
            child: const Text('Tất cả thông báo'),
          ),
        ),
      ],
    );
  }
}
