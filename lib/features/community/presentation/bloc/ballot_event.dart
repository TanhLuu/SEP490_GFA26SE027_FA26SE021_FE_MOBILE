part of 'ballot_bloc.dart';

sealed class BallotEvent {
  const BallotEvent();
}

final class BallotLoadRequested extends BallotEvent {
  const BallotLoadRequested();
}

final class BallotRefreshRequested extends BallotEvent with Reply<void> {}

final class BallotChooseRequested extends BallotEvent {
  const BallotChooseRequested(this.optionId);
  final String optionId;
}

final class BallotCastRequested extends BallotEvent with Reply<void> {
  BallotCastRequested();
}
