import 'dart:async';

import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/core/bloc/bloc_reply.dart';
import 'package:bizconnect_mobile/core/network/json_readers.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/assistant_chat_view.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/bloc/assistant_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shared/layout_chat_test.dart' show ChatRepository;

void main() {
  late DateTime now;
  late AssistantBloc bloc;
  late ChatRepository repository;
  final composer = find.byKey(const ValueKey('assistant-composer'));
  final send = find.byKey(const ValueKey('assistant-send'));

  Future<void> mount(WidgetTester tester) async {
    now = DateTime.utc(2026, 12, 9);
    repository = ChatRepository()..response = Completer<Json>();
    bloc = AssistantBloc(repository, 'company', 'tenant', now: () => now);
    addTearDown(() => bloc.close().ignore());
    await bloc.ask(AssistantLoadAccessRequested());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: BlocProvider.value(
          value: bloc,
          child: const AssistantChatView(associationName: 'Hiệp hội'),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  TextField field(WidgetTester tester) => tester.widget<TextField>(composer);

  void background(WidgetTester tester) {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  }

  void resume(WidgetTester tester) {
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  }

  Future<void> ask(WidgetTester tester) async {
    await tester.enterText(composer, 'Tóm tắt tài liệu');
    await tester.pump();
    await tester.tap(send);
    await tester.pump();
  }

  testWidgets('accepted send clears composer, allows drafting and shows waiting only in chat', (
    tester,
  ) async {
    await mount(tester);
    await ask(tester);
    expect(field(tester).controller!.text, isEmpty);
    expect(field(tester).enabled, isTrue);
    expect(find.text('Tóm tắt tài liệu'), findsOneWidget);
    expect(find.text('Đang tiếp nhận câu hỏi…'), findsOneWidget);
    expect(
      find.descendant(of: send, matching: find.byType(CircularProgressIndicator)),
      findsNothing,
    );
    await tester.enterText(composer, 'Tóm tắt tài liệu');
    await tester.pump();
    expect(tester.widget<IconButton>(send).onPressed, isNull);
    expect(repository.questions, hasLength(1));
    repository.response!.complete({'status': 'SUCCEEDED', 'content': 'Đáp án'});
    await tester.pumpAndSettle();
    // Even an identical next draft must survive completion of the preceding turn.
    expect(field(tester).controller!.text, 'Tóm tắt tài liệu');
    expect(tester.widget<IconButton>(send).onPressed, isNotNull);
  });

  testWidgets('short screen-off preserves chat, draft and reading position without resending', (
    tester,
  ) async {
    await mount(tester);
    await ask(tester);
    repository.response!.complete({
      'status': 'SUCCEEDED',
      'content': List.filled(30, 'Nội dung giải thích trong tài liệu.').join('\n\n'),
    });
    await tester.pumpAndSettle();
    await tester.enterText(composer, 'Câu hỏi tiếp theo');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final list = find.byKey(const ValueKey('assistant-messages'));
    await tester.drag(list, const Offset(0, 450));
    await tester.pumpAndSettle();
    final scroll = tester.widget<ListView>(list).controller!;
    final offset = scroll.offset;
    final controller = field(tester).controller;
    final messages = bloc.state.messages;
    background(tester);
    await tester.pump();
    now = now.add(const Duration(minutes: 14, seconds: 59));
    resume(tester);
    await tester.pumpAndSettle();
    expect(bloc.state.messages, same(messages));
    expect(field(tester).controller, same(controller));
    expect(controller!.text, 'Câu hỏi tiếp theo');
    expect(scroll.offset, closeTo(offset, 1));
    expect(repository.questions, hasLength(1));
  });

  testWidgets('screen-off for 15 minutes starts a blank chat and clears the expired draft', (
    tester,
  ) async {
    await mount(tester);
    await ask(tester);
    repository.response!.complete({'status': 'SUCCEEDED', 'content': 'Đáp án cũ'});
    await tester.pumpAndSettle();
    await tester.enterText(composer, 'Bản nháp cũ');
    background(tester);
    await tester.pump();
    now = now.add(const Duration(minutes: 15));
    resume(tester);
    await tester.pumpAndSettle();
    expect(bloc.state.messages, isEmpty);
    expect(field(tester).controller!.text, isEmpty);
    expect(find.text('Tôi có thể giúp gì?'), findsOneWidget);
    expect(repository.questions, hasLength(1));
  });
}
