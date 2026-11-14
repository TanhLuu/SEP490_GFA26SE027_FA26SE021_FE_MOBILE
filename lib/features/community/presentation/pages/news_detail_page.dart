import '../../../../core/bloc/load_bloc.dart';
import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'dart:async';

import '../../domain/community_repository.dart';

import '../../domain/community_models.dart';

import '../widgets/community_widgets.dart';

import '../widgets/news_detail_view.dart';

class NewsDetailPage extends StatelessWidget {
  const NewsDetailPage({super.key, required this.articleId, this.tenantId});
  final String articleId;
  final String? tenantId;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Tin tức',
    child: (context, association) => BlocProvider(
      key: ValueKey('${tenantId ?? association.tenantId}:$articleId'),
      create: (_) => LoadBloc<Article>(() async {
        final repository = context.read<CommunityRepository>();
        final article = await repository.article(tenantId ?? association.tenantId, articleId);
        unawaited(
          repository
              .readArticle(tenantId ?? association.tenantId, articleId)
              .catchError((Object _) {}),
        );
        return article;
      })..add(LoadRequested()),
      child: BlocBuilder<LoadBloc<Article>, LoadState<Article>>(
        builder: (context, state) {
          final article = state.data;
          return NewsDetailView(
            article: article,
            tenantId: tenantId,
            state: state,
            association: association,
          );
        },
      ),
    ),
  );
}
