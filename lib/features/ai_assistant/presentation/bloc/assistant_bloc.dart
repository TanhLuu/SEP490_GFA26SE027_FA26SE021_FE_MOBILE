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

class AssistantBloc extends Bloc<AssistantEvent, AssistantState> {
  AssistantBloc(this.repository, this.company, this.tenant) : super(const AssistantState()) {
    on<AssistantLoadPolicyRequested>((event, emit) => event.settle(() => _loadAccess(emit)));
    on<AssistantSendRequested>((event, emit) => _send(event.input, emit));
    on<AssistantRetryRequested>((event, emit) async {
      final text = state.retryText;
      if (text != null && assistantCanRetry(state.failure)) await _send(text, emit);
    });
    on<AssistantResetRequested>(_reset);
    on<AssistantInterrupted>((event, emit) {
      _operation?.cancel();
    });
  }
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

  Future<void> _loadAccess(Emitter<AssistantState> emit, {bool withPolicy = true}) async {
    if (!_alive) return;
    _access?.cancel();
    final cancellation = RequestCancellation();
    _access = cancellation;
    final revision = ++_accessRevision;
    emit(state.copy(checkingAccess: true));
    final policyJob = _capture(
      withPolicy
          ? repository.policy(company, tenant, cancellation: cancellation)
          : Future.value(AssistantPolicy(disclaimer: state.disclaimer)),
    );
    final allowanceJob = _capture(
      repository.allowance(company, tenant, cancellation: cancellation),
    );
    final (policy, policyFailure) = await policyJob;
    final (allowance, allowanceFailure) = await allowanceJob;
    if (!_alive || cancellation.isCancelled || revision != _accessRevision) return;
    final accessRestored =
        allowanceFailure == null &&
        allowance != null &&
        allowance.included &&
        allowance.remaining > 0;
    emit(
      state.copy(
        checkingAccess: false,
        allowance: allowance,
        disclaimer: withPolicy ? policy?.disclaimer : null,
        policyFailure: withPolicy ? policyFailure : state.policyFailure,
        allowanceFailure: allowanceFailure,
        failure: accessRestored && assistantAccessCodes.contains(state.failure?.code)
            ? null
            : state.failure,
      ),
    );
  }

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

  Future<void> _send(String input, Emitter<AssistantState> emit) async {
    final text = input.trim(), allowance = state.allowance;
    if (state.busy ||
        state.checkingAccess ||
        text.isEmpty ||
        allowance == null ||
        state.policyFailure != null ||
        state.allowanceFailure != null) {
      return;
    }
    if (text.length > allowance.maximumChars) {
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
        uncertain: false,
      ),
    );
    _updateUser(emit, AssistantDelivery.sending, insert: true);
    var terminal = false;
    try {
      _conversation ??= await repository.create(company, tenant, cancellation: cancellation);
      if (!_alive) return;
      cancellation.check();
      emit(state.copy(phase: AssistantPhase.answering));
      final answer = await repository.answer(
        company,
        tenant,
        _conversation!,
        text,
        _attemptId!,
        onDelta: (_) {},
        cancellation: cancellation,
      );
      if (!_alive) return;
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
          disclaimer: answer.disclaimer,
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
            ),
          ]),
        ),
      );
      _attemptText = null;
      _attemptId = null;
      _turnId = null;
    } catch (error) {
      if (!_alive) return;
      final failure = _failure(error);
      terminal = terminal || assistantTerminalCodes.contains(failure.code);
      if (terminal) _attemptId = null;
      _updateUser(emit, AssistantDelivery.failed);
      emit(state.copy(phase: AssistantPhase.idle, failure: failure, uncertain: !terminal));
    } finally {
      if (identical(_operation, cancellation)) _operation = null;
      if (_alive) await _loadAccess(emit, withPolicy: false);
    }
  }

  Future<void> _reset(AssistantResetRequested event, Emitter<AssistantState> emit) async {
    if (state.busy) return;
    final cancellation = RequestCancellation();
    _operation = cancellation;
    emit(state.copy(phase: AssistantPhase.resetting, failure: null));
    try {
      if (_conversation != null) {
        await repository.deactivate(company, tenant, _conversation!, cancellation: cancellation);
      }
      if (!_alive) return;
      cancellation.check();
      _conversation = null;
      _attemptText = null;
      _attemptId = null;
      _turnId = null;
      emit(
        state.copy(
          phase: AssistantPhase.idle,
          messages: [],
          resetCount: state.resetCount + 1,
          uncertain: false,
        ),
      );
    } catch (error) {
      if (_alive) emit(state.copy(phase: AssistantPhase.idle, failure: _failure(error)));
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
