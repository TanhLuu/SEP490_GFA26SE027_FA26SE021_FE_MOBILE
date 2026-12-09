import 'dart:async';

import 'package:bizconnect_mobile/core/bloc/bloc_reply.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/request_cancellation.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/bloc/assistant_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'assistant_regression_test.dart' show ControlledAssistant;

class _LifecycleRepository extends ControlledAssistant {
  int created = 0;
  bool offline = false;
  Completer<String>? creating;

  @override
  Future<String> create(String company, String tenant, {RequestCancellation? cancellation}) async =>
      creating == null ? 'conversation-${++created}' : await creating!.future;

  @override
  Future<AssistantAllowance> allowance(
    String company,
    String tenant, {
    RequestCancellation? cancellation,
  }) async {
    if (offline) throw const AppFailure(FailureCategory.network);
    return quota;
  }
}

void main() {
  late DateTime now;
  late _LifecycleRepository repository;
  late AssistantBloc bloc;
  setUp(() async {
    now = DateTime.utc(2026, 12, 9);
    repository = _LifecycleRepository();
    bloc = AssistantBloc(repository, 'company', 'tenant', now: () => now);
    await bloc.ask(AssistantLoadPolicyRequested());
  });
  tearDown(() => bloc.close());

  Future<void> send() async {
    bloc.add(const AssistantSendRequested('Tóm tắt tài liệu'));
    await pumpEventQueue();
  }

  Future<void> background() async {
    bloc.add(const AssistantBackgrounded());
    await pumpEventQueue();
  }

  test('resume at 14:59 preserves messages, selected documents and conversation', () async {
    await bloc.ask(AssistantDocumentsSelected(['a']));
    await send();
    final messages = bloc.state.messages;
    await background();
    now = now.add(const Duration(minutes: 14, seconds: 59));
    await bloc.ask(AssistantResumed());
    expect(bloc.state.messages, same(messages));
    expect(bloc.state.selectedDocumentIds, ['a']);
    expect(bloc.state.resetCount, 0);
    await send();
    expect(repository.created, 1);
    expect(repository.conversations, ['conversation-1', 'conversation-1']);
  });

  test(
    'resume at 15 minutes clears chat locally even offline and starts a new conversation',
    () async {
      await send();
      await background();
      now = now.add(const Duration(minutes: 15));
      repository.offline = true;
      await bloc.ask(AssistantResumed());
      expect(bloc.state.messages, isEmpty);
      expect(bloc.state.resetCount, 1);
      expect(bloc.state.lastSubmittedText, isNull);
      expect(bloc.state.allowanceFailure?.category, FailureCategory.network);
      repository.offline = false;
      await bloc.ask(AssistantLoadPolicyRequested());
      await send();
      expect(repository.created, 2);
      expect(repository.conversations, ['conversation-1', 'conversation-2']);
    },
  );

  test('repeated background notifications do not extend the 15 minute deadline', () async {
    await send();
    await background();
    now = now.add(const Duration(minutes: 10));
    await background();
    now = now.add(const Duration(minutes: 5));
    await bloc.ask(AssistantResumed());
    expect(bloc.state.messages, isEmpty);
    expect(bloc.state.resetCount, 1);
    await bloc.ask(AssistantResumed());
    expect(bloc.state.resetCount, 1);
  });

  test('short pause keeps an in-flight answer and never submits it again', () async {
    repository.pending = Completer<AssistantAnswer>();
    await send();
    await background();
    now = now.add(const Duration(minutes: 1));
    await bloc.ask(AssistantResumed());
    expect(repository.cancellation!.isCancelled, isFalse);
    expect(repository.requests, hasLength(1));
    repository.pending!.complete(const AssistantAnswer(status: 'SUCCEEDED', content: 'Đáp án'));
    await pumpEventQueue();
    expect(bloc.state.messages.last.text, 'Đáp án');
  });

  for (final fail in [false, true]) {
    test('expiry rejects a late ${fail ? 'error' : 'answer'} from the old request', () async {
      repository
        ..obeyCancellation = false
        ..pending = Completer<AssistantAnswer>();
      await send();
      final old = repository.pending!;
      await background();
      now = now.add(const Duration(minutes: 15));
      await bloc.ask(AssistantResumed());
      expect(repository.cancellation!.isCancelled, isTrue);
      repository.pending = null;
      await send();
      final messages = bloc.state.messages;
      if (fail) {
        old.completeError(const AppFailure(FailureCategory.network));
      } else {
        old.complete(const AssistantAnswer(status: 'SUCCEEDED', content: 'Nội dung cũ'));
      }
      await pumpEventQueue();
      expect(bloc.state.messages, same(messages));
      expect(bloc.state.failure, isNull);
      expect(bloc.state.busy, isFalse);
    });
  }

  test('expiry rejects a late conversation creation before the first answer', () async {
    repository.creating = Completer<String>();
    await send();
    final old = repository.creating!;
    await background();
    now = now.add(const Duration(minutes: 15));
    await bloc.ask(AssistantResumed());
    repository.creating = null;
    await send();
    old.complete('expired-conversation');
    await pumpEventQueue();
    await send();
    expect(repository.conversations, ['conversation-1', 'conversation-1']);
    expect(bloc.state.messages, hasLength(4));
  });
}
