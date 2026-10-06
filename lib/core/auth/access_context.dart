import '../error/app_failure.dart';
import '../network/api_client.dart';
import '../network/iam_paths.dart';

/// The only three BizConnect SYSTEM roles, with the single scope type IAM assigns each one at
/// (IAM `ScopeRules.SystemCompatible`). Mobile serves [businessOwner] only.
enum SystemRole {
  superAdmin('SUPER_ADMIN', 'PLATFORM'),
  associationAdmin('ASSOCIATION_ADMIN', 'TENANT'),
  businessOwner('BUSINESS_OWNER', 'COMPANY');

  const SystemRole(this.code, this.scopeType);

  final String code;
  final String scopeType;
}

/// Which application the signed-in account may enter. Resolved only from IAM data; never guessed.
sealed class AccessContext {
  const AccessContext();
}

final class ResolvedAccess extends AccessContext {
  const ResolvedAccess({required this.role, required this.scopeType, this.scopeId});

  final SystemRole role;
  final String scopeType;

  /// Null for PLATFORM scope. Never manufactured when IAM did not return one.
  final String? scopeId;
}

/// IAM cannot currently tell which application the account belongs to (Backend discovery gap).
final class UnresolvedAccess extends AccessContext {
  const UnresolvedAccess();
}

/// The single seam where a future IAM access-context discovery contract plugs in.
abstract interface class AccessContextResolver {
  Future<AccessContext> resolve();
}

/// Maps one `GET /api/accounts/me/permissions` answer. A SYSTEM role counts only when it is the role
/// assignable at the evaluated scope type.
AccessContext accessContextFromEffectivePermissions(Object? body) {
  if (body is! Map || body['scopeType'] is! String || body['roles'] is! List) {
    return const UnresolvedAccess();
  }
  final scopeType = body['scopeType'] as String;
  final roles = body['roles'] as List;
  for (final role in SystemRole.values) {
    final held = roles.any((r) => r is Map && r['type'] == 'SYSTEM' && r['code'] == role.code);
    if (held && role.scopeType == scopeType) {
      final scopeId = body['scopeId'];
      return ResolvedAccess(
        role: role,
        scopeType: scopeType,
        scopeId: scopeId is String ? scopeId : null,
      );
    }
  }
  return const UnresolvedAccess();
}

/// Today IAM answers only for scopes the caller already knows. PLATFORM needs no scope ID, so
/// SUPER_ADMIN is discoverable; TENANT / COMPANY IDs belong to other services and IAM has no
/// "my access contexts" endpoint. Everything else stays [UnresolvedAccess].
class IamPlatformAccessResolver implements AccessContextResolver {
  const IamPlatformAccessResolver(this._api);

  final ApiClient _api;

  @override
  Future<AccessContext> resolve() async {
    try {
      return accessContextFromEffectivePermissions(
        await _api.get(
          IamPaths.myPermissions,
          query: {'scopeType': 'PLATFORM'},
          authenticated: true,
        ),
      );
    } on AppFailure catch (failure) {
      if (failure.category == FailureCategory.unauthorized) rethrow;
      return const UnresolvedAccess();
    }
  }
}
