import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';

import '../../domain/event_repository.dart';

import '../bloc/event_detail_bloc.dart';

import '../widgets/event_detail_view.dart';

class EventDetailPage extends StatelessWidget {
  const EventDetailPage({super.key, required this.eventId, this.tenantId});
  final String eventId;
  final String? tenantId;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Sự kiện',
    tenantId: tenantId,
    allowInactive: true,
    child: (context, association) => BlocProvider(
      // What may be shown and done changes with the association, so the page starts over with it.
      key: ValueKey((eventId, association.communityAvailable)),
      create: (_) =>
          EventDetailBloc(context.read<EventRepository>(), association.tenantId, eventId)
            ..add(EventDetailLoadRequested()),
      child: _ReloadOnResume(
        child: EventDetailView(
          associationName: association.name,
          tenantId: association.tenantId,
          membershipActive: association.membershipStatus == 'ACTIVE',
        ),
      ),
    ),
  );
}

/// Back from the payment page or another app, the screen re-reads what may have changed meanwhile.
class _ReloadOnResume extends StatefulWidget {
  const _ReloadOnResume({required this.child});
  final Widget child;

  @override
  State<_ReloadOnResume> createState() => _ReloadOnResumeState();
}

class _ReloadOnResumeState extends State<_ReloadOnResume> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final bloc = context.read<EventDetailBloc>();
    if (!bloc.state.loading && !bloc.state.busy) bloc.add(EventDetailLoadRequested());
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
