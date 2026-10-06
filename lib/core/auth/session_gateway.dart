import '../error/app_failure.dart';
import '../network/api_client.dart';
import '../network/iam_paths.dart';
import 'access_context.dart';
import 'auth_models.dart';
import 'session_token_manager.dart';

/// A usable mobile session: the IAM account and its IAM-resolved application access context.
class SessionContext {
  const SessionContext({required this.account, required this.access});

  final AuthAccount account;
  final AccessContext access;
}

/// Session lifecycle used by AuthBloc. An interface so blocs and widgets are testable with fakes.
abstract interface class SessionGateway {
  Stream<void> get authenticationLost;

  /// Restores a stored session; null when there is none (or it was rejected).
  Future<SessionContext?> restore();

  Future<SessionContext> establish(TokenPair pair);

  Future<void> logout({bool allDevices = false});

  /// Drops local tokens without calling IAM: used after IAM already revoked every session of the
  /// account (password change, TOTP enabled or disabled).
  Future<void> discardLocalSession();
}

/// IAM-backed implementation (`/api/auth/refresh|logout`, `/api/accounts/me`) plus the injected
/// [AccessContextResolver]. Whether the role is supported on mobile is a routing decision, not here.
class IamSessionGateway implements SessionGateway {
  IamSessionGateway({required this._api, required this._tokens, required this._access});

  final ApiClient _api;
  final SessionTokenManager _tokens;
  final AccessContextResolver _access;

  /// Anonymous refresh call; used by [SessionTokenManager] as its refresher.
  static Future<TokenPair> refresh(ApiClient api, String refreshToken) async =>
      TokenPair.fromJson(await api.post(IamPaths.refresh, body: {'refreshToken': refreshToken}));

  @override
  Stream<void> get authenticationLost => _tokens.authenticationLost;

  @override
  Future<SessionContext?> restore() async {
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
  Future<SessionContext> establish(TokenPair pair) async {
    await _tokens.save(pair);
    try {
      return await _loadContext();
    } catch (_) {
      await _tokens.clear();
      rethrow;
    }
  }

  Future<SessionContext> _loadContext() async {
    final account = AuthAccount.fromJson(await _api.get(IamPaths.myAccount, authenticated: true));
    return SessionContext(account: account, access: await _access.resolve());
  }

  @override
  Future<void> discardLocalSession() => _tokens.clear();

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
