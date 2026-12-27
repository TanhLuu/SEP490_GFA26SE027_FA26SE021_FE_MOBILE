import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/realtime_hub.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_repository.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/networking/presentation/bloc/networking_blocs.dart';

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
  RealtimeSubscription? watchConversation(
    String conversationId,
    void Function() onMessage, {
    required void Function(bool live) onLive,
  }) => null;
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
  late ConversationBloc bloc;
  setUp(() {
    repository = FakeChat();
    bloc = ConversationBloc(repository, 'company-a', 'connection-a');
  });
  tearDown(() => bloc.close());
  test('MOB-CHAT-001 [N] reading chat acknowledges partner messages only and only once', () async {
    bloc.add(const ConversationLoadRequested());
    await pumpEventQueue();
    bloc.add(const ConversationRefreshMessagesRequested());
    await pumpEventQueue();
    expect(repository.acknowledgements, ['partner']);
    expect(bloc.state.messages.map((m) => m.messageId), ['own', 'partner']);
  });
  test('MOB-CHAT-002 [A] blank message is blocked without sending', () async {
    bloc.add(const ConversationLoadRequested());
    await pumpEventQueue();
    expect(await bloc.ask(ConversationSendRequested('   ')), isFalse);
    expect(repository.sent, isNull);
  });
  test('MOB-CHAT-003 [N] sending text trims draft and reloads visible messages', () async {
    bloc.add(const ConversationLoadRequested());
    await pumpEventQueue();
    expect(await bloc.ask(ConversationSendRequested('  Hẹn trao đổi  ')), isTrue);
    expect(repository.sent, 'Hẹn trao đổi');
    expect(bloc.state.sending, isFalse);
  });
  test(
    'MOB-CHAT-004 [A] uncertain clear retries same request then reloads own cleared history',
    () async {
      bloc.add(const ConversationLoadRequested());
      await pumpEventQueue();
      repository.clearFails = true;
      expect(await bloc.ask(ConversationClearHistoryRequested()), isFalse);
      expect(bloc.state.messages, hasLength(2));
      repository.clearFails = false;
      expect(await bloc.ask(ConversationClearHistoryRequested()), isTrue);
      expect(repository.clearRequests, hasLength(2));
      expect(repository.clearRequests[0], repository.clearRequests[1]);
      expect(bloc.state.messages, isEmpty);
    },
  );
}
