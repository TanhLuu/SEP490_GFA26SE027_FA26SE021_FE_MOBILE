import 'account_action_cubit.dart';

/// Submits the emailed verification code (its own provider beside [ResendVerificationCubit]).
class VerifyEmailCubit extends AccountActionCubit {
  VerifyEmailCubit(super.repository);
}
