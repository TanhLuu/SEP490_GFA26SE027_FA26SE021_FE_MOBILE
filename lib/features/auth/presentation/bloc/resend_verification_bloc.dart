import 'account_action_bloc.dart';

export 'account_action_bloc.dart';

/// Sends a new verification code (its own provider beside [VerifyEmailBloc]).
class ResendVerificationBloc extends AccountActionBloc {
  ResendVerificationBloc(super.repository);
}
