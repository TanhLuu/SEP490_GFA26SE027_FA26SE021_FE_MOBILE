import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';

enum SubmissionStatus { idle, submitting, success, failure }

final class SubmissionState<T> {
  const SubmissionState._(this.status, {this.result, this.failure});

  const SubmissionState.idle() : this._(SubmissionStatus.idle);
  const SubmissionState.submitting() : this._(SubmissionStatus.submitting);
  const SubmissionState.success(T result) : this._(SubmissionStatus.success, result: result);
  const SubmissionState.failure(AppFailure failure)
    : this._(SubmissionStatus.failure, failure: failure);

  final SubmissionStatus status;
  final T? result;
  final AppFailure? failure;

  bool get isSubmitting => status == SubmissionStatus.submitting;
}

/// Base for form cubits: one submission at a time (duplicate-tap guard independent of the button
/// rebuilding) and no emission after the screen closed the cubit.
abstract class SubmissionCubit<T> extends Cubit<SubmissionState<T>> {
  SubmissionCubit() : super(const SubmissionState.idle());

  Future<void> run(Future<T> Function() task) async {
    if (state.isSubmitting) return;
    emit(const SubmissionState.submitting());
    try {
      final result = await task();
      if (!isClosed) emit(SubmissionState.success(result));
    } on AppFailure catch (failure) {
      if (!isClosed) emit(SubmissionState.failure(failure));
    } catch (_) {
      if (!isClosed) emit(const SubmissionState.failure(AppFailure(FailureCategory.unexpected)));
    }
  }

  void reset() {
    if (!state.isSubmitting) emit(const SubmissionState.idle());
  }
}
