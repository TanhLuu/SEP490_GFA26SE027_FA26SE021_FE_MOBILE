import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../domain/membership_repository.dart';
import '../bloc/membership_blocs.dart';
import '../bloc/membership_navigation_bloc.dart';
import '../membership_routes.dart';
import '../pages/membership_page_helpers.dart';

/// Opens a membership or join request and, on return, reloads the list it was opened from: leaving the
/// association, buying a package or withdrawing the request there changes the row.
Future<void> openMemberDetail(BuildContext context, String detail) async {
  final list = context.read<MembershipListBloc?>();
  await context.push(detail);
  list?.add(MembershipListLoadRequested());
}

/// Opens the company's membership of the association [tenantId], for its packages and fees; the
/// association list when it is not found.
Future<void> openMembershipOf(BuildContext context, String tenantId) async {
  final lookup = MembershipNavigationBloc(
    context.read<MembershipRepository>(),
    ownerCompanyId(context),
  );
  final membershipId = await lookup.ask(MembershipNavigationFindRequested(tenantId));
  await lookup.close();
  if (!context.mounted) return;
  if (membershipId == null) {
    context.go(membershipsPath);
  } else {
    context.push('/memberships/detail/$membershipId');
  }
}
