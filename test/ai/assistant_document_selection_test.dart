import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/bloc/bloc_reply.dart';
import 'package:bizconnect_mobile/core/network/request_cancellation.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/bloc/assistant_bloc.dart';
import 'assistant_test.dart' show FakeAssistant;

class SelectionRepository extends FakeAssistant {
  int created = 0;
  bool failDeactivate = false;
  bool failCatalog = false;
  @override
  Future<List<AssistantDocument>> documents(
    String company,
    String tenant, {
    RequestCancellation? cancellation,
  }) async {
    if (failCatalog) throw StateError('Unavailable');
    return super.documents(company, tenant, cancellation: cancellation);
  }

  final scopes = <List<String>?>[];
  @override
  Future<String> create(String company, String tenant, {RequestCancellation? cancellation}) async =>
      'conversation-${++created}';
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
  }) {
    scopes.add(documentIds);
    return super.answer(
      company,
      tenant,
      conversation,
      message,
      id,
      documentIds: documentIds,
      cancellation: cancellation,
    );
  }

  @override
  Future<void> deactivate(
    String company,
    String tenant,
    String conversation, {
    RequestCancellation? cancellation,
  }) async {
    if (failDeactivate) throw StateError('Unavailable');
    return super.deactivate(company, tenant, conversation, cancellation: cancellation);
  }
}

void main() {
  late SelectionRepository repository;
  late AssistantBloc bloc;
  setUp(() {
    repository = SelectionRepository();
    bloc = AssistantBloc(repository, 'company', 'tenant');
  });
  tearDown(() => bloc.close());
  Future<void> load() async {
    bloc.add(AssistantLoadPolicyRequested());
    await pumpEventQueue();
  }

  Future<void> send() async {
    bloc.add(const AssistantSendRequested('Question'));
    await pumpEventQueue();
  }

  test('catalog failure blocks sending until refresh succeeds', () async {
    repository.failCatalog = true;
    await load();
    expect(bloc.state.documentsFailure, isNotNull);
    expect(bloc.state.canSend('Question'), isFalse);
    await send();
    expect(repository.requests, isEmpty);
    repository.failCatalog = false;
    await load();
    expect(bloc.state.canSend('Question'), isTrue);
  });

  test('changing selection resets the conversation and forwards only selected IDs', () async {
    await load();
    await send();
    expect(repository.scopes.single, isNull);
    expect(await bloc.ask(AssistantDocumentsSelected(['a'])), isTrue);
    expect(bloc.state.messages, isEmpty);
    expect(bloc.state.resetCount, 0);
    expect(repository.deactivated, 1);
    expect(bloc.state.selectedDocumentIds, ['a']);
    await send();
    expect(repository.created, 2);
    expect(repository.scopes.last, ['a']);
    expect(await bloc.ask(AssistantDocumentsSelected(null)), isTrue);
    expect(bloc.state.selectedDocumentIds, isNull);
  });

  test('empty and unavailable selections do not silently become all', () async {
    await load();
    expect(await bloc.ask(AssistantDocumentsSelected([])), isFalse);
    expect(await bloc.ask(AssistantDocumentsSelected(['unknown'])), isFalse);
    expect(bloc.state.selectedDocumentIds, isNull);
    expect(repository.deactivated, 0);
  });

  test('removed document blocks sending until the user chooses again', () async {
    await load();
    expect(await bloc.ask(AssistantDocumentsSelected(['a'])), isTrue);
    repository.availableDocuments = const [AssistantDocument('b', 'Guide B', 1)];
    await load();
    expect(bloc.state.selectedDocumentIds, ['a']);
    expect(bloc.state.canSend('Question'), isFalse);
    await send();
    expect(repository.requests, isEmpty);
    expect(await bloc.ask(AssistantDocumentsSelected(null)), isTrue);
    expect(bloc.state.canSend('Question'), isTrue);
  });

  test('an uncertain answer keeps its selection and request identity on retry', () async {
    await load();
    await bloc.ask(AssistantDocumentsSelected(['a']));
    repository.fail = true;
    await send();
    expect(bloc.state.uncertain, isTrue);
    expect(await bloc.ask(AssistantDocumentsSelected(null)), isFalse);
    repository.fail = false;
    bloc.add(const AssistantRetryRequested());
    await pumpEventQueue();
    expect(repository.requests[0], repository.requests[1]);
    expect(repository.scopes, [
      ['a'],
      ['a'],
    ]);
  });

  test('failed deactivation keeps old messages and selection', () async {
    await load();
    await send();
    repository.failDeactivate = true;
    expect(await bloc.ask(AssistantDocumentsSelected(['a'])), isFalse);
    expect(bloc.state.selectedDocumentIds, isNull);
    expect(bloc.state.messages, hasLength(2));
  });
}
