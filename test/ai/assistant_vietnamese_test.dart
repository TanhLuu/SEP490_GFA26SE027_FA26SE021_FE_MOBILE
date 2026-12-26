import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/assistant_failure_message.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/assistant_welcome.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/bloc/assistant_bloc.dart';
import 'assistant_regression_test.dart' show ControlledAssistant;

void main() {
  test('a positive member balance does not clear an association AI denial', () async {
    final repository = ControlledAssistant()
      ..answerFailure = const AppFailure(
        FailureCategory.forbidden,
        statusCode: 403,
        code: 'AI_ENTITLEMENT_DENIED',
      );
    final bloc = AssistantBloc(repository, 'company', 'tenant');
    addTearDown(bloc.close);
    bloc.add(AssistantLoadAccessRequested());
    await pumpEventQueue();
    bloc.add(const AssistantSendRequested('Tóm tắt tài liệu'));
    await pumpEventQueue();
    expect(bloc.state.allowance!.remaining, greaterThan(0));
    expect(bloc.state.uncertain, isFalse);
    final failure = bloc.state.failure!;
    expect(assistantFailureMessage(failure, null), contains('quyền dùng AI của hiệp hội'));
    expect(assistantAccessFailureMessage(failure), assistantFailureMessage(failure, null));
  });

  const refusals = {
    'AI_ASSISTANT_VIETNAMESE_REQUIRED': 'tiếng Việt',
    'AI_ASSISTANT_SENSITIVE_REQUEST': 'bảo mật',
  };
  for (final MapEntry(:key, :value) in refusals.entries) {
    final code = key;
    test('$code is a definitive refusal, preserving the question for editing', () async {
      final repository = ControlledAssistant()
        ..answerFailure = AppFailure(FailureCategory.validation, statusCode: 422, code: code);
      final bloc = AssistantBloc(repository, 'company', 'tenant');
      addTearDown(bloc.close);
      bloc.add(AssistantLoadAccessRequested());
      await pumpEventQueue();
      bloc.add(const AssistantSendRequested('Please summarize the document.'));
      await pumpEventQueue();
      expect(bloc.state.failure?.code, code);
      expect(bloc.state.uncertain, isFalse);
      expect(bloc.state.messages.single.text, 'Please summarize the document.');
      expect(assistantCanRetry(bloc.state.failure), isFalse);
      expect(assistantFailureMessage(bloc.state.failure!, null), contains(value));
      expect(bloc.state.completed, 0);
    });
  }

  testWidgets('welcome suggestions send Vietnamese questions only', (tester) async {
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: AssistantWelcome(
            allowance: null,
            documentCount: 2,
            onPick: (text) => selected = text,
          ),
        ),
      ),
    );
    expect(find.textContaining('Hãy đặt câu hỏi bằng tiếng Việt'), findsOneWidget);
    expect(find.textContaining('Summarize'), findsNothing);
    expect(find.text('Tóm tắt nội dung chính của tất cả tài liệu đã chọn.'), findsOneWidget);
    await tester.tap(find.text('Tài liệu này có những mục nào?'));
    expect(selected, 'Tài liệu này có những mục nào?');
  });
}
