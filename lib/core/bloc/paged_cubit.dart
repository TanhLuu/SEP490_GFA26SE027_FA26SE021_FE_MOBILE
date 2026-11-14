import 'package:flutter_bloc/flutter_bloc.dart';
import '../error/app_failure.dart';

import '../models/page_slice.dart';
import '../error/as_failure.dart';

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

class PagedCubit<T> extends Cubit<PagedState<T>> {
  PagedCubit(this._fetch) : super(PagedState<T>());
  final Future<PageSlice<T>> Function(int page) _fetch;

  /// Reloads from page 1 (pull-to-refresh, retry, after a mutation).
  Future<void> refresh() => _load(1);

  Future<void> loadMore() async {
    if (!state.hasMore) return;
    await _load(state.page + 1);
  }

  Future<void> _load(int page) async {
    if (state.loading) return;
    final previous = state;
    emit(
      PagedState(items: previous.items, page: previous.page, total: previous.total, loading: true),
    );
    try {
      final result = await _fetch(page);
      if (!isClosed) {
        emit(
          PagedState(
            items: page == 1 ? result.items : [...previous.items, ...result.items],
            page: result.page,
            total: result.totalCount,
          ),
        );
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          PagedState(
            items: previous.items,
            page: previous.page,
            total: previous.total,
            failure: asFailure(error),
          ),
        );
      }
    }
  }
}
