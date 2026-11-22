import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../bloc/membership_blocs.dart';

/// Opens a membership or join request and, on return, reloads the list it was opened from: leaving the
/// association, buying a package or withdrawing the request there changes the row.
Future<void> openMemberDetail(BuildContext context, String detail) async {
  final list = context.read<MembershipListBloc?>();
  await context.push(detail);
  list?.add(MembershipListLoadRequested());
}
