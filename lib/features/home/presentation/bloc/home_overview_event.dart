part of 'home_overview_bloc.dart';

sealed class HomeOverviewEvent {
  const HomeOverviewEvent();
}

final class HomeOverviewLoadRequested extends HomeOverviewEvent with Reply<void> {
  HomeOverviewLoadRequested();
}
