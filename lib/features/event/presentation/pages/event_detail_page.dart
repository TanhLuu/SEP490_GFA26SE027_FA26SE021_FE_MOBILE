import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';

import '../../domain/event_repository.dart';

import '../bloc/event_detail_bloc.dart';

import '../widgets/event_detail_view.dart';

class EventDetailPage extends StatelessWidget {
  const EventDetailPage({super.key, required this.eventId});
  final String eventId;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Sự kiện',
    child: (context, association) => BlocProvider(
      create: (_) =>
          EventDetailBloc(context.read<EventRepository>(), association.tenantId, eventId)
            ..add(EventDetailLoadRequested()),
      child: EventDetailView(associationName: association.name, tenantId: association.tenantId),
    ),
  );
}
