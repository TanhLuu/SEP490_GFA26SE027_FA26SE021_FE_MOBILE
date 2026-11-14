import '../../../../core/error/app_failure.dart';

AppFailure communityFailure(Object error) =>
    error is AppFailure ? error : const AppFailure(FailureCategory.unexpected);

final communityDecimal = RegExp(r'^-?\d+(?:[.,]\d{1,4})?$');

const ratingScale = [1, 2, 3, 4, 5];
