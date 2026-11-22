export 'membership_page_helpers.dart';
export '../widgets/membership_list.dart';
export '../widgets/membership_list_body.dart';
export '../widgets/membership_member_row.dart';
export 'membership_intake_page.dart';
export '../widgets/membership_intake_form.dart';
export '../widgets/membership_package_offer_tile.dart';
export '../widgets/membership_directory_row.dart';
export '../widgets/membership_directory_row_panel.dart';
export '../widgets/membership_association_card.dart';
export '../widgets/membership_space_links.dart';
export '../widgets/membership_card_summary.dart';
export '../widgets/membership_card_pill.dart';
export '../widgets/membership_association_list.dart';
export '../widgets/membership_association_row.dart';
export '../widgets/membership_pending_invitations.dart';
export '../widgets/membership_join_pill.dart';
export '../widgets/membership_join_links.dart';
export '../widgets/membership_request_row.dart';
export '../widgets/membership_find_association_tile.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/membership_repository.dart';
import '../bloc/membership_blocs.dart';

import 'membership_page_helpers.dart';
import '../widgets/membership_list.dart';

/// Memberships, or (with a flag) the invitations received or the join applications sent.
class MembershipPage extends StatelessWidget {
  const MembershipPage({super.key, this.invitations = false, this.applications = false});
  final bool invitations;
  final bool applications;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => MembershipListBloc(
      context.read<MembershipRepository>(),
      ownerCompanyId(context),
      invitations: invitations,
      applications: applications,
    )..add(MembershipListLoadRequested()),
    child: MembershipList(invitations: invitations, applications: applications),
  );
}
