part of 'registration_bloc.dart';

sealed class RegistrationEvent {
  const RegistrationEvent();
}

/// Resolves to the normalized email the verification instructions were sent to.
final class RegistrationSubmitted extends RegistrationEvent {
  const RegistrationSubmitted({
    required this.displayName,
    required this.email,
    required this.phone,
    required this.password,
  });
  final String displayName;
  final String email;
  final String phone;
  final String password;
}
