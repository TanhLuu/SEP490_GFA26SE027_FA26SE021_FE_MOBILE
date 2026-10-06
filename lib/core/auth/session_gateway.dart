import '../error/app_failure.dart';
import '../network/api_client.dart';
import '../network/iam_paths.dart';
import 'auth_models.dart';
import 'session_token_manager.dart';

/// Result of turning an IAM token pair into a usable mobile session.
sealed class SessionOutcome {
  const SessionOutcome();
}

class SessionReady extends SessionOutcome {
  const SessionReady(this.account);
  final AuthAccount account;
}

/// The account holds a Web-only SYSTEM role; the mobile session was discarded.
class SessionWebOnly extends SessionOutcome {
  const SessionWebOnly();
}

/// Session lifecycle used by AuthBloc. An interface so blocs and widgets are testable with fakes.
abstract interface class SessionGateway {
  Stream<void> get authenticationLost;

  /// Restores a stored session; null when there is none (or it was rejected).
  Future<SessionOutcome?> restore();

  Future<SessionOutcome> establish(TokenPair pair);

  Future<void> logout({bool allDevices = false});
}

/// IAM-backed implementation (`/api/auth/refresh|logout`, `/api/accounts/me[/permissions]`).
class IamSessionGateway implements SessionGateway {
  IamSessionGateway({required this._api, required this._tokens});

  final ApiClient _api;
  final SessionTokenManager _tokens;

  /// Anonymous refresh call; used by [SessionTokenManager] as its refresher.
  static Future<TokenPair> refresh(ApiClient api, String refreshToken) async =>
      TokenPair.fromJson(await api.post(IamPaths.refresh, body: {'refreshToken': refreshToken}));

  @override
  Stream<void> get authenticationLost => _tokens.authenticationLost;

  @override
  Future<SessionOutcome?> restore() async {
    if (!await _tokens.hasSession()) return null;
    try {
      if (await _tokens.validAccessToken() == null) return null;
      return await _loadContext();
    } on AppFailure catch (failure) {
      if (failure.category == FailureCategory.unauthorized) {
        await _tokens.clear();
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<SessionOutcome> establish(TokenPair pair) async {
    await _tokens.save(pair);
    try {
      return await _loadContext();
    } catch (_) {
      await _tokens.clear();
      rethrow;
    }
  }

  Future<SessionOutcome> _loadContext() async {
    final account = AuthAccount.fromJson(await _api.get(IamPaths.myAccount, authenticated: true));
    if (await _holdsPlatformRole()) {
      // Mobile serves BUSINESS_OWNER only (docs/ROLE-PERMISSION-MATRIX.md). Revoke immediately.
      await logout();
      return const SessionWebOnly();
    }
    return SessionReady(account);
  }

  /// IAM exposes roles per scope. PLATFORM needs no scope ID, so SUPER_ADMIN is detectable here.
  /// ASSOCIATION_ADMIN needs a tenant ID owned by another service (BACKEND CONTRACT GAP); such
  /// accounts are caught earlier because IAM forces them through MFA enrollment at login.
  Future<bool> _holdsPlatformRole() async {
    try {
      final body = await _api.get(
        IamPaths.myPermissions,
        query: {'scopeType': 'PLATFORM'},
        authenticated: true,
      );
      final roles = body is Map && body['roles'] is List ? body['roles'] as List : const [];
      return roles.any(
        (role) => role is Map && role['type'] == 'SYSTEM' && role['code'] == 'SUPER_ADMIN',
      );
    } on AppFailure catch (failure) {
      if (failure.category == FailureCategory.unauthorized) rethrow;
      return false;
    }
  }

  @override
  Future<void> logout({bool allDevices = false}) async {
    try {
      if (await _tokens.hasSession()) {
        await _api.post(allDevices ? IamPaths.logoutAll : IamPaths.logout, authenticated: true);
      }
    } on AppFailure {
      // Local sign-out must succeed even if IAM is unreachable.
    } finally {
      await _tokens.clear();
    }
  }
}
