import '../../../../core/auth/auth_models.dart';
import '../../../../core/auth/session_gateway.dart';
import '../../domain/auth_repository.dart';
import 'sign_in_outcome.dart';
import 'submission_cubit.dart';

class MfaCubit extends SubmissionCubit<SignInOutcome> {
  MfaCubit({required this._repository, required this._session});

  final AuthRepository _repository;
  final SessionGateway _session;

  Future<void> verifyCode(MfaChallenge challenge, String code) => run(
    () async => SignedIn(
      await _session.establish(
        await _repository.verifyMfaCode(challengeToken: challenge.challengeToken, code: code),
      ),
    ),
  );

  Future<void> verifyRecoveryCode(MfaChallenge challenge, String recoveryCode) => run(
    () async => SignedIn(
      await _session.establish(
        await _repository.verifyRecoveryCode(
          challengeToken: challenge.challengeToken,
          recoveryCode: recoveryCode,
        ),
      ),
    ),
  );
}
