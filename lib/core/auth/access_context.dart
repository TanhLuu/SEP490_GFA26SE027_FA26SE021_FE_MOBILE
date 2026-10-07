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

/// IAM reported no application context for the account (no PLATFORM role, no Company access).
final class UnresolvedAccess extends AccessContext {
  const UnresolvedAccess();
}

/// The single seam where IAM access-context discovery runs.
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

/// Maps one `GET /api/accounts/me/company-access` answer. IAM derives the Company from the caller's
/// own live SYSTEM BUSINESS_OWNER assignment (at most one active assignment per account); a 204 /
/// empty body, another role or a missing Company ID is never promoted.
AccessContext accessContextFromCompanyAccess(Object? body) {
  if (body is! Map || body['scopeType'] != 'COMPANY') return const UnresolvedAccess();
  final scopeId = body['scopeId'];
  if (scopeId is! String || scopeId.isEmpty) return const UnresolvedAccess();
  final access = accessContextFromEffectivePermissions(body);
  return access is ResolvedAccess && access.role == SystemRole.businessOwner
      ? access
      : const UnresolvedAccess();
}

/// PLATFORM first (SUPER_ADMIN needs no scope ID), then IAM's self-only Company discovery for
/// BUSINESS_OWNER. Nothing is inferred from email, registrations, stored IDs or user input;
/// everything else stays [UnresolvedAccess].
class IamAccessResolver implements AccessContextResolver {
  const IamAccessResolver(this._api);

  final ApiClient _api;

  @override
  Future<AccessContext> resolve() async {
    try {
      final platform = accessContextFromEffectivePermissions(
        await _api.get(
          IamPaths.myPermissions,
          query: {'scopeType': 'PLATFORM'},
          authenticated: true,
        ),
      );
      if (platform is ResolvedAccess) return platform;
    } on AppFailure catch (failure) {
      if (failure.category == FailureCategory.unauthorized) rethrow;
      return const UnresolvedAccess();
    }
    return discoverCompanyAccess(_api);
  }
}

/// IAM Company discovery; a transient failure leaves the account unresolved (never assumed).
Future<AccessContext> discoverCompanyAccess(ApiClient api) async {
  try {
    return accessContextFromCompanyAccess(
      await api.get(IamPaths.myCompanyAccess, authenticated: true),
    );
  } on AppFailure catch (failure) {
    if (failure.category == FailureCategory.unauthorized) rethrow;
    return const UnresolvedAccess();
  }
}
