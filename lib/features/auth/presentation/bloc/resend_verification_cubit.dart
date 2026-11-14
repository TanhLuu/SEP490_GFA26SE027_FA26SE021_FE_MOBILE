import 'account_action_cubit.dart';

/// Sends a new verification code (its own provider beside [VerifyEmailCubit]).
class ResendVerificationCubit extends AccountActionCubit {
  ResendVerificationCubit(super.repository);
}
