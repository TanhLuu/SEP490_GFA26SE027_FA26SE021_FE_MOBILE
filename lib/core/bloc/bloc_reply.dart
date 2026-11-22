import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

/// An event whose sender also needs an answer besides the new state: a created id, downloaded
/// bytes, a checkout URL, whether a sheet may close. The handler calls [answer] once on every path.
mixin Reply<R> {
  final _completer = Completer<R>();

  Future<R> get reply => _completer.future;

  void answer(R value) {
    if (!_completer.isCompleted) _completer.complete(value);
  }

  /// Runs the handler body and answers with its result, or with the error it threw.
  Future<void> settle(FutureOr<R> Function() body) async {
    try {
      answer(await body());
    } catch (error, stack) {
      if (_completer.isCompleted) return;
      // Nobody may be waiting (the event was only added): keep the error from going unhandled.
      _completer.future.ignore();
      _completer.completeError(error, stack);
    }
  }
}

extension BlocAsk<E> on Bloc<E, Object?> {
  /// Adds [event] and waits for the handler's answer.
  Future<R> ask<R>(Reply<R> event) {
    add(event as E);
    return event.reply;
  }
}
