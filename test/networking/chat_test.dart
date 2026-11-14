import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/realtime_hub.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_repository.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/networking/presentation/bloc/networking_cubits.dart';

class FakeChat implements NetworkingRepository {
  final acknowledgements = <String>[];
  final clearRequests = <String>[];
  String? sent;
  bool clearFails = false;
  List<ChatMessage> rows = [
    ChatMessage(
      messageId: 'own',
      senderAccountId: 'account-a',
      senderCompanyId: 'company-a',
      content: 'Xin chào',
      sentAt: DateTime.utc(2026, 10, 29),
    ),
    ChatMessage(
      messageId: 'partner',
      senderAccountId: 'account-b',
      senderCompanyId: 'company-b',
      content: 'Chào bạn',
      sentAt: DateTime.utc(2026, 10, 29, 1),
    ),
  ];
  @override
  Future<Conversation?> conversation(String companyId, String connectionId) async =>
      const Conversation('conversation-a', 'ACTIVE');
  @override
  Future<CommunityPage<ChatMessage>> messages(
    String companyId,
    String conversationId, {
    int page = 1,
    int size = 30,
  }) async => CommunityPage(rows, rows.length, 1, 30);
  @override
  Future<void> markRead(String companyId, String conversationId, String messageId) async {
    acknowledgements.add(messageId);
  }

  @override
  Future<RealtimeSubscription?> watchConversation(
    String conversationId,
    void Function() onMessage,
  ) async => null;
  @override
  Future<void> sendMessage(String companyId, String conversationId, String content) async {
    sent = content;
  }

  @override
  Future<void> clearConversationHistory(
    String companyId,
    String conversationId,
    String requestId,
  ) async {
    clearRequests.add(requestId);
    if (clearFails) throw const AppFailure(FailureCategory.network);
    rows = [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakeChat repository;
  late ConversationCubit cubit;
  setUp(() {
    repository = FakeChat();
    cubit = ConversationCubit(repository, 'company-a', 'connection-a');
  });
  tearDown(() => cubit.close());
  test('MOB-CHAT-001 [N] reading chat acknowledges partner messages only and only once', () async {
    await cubit.load();
    await cubit.refreshMessages();
    expect(repository.acknowledgements, ['partner']);
    expect(cubit.state.messages.map((m) => m.messageId), ['own', 'partner']);
  });
  test('MOB-CHAT-002 [A] blank message is blocked without sending', () async {
    await cubit.load();
    expect(await cubit.send('   '), isFalse);
    expect(repository.sent, isNull);
  });
  test('MOB-CHAT-003 [N] sending text trims draft and reloads visible messages', () async {
    await cubit.load();
    expect(await cubit.send('  Hẹn trao đổi  '), isTrue);
    expect(repository.sent, 'Hẹn trao đổi');
    expect(cubit.state.sending, isFalse);
  });
  test(
    'MOB-CHAT-004 [A] uncertain clear retries same request then reloads own cleared history',
    () async {
      await cubit.load();
      repository.clearFails = true;
      expect(await cubit.clearHistory(), isFalse);
      expect(cubit.state.messages, hasLength(2));
      repository.clearFails = false;
      expect(await cubit.clearHistory(), isTrue);
      expect(repository.clearRequests, hasLength(2));
      expect(repository.clearRequests[0], repository.clearRequests[1]);
      expect(cubit.state.messages, isEmpty);
    },
  );
}
