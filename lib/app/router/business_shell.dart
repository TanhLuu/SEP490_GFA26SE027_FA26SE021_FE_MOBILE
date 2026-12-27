export '../../features/home/presentation/pages/business_home_page.dart';
export '../widgets/business_route_paths.dart';
export '../widgets/business_shell_helpers.dart';
export '../widgets/shell_scope.dart';
export '../widgets/business_shell_association_header.dart';
export '../widgets/association_header_name.dart';
export '../widgets/business_shell_header.dart';
export '../widgets/business_shell_title_row.dart';
export '../widgets/business_shell_group_tab.dart';
export '../widgets/business_shell_header_actions.dart';
export '../widgets/header_frame.dart';
export '../widgets/business_shell_scaffold.dart';
export '../widgets/business_shell_bottom_navigation.dart';
export '../widgets/business_shell_bottom_item.dart';

import '../../features/networking/presentation/networking_identity.dart';
import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../core/auth/access_context.dart';

import '../../features/community/domain/community_repository.dart' show CommunityRepository;
import '../../features/community/presentation/bloc/community_blocs.dart';

import '../../features/networking/networking_api.dart';
import '../../features/company/company_api.dart'
    show RequiredDocumentsPrompt, VerificationRepository;

import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/home/home_api.dart';
import '../../features/membership/domain/membership_repository.dart';
import '../../features/event/domain/event_repository.dart';
import '../../features/networking/domain/networking_repository.dart';
import '../../features/notification/domain/notification_repository.dart';
import '../../features/notification/notification_api.dart';

import '../widgets/shell_scope.dart';
import '../widgets/business_shell_scaffold.dart';

/// Authenticated Business Owner shell.
class BusinessShell extends StatelessWidget {
  const BusinessShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // `/account` is also opened by Web-only / unresolved accounts: they get no business navigation.
    final isBusinessOwner = context.select(
      (AuthBloc bloc) =>
          bloc.state.access is ResolvedAccess &&
          (bloc.state.access! as ResolvedAccess).role == SystemRole.businessOwner,
    );
    if (!isBusinessOwner) return child;
    final state = context.read<AuthBloc>().state;
    final access = state.access as ResolvedAccess;
    final companyId = access.scopeId ?? '';
    final delegate = GoRouter.of(context).routerDelegate;
    return ListenableBuilder(
      listenable: delegate,
      builder: (context, _) {
        final configuration = delegate.currentConfiguration;
        final leaf = configuration.lastOrNull;
        // A push keeps the base URI in the outer match list. Read the pushed
        // match's own URI so menu pages never inherit the underlying group's tabs.
        final visibleLocation = leaf is ImperativeRouteMatch
            ? leaf.matches.uri.path
            : configuration.isEmpty
            ? location
            : configuration.uri.path;
        return RepositoryProvider.value(
          value: NetworkingIdentity(companyId: companyId, accountId: state.account?.id),
          child: MultiBlocProvider(
            key: ValueKey('${state.account?.id}:$companyId'),
            providers: [
              BlocProvider(
                create: (_) =>
                    CommunityScopeBloc(context.read<CommunityRepository>(), companyId)
                      ..add(CommunityScopeLoadRequested()),
              ),
              BlocProvider(
                create: (_) => HomeTodayBloc(
                  companyId: companyId,
                  memberships: _maybe<MembershipRepository>(context),
                  events: _maybe<EventRepository>(context),
                  community: _maybe<CommunityRepository>(context),
                  networking: _maybe<NetworkingRepository>(context),
                  verification: context.read<VerificationRepository>(),
                ),
              ),
              BlocProvider(
                create: (_) =>
                    UnreadNotificationsBloc(context.read<NotificationRepository>())
                      ..add(const UnreadNotificationsStartRequested()),
              ),
            ],
            child: RequiredDocumentsPrompt(
              repository: context.read<VerificationRepository>(),
              companyId: companyId,
              session: access,
              child: ShellScope(
                location: visibleLocation,
                child: BusinessShellScaffold(location: visibleLocation, child: child),
              ),
            ),
          ),
        );
      },
    );
  }

  static T? _maybe<T>(BuildContext context) {
    try {
      return context.read<T>();
    } on ProviderNotFoundException {
      return null;
    }
  }
}
