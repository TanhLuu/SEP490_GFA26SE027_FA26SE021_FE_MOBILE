import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/inline_alert.dart';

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
  const EventDetailView({
    super.key,
    required this.associationName,
    required this.tenantId,
    required this.membershipActive,
  });
  final String associationName;
  final String tenantId;

  /// Everyone may read a public event, but only an active member is offered to register.
  final bool membershipActive;

  @override
  Widget build(BuildContext context) => BlocBuilder<EventDetailBloc, EventDetailState>(
    builder: (context, state) {
      final bloc = context.read<EventDetailBloc>();
      final event = state.event;
      final registration = state.registration;
      final canRegister =
          event != null &&
          membershipActive &&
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
            EventTopBar(tenantId: tenantId),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () {
                  // The membership may have been renewed meanwhile; the register action follows it.
                  if (!membershipActive) {
                    context.read<CommunityScopeBloc>().add(CommunityScopeLoadRequested());
                  }
                  return bloc.ask(EventDetailLoadRequested());
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  children: [
                    EventHero(event: event, associationName: associationName, tenantId: tenantId),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (state.loading || state.busy) const LinearProgressIndicator(),
                          if (state.failure != null)
                            FailureNotice(
                              failure: state.failure!,
                              message: communityMessage(state.failure!, eventCopy),
                              onRetry: () => bloc.add(EventDetailLoadRequested()),
                            ),
                          if (event != null) ...[
                            if (event.readOnly)
                              const Padding(
                                padding: EdgeInsets.only(bottom: 12),
                                child: InlineAlert(
                                  tone: AlertTone.warning,
                                  message:
                                      'Hiệp hội đang tạm đình chỉ hoặc đã đóng. Bạn chỉ xem được đăng ký của doanh nghiệp và tình trạng khoản phí.',
                                ),
                              ),
                            if (event.status == 'CANCELLED')
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: InlineAlert(
                                  tone: AlertTone.danger,
                                  message:
                                      'Hiệp hội đã hủy sự kiện này.${event.cancellationReason == null ? '' : ' Lý do: ${event.cancellationReason}'}',
                                ),
                              ),
                            EventFacts(
                              event: event,
                              registration: registration?.status,
                              onJoinMeeting: state.loading || state.busy
                                  ? null
                                  : () async {
                                      // Recheck eligibility and get the latest link, even if the page stayed open.
                                      await bloc.ask(EventDetailLoadRequested());
                                      if (!context.mounted || bloc.isClosed) return;
                                      final latest = bloc.state;
                                      if (latest.failure != null || latest.loading) return;
                                      final uri = latest.event?.meetingLinkAt(
                                        DateTime.now(),
                                        latest.registration?.status,
                                      );
                                      if (uri == null) return;
                                      await openEventLink(context, uri);
                                    },
                            ),
                            if (event.status == 'CANCELLING')
                              const InlineAlert(
                                tone: AlertTone.warning,
                                message:
                                    'Hiệp hội đang hủy sự kiện và đối chiếu các khoản đã thanh toán. Vui lòng không chuyển thêm tiền.',
                              )
                            else
                              EventRegistrationCard(
                                state: state,
                                event: event,
                                membershipActive: membershipActive,
                              ),
                          ],
                        ],
                      ),
                    ),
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
