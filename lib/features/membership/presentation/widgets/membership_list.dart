import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/membership_blocs.dart';

import '../../../../app/router/business_shell.dart';
import 'membership_join_pill.dart';
import 'membership_list_body.dart';
import 'open_member_detail.dart';

class MembershipList extends StatelessWidget {
  const MembershipList({super.key, required this.invitations, required this.applications});
  final bool invitations;
  final bool applications;

  @override
  Widget build(BuildContext context) => BlocConsumer<MembershipListBloc, MembershipListState>(
    listenWhen: (previous, next) =>
        previous.acceptedApplicationId != next.acceptedApplicationId &&
        next.acceptedApplicationId != null,
    listener: (context, state) =>
        openMemberDetail(context, '/memberships/applications/${state.acceptedApplicationId}'),
    builder: (context, state) {
      final bloc = context.read<MembershipListBloc>();
      return Scaffold(
        appBar: businessAppBar(
          context,
          AppBar(
            title: Text(
              applications
                  ? 'Yêu cầu đã gửi'
                  : invitations
                  ? 'Lời mời'
                  : 'Hiệp hội',
            ),
            // Joining another association: a pill in the header opens the three ways in.
            actions: [if (!applications && !invitations) const MembershipJoinPill()],
          ),
        ),
        body: MembershipListBody(
          bloc: bloc,
          invitations: invitations,
          applications: applications,
          state: state,
        ),
      );
    },
  );
}
