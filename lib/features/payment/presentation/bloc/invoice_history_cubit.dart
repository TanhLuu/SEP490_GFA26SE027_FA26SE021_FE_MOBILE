import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../data/payment_repository.dart';

final class InvoiceHistoryState {
  const InvoiceHistoryState({
    this.items = const [],
    this.page = 0,
    this.total = 0,
    this.loading = false,
    this.failure,
    this.status = '',
    this.sourceType = '',
  });
  final List<Json> items;
  final int page;
  final int total;
  final bool loading;
  final AppFailure? failure;

  /// Filters as on BizConnect Web: '' means all.
  final String status;
  final String sourceType;
  bool get hasMore => page * 20 < total;
  bool get loaded => page > 0;

  InvoiceHistoryState copyWith({
    List<Json>? items,
    int? page,
    int? total,
    bool? loading,
    AppFailure? failure,
    bool clearFailure = false,
    String? status,
    String? sourceType,
  }) => InvoiceHistoryState(
    items: items ?? this.items,
    page: page ?? this.page,
    total: total ?? this.total,
    loading: loading ?? this.loading,
    failure: clearFailure ? null : failure ?? this.failure,
    status: status ?? this.status,
    sourceType: sourceType ?? this.sourceType,
  );
}

/// The Company's invoice history (membership and event fees) with status/type filters.
class InvoiceHistoryCubit extends Cubit<InvoiceHistoryState> {
  InvoiceHistoryCubit(this.repository, this.companyId) : super(const InvoiceHistoryState());
  final PaymentRepository repository;
  final String? companyId;

  Future<void> load({bool more = false}) async {
    final company = companyId;
    if (company == null || state.loading) return;
    final page = more ? state.page + 1 : 1;
    emit(state.copyWith(loading: true, clearFailure: true));
    try {
      final result = await repository.invoices(
        company,
        page,
        status: state.status.isEmpty ? null : state.status,
        sourceType: state.sourceType.isEmpty ? null : state.sourceType,
      );
      if (isClosed) return;
      emit(
        state.copyWith(
          items: more ? [...state.items, ...result.items] : result.items,
          page: result.page,
          total: result.total,
          loading: false,
        ),
      );
    } catch (error) {
      if (isClosed) return;
      emit(
        state.copyWith(
          loading: false,
          failure: error is AppFailure ? error : const AppFailure(FailureCategory.unexpected),
        ),
      );
    }
  }

  Future<void> filter({String? status, String? sourceType}) {
    emit(
      InvoiceHistoryState(
        status: status ?? state.status,
        sourceType: sourceType ?? state.sourceType,
      ),
    );
    return load();
  }
}
