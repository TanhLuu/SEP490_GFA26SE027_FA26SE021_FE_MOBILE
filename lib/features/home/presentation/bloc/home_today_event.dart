part of 'home_today_bloc.dart';

sealed class HomeTodayEvent {
  const HomeTodayEvent();
}

final class HomeTodayLoadRequested extends HomeTodayEvent with Reply<void> {
  HomeTodayLoadRequested({this.force = false});
  final bool force;
}
