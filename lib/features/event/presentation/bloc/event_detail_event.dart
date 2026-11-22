part of 'event_detail_bloc.dart';

sealed class EventDetailEvent {
  const EventDetailEvent();
}

final class EventDetailLoadRequested extends EventDetailEvent with Reply<void> {
  EventDetailLoadRequested({this.actionFailure});
  final AppFailure? actionFailure;
}

final class EventDetailRegisterRequested extends EventDetailEvent {
  const EventDetailRegisterRequested();
}

final class EventDetailCancelRequested extends EventDetailEvent with Reply<void> {
  EventDetailCancelRequested();
}
