part of 'meeting_bloc.dart';

sealed class MeetingEvent {
  const MeetingEvent();
}

final class MeetingLoadRequested extends MeetingEvent with Reply<void> {
  MeetingLoadRequested({this.keepActionFailure});
  final AppFailure? keepActionFailure;
}

final class MeetingRespondRequested extends MeetingEvent {
  const MeetingRespondRequested(this.accept);
  final bool accept;
}

final class MeetingCancelRequested extends MeetingEvent with Reply<void> {
  MeetingCancelRequested();
}

final class MeetingCompleteRequested extends MeetingEvent {
  const MeetingCompleteRequested();
}

final class MeetingRescheduleRequested extends MeetingEvent with Reply<void> {
  MeetingRescheduleRequested(this.startsAt, this.endsAt);
  final DateTime startsAt;
  final DateTime endsAt;
}
