import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../domain/community_messages.dart';
import '../../domain/community_models.dart';
import '../bloc/community_blocs.dart';

import 'community_no_association.dart';
import 'community_unavailable.dart';
import 'empty_notice.dart';
import 'failure_notice.dart';

class CommunityScopeGate extends StatelessWidget {
  const CommunityScopeGate({
    super.key,
    required this.title,
    required this.child,
    this.tenantId,
    this.allowInactive = false,
  });
  final String title;

  /// The page also opens for a suspended or closed association and limits itself to what remains readable.
  final bool allowInactive;
  final String? tenantId;
  final Widget Function(BuildContext context, CommunityAssociation association) child;

  @override
  Widget build(BuildContext context) => BlocBuilder<CommunityScopeBloc, CommunityScopeState>(
    builder: (context, scope) {
      final current = scope.resolve(tenantId);
      if (current == null) {
        if (tenantId != null) {
          return _MissingNotificationScope(title: title, scope: scope);
        }
        return CommunityNoAssociation(title: title, scope: scope);
      }
      if (!current.communityAvailable && !(allowInactive && current.inactive)) {
        return CommunityUnavailable(
          title: title,
          association: current,
          fixedScope: tenantId != null,
        );
      }
      // Keep the page mounted during refresh; a confirmed loss of access removes it above.
      // Block interaction until verification succeeds and cover cached content on failure.
      return Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            excluding: scope.loading || scope.failure != null,
            child: AbsorbPointer(
              absorbing: scope.loading || scope.failure != null,
              child: KeyedSubtree(
                key: ValueKey((context.read<CommunityScopeBloc>(), current.tenantId)),
                child: child(context, current),
              ),
            ),
          ),
          if (scope.loading)
            const Align(alignment: Alignment.topCenter, child: LinearProgressIndicator()),
          if (scope.failure != null) CommunityNoAssociation(title: title, scope: scope),
        ],
      );
    },
  );
}

class _MissingNotificationScope extends StatelessWidget {
  const _MissingNotificationScope({required this.title, required this.scope});

  final String title;
  final CommunityScopeState scope;

  @override
  Widget build(BuildContext context) {
    final failure = scope.failure;
    void reload() => context.read<CommunityScopeBloc>().add(CommunityScopeLoadRequested());
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          if (scope.loading)
            const LinearProgressIndicator()
          else if (failure != null)
            FailureNotice(failure: failure, message: communityMessage(failure), onRetry: reload)
          else ...[
            const EmptyNotice(
              title: 'Không có quyền truy cập',
              message:
                  'Doanh nghiệp không còn quyền xem nội dung của hiệp hội trong thông báo này.',
            ),
            OutlinedButton(onPressed: reload, child: const Text('Tải lại')),
          ],
        ],
      ),
    );
  }
}
