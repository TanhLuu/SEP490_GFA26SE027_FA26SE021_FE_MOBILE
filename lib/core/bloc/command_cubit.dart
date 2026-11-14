import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../error/app_failure.dart';

import '../error/as_failure.dart';

final class CommandState<T> {
  const CommandState({this.result, this.busy = false, this.failure});
  final T? result;
  final bool busy;
  final AppFailure? failure;
}

class CommandCubit<T> extends Cubit<CommandState<T>> {
  CommandCubit() : super(CommandState<T>());

  Future<bool> run(Future<T> Function() action) async {
    if (state.busy) return false;
    emit(CommandState<T>(busy: true));
    try {
      final result = await action();
      if (!isClosed) emit(CommandState<T>(result: result));
      return true;
    } catch (error) {
      if (!isClosed) emit(CommandState<T>(failure: asFailure(error)));
      return false;
    }
  }
}
