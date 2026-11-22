part of 'intake_bloc.dart';

sealed class IntakeEvent {
  const IntakeEvent();
}

final class IntakeClearRequested extends IntakeEvent {
  const IntakeClearRequested();
}

final class IntakeLookupRequested extends IntakeEvent {
  const IntakeLookupRequested(this.id);
  final String id;
}

final class IntakeCreateRequested extends IntakeEvent {
  const IntakeCreateRequested();
}
