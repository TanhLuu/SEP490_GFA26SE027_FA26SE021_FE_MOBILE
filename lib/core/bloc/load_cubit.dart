import 'package:flutter_bloc/flutter_bloc.dart';
import '../error/app_failure.dart';

import '../error/as_failure.dart';

final class LoadState<T> {
  const LoadState({this.data, this.loading = true, this.failure});
  final T? data;
  final bool loading;
  final AppFailure? failure;
}

class LoadCubit<T> extends Cubit<LoadState<T>> {
  LoadCubit(this._load) : super(LoadState<T>());
  final Future<T> Function() _load;

  Future<void> load() async {
    emit(LoadState(data: state.data));
    try {
      final data = await _load();
      if (!isClosed) emit(LoadState(data: data, loading: false));
    } catch (error) {
      if (!isClosed) {
        emit(LoadState(data: state.data, loading: false, failure: asFailure(error)));
      }
    }
  }
}
