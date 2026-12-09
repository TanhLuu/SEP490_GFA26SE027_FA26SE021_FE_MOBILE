import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/request_cancellation.dart';
import 'package:bizconnect_mobile/features/ai_assistant/data/assistant_mapping.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/bloc/assistant_bloc.dart';
import 'assistant_test.dart' show FakeAssistant;

class ControlledAssistant extends FakeAssistant {
  Completer<AssistantAnswer>? pending;
  RequestCancellation? cancellation;
  AppFailure? answerFailure;
  bool failReset = false;
  bool obeyCancellation = true;
  final conversations = <String>[];
  @override
  Future<AssistantAnswer> answer(
    String company,
    String tenant,
    String conversation,
    String message,
    String id, {
    List<String>? documentIds,
    void Function(String)? onDelta,
    void Function(AssistantReadingProgress)? onProgress,
    RequestCancellation? cancellation,
  }) async {
    requests.add(id);
    conversations.add(conversation);
    this.cancellation = cancellation;
    onDelta?.call('Unapproved provider output');
    if (answerFailure != null) throw answerFailure!;
    if (pending == null) {
      return const AssistantAnswer(status: 'SUCCEEDED', content: 'Nội dung đã kiểm tra.');
    }
    final detach = obeyCancellation
        ? cancellation?.listen(() {
            if (!pending!.isCompleted) pending!.completeError(const RequestCancelled());
          })
        : null;
    try {
      return await pending!.future;
    } finally {
      detach?.call();
    }
  }

  @override
  Future<void> deactivate(
    String company,
    String tenant,
    String conversation, {
    RequestCancellation? cancellation,
  }) async {
    if (failReset) throw const AppFailure(FailureCategory.network);
    deactivated++;
  }
}

