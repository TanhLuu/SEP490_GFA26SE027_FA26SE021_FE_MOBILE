import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/bloc/bloc_reply.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/request_cancellation.dart';
import '../../../../core/network/request_id.dart';
import '../../domain/assistant_repository.dart';
import '../../domain/assistant_models.dart';
import '../assistant_failure_message.dart';
import 'assistant_state.dart';
export '../../domain/assistant_models.dart';
export 'assistant_state.dart';
part 'assistant_event.dart';
part 'assistant_access.dart';
part 'assistant_lifecycle.dart';

class AssistantBloc extends Bloc<AssistantEvent, AssistantState> {
  AssistantBloc(this.repository, this.company, this.tenant, {DateTime Function()? now})
    : _now = now ?? DateTime.now,
      super(const AssistantState()) {
    on<AssistantLoadAccessRequested>((event, emit) => event.settle(() => _loadAccess(emit)));
    on<AssistantSendRequested>((event, emit) => _send(event.input, emit));
    on<AssistantRetryRequested>((event, emit) async {
      final text = state.retryText;
      if (text != null && assistantCanRetry(state.failure)) {
        await _send(text, emit, fromComposer: false);
      }
    });
    on<AssistantResetRequested>(_reset);
    on<AssistantDocumentsSelected>(
      (event, emit) => event.settle(() => _selectDocuments(event, emit)),
    );
    on<AssistantProgressReceived>((event, emit) {
      if (identical(_operation, event.request) && !event.request.isCancelled && state.busy) {
        emit(state.copy(readingProgress: event.progress));
      }
    });
    on<AssistantBackgrounded>((event, emit) => _backgroundedAt ??= _now());
    on<AssistantResumed>((event, emit) => event.settle(() => _resume(emit)));
  }
  final DateTime Function() _now;
  DateTime? _backgroundedAt;
  final AssistantRepository repository;
  final String company, tenant;
  String? _conversation, _attemptText, _attemptId, _turnId;
  RequestCancellation? _operation, _access;
  bool _disposed = false;
  int _accessRevision = 0;
  bool get _alive => !_disposed && !isClosed;

  Future<(T?, AppFailure?)> _capture<T>(Future<T> request) async {
    try {
      return (await request, null);
    } on RequestCancelled {
      return (null, null);
    } catch (error) {
      return (null, _failure(error));
    }
  }

  AppFailure _failure(Object error) => error is AppFailure
      ? error
      : AppFailure(
          error is RequestCancelled ? FailureCategory.network : FailureCategory.unexpected,
        );

  void _updateUser(
    Emitter<AssistantState> emit,
    AssistantDelivery delivery, {
    bool insert = false,
  }) {
    final identity = _turnId!;
    final items = state.messages
        .map((message) => message.id == identity ? message.withDelivery(delivery) : message)
        .toList();
    if (insert && !items.any((m) => m.id == identity)) {
      items.add(
        AssistantMessage(AssistantRole.user, _attemptText!, id: identity, delivery: delivery),
      );
    }
    emit(state.copy(messages: List.unmodifiable(items)));
  }

