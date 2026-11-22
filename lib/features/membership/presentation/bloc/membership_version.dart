import '../../../../core/error/app_failure.dart';

int membershipVersion(int? version) {
  if (version == null || version < 0) throw const AppFailure(FailureCategory.unexpected);
  return version;
}
