import '../../../../core/bloc/bloc_reply.dart';
import '../../domain/registration_record.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';

import '../../domain/business_registration_repository.dart';
import '../../../../core/error/as_failure.dart';

export '../../../../core/bloc/bloc_reply.dart';

part 'registration_list_event.dart';

final class RegistrationListState {
  const RegistrationListState({
    this.items = const [],
    this.page = 0,
    this.total = 0,
    this.loading = false,
    this.failure,
  });
  final List<RegistrationRecord> items;
  final int page, total;
  final bool loading;
  final AppFailure? failure;

  /// The account's one open or approved registration; cancelled ones are only history. The newest
  /// registration comes first, so the first page always holds it.
  RegistrationRecord? get current => items.where((item) => !item.cancelled).firstOrNull;
}

class RegistrationListBloc extends Bloc<RegistrationListEvent, RegistrationListState> {
  RegistrationListBloc(this.repository) : super(const RegistrationListState()) {
    on<RegistrationListLoadRequested>((event, emit) => event.settle(() => _onLoad(event, emit)));
  }
  final BusinessRegistrationRepository repository;
  Future<void> _onLoad(
    RegistrationListLoadRequested event,
    Emitter<RegistrationListState> emit,
  ) async {
    final RegistrationListLoadRequested(:more) = event;
    if (state.loading) return;
    final old = state;
    emit(RegistrationListState(items: old.items, page: old.page, total: old.total, loading: true));
    try {
      final result = await repository.minePage(more ? old.page + 1 : 1);
      final items = result.items;
      if (!isClosed) {
        emit(
          RegistrationListState(
            items: more ? [...old.items, ...items] : items,
            page: result.page,
            total: result.total,
          ),
        );
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          RegistrationListState(
            items: old.items,
            page: old.page,
            total: old.total,
            failure: asFailure(error),
          ),
        );
      }
    }
  }
}
