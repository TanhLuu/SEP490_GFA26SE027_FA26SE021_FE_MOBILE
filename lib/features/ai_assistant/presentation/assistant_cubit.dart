import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/error/app_failure.dart';
import '../data/assistant_repository.dart';
import '../../../core/network/json_readers.dart';

class AssistantMessage {
  const AssistantMessage(this.role, this.text, {this.citations = const [], this.disclaimer = ''});
  final String role, text, disclaimer;
  final List<Json> citations;
}

class AssistantState {
  const AssistantState({
    this.messages = const [],
    this.busy = false,
    this.failure,
    this.completed = 0,
    this.disclaimer = '',
    this.policyFailure,
    this.pendingQuestion,
    this.pendingText = '',
  });
  final List<AssistantMessage> messages;

  /// Question being answered and the provisional text received so far.
  final String? pendingQuestion;
  final String pendingText;
  final String disclaimer;
  final AppFailure? policyFailure;
  final bool busy;
  final AppFailure? failure;
  final int completed;
}

class AssistantCubit extends Cubit<AssistantState> {
  AssistantCubit(this.repository, this.company, this.tenant) : super(const AssistantState());
  final AssistantRepository repository;
  final String company, tenant;
  String? _conversation, _attemptText, _attemptId;
  Future<void> loadPolicy() async {
    try {
      final policy = await repository.policy(company, tenant);
      if (!isClosed) {
        emit(
          AssistantState(
            messages: state.messages,
            busy: state.busy,
            completed: state.completed,
            failure: state.failure,
            disclaimer: textOf(policy, 'disclaimer'),
          ),
        );
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          AssistantState(
            messages: state.messages,
            busy: state.busy,
            completed: state.completed,
            failure: state.failure,
            disclaimer: state.disclaimer,
            policyFailure: error is AppFailure
                ? error
                : const AppFailure(FailureCategory.unexpected),
          ),
        );
      }
    }
  }

  Future<void> send(String input) async {
    final message = input.trim();
    if (state.busy || message.isEmpty || message.length > 8000) return;
    if (_attemptText != message) {
      _attemptText = message;
      _attemptId = newClientRequestId();
    }
    emit(
      AssistantState(
        messages: state.messages,
        busy: true,
        completed: state.completed,
        disclaimer: state.disclaimer,
        policyFailure: state.policyFailure,
        pendingQuestion: message,
      ),
    );
    try {
      _conversation ??= await repository.create(company, tenant);
      if (isClosed) return;
      final answer = await repository.answer(
        company,
        tenant,
        _conversation!,
        message,
        _attemptId!,
        onDelta: (piece) {
          if (isClosed) return;
          emit(
            AssistantState(
              messages: state.messages,
              busy: true,
              completed: state.completed,
              disclaimer: state.disclaimer,
              policyFailure: state.policyFailure,
              pendingQuestion: message,
              pendingText: state.pendingText + piece,
            ),
          );
        },
      );
      if (isClosed) return;
      if (answer['status'] == 'FAILED' || answer['status'] == 'CANCELLED') {
        _attemptText = null;
        _attemptId = null;
      }
      if (answer['status'] != 'SUCCEEDED' ||
          answer['content'] is! String ||
          (answer['content'] as String).isEmpty) {
        throw const AppFailure(FailureCategory.conflict, code: 'AI_ASSISTANT_NO_ANSWER');
      }
      _attemptText = null;
      _attemptId = null;
      emit(
        AssistantState(
          messages: [
            ...state.messages,
            AssistantMessage('Bạn', message),
            AssistantMessage(
              'Trợ lý AI',
              answer['content'] as String,
              citations: jsonRows(answer['citations'] ?? const []),
              disclaimer: textOf(answer, 'disclaimer'),
            ),
          ],
          completed: state.completed + 1,
          disclaimer: state.disclaimer,
          policyFailure: state.policyFailure,
        ),
      );
    } catch (error) {
      if (error is AppFailure &&
          const {
            'MEMBERSHIP_BENEFIT_LIMIT_REACHED',
            'MEMBERSHIP_BENEFIT_NOT_INCLUDED',
            'MEMBERSHIP_NOT_ACTIVE',
            'ACTIVE_COMPANY_REQUIRED',
          }.contains(error.code)) {
        _attemptText = null;
        _attemptId = null;
      }
      if (!isClosed) {
        emit(
          AssistantState(
            messages: state.messages,
            completed: state.completed,
            disclaimer: state.disclaimer,
            policyFailure: state.policyFailure,
            failure: error is AppFailure ? error : const AppFailure(FailureCategory.unexpected),
          ),
        );
      }
    }
  }

  Future<void> reset() async {
    if (state.busy) return;
    emit(
      AssistantState(
        messages: state.messages,
        busy: true,
        completed: state.completed,
        disclaimer: state.disclaimer,
        policyFailure: state.policyFailure,
      ),
    );
    try {
      if (_conversation != null) await repository.deactivate(company, tenant, _conversation!);
      if (isClosed) return;
      _conversation = null;
      _attemptText = null;
      _attemptId = null;
      emit(
        AssistantState(
          completed: state.completed + 1,
          disclaimer: state.disclaimer,
          policyFailure: state.policyFailure,
        ),
      );
    } catch (error) {
      if (!isClosed) {
        emit(
          AssistantState(
            messages: state.messages,
            completed: state.completed,
            disclaimer: state.disclaimer,
            policyFailure: state.policyFailure,
            failure: error is AppFailure ? error : const AppFailure(FailureCategory.unexpected),
          ),
        );
      }
    }
  }
}
