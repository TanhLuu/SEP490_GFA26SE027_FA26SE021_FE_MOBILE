import '../../../../core/bloc/bloc_reply.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';

import '../../domain/payment_repository.dart';

export '../../../../core/bloc/bloc_reply.dart';

part 'invoice_history_event.dart';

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
  final List<InvoiceRecord> items;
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
    List<InvoiceRecord>? items,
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
class InvoiceHistoryBloc extends Bloc<InvoiceHistoryEvent, InvoiceHistoryState> {
  InvoiceHistoryBloc(this.repository, this.companyId) : super(const InvoiceHistoryState()) {
    on<InvoiceHistoryLoadRequested>((event, emit) => event.settle(() => _onLoad(event, emit)));
    on<InvoiceHistoryFilterRequested>(_onFilter);
  }
  final PaymentRepository repository;
  final String? companyId;

  /// The newest read: an answer to an earlier filter must not replace the chosen one.
  int _revision = 0;

  Future<void> _onLoad(InvoiceHistoryLoadRequested event, Emitter<InvoiceHistoryState> emit) async {
    final InvoiceHistoryLoadRequested(:more) = event;
    final company = companyId;
    if (company == null || state.loading) return;
    final page = more ? state.page + 1 : 1;
    final revision = ++_revision;
    emit(state.copyWith(loading: true, clearFailure: true));
    try {
      final result = await repository.invoices(
        company,
        page,
        status: state.status.isEmpty ? null : state.status,
        sourceType: state.sourceType.isEmpty ? null : state.sourceType,
      );
      if (isClosed || revision != _revision) return;
      emit(
        state.copyWith(
          items: more ? [...state.items, ...result.items] : result.items,
          page: result.page,
          total: result.total,
          loading: false,
        ),
      );
    } catch (error) {
      if (isClosed || revision != _revision) return;
      emit(
        state.copyWith(
          loading: false,
          failure: error is AppFailure ? error : const AppFailure(FailureCategory.unexpected),
        ),
      );
    }
  }

  Future<void> _onFilter(InvoiceHistoryFilterRequested event, Emitter<InvoiceHistoryState> emit) {
    final InvoiceHistoryFilterRequested(:status, :sourceType) = event;
    emit(
      InvoiceHistoryState(
        status: status ?? state.status,
        sourceType: sourceType ?? state.sourceType,
      ),
    );
    return _onLoad(InvoiceHistoryLoadRequested(), emit);
  }
}
