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
      if (scope.loading || scope.failure != null) {
        return CommunityNoAssociation(title: title, scope: scope);
      }
      if (current != null && !current.communityAvailable) {
        return CommunityUnavailable(title: title, association: current);
      }
      if (current != null) {
        // CommunityScopeBloc is recreated by the shell for every account/company change.
        return KeyedSubtree(
          key: ValueKey((context.read<CommunityScopeBloc>(), current.tenantId)),
          child: child(context, current),
        );
      }
      return CommunityNoAssociation(title: title, scope: scope);
    },
  );
}
