part of 'join_counts_bloc.dart';

sealed class JoinCountsEvent {
  const JoinCountsEvent();
}

final class JoinCountsLoadRequested extends JoinCountsEvent {
  const JoinCountsLoadRequested();
}
