import '../error/app_failure.dart';

/// IAM `TokenPair`. The client never inspects JWT claims; expiry comes from the response.
class TokenPair {
  const TokenPair({
    required this.accessToken,
    required this.refreshToken,
    required this.accessTokenExpiresAt,
    required this.refreshTokenExpiresAt,
    required this.sessionId,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime accessTokenExpiresAt;
  final DateTime refreshTokenExpiresAt;
  final String sessionId;

  static TokenPair fromJson(Object? json) {
    if (json is! Map) throw const AppFailure(FailureCategory.unexpected);
    final access = json['accessToken'];
    final refresh = json['refreshToken'];
    final accessExpiry = DateTime.tryParse('${json['accessTokenExpiresAt']}');
    final refreshExpiry = DateTime.tryParse('${json['refreshTokenExpiresAt']}');
    final sessionId = json['sessionId'];
    if (access is! String ||
        refresh is! String ||
        accessExpiry == null ||
        refreshExpiry == null ||
        sessionId is! String) {
      throw const AppFailure(FailureCategory.unexpected);
    }
    return TokenPair(
      accessToken: access,
      refreshToken: refresh,
      accessTokenExpiresAt: accessExpiry,
      refreshTokenExpiresAt: refreshExpiry,
      sessionId: sessionId,
    );
  }

  Map<String, String> toJson() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'accessTokenExpiresAt': accessTokenExpiresAt.toUtc().toIso8601String(),
    'refreshTokenExpiresAt': refreshTokenExpiresAt.toUtc().toIso8601String(),
    'sessionId': sessionId,
  };

  @override
  String toString() => 'TokenPair(sessionId: $sessionId)';
}

/// IAM `AccountStatus` enum values.
enum AccountStatus {
  pendingVerification('PENDING_VERIFICATION'),
  active('ACTIVE'),
  locked('LOCKED'),
  suspended('SUSPENDED'),
  deactivated('DEACTIVATED'),
  unknown('UNKNOWN');

  const AccountStatus(this.wireValue);
  final String wireValue;

  static AccountStatus parse(Object? value) =>
      values.firstWhere((status) => status.wireValue == value, orElse: () => unknown);
}

/// Client account model mapped from IAM `AccountProfile` (`GET /api/accounts/me`).
class AuthAccount {
  const AuthAccount({
    required this.id,
    required this.email,
    required this.displayName,
    required this.phone,
    required this.status,
    required this.emailVerifiedAt,
    required this.createdAt,
    this.onboardingRole,
  });

  final String id;
  final String email;
  final String displayName;
  final String? phone;
  final AccountStatus status;
  final DateTime? emailVerifiedAt;
  final DateTime? createdAt;

  /// IAM identity for onboarding only; never grants a COMPANY scope.
  final String? onboardingRole;

  static AuthAccount fromJson(Object? json) {
    if (json is! Map || json['accountId'] is! String || json['email'] is! String) {
      throw const AppFailure(FailureCategory.unexpected);
    }
    return AuthAccount(
      id: json['accountId'] as String,
      email: json['email'] as String,
      displayName: json['displayName'] is String ? json['displayName'] as String : '',
      phone: json['phone'] is String ? json['phone'] as String : null,
      status: AccountStatus.parse(json['status']),
      emailVerifiedAt: DateTime.tryParse('${json['emailVerifiedAt']}'),
      createdAt: DateTime.tryParse('${json['createdAt']}'),
      onboardingRole: json['onboardingRole'] is String ? json['onboardingRole'] as String : null,
    );
  }
}

/// Pending login MFA step (IAM `MfaChallengeResult`). Held in memory only, never persisted.
class MfaChallenge {
  const MfaChallenge({
    required this.challengeToken,
    required this.expiresAt,
    required this.availableMethods,
  });

  final String challengeToken;
  final DateTime expiresAt;
  final List<String> availableMethods;

  bool get allowsRecoveryCode => availableMethods.contains('RECOVERY_CODE');

  @override
  String toString() => 'MfaChallenge(expiresAt: $expiresAt)';
}
