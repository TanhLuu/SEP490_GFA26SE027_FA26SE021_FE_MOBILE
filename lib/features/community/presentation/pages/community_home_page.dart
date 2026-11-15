import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:bizconnect_mobile/features/membership/membership_api.dart';

import '../../domain/community_messages.dart';

import '../bloc/community_blocs.dart';

import '../widgets/community_widgets.dart';

import '../../../../app/router/business_shell.dart';
import '../widgets/community_bulletin.dart';
import '../widgets/community_unavailable.dart';

class CommunityHomePage extends StatelessWidget {
  const CommunityHomePage({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<CommunityScopeBloc, CommunityScopeState>(
    builder: (context, scope) {
      final bloc = context.read<CommunityScopeBloc>();
      final current = scope.current;
      if (!scope.loading && current != null && !current.communityAvailable) {
        return CommunityUnavailable(title: 'Cộng đồng', association: current);
      }
      return Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Cộng đồng'))),
        body: RefreshIndicator(
          onRefresh: () => bloc.ask(CommunityScopeLoadRequested()),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              if (scope.loading) const LinearProgressIndicator(),
              if (scope.failure != null)
                FailureNotice(
                  failure: scope.failure!,
                  message: communityMessage(scope.failure!),
                  onRetry: () => bloc.add(CommunityScopeLoadRequested()),
                ),
              if (!scope.loading && scope.failure == null && current == null) ...[
                const EmptyNotice(
                  title: 'Doanh nghiệp chưa tham gia hiệp hội nào',
                  message:
                      'Tin tức, khảo sát, biểu quyết và sự kiện hiển thị theo hiệp hội mà doanh nghiệp là hội viên.',
                ),
                FilledButton(
                  onPressed: () => context.go(intakePath),
                  child: const Text('Đăng ký hội viên'),
                ),
              ],
              // The association's name, status and sections are in the colored header.
              if (!scope.loading && scope.failure == null && current?.communityAvailable == true)
                CommunityBulletin(key: ValueKey(current!.tenantId), tenantId: current.tenantId),
            ],
          ),
        ),
      );
    },
  );
}
