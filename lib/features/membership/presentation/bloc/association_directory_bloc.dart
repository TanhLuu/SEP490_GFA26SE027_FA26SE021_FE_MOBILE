import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';

import '../../domain/membership_repository.dart';

part 'association_directory_event.dart';

final class AssociationDirectoryState {
  const AssociationDirectoryState({
    this.items = const [],
    this.page = 0,
    this.total = 0,
    this.search = '',
    this.loading = false,
    this.loaded = false,
    this.failure,
  });
  final List<AssociationSummary> items;
  final int page, total;
  final String search;
  final bool loading, loaded;
  final AppFailure? failure;
  bool get hasMore => page * 20 < total;
}

class AssociationDirectoryBloc extends Bloc<AssociationDirectoryEvent, AssociationDirectoryState> {
  AssociationDirectoryBloc(this.repository, {this.companyId})
    : super(const AssociationDirectoryState()) {
    on<AssociationDirectoryLoadRequested>(_onLoad);
  }
  final MembershipRepository repository;
  final String? companyId;
  int _revision = 0;

  Future<void> _onLoad(
    AssociationDirectoryLoadRequested event,
    Emitter<AssociationDirectoryState> emit,
  ) async {
    final AssociationDirectoryLoadRequested(:search, :more) = event;
    if (more && (state.loading || !state.hasMore)) return;
    // Invalidate any older result immediately, including a pending "load more".
    final revision = ++_revision;
    final old = state;
    final term = search?.trim() ?? old.search;
    final page = more ? old.page + 1 : 1;
    final items = more ? old.items : const <AssociationSummary>[];
    emit(
      AssociationDirectoryState(
        items: items,
        page: more ? old.page : 0,
        total: more ? old.total : 0,
        search: term,
        loading: true,
      ),
    );
    if (event.debounce) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (isClosed || revision != _revision) return;
    }
    try {
      final result = await repository.associationDirectory(companyId, term, page);
      if (!isClosed && revision == _revision) {
        emit(
          AssociationDirectoryState(
            items: [...items, ...result.items],
            page: result.page,
            total: result.total,
            search: term,
            loaded: true,
          ),
        );
      }
    } catch (error) {
      if (!isClosed && revision == _revision) {
        emit(
          AssociationDirectoryState(
            items: items,
            page: more ? old.page : 0,
            total: more ? old.total : 0,
            search: term,
            loaded: old.loaded,
            failure: error is AppFailure ? error : const AppFailure(FailureCategory.unexpected),
          ),
        );
      }
    }
  }
}