void main() {
  Future<AssistantBloc> loaded(ControlledAssistant repository) async {
    final bloc = AssistantBloc(repository, 'company', 'tenant');
    addTearDown(bloc.close);
    bloc.add(AssistantLoadPolicyRequested());
    await pumpEventQueue();
    return bloc;
  }

  test('MOB-AI-006 maps null metadata and preserves noEvidence/duplicate', () {
    final answer = assistantAnswerFromJson({
      'status': 'SUCCEEDED',
      'content': 'Chưa tìm thấy.',
      'noEvidence': true,
      'duplicate': true,
      'executionId': null,
      'retrievedChunkCount': 0,
      'disclaimer': null,
      'citations': null,
    });
    expect(answer.noEvidence, isTrue);
    expect(answer.duplicate, isTrue);
    expect(answer.disclaimer, isNull);
    expect(answer.executionId, isNull);
    expect(answer.retrievedChunkCount, 0);
    expect(answer.citations, isEmpty);
  });
  test('MOB-AI-007 groups source chunks without merging versions or unrelated unknown IDs', () {
    AssistantCitation source(String version, String excerpt, {String document = 'doc'}) =>
        AssistantCitation(
          title: 'Báo cáo',
          sourceType: 'ASSOCIATION_DOCUMENT',
          externalSourceId: 'tenant',
          externalDocumentId: document,
          sourceVersion: version,
          excerpt: excerpt,
        );
    final groups = AssistantSourceGroup.from([
      source('1', 'Một đoạn'),
      source('1', 'Một đoạn'),
      source('2', 'Phiên bản mới'),
      source('1', 'Không có ID', document: ''),
      source('1', 'Nguồn khác', document: ''),
    ]);
    expect(groups, hasLength(4));
    expect(groups.first.excerpts, ['Một đoạn']);
    expect(groups[1].version, '2');
  });
  test(
    'MOB-AI-008 uncertain retry works even when the reservation used the last question',
    () async {
      final repository = ControlledAssistant()
        ..answerFailure = const AppFailure(FailureCategory.network);
      final bloc = await loaded(repository);
      repository.quota = const AssistantAllowance(100, 1, 0, true);
      bloc.add(const AssistantSendRequested('Câu hỏi'));
      await pumpEventQueue();
      expect(bloc.state.uncertain, isTrue);
      expect(bloc.state.messages, hasLength(1));
      expect(bloc.state.canSend('Câu hỏi'), isTrue);
      repository.answerFailure = null;
      bloc.add(const AssistantRetryRequested());
      await pumpEventQueue();
      expect(repository.requests[0], repository.requests[1]);
      expect(bloc.state.messages, hasLength(2));
      expect(bloc.state.messages.first.delivery, AssistantDelivery.sent);
    },
  );
  for (final code in ['AI_ASSISTANT_INVALID_RESPONSE', 'AI_PROVIDER_TIMEOUT']) {
    test('MOB-AI-009 terminal $code gets a new request key but the same visible turn', () async {
      final repository = ControlledAssistant()
        ..answerFailure = AppFailure(FailureCategory.unexpected, code: code);
      final bloc = await loaded(repository);
      bloc.add(const AssistantSendRequested('Câu hỏi'));
      await pumpEventQueue();
      final visible = bloc.state.messages.single.id;
      expect(bloc.state.busy, isFalse);
      expect(bloc.state.uncertain, isFalse);
      expect(bloc.state.readingProgress, isNull);
      repository.answerFailure = null;
      bloc.add(const AssistantRetryRequested());
      await pumpEventQueue();
      expect(repository.requests[0], isNot(repository.requests[1]));
      expect(bloc.state.messages.first.id, visible);
      expect(bloc.state.messages, hasLength(2));
    });
  }
  test(
    'MOB-AI-010 access refresh preserves pending user message and never publishes a delta',
    () async {
      final repository = ControlledAssistant()..pending = Completer<AssistantAnswer>();
      final bloc = await loaded(repository);
      bloc.add(const AssistantSendRequested('Câu hỏi'));
      await pumpEventQueue();
      bloc.add(AssistantLoadPolicyRequested());
      await pumpEventQueue();
      expect(bloc.state.pendingQuestion, 'Câu hỏi');
      expect(bloc.state.messages, hasLength(1));
      expect(bloc.state.messages.single.role, AssistantRole.user);
      repository.pending!.complete(
        const AssistantAnswer(status: 'SUCCEEDED', content: 'Đã xác thực.', noEvidence: true),
      );
      await pumpEventQueue();
      expect(bloc.state.messages.last.noEvidence, isTrue);
      expect(repository.conversations, ['conversation-a']);
    },
  );
  test(
    'MOB-AI-011 closing scope cancels its request and ignores a non-cooperative late response',
    () async {
      final repository = ControlledAssistant()
        ..pending = Completer<AssistantAnswer>()
        ..obeyCancellation = false;
      final bloc = AssistantBloc(repository, 'company', 'old-tenant');
      bloc.add(AssistantLoadPolicyRequested());
      await pumpEventQueue();
      bloc.add(const AssistantSendRequested('Câu hỏi'));
      await pumpEventQueue();
      final closing = bloc.close();
      expect(repository.cancellation!.isCancelled, isTrue);
      repository.pending!.complete(
        const AssistantAnswer(status: 'SUCCEEDED', content: 'Late response'),
      );
      await closing;
      expect(bloc.state.messages, hasLength(1));
    },
  );
  test('MOB-AI-012 background network loss requires an explicit retry with the same ID', () async {
    final repository = ControlledAssistant()..pending = Completer<AssistantAnswer>();
    final bloc = await loaded(repository);
    bloc.add(const AssistantSendRequested('Câu hỏi'));
    await pumpEventQueue();
    bloc.add(const AssistantBackgrounded());
    await pumpEventQueue();
    expect(repository.cancellation!.isCancelled, isFalse);
    repository.pending!.completeError(const AppFailure(FailureCategory.network));
    await pumpEventQueue();
    expect(bloc.state.uncertain, isTrue);
    bloc.add(AssistantResumed());
    await pumpEventQueue();
    expect(repository.requests, hasLength(1));
    expect(bloc.state.retryText, 'Câu hỏi');
    repository.pending = null;
    bloc.add(const AssistantRetryRequested());
    await pumpEventQueue();
    expect(repository.requests, hasLength(2));
    expect(repository.requests[0], repository.requests[1]);
  });
  test('MOB-AI-013 reset failure keeps messages and conversation for the next question', () async {
    final repository = ControlledAssistant();
    final bloc = await loaded(repository);
    bloc.add(const AssistantSendRequested('Câu hỏi'));
    await pumpEventQueue();
    repository.failReset = true;
    bloc.add(const AssistantResetRequested());
    await pumpEventQueue();
    expect(bloc.state.messages, hasLength(2));
    expect(bloc.state.resetCount, 0);
    bloc.add(const AssistantSendRequested('Câu tiếp'));
    await pumpEventQueue();
    expect(repository.conversations, ['conversation-a', 'conversation-a']);
  });
}
