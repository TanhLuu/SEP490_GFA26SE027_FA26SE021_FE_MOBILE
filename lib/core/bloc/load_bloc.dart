import 'bloc_reply.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../error/app_failure.dart';

import '../error/as_failure.dart';

export 'bloc_reply.dart';

final class LoadState<T> {
  const LoadState({this.data, this.loading = true, this.failure});
  final T? data;
  final bool loading;
  final AppFailure? failure;
}

sealed class LoadEvent {
  const LoadEvent();
}

/// Loads (or reloads) the data; what was shown stays visible while loading.
final class LoadRequested extends LoadEvent with Reply<void> {
  LoadRequested({this.fresh = false});

  /// Drop a cached answer first ("Thử tải lại" after a failure).
  final bool fresh;
}

/// One query: loading, data and failure for a screen part that only reads.
class LoadBloc<T> extends Bloc<LoadEvent, LoadState<T>> {
  /// [initial] defaults to loading; pass an idle state for data read only on demand.
  LoadBloc(this._load, {LoadState<T>? initial, this.discardCache})
    : super(initial ?? LoadState<T>()) {
    on<LoadRequested>((event, emit) => event.settle(() => _onLoadRequested(event, emit)));
  }
  final Future<T> Function() _load;
  final void Function()? discardCache;

  Future<void> _onLoadRequested(LoadRequested event, Emitter<LoadState<T>> emit) async {
    if (event.fresh) discardCache?.call();
    emit(LoadState(data: state.data));
    try {
      final data = await _load();
      if (!isClosed) emit(LoadState(data: data, loading: false));
    } catch (error) {
      if (isClosed) return;
      final failure = asFailure(error);
      emit(
        LoadState(
          data:
              failure.code == 'TENANT_NOT_ACTIVE' ||
                  failure.category == FailureCategory.unauthorized ||
                  failure.category == FailureCategory.forbidden
              ? null
              : state.data,
          loading: false,
          failure: failure,
        ),
      );
    }
  }
}
