import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';

import '../../domain/event_repository.dart';

import '../bloc/event_detail_cubit.dart';

import '../widgets/event_detail_view.dart';

class EventDetailPage extends StatelessWidget {
  const EventDetailPage({super.key, required this.eventId});
  final String eventId;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Sự kiện',
    child: (context, association) => BlocProvider(
      create: (_) =>
          EventDetailCubit(context.read<EventRepository>(), association.tenantId, eventId)..load(),
      child: EventDetailView(associationName: association.name, tenantId: association.tenantId),
    ),
  );
}
