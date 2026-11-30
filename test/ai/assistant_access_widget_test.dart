import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/assistant_chat_view.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/bloc/assistant_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'assistant_access_fakes.dart';

void main() {
  Future<AssistantBloc> screen(WidgetTester tester, AccessAssistant repository) async {
    tester.view.physicalSize = const Size(411, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final bloc = AssistantBloc(repository, 'company', 'tenant');
    addTearDown(() => bloc.close().ignore());
    bloc.add(AssistantLoadPolicyRequested());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: BlocProvider.value(
          value: bloc,
          child: const AssistantChatView(associationName: 'Hiệp hội Hòa Bình'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return bloc;
  }

  void sendDisabled(WidgetTester tester) => expect(
    tester.widget<IconButton>(find.byKey(const ValueKey('assistant-send'))).onPressed,
    isNull,
  );

  testWidgets(
    'zero AI package shows its actual status on the empty chat and no zero character cap',
    (tester) async {
      final repository = AccessAssistant()
        ..response = allowanceResponse(maximum: null, limit: 0, remaining: 0);
      await screen(tester, repository);
      expect(find.text('Gói hội viên hiện tại chưa bao gồm trợ lý AI.'), findsOneWidget);
      expect(find.text('Tôi có thể giúp gì?'), findsNothing);
      expect(find.text('Chưa kiểm tra được quyền dùng AI.'), findsNothing);
      final composer = find.byKey(const ValueKey('assistant-composer'));
      expect(tester.widget<TextField>(composer).maxLength, isNull);
      await tester.enterText(composer, 'Câu hỏi được giữ lại');
      await tester.pump();
      expect(tester.widget<TextField>(composer).decoration?.errorText, isNull);
      sendDisabled(tester);
      expect(tester.takeException(), isNull);
      expect(repository.requests, isEmpty);
    },
  );

  testWidgets('exhausted quota is visible before the first question', (tester) async {
    await screen(tester, AccessAssistant()..response = allowanceResponse(remaining: 0));
    expect(find.text('Bạn đã dùng hết lượt hỏi AI trong tháng này.'), findsOneWidget);
    expect(find.text('Tôi có thể giúp gì?'), findsNothing);
    sendDisabled(tester);
  });

  testWidgets(
    'network recovery keeps the draft and re-enables sending only after a successful check',
    (tester) async {
      final repository = AccessAssistant()..accessError = const AppFailure(FailureCategory.network);
      final bloc = await screen(tester, repository);
      const message = 'Không kết nối được để kiểm tra hạn mức AI. Vui lòng thử lại.';
      expect(find.text(message), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('assistant-composer')), 'Hỏi về hồ sơ');
      await tester.pump();
      sendDisabled(tester);
      repository.accessError = null;
      await tester.tap(find.text('Kiểm tra lại quyền'));
      await tester.pumpAndSettle();
      expect(find.text(message), findsNothing);
      expect(bloc.state.canSend('Hỏi về hồ sơ'), isTrue);
      expect(
        tester.widget<TextField>(find.byKey(const ValueKey('assistant-composer'))).controller?.text,
        'Hỏi về hồ sơ',
      );
      await tester.tap(find.byKey(const ValueKey('assistant-send')));
      await tester.pumpAndSettle();
      expect(repository.requests, hasLength(1));
    },
  );

  final failures = [
    (
      const AppFailure(FailureCategory.forbidden, code: 'MEMBERSHIP_NOT_ACTIVE', statusCode: 403),
      'Tư cách hội viên tại hiệp hội này chưa hoạt động.',
    ),
    (
      const AppFailure(FailureCategory.unauthorized, statusCode: 401),
      'Phiên đăng nhập cần được xác thực lại.',
    ),
    (
      const AppFailure(
        FailureCategory.server,
        code: 'AI_USAGE_POLICY_NOT_CONFIGURED',
        statusCode: 503,
      ),
      'Giới hạn sử dụng AI chưa được cấu hình hợp lệ. Vui lòng liên hệ quản trị viên.',
    ),
    (
      const AppFailure(FailureCategory.server, code: 'PLATFORM_QUOTA_UNAVAILABLE', statusCode: 503),
      'Chưa tải được hạn mức gói của hiệp hội. Vui lòng thử lại sau.',
    ),
    (
      const AppFailure(FailureCategory.server, statusCode: 503),
      'Chưa tải được hạn mức AI từ hệ thống. Vui lòng thử lại sau.',
    ),
  ];
  for (final (failure, message) in failures) {
    testWidgets('chat and information sheet explain ${failure.code ?? failure.category.name}', (
      tester,
    ) async {
      final repository = AccessAssistant()..accessError = failure;
      await screen(tester, repository);
      expect(find.text(message), findsOneWidget);
      sendDisabled(tester);
      await tester.tap(find.text('AI có thể sai · Thông tin & hạn mức'));
      await tester.pumpAndSettle();
      expect(find.text(message), findsWidgets);
      expect(tester.takeException(), isNull);
      expect(repository.requests, isEmpty);
    });
  }

  testWidgets('malformed successful response shows a configuration error and cannot send', (
    tester,
  ) async {
    final repository = AccessAssistant()..response = allowanceResponse(maximum: null);
    await screen(tester, repository);
    expect(
      find.text('Thông tin hạn mức AI chưa hợp lệ. Vui lòng thử lại hoặc liên hệ quản trị viên.'),
      findsOneWidget,
    );
    sendDisabled(tester);
    expect(repository.created, 0);
    expect(repository.requests, isEmpty);
  });
}
