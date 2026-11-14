export '../widgets/business_home_view.dart';
export 'business_home_page_helpers.dart';
export '../widgets/business_home_today_header.dart';
export '../widgets/business_home_due_card.dart';
export '../widgets/business_home_row_tone.dart';
export '../widgets/business_home_group.dart';
export '../widgets/business_home_row.dart';
export '../widgets/business_home_upcoming.dart';
export '../widgets/business_home_upcoming_list.dart';
export '../widgets/business_home_upcoming_list_panel.dart';
export '../widgets/upcoming_item_label.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../membership/domain/membership_repository.dart';

import 'package:bizconnect_mobile/features/membership/membership_api.dart' show ownerCompanyId;

import '../bloc/home_overview_bloc.dart';
import '../widgets/business_home_view.dart';

/// `/home` ("Hôm nay", design D): the date and greeting, the fee waiting for payment on an ink
/// card, what comes next (events, votes, membership terms) and what still waits for an answer.
class BusinessHomePage extends StatelessWidget {
  const BusinessHomePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        HomeOverviewBloc(_memberships(context), ownerCompanyId(context))
          ..add(HomeOverviewLoadRequested()),
    child: const BusinessHomeView(),
  );

  static MembershipRepository? _memberships(BuildContext context) {
    try {
      return context.read<MembershipRepository>();
    } on ProviderNotFoundException {
      return null;
    }
  }
}
