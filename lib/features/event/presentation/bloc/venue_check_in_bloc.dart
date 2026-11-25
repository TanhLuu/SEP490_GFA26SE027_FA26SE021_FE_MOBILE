import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/event_repository.dart';
import '../../domain/event_models.dart';

export '../../../../core/bloc/bloc_reply.dart';

part 'venue_check_in_event.dart';

enum VenueCheckInOutcome { checkedIn, alreadyCheckedIn, notVenueCode, otherEvent }

final class VenueCheckInState {
  const VenueCheckInState({this.busy = false, this.outcome, this.failure});
  final bool busy;
  final VenueCheckInOutcome? outcome;
  final AppFailure? failure;
}

/// The participant scans the organizer's venue QR to check in the caller's own registration.
class VenueCheckInBloc extends Bloc<VenueCheckInEvent, VenueCheckInState> {
  VenueCheckInBloc(this._repository, this._tenantId, this._eventId, {this.onCheckedIn})
    : super(const VenueCheckInState()) {
    on<VenueCheckInSubmitted>((event, emit) => event.settle(() => _onSubmit(event, emit)));
  }
  final EventRepository _repository;
  final String _tenantId;
  final String _eventId;

  /// Re-reads the event screen so it shows the recorded attendance next to this scan result.
  final Future<void> Function()? onCheckedIn;

  Future<void> _onSubmit(VenueCheckInSubmitted event, Emitter<VenueCheckInState> emit) async {
    final VenueCheckInSubmitted(:scanned) = event;
    if (isClosed || scanned == null || state.busy) return;
    final code = VenueCode.parse(scanned);
    if (code == null) {
      return emit(const VenueCheckInState(outcome: VenueCheckInOutcome.notVenueCode));
    }
    if (!code.names(_tenantId, _eventId)) {
      return emit(const VenueCheckInState(outcome: VenueCheckInOutcome.otherEvent));
    }
    emit(const VenueCheckInState(busy: true));
    try {
      final duplicate = await _repository.venueCheckIn(_tenantId, _eventId, code);
      if (isClosed) return;
      emit(
        VenueCheckInState(
          outcome: duplicate ? VenueCheckInOutcome.alreadyCheckedIn : VenueCheckInOutcome.checkedIn,
        ),
      );
      await onCheckedIn?.call();
    } catch (error) {
      if (!isClosed) emit(VenueCheckInState(failure: communityFailure(error)));
    }
  }
}
