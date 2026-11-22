import 'app_failure.dart';

AppFailure asFailure(Object error) =>
    error is AppFailure ? error : const AppFailure(FailureCategory.unexpected);
