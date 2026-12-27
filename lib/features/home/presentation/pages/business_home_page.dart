export '../widgets/business_home_view.dart';
export 'business_home_page_helpers.dart';
export '../widgets/business_home_today_header.dart';
export '../widgets/business_home_group.dart';
export '../widgets/today_hero.dart';
export '../widgets/today_notices.dart';
export 'all_notices_page.dart';
export '../widgets/today_week.dart';
export '../widgets/today_timeline.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:bizconnect_mobile/features/membership/membership_api.dart' show ownerCompanyId;

import '../../../../app/router/business_shell.dart' show BusinessRoutePaths, ShellScope;
import '../bloc/home_today_bloc.dart';
import '../widgets/business_home_view.dart';

/// `/home` ("Hôm nay", design D): the day as a timeline across every association and the
/// trade network (meetings, registered events, vote and survey deadlines), then the tasks
/// without a time (fees, requests, invitations, expiring posts and terms).
class BusinessHomePage extends StatelessWidget {
  const BusinessHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    if (_maybe<HomeTodayBloc>(context) != null) return const _HomeActivation();
    return BlocProvider(
      create: (_) => HomeTodayBloc(
        companyId: ownerCompanyId(context),
        memberships: _maybe(context),
        events: _maybe(context),
        community: _maybe(context),
        networking: _maybe(context),
        verification: _maybe(context),
      ),
      child: const _HomeActivation(),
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

class _HomeActivation extends StatefulWidget {
  const _HomeActivation();
  @override
  State<_HomeActivation> createState() => _HomeActivationState();
}

class _HomeActivationState extends State<_HomeActivation> {
  String? _location;

  @override
  void initState() {
    super.initState();
    context.read<HomeTodayBloc>().add(HomeTodayLoadRequested());
  }

  /// Back from a page opened here: what was done there (a vote, a payment, a notice read) is
  /// read again.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final previous = _location, location = ShellScope.maybeOf(context)?.location;
    _location = location;
    if (previous != null && previous != location && location == BusinessRoutePaths.home) {
      context.read<HomeTodayBloc>().add(HomeTodayLoadRequested());
    }
  }

  @override
  Widget build(BuildContext context) => const BusinessHomeView();
}
