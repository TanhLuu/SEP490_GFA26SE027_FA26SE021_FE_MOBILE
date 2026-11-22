part of 'venue_check_in_bloc.dart';

sealed class VenueCheckInEvent {
  const VenueCheckInEvent();
}

final class VenueCheckInSubmitted extends VenueCheckInEvent with Reply<void> {
  VenueCheckInSubmitted(this.scanned);
  final String? scanned;
}
