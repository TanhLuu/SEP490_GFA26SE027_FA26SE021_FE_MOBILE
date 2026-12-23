import '../../../../core/error/app_failure.dart';
import '../../../../core/utils/vietnam_number.dart';

AppFailure communityFailure(Object error) =>
    error is AppFailure ? error : const AppFailure(FailureCategory.unexpected);

bool communityAccessLost(AppFailure failure) =>
    failure.code == 'TENANT_NOT_ACTIVE' ||
    failure.category == FailureCategory.forbidden ||
    failure.category == FailureCategory.unauthorized;

final _fourDecimals = RegExp(r'^\d+(\.\d{1,4})?$');

/// A number answer as typed: "50.000" is fifty thousand, "12,5" twelve and a half, "-3" minus
/// three; null when it is not a number with at most four decimals.
num? surveyNumber(String text) {
  final raw = text.trim(), negative = raw.startsWith('-');
  final value = parseVietnamNumber(negative ? raw.substring(1) : raw);
  if (value == null || !_fourDecimals.hasMatch('$value')) return null;
  return negative ? -value : value;
}

const ratingScale = [1, 2, 3, 4, 5];
