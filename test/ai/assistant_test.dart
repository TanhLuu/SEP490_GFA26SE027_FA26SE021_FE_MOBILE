import 'package:bizconnect_mobile/features/ai_assistant/data/assistant_mapping.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/ai_assistant/data/assistant_repository.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/bloc/assistant_cubit.dart';

class FakeAssistant implements AssistantRepository {
  AssistantAllowance quota = const AssistantAllowance(100, 10, 10, true);
  final requests = <String>[];
  bool fail = false;
  int deactivated = 0;
  @override
  Future<AssistantPolicy> policy(String company, String tenant) async =>
      assistantPolicyFromJson({'disclaimer': 'Chỉ để tham khảo'});
  @override
  Future<AssistantAllowance> allowance(String company, String tenant) async => quota;
  @override
  Future<String> create(String company, String tenant) async => 'conversation-a';
  @override
  Future<AssistantAnswer> answer(
    String company,
    String tenant,
    String conversation,
    String message,
    String id, {
    void Function(String text)? onDelta,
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
  Future<void> deactivate(String company, String tenant, String conversation) async {
    deactivated++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakeAssistant repository;
  late AssistantCubit cubit;
  setUp(() {
    repository = FakeAssistant();
    cubit = AssistantCubit(repository, 'company-a', 'tenant-a');
  });
  tearDown(() => cubit.close());
  test('MOB-AI-001 [N] successful response retains disclaimer and source citations', () async {
    await cubit.loadPolicy();
    await cubit.send('Quyền lợi hội viên là gì?');
    expect(cubit.state.messages, hasLength(2));
    expect(cubit.state.messages.last.citations.single.title, 'Quyền lợi');
    expect(cubit.state.messages.last.disclaimer, 'Chỉ để tham khảo');
  });
  test('MOB-AI-002 [A] exhausted quota blocks an AI request locally', () async {
    repository.quota = const AssistantAllowance(100, 10, 0, true);
    await cubit.loadPolicy();
    await cubit.send('Hỏi quyền lợi');
    expect(repository.requests, isEmpty);
    expect(cubit.state.failure!.code, 'MEMBERSHIP_BENEFIT_LIMIT_REACHED');
  });
  test('MOB-AI-003 [B] question beyond configured character limit is blocked', () async {
    await cubit.loadPolicy();
    await cubit.send('a' * 101);
    expect(repository.requests, isEmpty);
    expect(cubit.state.failure!.code, 'AI_QUESTION_TOO_LONG');
  });
  test('MOB-AI-004 [A] uncertain network retry reuses client request ID', () async {
    await cubit.loadPolicy();
    repository.fail = true;
    await cubit.send('Hỏi quyền lợi');
    repository.fail = false;
    await cubit.send('Hỏi quyền lợi');
    expect(repository.requests, hasLength(2));
    expect(repository.requests[0], repository.requests[1]);
    expect(cubit.state.failure, isNull);
  });
  test(
    'MOB-AI-005 [N] resetting conversation deactivates it before clearing visible messages',
    () async {
      await cubit.loadPolicy();
      await cubit.send('Hỏi quyền lợi');
      await cubit.reset();
      expect(repository.deactivated, 1);
      expect(cubit.state.messages, isEmpty);
    },
  );
}
