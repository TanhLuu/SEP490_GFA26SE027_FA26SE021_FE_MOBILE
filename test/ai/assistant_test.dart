import 'package:bizconnect_mobile/core/network/request_cancellation.dart';
import 'package:bizconnect_mobile/features/ai_assistant/data/assistant_mapping.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/ai_assistant/data/assistant_repository.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/bloc/assistant_bloc.dart';

class FakeAssistant implements AssistantRepository {
  AssistantAllowance quota = const AssistantAllowance(100, 10, 10, true);
  final requests = <String>[];
  bool fail = false;
  int deactivated = 0;
  List<AssistantDocument> availableDocuments = const [
    AssistantDocument('a', 'Quy chế A', 1),
    AssistantDocument('b', 'Quy chế B', 1),
  ];
  @override
  Future<List<AssistantDocument>> documents(
    String company,
    String tenant, {
    RequestCancellation? cancellation,
  }) async => availableDocuments;
  @override
  Future<AssistantPolicy> policy(
    String company,
    String tenant, {
    RequestCancellation? cancellation,
  }) async => assistantPolicyFromJson({'disclaimer': 'Chỉ để tham khảo'});
  @override
  Future<AssistantAllowance> allowance(
    String company,
    String tenant, {
    RequestCancellation? cancellation,
  }) async => quota;
  @override
  Future<String> create(String company, String tenant, {RequestCancellation? cancellation}) async =>
      'conversation-a';
  @override
  Future<AssistantAnswer> answer(
    String company,
    String tenant,
    String conversation,
    String message,
    String id, {
    List<String>? documentIds,
    void Function(String text)? onDelta,
    void Function(AssistantReadingProgress progress)? onProgress,
    RequestCancellation? cancellation,
  }) async {
    requests.add(id);
    if (fail) throw const AppFailure(FailureCategory.network);
    return assistantAnswerFromJson({
      'status': 'SUCCEEDED',
      'content': 'Thông tin hội viên',
      'disclaimer': 'Chỉ để tham khảo',
      'citations': [
        {'title': 'Quyền lợi', 'excerpt': 'Hạn mức theo gói'},
      ],
    });
  }

  @override
  Future<void> deactivate(
    String company,
    String tenant,
    String conversation, {
    RequestCancellation? cancellation,
  }) async {
    deactivated++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakeAssistant repository;
  late AssistantBloc bloc;
  setUp(() {
    repository = FakeAssistant();
    bloc = AssistantBloc(repository, 'company-a', 'tenant-a');
  });
  tearDown(() => bloc.close());
  test('MOB-AI-001 [N] successful response retains disclaimer and source citations', () async {
    bloc.add(AssistantLoadPolicyRequested());
    await pumpEventQueue();
    bloc.add(const AssistantSendRequested('Quyền lợi hội viên là gì?'));
    await pumpEventQueue();
    expect(bloc.state.messages, hasLength(2));
    expect(bloc.state.messages.last.citations.single.title, 'Quyền lợi');
    expect(bloc.state.messages.last.disclaimer, 'Chỉ để tham khảo');
  });
  test('MOB-AI-002 [A] exhausted quota blocks an AI request locally', () async {
    repository.quota = const AssistantAllowance(100, 10, 0, true);
    bloc.add(AssistantLoadPolicyRequested());
    await pumpEventQueue();
    bloc.add(const AssistantSendRequested('Hỏi quyền lợi'));
    await pumpEventQueue();
    expect(repository.requests, isEmpty);
    expect(bloc.state.failure!.code, 'MEMBERSHIP_BENEFIT_LIMIT_REACHED');
  });
  test('MOB-AI-003 [B] question beyond configured character limit is blocked', () async {
    bloc.add(AssistantLoadPolicyRequested());
    await pumpEventQueue();
    bloc.add(AssistantSendRequested('a' * 101));
    await pumpEventQueue();
    expect(repository.requests, isEmpty);
    expect(bloc.state.failure!.code, 'AI_QUESTION_TOO_LONG');
  });
  test('MOB-AI-004 [A] uncertain network retry reuses client request ID', () async {
    bloc.add(AssistantLoadPolicyRequested());
    await pumpEventQueue();
    repository.fail = true;
    bloc.add(const AssistantSendRequested('Hỏi quyền lợi'));
    await pumpEventQueue();
    repository.fail = false;
    bloc.add(const AssistantSendRequested('Hỏi quyền lợi'));
    await pumpEventQueue();
    expect(repository.requests, hasLength(2));
    expect(repository.requests[0], repository.requests[1]);
    expect(bloc.state.failure, isNull);
  });
  test(
    'MOB-AI-005 [N] resetting conversation deactivates it before clearing visible messages',
    () async {
      bloc.add(AssistantLoadPolicyRequested());
      await pumpEventQueue();
      bloc.add(const AssistantSendRequested('Hỏi quyền lợi'));
      await pumpEventQueue();
      bloc.add(const AssistantResetRequested());
      await pumpEventQueue();
      expect(repository.deactivated, 1);
      expect(bloc.state.messages, isEmpty);
    },
  );
}
