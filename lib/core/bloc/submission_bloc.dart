import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/foundation.dart' show protected;

import '../error/app_failure.dart';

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

/// Base for form blocs: one submission at a time (duplicate-tap guard independent of the button
/// rebuilding). Subclasses register their submit events and call [run] from the handler.
abstract class SubmissionBloc<E, T> extends Bloc<E, SubmissionState<T>> {
  SubmissionBloc() : super(const SubmissionState.idle());

  @protected
  Future<void> run(Emitter<SubmissionState<T>> emit, Future<T> Function() task) async {
    if (state.isSubmitting) return;
    emit(const SubmissionState.submitting());
    try {
      emit(SubmissionState.success(await task()));
    } on AppFailure catch (failure) {
      emit(SubmissionState.failure(failure));
    } catch (_) {
      emit(const SubmissionState.failure(AppFailure(FailureCategory.unexpected)));
    }
  }
}
