import 'dart:async';

import '../error/app_failure.dart';
import '../network/api_client.dart';
import '../storage/session_storage.dart';
import 'auth_models.dart';

typedef TokenRefresher = Future<TokenPair> Function(String refreshToken);

/// Token custody for the mobile client: an in-memory copy backed by secure storage, expiry checks,
/// and single-flight refresh (IAM revokes the whole session when a refresh token is reused).
class SessionTokenManager implements AccessTokenSource {
  SessionTokenManager({
    required this._storage,
    required this._refresher,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Treat the access token as expired slightly early so requests do not race its lifetime.
  static const _accessTokenSkew = Duration(seconds: 30);

  final SessionStorage _storage;
  final TokenRefresher _refresher;
  final DateTime Function() _clock;
  final _lost = StreamController<void>.broadcast();
  final _cleared = StreamController<void>.broadcast();

  TokenPair? _pair;

  /// Stable, non-secret session binding for private display caches; never inspected from JWT claims.
  String? get cacheScope => _pair?.sessionId;
  bool _loaded = false;
  Future<String?>? _refreshing;

  /// Emits when an authenticated request could not be authorized (session expired or revoked).
  Stream<void> get authenticationLost => _lost.stream;

  /// Emits after the local session was removed (logout or revoked session); realtime hubs close.
  Stream<void> get cleared => _cleared.stream;

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    final stored = await _storage.read();
    if (stored == null) return;
    try {
      _pair = TokenPair.fromJson(stored);
    } on AppFailure {
      await _storage.clear();
    }
  }

  /// True when a refresh token that has not yet expired is stored.
  Future<bool> hasSession() async {
    await _load();
    final pair = _pair;
    return pair != null && pair.refreshTokenExpiresAt.isAfter(_clock());
  }

  Future<void> save(TokenPair pair) async {
    _pair = pair;
    _loaded = true;
    await _storage.write(pair.toJson());
  }

  Future<void> clear() async {
    _pair = null;
    _loaded = true;
    await _storage.clear();
    _cleared.add(null);
  }

  @override
  Future<String?> validAccessToken() async {
    await _load();
    final pair = _pair;
    if (pair == null) return null;
    if (pair.accessTokenExpiresAt.subtract(_accessTokenSkew).isAfter(_clock())) {
      return pair.accessToken;
    }
    return refreshAccessToken();
  }

  @override
  Future<String?> refreshAccessToken() {
    return _refreshing ??= _rotate().whenComplete(() => _refreshing = null);
  }

  Future<String?> _rotate() async {
    await _load();
    final pair = _pair;
    if (pair == null || !pair.refreshTokenExpiresAt.isAfter(_clock())) {
      await onAuthenticationLost();
      return null;
    }
    try {
      final rotated = await _refresher(pair.refreshToken);
      await save(rotated);
      return rotated.accessToken;
    } on AppFailure catch (failure) {
      final rejected = switch (failure.category) {
        FailureCategory.unauthorized ||
        FailureCategory.validation ||
        FailureCategory.forbidden => true,
        _ => false,
      };
      if (!rejected) rethrow;
      // Preserve the loss notification while the current pair is still available.
      // Clearing first would suppress the HTTP client's later notification to AuthBloc.
      await onAuthenticationLost();
      return null;
    }
  }

  @override
  Future<void> onAuthenticationLost() async {
    final hadSession = _pair != null;
    await clear();
    if (hadSession) _lost.add(null);
  }

  Future<void> dispose() => _lost.close();
}
