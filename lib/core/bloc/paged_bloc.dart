import 'bloc_reply.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../error/app_failure.dart';

import '../models/page_slice.dart';
import '../error/as_failure.dart';

export 'bloc_reply.dart';

final class PagedState<T> {
  const PagedState({
    this.items = const [],
    this.page = 0,
    this.total = 0,
    this.loading = false,
    this.failure,
  });
  final List<T> items;
  final int page;
  final int total;
  final bool loading;
  final AppFailure? failure;
  bool get hasMore => items.length < total;
  bool get isEmpty => !loading && failure == null && page > 0 && items.isEmpty;
}

sealed class PagedEvent {
  const PagedEvent();
}

/// Reloads from page 1 (first open, pull-to-refresh, retry, after a mutation).
final class PageRefreshRequested extends PagedEvent with Reply<void> {
  PageRefreshRequested();
}

/// Appends the next page when there is one.
final class NextPageRequested extends PagedEvent {
  const NextPageRequested();
}

/// A paged list: items so far, total, loading and failure.
class PagedBloc<T> extends Bloc<PagedEvent, PagedState<T>> {
  PagedBloc(this._fetch) : super(PagedState<T>()) {
    on<PageRefreshRequested>((event, emit) => event.settle(() => _load(1, emit)));
    on<NextPageRequested>((event, emit) => state.hasMore ? _load(state.page + 1, emit) : null);
  }
  final Future<PageSlice<T>> Function(int page) _fetch;

  Future<void> _load(int page, Emitter<PagedState<T>> emit) async {
    if (state.loading) return;
    final previous = state;
    emit(
      PagedState(items: previous.items, page: previous.page, total: previous.total, loading: true),
    );
    try {
      final result = await _fetch(page);
      if (isClosed) return;
      emit(
        PagedState(
          items: page == 1 ? result.items : [...previous.items, ...result.items],
          page: result.page,
          total: result.totalCount,
        ),
      );
    } catch (error) {
      if (isClosed) return;
      final failure = asFailure(error);
      final revoked =
          failure.code == 'TENANT_NOT_ACTIVE' ||
          failure.category == FailureCategory.unauthorized ||
          failure.category == FailureCategory.forbidden;
      emit(
        PagedState(
          items: revoked ? [] : previous.items,
          page: revoked ? 0 : previous.page,
          total: revoked ? 0 : previous.total,
          failure: failure,
        ),
      );
    }
  }
}
