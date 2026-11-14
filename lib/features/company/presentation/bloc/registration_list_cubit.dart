import '../../domain/registration_record.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';

import '../../domain/business_registration_repository.dart';
import '../../../../core/error/as_failure.dart';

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
}

class RegistrationListCubit extends Cubit<RegistrationListState> {
  RegistrationListCubit(this.repository) : super(const RegistrationListState());
  final BusinessRegistrationRepository repository;
  Future<void> load({bool more = false}) async {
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
