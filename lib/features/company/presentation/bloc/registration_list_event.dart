part of 'registration_list_bloc.dart';

sealed class RegistrationListEvent {
  const RegistrationListEvent();
}

final class RegistrationListLoadRequested extends RegistrationListEvent with Reply<void> {
  RegistrationListLoadRequested({this.more = false});
  final bool more;
}
