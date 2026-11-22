import '../../../core/auth/auth_models.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/iam_paths.dart';
import '../domain/account_models.dart';
import '../domain/account_repository.dart';

/// IAM-backed [AccountRepository]. Bodies contain exactly the IAM DTO members (IAM rejects unknown
/// JSON members). Session and device reads use the same five-page bound as Web.
class IamAccountRepository implements AccountRepository {
  const IamAccountRepository(this._api);

  final ApiClient _api;

  Future<List<T>> _pages<T>(String path, T Function(Map<String, Object?>) parse) async {
    final items = <T>[];
    for (var page = 1; page <= 5; page++) {
      final batch = _list(
        await _api.get(path, query: {'page': page, 'pageSize': 100}, authenticated: true),
        parse,
      );
      items.addAll(batch);
      if (batch.length < 100) break;
    }
    return items;
  }

  @override
  Future<AuthAccount> updateProfile({required String displayName, String? phone}) async =>
      AuthAccount.fromJson(
        await _api.patch(
          IamPaths.myAccount,
          body: {'displayName': displayName, 'phone': phone},
          authenticated: true,
        ),
      );

  @override
  Future<void> changePassword({required String currentPassword, required String newPassword}) =>
      _api.post(
        IamPaths.changePassword,
        body: {'currentPassword': currentPassword, 'newPassword': newPassword},
        authenticated: true,
      );

  @override
  Future<List<AccountSession>> sessions() async => _pages(IamPaths.mySessions, _session);

  @override
  Future<void> revokeSession(String sessionId) =>
      _api.delete(IamPaths.mySession(sessionId), authenticated: true);

  @override
  Future<List<AccountDevice>> devices() async {
    final current = (await sessions()).where((session) => session.isCurrent);
    final currentDeviceId = current.isEmpty ? null : current.first.deviceId;
    return _pages(IamPaths.myDevices, (row) => _device(row, currentDeviceId: currentDeviceId));
  }

  @override
  Future<void> revokeDevice(String deviceId) =>
      _api.delete(IamPaths.myDevice(deviceId), authenticated: true);

  @override
  Future<MfaStatus> mfaStatus() async {
    final json = _map(await _api.get(IamPaths.myMfa, authenticated: true));
    return MfaStatus(
      enabled: json['enabled'] == true,
      factorType: json['factorType'] as String?,
      verifiedAt: _date(json['verifiedAt']),
      recoveryCodesRemaining: (json['recoveryCodesRemaining'] as num?)?.toInt() ?? 0,
      requiredByPolicy: json['requiredByPolicy'] == true,
    );
  }

  @override
  Future<TotpSetup> setupTotp({required String currentPassword}) =>
      _setupTotp(IamPaths.myTotpSetup, currentPassword);

  @override
  Future<TotpSetup> resetTotp({required String currentPassword}) =>
      _setupTotp(IamPaths.myTotpReset, currentPassword);

  Future<TotpSetup> _setupTotp(String path, String currentPassword) async {
    final json = _map(
      await _api.post(path, body: {'currentPassword': currentPassword}, authenticated: true),
    );
    return TotpSetup(
      factorId: _string(json['factorId']),
      manualKey: _string(json['manualKey']),
      accountName: _string(json['accountName']),
      issuer: _string(json['issuer']),
      digits: (json['digits'] as num?)?.toInt() ?? 6,
      period: (json['period'] as num?)?.toInt() ?? 30,
      otpauthUri: _string(json['otpauthUri']),
    );
  }

  @override
  Future<RecoveryCodes> confirmTotp({required String factorId, required String code}) async =>
      _recovery(
        await _api.post(
          IamPaths.myTotpConfirm,
          body: {'factorId': factorId, 'code': code},
          authenticated: true,
        ),
      );

  @override
  Future<RecoveryCodes> confirmTotpReset({required String factorId, required String code}) async =>
      _recovery(
        await _api.post(
          IamPaths.myTotpResetConfirm,
          body: {'factorId': factorId, 'code': code},
          authenticated: true,
        ),
      );

  @override
  Future<void> disableTotp({required String currentPassword}) =>
      _api.delete(IamPaths.myTotp, body: {'currentPassword': currentPassword}, authenticated: true);

  @override
  Future<RecoveryCodes> regenerateRecoveryCodes({required String currentPassword}) async =>
      _recovery(
        await _api.post(
          IamPaths.myRecoveryCodesRegenerate,
          body: {'currentPassword': currentPassword},
          authenticated: true,
        ),
      );

  @override
  Future<void> reverifyMfa({required String code}) =>
      _api.post(IamPaths.myMfaReverify, body: {'code': code}, authenticated: true);

  // ---- mapping helpers (fail closed on unexpected shapes) ----

  static Map<String, Object?> _map(Object? body) {
    if (body is! Map) throw const AppFailure(FailureCategory.unexpected);
    return body.map((key, value) => MapEntry('$key', value));
  }

  static List<T> _list<T>(Object? body, T Function(Map<String, Object?>) parse) {
    if (body is! List) throw const AppFailure(FailureCategory.unexpected);
    return body.map((item) => parse(_map(item))).toList();
  }

  static String _string(Object? value) {
    if (value is! String || value.isEmpty) throw const AppFailure(FailureCategory.unexpected);
    return value;
  }

  static DateTime? _date(Object? value) => value is String ? DateTime.tryParse(value) : null;

  static DateTime _requiredDate(Object? value) =>
      _date(value) ?? (throw const AppFailure(FailureCategory.unexpected));

  static RecoveryCodes _recovery(Object? body) {
    final json = _map(body);
    final codes = json['recoveryCodes'];
    return RecoveryCodes(
      codes: codes is List ? codes.whereType<String>().toList() : const [],
      requiresReauthentication: json['requiresReauthentication'] == true,
    );
  }

  static AccountSession _session(Map<String, Object?> json) => AccountSession(
    id: _string(json['sessionId']),
    deviceId: json['deviceId'] as String?,
    deviceName: json['deviceName'] as String?,
    platform: json['platform'] as String?,
    browser: json['browser'] as String?,
    ipAddress: json['ipAddress'] as String?,
    createdAt: _requiredDate(json['createdAt']),
    lastSeenAt: _requiredDate(json['lastSeenAt']),
    idleExpiresAt: _requiredDate(json['idleExpiresAt']),
    absoluteExpiresAt: _requiredDate(json['absoluteExpiresAt']),
    mfaVerified: json['mfaVerified'] == true,
    revokedAt: _date(json['revokedAt']),
    isCurrent: json['isCurrent'] == true,
  );

  static AccountDevice _device(Map<String, Object?> json, {String? currentDeviceId}) =>
      AccountDevice(
        id: _string(json['deviceId']),
        isCurrent: currentDeviceId != null && json['deviceId'] == currentDeviceId,
        deviceName: json['deviceName'] as String?,
        platform: json['platform'] as String?,
        browser: json['browser'] as String?,
        firstSeenAt: _requiredDate(json['firstSeenAt']),
        lastSeenAt: _requiredDate(json['lastSeenAt']),
        revokedAt: _date(json['revokedAt']),
      );
}
