import '../../../../core/bloc/bloc_reply.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../domain/assistant_repository.dart';
import '../../domain/assistant_models.dart';
export '../../domain/assistant_models.dart';
import '../../../../core/network/request_id.dart';

export '../../../../core/bloc/bloc_reply.dart';

part 'assistant_event.dart';

class AssistantState {
  const AssistantState({
    this.messages = const [],
    this.busy = false,
    this.failure,
    this.completed = 0,
    this.disclaimer = '',
    this.policyFailure,
    this.pendingQuestion,
    this.allowance,
  });
  final List<AssistantMessage> messages;
  final String? pendingQuestion;
  final String disclaimer;
  final AppFailure? policyFailure, failure;
  final bool busy;
  final int completed;
  final AssistantAllowance? allowance;
  AssistantState copy({
    List<AssistantMessage>? messages,
    bool? busy,
    AppFailure? failure,
    int? completed,
    String? disclaimer,
    AppFailure? policyFailure,
    String? pendingQuestion,
    AssistantAllowance? allowance,
  }) => AssistantState(
    messages: messages ?? this.messages,
    busy: busy ?? this.busy,
    failure: failure,
    completed: completed ?? this.completed,
    disclaimer: disclaimer ?? this.disclaimer,
    policyFailure: policyFailure,
    pendingQuestion: pendingQuestion,
    allowance: allowance ?? this.allowance,
  );
}

class AssistantBloc extends Bloc<AssistantEvent, AssistantState> {
  AssistantBloc(this.repository, this.company, this.tenant) : super(const AssistantState()) {
    on<AssistantLoadPolicyRequested>(
      (event, emit) => event.settle(() => _onLoadPolicy(event, emit)),
    );
    on<AssistantSendRequested>(_onSend);
    on<AssistantResetRequested>(_onReset);
  }
  final AssistantRepository repository;
  final String company, tenant;
  String? _conversation, _attemptText, _attemptId;

  Future<void> _onLoadPolicy(
    AssistantLoadPolicyRequested event,
    Emitter<AssistantState> emit,
  ) async {
    try {
      final policy = await repository.policy(company, tenant);
      final allowance = await repository.allowance(company, tenant);
      if (!isClosed) {
        emit(
          state.copy(
            disclaimer: policy.disclaimer,
            allowance: allowance,
            failure: state.failure,
            pendingQuestion: state.pendingQuestion,
          ),
        );
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          state.copy(
            failure: state.failure,
            pendingQuestion: state.pendingQuestion,
            policyFailure: error is AppFailure
                ? error
                : const AppFailure(FailureCategory.unexpected),
          ),
        );
      }
    }
  }

  Future<void> _reloadAllowance(Emitter<AssistantState> emit) async {
    try {
      final allowance = await repository.allowance(company, tenant);
      if (!isClosed) {
        emit(
          state.copy(
            allowance: allowance,
            failure: state.failure,
            policyFailure: state.policyFailure,
          ),
        );
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          state.copy(
            failure: state.failure,
            policyFailure: error is AppFailure
                ? error
                : const AppFailure(FailureCategory.unexpected),
          ),
        );
      }
    }
  }

  Future<void> _onSend(AssistantSendRequested event, Emitter<AssistantState> emit) async {
    final AssistantSendRequested(:input) = event;
    final message = input.trim(), allowance = state.allowance;
    if (state.busy || message.isEmpty || allowance == null || state.policyFailure != null) return;
    if (message.length > allowance.maximumChars) {
      emit(
        state.copy(
          failure: const AppFailure(FailureCategory.validation, code: 'AI_QUESTION_TOO_LONG'),
        ),
      );
      return;
    }
    if (!allowance.included || allowance.remaining == 0) {
      emit(
        state.copy(
          failure: const AppFailure(
            FailureCategory.validation,
            code: 'MEMBERSHIP_BENEFIT_LIMIT_REACHED',
          ),
        ),
      );
      return;
    }
    if (_attemptText != message) {
      _attemptText = message;
      _attemptId = newClientRequestId();
    }
    emit(state.copy(busy: true, pendingQuestion: message));
    try {
      _conversation ??= await repository.create(company, tenant);
      if (isClosed) return;
      final answer = await repository.answer(
        company,
        tenant,
        _conversation!,
        message,
        _attemptId!,
        onDelta: (_) {},
      );
      if (isClosed) return;
      if (answer.status == 'FAILED' || answer.status == 'CANCELLED') {
        _attemptText = null;
        _attemptId = null;
      }
      if (answer.status != 'SUCCEEDED' || answer.content == null || answer.content!.isEmpty) {
        throw const AppFailure(FailureCategory.conflict, code: 'AI_ASSISTANT_NO_ANSWER');
      }
      _attemptText = null;
      _attemptId = null;
      emit(
        state.copy(
          busy: false,
          completed: state.completed + 1,
          messages: [
            ...state.messages,
            AssistantMessage('Bạn', message),
            AssistantMessage(
              'Trợ lý AI',
              answer.content!,
              disclaimer: answer.disclaimer,
              citations: answer.citations,
            ),
          ],
        ),
      );
    } catch (error) {
      if (error is AppFailure &&
          const {
            'MEMBERSHIP_BENEFIT_LIMIT_REACHED',
            'MEMBERSHIP_BENEFIT_NOT_INCLUDED',
            'MEMBERSHIP_NOT_ACTIVE',
            'ACTIVE_COMPANY_REQUIRED',
            'AI_ASSISTANT_INVALID_RESPONSE',
            'AI_OUTPUT_TRUNCATED',
            'AI_QUESTION_TOO_LONG',
            'AI_RATE_LIMITED',
            'AI_BUSY',
          }.contains(error.code)) {
        _attemptText = null;
        _attemptId = null;
      }
      if (!isClosed) {
        emit(
          state.copy(
            busy: false,
            failure: error is AppFailure ? error : const AppFailure(FailureCategory.unexpected),
          ),
        );
      }
    } finally {
      if (!isClosed) await _reloadAllowance(emit);
    }
  }

  Future<void> _onReset(AssistantResetRequested event, Emitter<AssistantState> emit) async {
    if (state.busy) return;
    emit(state.copy(busy: true));
    try {
      if (_conversation != null) await repository.deactivate(company, tenant, _conversation!);
      if (isClosed) return;
      _conversation = null;
      _attemptText = null;
      _attemptId = null;
      emit(state.copy(busy: false, messages: [], completed: state.completed + 1));
    } catch (error) {
      if (!isClosed) {
        emit(
          state.copy(
            busy: false,
            failure: error is AppFailure ? error : const AppFailure(FailureCategory.unexpected),
          ),
        );
      }
    }
  }
}
