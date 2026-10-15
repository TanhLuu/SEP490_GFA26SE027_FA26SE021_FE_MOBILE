import '../../../core/auth/auth_models.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/iam_paths.dart';
import '../domain/auth_repository.dart';

/// IAM-backed [AuthRepository]. Request bodies contain exactly the IAM DTO members: IAM rejects
/// unknown JSON members (`UnmappedMemberHandling.Disallow`).
class IamAuthRepository implements AuthRepository {
  const IamAuthRepository(this._api);

  final ApiClient _api;

  @override
  Future<LoginResult> login({required String email, required String password}) async {
    final body = await _api.post(IamPaths.login, body: {'email': email, 'password': password});
    if (body is Map && body['authenticationStatus'] is String) {
      if (body['authenticationStatus'] == 'MFA_ENROLLMENT_REQUIRED') {
        return const LoginNeedsMfaEnrollment();
      }
      final token = body['mfaChallengeToken'];
      final expiresAt = DateTime.tryParse('${body['challengeExpiresAt']}');
      if (body['authenticationStatus'] == 'PASSWORD_CHANGE_REQUIRED' &&
          token is String &&
          token.isNotEmpty &&
          expiresAt != null) {
        return LoginNeedsInitialPassword(token, expiresAt);
      }
      if (body['authenticationStatus'] != 'MFA_REQUIRED' || token is! String || expiresAt == null) {
        throw const AppFailure(FailureCategory.unexpected);
      }
      final methods = body['availableMethods'];
      return LoginNeedsMfa(
        MfaChallenge(
          challengeToken: token,
          expiresAt: expiresAt,
          availableMethods: methods is List ? methods.whereType<String>().toList() : const [],
        ),
      );
    }
    return LoginSucceeded(TokenPair.fromJson(body));
  }

  @override
  Future<void> completeInitialPassword({
    required String challengeToken,
    required String newPassword,
  }) async {
    await _api.post(
      IamPaths.initialPassword,
      body: {'challengeToken': challengeToken, 'newPassword': newPassword},
    );
  }

  @override
  Future<TokenPair> verifyMfaCode({required String challengeToken, required String code}) async =>
      TokenPair.fromJson(
        await _api.post(IamPaths.mfaVerify, body: {'challengeToken': challengeToken, 'code': code}),
      );

  @override
  Future<TokenPair> verifyRecoveryCode({
    required String challengeToken,
    required String recoveryCode,
  }) async => TokenPair.fromJson(
    await _api.post(
      IamPaths.mfaRecovery,
      body: {'challengeToken': challengeToken, 'recoveryCode': recoveryCode},
    ),
  );

  @override
  Future<void> register(RegistrationRequest request) => _api.post(
    IamPaths.register,
    body: {
      'email': request.email,
      'password': request.password,
      'displayName': request.displayName,
      'phone': request.phone,
    },
  );

  @override
  Future<void> verifyEmail(String token) => _api.post(IamPaths.verifyEmail, body: {'token': token});

  @override
  Future<void> resendVerification(String email) =>
      _api.post(IamPaths.resendVerification, body: {'email': email});

  @override
  Future<void> forgotPassword(String email) =>
      _api.post(IamPaths.forgotPassword, body: {'email': email});

  @override
  Future<void> resetPassword({required String token, required String newPassword}) =>
      _api.post(IamPaths.resetPassword, body: {'token': token, 'newPassword': newPassword});
}
