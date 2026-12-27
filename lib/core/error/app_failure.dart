/// Safe, user-facing failure categories shared by every feature (docs/API-CONVENTIONS.md §5).
enum FailureCategory {
  validation,
  unauthorized,
  forbidden,
  notFound,
  conflict,
  locked,
  rateLimited,
  network,
  server,
  unexpected,
}

/// Normalized failure. Carries only the HTTP status and the backend's stable `code`; never response
/// bodies, request values or tokens, so it is safe to display, compare and log.
class AppFailure implements Exception {
  const AppFailure(this.category, {this.code, this.statusCode});

  final FailureCategory category;

  /// Stable IAM ProblemDetails `code` (for example `INVALID_CREDENTIALS`), when supplied.
  final String? code;
  final int? statusCode;

  static const _standingCodes = {
    'ACTIVE_COMPANY_REQUIRED',
    'ACTIVE_MEMBERSHIP_REQUIRED',
    'COMPANY_NOT_ACTIVE',
    'MEMBERSHIP_NOT_ACTIVE',
    'TENANT_NOT_ACTIVE',
    'B2B_PACKAGE_DISABLED',
  };

  /// The company, its membership or the association is stopped: asking again gives the same answer.
  bool get standing => _standingCodes.contains(code);

  static FailureCategory categoryForStatus(int status) {
    if (status == 400 || status == 422) return FailureCategory.validation;
    if (status == 401) return FailureCategory.unauthorized;
    if (status == 403) return FailureCategory.forbidden;
    if (status == 404) return FailureCategory.notFound;
    if (status == 409) return FailureCategory.conflict;
    if (status == 423) return FailureCategory.locked;
    if (status == 429) return FailureCategory.rateLimited;
    if (status >= 500) return FailureCategory.server;
    return FailureCategory.unexpected;
  }

  @override
  String toString() => 'AppFailure(${category.name}, code: $code, status: $statusCode)';
}
