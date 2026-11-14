import 'package:flutter/foundation.dart' show protected;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../error/app_failure.dart';

import '../error/as_failure.dart';

final class CommandState<T> {
  const CommandState({this.result, this.busy = false, this.failure});
  final T? result;
  final bool busy;
  final AppFailure? failure;
}

/// Base for one-command-at-a-time blocs (send an invitation, save a post).
abstract class CommandBloc<E, T> extends Bloc<E, CommandState<T>> {
  CommandBloc() : super(CommandState<T>());

  /// Runs [action] unless one is running; true when it succeeded.
  @protected
  Future<bool> run(Emitter<CommandState<T>> emit, Future<T> Function() action) async {
    if (state.busy) return false;
    emit(CommandState<T>(busy: true));
    try {
      emit(CommandState<T>(result: await action()));
      return true;
    } catch (error) {
      emit(CommandState<T>(failure: asFailure(error)));
      return false;
    }
  }
}
