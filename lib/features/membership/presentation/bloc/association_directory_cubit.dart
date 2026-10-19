import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../data/membership_repository.dart';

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
  final List<Json> items;
  final int page, total;
  final String search;
  final bool loading, loaded;
  final AppFailure? failure;
  bool get hasMore => page * 20 < total;
}

class AssociationDirectoryCubit extends Cubit<AssociationDirectoryState> {
  AssociationDirectoryCubit(this.repository, {this.companyId})
    : super(const AssociationDirectoryState());
  final MembershipRepository repository;
  final String? companyId;
  Future<void> load({String? search, bool more = false}) async {
    if (state.loading || (more && !state.hasMore)) return;
    final old = state;
    final term = search?.trim() ?? old.search;
    final page = more ? old.page + 1 : 1;
    final items = more ? old.items : const <Json>[];
    emit(
      AssociationDirectoryState(
        items: items,
        page: more ? old.page : 0,
        total: more ? old.total : 0,
        search: term,
        loading: true,
      ),
    );
    try {
      final relations = companyId == null
          ? const <Json>[]
          : await repository.relationships(companyId!);
      final result = await repository.associations(term, page: page);
      final annotated = result.items.map((item) {
        final relation = relations.where((r) => r['tenantId'] == item['tenantId']).firstOrNull;
        return {...item, 'relationship': ?relation};
      });
      if (!isClosed) {
        emit(
          AssociationDirectoryState(
            items: [...items, ...annotated],
            page: result.page,
            total: result.total,
            search: term,
            loaded: true,
          ),
        );
      }
    } catch (error) {
      if (!isClosed) {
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
