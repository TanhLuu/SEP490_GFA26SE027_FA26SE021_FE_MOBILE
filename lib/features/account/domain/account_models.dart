/// IAM `SessionView` (`GET /api/accounts/me/sessions`). IAM returns ended sessions too.
class AccountSession {
  const AccountSession({
    required this.id,
    required this.deviceName,
    required this.platform,
    required this.browser,
    required this.ipAddress,
    required this.createdAt,
    required this.lastSeenAt,
    required this.idleExpiresAt,
    required this.absoluteExpiresAt,
    required this.mfaVerified,
    required this.revokedAt,
    required this.isCurrent,
    this.deviceId,
  });

  final String id;
  final String? deviceName;
  final String? platform;
  final String? browser;
  final String? ipAddress;
  final DateTime createdAt;
  final DateTime lastSeenAt;
  final DateTime idleExpiresAt;
  final DateTime absoluteExpiresAt;
  final bool mfaVerified;
  final DateTime? revokedAt;
  final bool isCurrent;
  final String? deviceId;

  bool isActiveAt(DateTime now) =>
      revokedAt == null && idleExpiresAt.isAfter(now) && absoluteExpiresAt.isAfter(now);
}

/// IAM `DeviceView` (`GET /api/accounts/me/devices`). Distinct from sessions: a device is only
/// recorded when a client sends a device identifier at login.
class AccountDevice {
  const AccountDevice({
    required this.id,
    required this.deviceName,
    required this.platform,
    required this.browser,
    required this.firstSeenAt,
    required this.lastSeenAt,
    required this.revokedAt,
    this.isCurrent = false,
  });

  final String id;
  final String? deviceName;
  final String? platform;
  final String? browser;
  final DateTime firstSeenAt;
  final DateTime lastSeenAt;
  final DateTime? revokedAt;
  final bool isCurrent;
}

/// IAM `MfaStatus` (`GET /api/accounts/me/mfa`).
class MfaStatus {
  const MfaStatus({
    required this.enabled,
    required this.factorType,
    required this.verifiedAt,
    required this.recoveryCodesRemaining,
    required this.requiredByPolicy,
  });

  final bool enabled;
  final String? factorType;
  final DateTime? verifiedAt;
  final int recoveryCodesRemaining;

  /// IAM refuses to disable MFA when policy requires it (`MFA_REQUIRED_BY_POLICY`).
  final bool requiredByPolicy;
}

/// IAM `MfaSetupResult`. Holds the TOTP seed: memory only, never persisted or logged.
class TotpSetup {
  const TotpSetup({
    required this.factorId,
    required this.manualKey,
    required this.accountName,
    required this.issuer,
    required this.digits,
    required this.period,
    this.otpauthUri = '',
  });

  final String factorId;
  final String manualKey;

  /// `otpauth://totp/...` from IAM: shown as a QR code and opened in an authenticator app.
  final String otpauthUri;
  final String accountName;
  final String issuer;
  final int digits;
  final int period;

  @override
  String toString() => 'TotpSetup(factorId: $factorId)';
}

/// IAM `MfaRecoveryResult`. Codes are shown once; never persisted or logged.
class RecoveryCodes {
  const RecoveryCodes({required this.codes, required this.requiresReauthentication});

  final List<String> codes;

  /// True when IAM revoked every session (TOTP enabled), so the user must sign in again.
  final bool requiresReauthentication;

  @override
  String toString() => 'RecoveryCodes(count: ${codes.length})';
}
