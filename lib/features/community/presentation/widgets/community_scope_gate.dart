import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/community_models.dart';
import '../bloc/community_blocs.dart';

import 'community_no_association.dart';
import 'community_unavailable.dart';

/// Builds [child] for the association currently selected in the Community scope, or the loading,
/// failure and "no membership" states. Pages never take a tenant from user input or the URL.
class CommunityScopeGate extends StatelessWidget {
  const CommunityScopeGate({super.key, required this.title, required this.child});
  final String title;
  final Widget Function(BuildContext context, CommunityAssociation association) child;

  @override
  Widget build(BuildContext context) => BlocBuilder<CommunityScopeBloc, CommunityScopeState>(
    builder: (context, scope) {
      final current = scope.current;
      if (current == null) {
        return CommunityNoAssociation(title: title, scope: scope);
      }
      if (!current.communityAvailable) {
        return CommunityUnavailable(title: title, association: current);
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
