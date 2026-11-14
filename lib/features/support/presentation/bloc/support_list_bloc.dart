import '../../../../core/bloc/bloc_reply.dart';

export '../../../../core/bloc/bloc_reply.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../domain/support_draft_image.dart';
import '../../domain/support_models.dart';
import '../../domain/support_repository.dart';

part 'support_list_event.dart';

final class SupportListState {
  const SupportListState({
    this.items,
    this.recipients = const [],
    this.page = 1,
    this.total = 0,
    this.loading = false,
    this.loadingRecipients = true,
    this.busy = false,
    this.error,
    this.recipientError,
  });
  final List<SupportRequest>? items;
  final List<SupportRecipient> recipients;
  final int page, total;
  final bool loading, loadingRecipients, busy;
  final String? error, recipientError;

  SupportListState copyWith({
    List<SupportRequest>? items,
    List<SupportRecipient>? recipients,
    int? page,
    int? total,
    bool? loading,
    bool? loadingRecipients,
    bool? busy,
    String? error,
    String? recipientError,
    bool clearError = false,
    bool clearRecipientError = false,
  }) => SupportListState(
    items: items ?? this.items,
    recipients: recipients ?? this.recipients,
    page: page ?? this.page,
    total: total ?? this.total,
    loading: loading ?? this.loading,
    loadingRecipients: loadingRecipients ?? this.loadingRecipients,
    busy: busy ?? this.busy,
    error: clearError ? null : error ?? this.error,
    recipientError: clearRecipientError ? null : recipientError ?? this.recipientError,
  );
}

class SupportListBloc extends Bloc<SupportListEvent, SupportListState> {
  SupportListBloc(this.repository, this.companyId) : super(const SupportListState()) {
    on<SupportListLoadRequested>((event, emit) => event.settle(() => _onLoad(event, emit)));
    on<SupportListLoadRecipientsRequested>(
      (event, emit) => event.settle(() => _onLoadRecipients(event, emit)),
    );
    on<SupportListClearErrorRequested>(_onClearError);
    on<SupportListReportErrorRequested>(_onReportError);
    on<SupportListCreateRequested>(_onCreate);
  }
  final SupportRepository repository;
  final String? companyId;

  Future<void> _onLoad(SupportListLoadRequested event, Emitter<SupportListState> emit) async {
    final SupportListLoadRequested(:page) = event;
    final company = companyId;
    if (company == null || state.loading) return;
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final result = await repository.list(company, page: page ?? state.page);
      if (!isClosed) {
        emit(state.copyWith(items: result.items, page: result.page, total: result.total));
      }
    } catch (error) {
      if (!isClosed) emit(state.copyWith(error: _message(error)));
    } finally {
      if (!isClosed) emit(state.copyWith(loading: false));
    }
  }

  Future<void> _onLoadRecipients(
    SupportListLoadRecipientsRequested event,
    Emitter<SupportListState> emit,
  ) async {
    final company = companyId;
    if (company == null) {
      emit(state.copyWith(loadingRecipients: false));
      return;
    }
    try {
      final recipients = await repository.recipients(company);
      if (!isClosed) emit(state.copyWith(recipients: recipients, clearRecipientError: true));
    } catch (_) {
      if (!isClosed) {
        emit(
          state.copyWith(
            recipientError: 'Chưa tải được các hiệp hội liên quan. Bạn vẫn có thể gửi BizConnect.',
          ),
        );
      }
    } finally {
      if (!isClosed) emit(state.copyWith(loadingRecipients: false));
    }
  }

  void _onClearError(SupportListClearErrorRequested event, Emitter<SupportListState> emit) =>
      emit(state.copyWith(clearError: true));
  void _onReportError(SupportListReportErrorRequested event, Emitter<SupportListState> emit) {
    final SupportListReportErrorRequested(:error) = event;
    return emit(state.copyWith(error: _message(error)));
  }

  Future<void> _onCreate(SupportListCreateRequested event, Emitter<SupportListState> emit) {
    final SupportListCreateRequested(:fields, :images) = event;
    return event.settle(() async {
      final company = companyId;
      if (company == null || state.busy) return null;
      emit(state.copyWith(busy: true, clearError: true));
      try {
        final created = await repository.create(company, fields, images: images);
        return isClosed ? null : created.id;
      } catch (error) {
        if (!isClosed) emit(state.copyWith(error: _message(error)));
        return null;
      } finally {
        if (!isClosed) emit(state.copyWith(busy: false));
      }
    });
  }

  static String _message(Object error) =>
      error is AppFailure ? failureMessage(error) : 'Đã xảy ra lỗi. Vui lòng thử lại.';
}
