import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/event_repository.dart';
import '../../domain/event_models.dart';

enum VenueCheckInOutcome { checkedIn, alreadyCheckedIn, notVenueCode, otherEvent }

final class VenueCheckInState {
  const VenueCheckInState({this.busy = false, this.outcome, this.failure});
  final bool busy;
  final VenueCheckInOutcome? outcome;
  final AppFailure? failure;
}

/// The participant scans the organizer's venue QR to check in the caller's own registration.
class VenueCheckInCubit extends Cubit<VenueCheckInState> {
  VenueCheckInCubit(this._repository, this._tenantId, this._eventId, {this.onCheckedIn})
    : super(const VenueCheckInState());
  final EventRepository _repository;
  final String _tenantId;
  final String _eventId;

  /// Re-reads the event screen so the recorded attendance replaces the check-in options.
  final Future<void> Function()? onCheckedIn;

  Future<void> submit(String? scanned) async {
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