  Future<void> _send(String input, Emitter<AssistantState> emit, {bool fromComposer = true}) async {
    final text = input.trim(), allowance = state.allowance;
    if (state.busy ||
        state.checkingAccess ||
        text.isEmpty ||
        allowance == null ||
        state.allowanceFailure != null ||
        !state.documentSelectionUsable) {
      return;
    }
    if (!allowance.included) {
      emit(
        state.copy(
          failure: const AppFailure(
            FailureCategory.forbidden,
            code: 'MEMBERSHIP_BENEFIT_NOT_INCLUDED',
          ),
        ),
      );
      return;
    }
    final maximum = allowance.maximumChars;
    if (maximum == null || maximum <= 0) {
      emit(
        state.copy(
          failure: const AppFailure(
            FailureCategory.unexpected,
            code: 'AI_ALLOWANCE_INVALID_RESPONSE',
          ),
        ),
      );
      return;
    }
    if (text.length > maximum) {
      emit(
        state.copy(
          failure: const AppFailure(FailureCategory.validation, code: 'AI_QUESTION_TOO_LONG'),
        ),
      );
      return;
    }
    if (!state.canSend(text)) {
      emit(
        state.copy(
          failure: AppFailure(
            FailureCategory.forbidden,
            code: allowance.included
                ? 'MEMBERSHIP_BENEFIT_LIMIT_REACHED'
                : 'MEMBERSHIP_BENEFIT_NOT_INCLUDED',
          ),
        ),
      );
      return;
    }
    final retry = state.retryText == text;
    if (_attemptText != text || _attemptId == null) _attemptId = newClientRequestId();
    if (!retry || _turnId == null) _turnId = newClientRequestId();
    _attemptText = text;
    final cancellation = RequestCancellation();
    _operation = cancellation;
    emit(
      state.copy(
        phase: _conversation == null ? AssistantPhase.creating : AssistantPhase.answering,
        failure: null,
        lastSubmittedText: text,
        submissions: state.submissions + (fromComposer ? 1 : 0),
        uncertain: false,
        readingProgress: null,
      ),
    );
    _updateUser(emit, AssistantDelivery.sending, insert: true);
    var terminal = false;
    final continued = _conversation != null;
    Future<AssistantAnswer?> ask() async {
      final conversation =
          _conversation ?? await repository.create(company, tenant, cancellation: cancellation);
      if (!_alive || !identical(_operation, cancellation)) return null;
      cancellation.check();
      _conversation = conversation;
      emit(state.copy(phase: AssistantPhase.answering));
      return repository.answer(
        company,
        tenant,
        _conversation!,
        text,
        _attemptId!,
        documentIds: state.selectedDocumentIds,
        onDelta: (_) {},
        onProgress: (progress) {
          if (_alive && !cancellation.isCancelled) {
            add(AssistantProgressReceived(cancellation, progress));
          }
        },
        cancellation: cancellation,
      );
    }

    try {
      AssistantAnswer? answer;
      try {
        answer = await ask();
      } on AppFailure catch (error) {
        if (!continued ||
            !assistantConversationGoneCodes.contains(error.code) ||
            !_alive ||
            !identical(_operation, cancellation)) {
          rethrow;
        }
        // The server deletes a chat nobody has written in for 15 minutes: ask in a new one instead.
        // The request ID belongs to the deleted chat, so the question gets another.
        _conversation = null;
        _attemptId = newClientRequestId();
        answer = await ask();
      }
      if (answer == null || !_alive || !identical(_operation, cancellation)) return;
      cancellation.check();
      terminal = answer.status == 'FAILED' || answer.status == 'CANCELLED';
      if (answer.status != 'SUCCEEDED' || (answer.content?.trim().isEmpty ?? true)) {
        throw const AppFailure(FailureCategory.unexpected, code: 'AI_ASSISTANT_NO_ANSWER');
      }
      _updateUser(emit, AssistantDelivery.sent);
      emit(
        state.copy(
          phase: AssistantPhase.idle,
          completed: state.completed + 1,
          uncertain: false,
          readingProgress: null,
          messages: List.unmodifiable([
            ...state.messages,
            AssistantMessage(
              AssistantRole.assistant,
              answer.content!,
              id: '$_turnId:answer',
              citations: answer.citations,
              disclaimer: answer.disclaimer,
              noEvidence: answer.noEvidence,
              duplicate: answer.duplicate,
              executionId: answer.executionId,
              readCoverage: answer.readCoverage,
            ),
          ]),
        ),
      );
      _attemptText = null;
      _attemptId = null;
      _turnId = null;
    } catch (error) {
      if (!_alive || !identical(_operation, cancellation)) return;
      final failure = _failure(error);
      terminal = terminal || assistantTerminalCodes.contains(failure.code);
      if (terminal) _attemptId = null;
      _updateUser(emit, AssistantDelivery.failed);
      emit(
        state.copy(
          phase: AssistantPhase.idle,
          failure: failure,
          uncertain: !terminal,
          readingProgress: null,
        ),
      );
    } finally {
      if (identical(_operation, cancellation)) {
        _operation = null;
        if (_alive) await _loadAccess(emit, withDocuments: false);
      }
    }
  }

  Future<void> _reset(
    AssistantResetRequested event,
    Emitter<AssistantState> emit, {
    bool preserveDraft = false,
  }) async {
    if (state.busy) return;
    final cancellation = RequestCancellation();
    _operation = cancellation;
    emit(state.copy(phase: AssistantPhase.resetting, failure: null));
    try {
      if (_conversation != null) {
        await repository.deactivate(company, tenant, _conversation!, cancellation: cancellation);
      }
      if (!_alive || !identical(_operation, cancellation)) return;
      cancellation.check();
      _conversation = null;
      _attemptText = null;
      _attemptId = null;
      _turnId = null;
      emit(
        state.copy(
          phase: AssistantPhase.idle,
          messages: [],
          resetCount: state.resetCount + (preserveDraft ? 0 : 1),
          uncertain: false,
          readingProgress: null,
        ),
      );
    } catch (error) {
      if (_alive && identical(_operation, cancellation)) {
        emit(state.copy(phase: AssistantPhase.idle, failure: _failure(error)));
      }
    } finally {
      if (identical(_operation, cancellation)) _operation = null;
    }
  }

  @override
  Future<void> close() {
    _disposed = true;
    _operation?.cancel();
    _access?.cancel();
    return super.close();
  }
}
