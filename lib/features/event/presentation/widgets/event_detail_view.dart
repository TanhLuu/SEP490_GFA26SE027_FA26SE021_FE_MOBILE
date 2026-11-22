import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../community/domain/community_messages.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';

import '../bloc/event_detail_bloc.dart';

import 'event_join_bar.dart';
import 'event_hero.dart';
import 'event_facts.dart';
import 'event_registration_card.dart';

/// An event (design D): the association's color as a full-width header with the date and title,
/// the facts and registration below, and the price with "Đăng ký" pinned at the bottom.
class EventDetailView extends StatelessWidget {
  const EventDetailView({super.key, required this.associationName, required this.tenantId});
  final String associationName;
  final String tenantId;

  @override
  Widget build(BuildContext context) => BlocBuilder<EventDetailBloc, EventDetailState>(
    builder: (context, state) {
      final bloc = context.read<EventDetailBloc>();
      final event = state.event;
      final registration = state.registration;
      final canRegister =
          event != null &&
          (registration == null || !registration.active) &&
          event.registrationOpenAt(DateTime.now());
      return Scaffold(
        bottomNavigationBar: canRegister
            ? EventJoinBar(
                event: event,
                busy: state.busy,
                onJoin: () => bloc.add(const EventDetailRegisterRequested()),
              )
            : null,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            EventHero(event: event, associationName: associationName, tenantId: tenantId),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => bloc.ask(EventDetailLoadRequested()),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  children: [
                    if (state.loading || state.busy) const LinearProgressIndicator(),
                    if (state.failure != null)
                      FailureNotice(
                        failure: state.failure!,
                        message: communityMessage(state.failure!, eventCopy),
                        onRetry: () => bloc.add(EventDetailLoadRequested()),
                      ),
                    if (event != null) ...[
                      EventFacts(event: event),
                      EventRegistrationCard(state: state, event: event),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
