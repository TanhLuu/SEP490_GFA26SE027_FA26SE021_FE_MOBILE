import 'account_action_bloc.dart';

export 'account_action_bloc.dart';

/// Submits the emailed verification code (its own provider beside [ResendVerificationBloc]).
class VerifyEmailBloc extends AccountActionBloc {
  VerifyEmailBloc(super.repository);
}
