import '../../../../core/error/app_failure.dart';

AppFailure communityFailure(Object error) =>
    error is AppFailure ? error : const AppFailure(FailureCategory.unexpected);

bool communityAccessLost(AppFailure failure) =>
    failure.code == 'TENANT_NOT_ACTIVE' ||
    failure.category == FailureCategory.forbidden ||
    failure.category == FailureCategory.unauthorized;

final communityDecimal = RegExp(r'^-?\d+(?:[.,]\d{1,4})?$');

const ratingScale = [1, 2, 3, 4, 5];
