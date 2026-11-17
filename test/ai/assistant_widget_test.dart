import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/json_readers.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/assistant_chat_view.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/bloc/assistant_bloc.dart';
import '../shared/layout_chat_test.dart' show ChatRepository;

void main() {
  Future<AssistantBloc> mount(WidgetTester tester, ChatRepository repository) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final bloc = AssistantBloc(repository, 'company', 'tenant');
    addTearDown(() {
      bloc.close().ignore();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: BlocProvider.value(
          value: bloc,
          child: const AssistantChatView(associationName: 'Hiệp hội Hòa Bình'),
        ),
      ),
    );
    bloc.add(AssistantLoadPolicyRequested());
    await tester.pumpAndSettle();
    return bloc;
  }

  Future<void> send(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('assistant-send')));
    await tester.pump();
  }

  testWidgets('MOB-AI-020 source sheet groups chunks and separates versions', (tester) async {
    final repository = ChatRepository()..response = Completer<Json>();
    await mount(tester, repository);
    await send(tester, 'Tên trong tài liệu là gì?');
    repository.response!.complete({
      'status': 'SUCCEEDED',
      'content': 'Tên dự án được ghi trong tài liệu.',
      'citations': [
        for (final version in ['1', '1', '2'])
          {
            'sourceType': 'ASSOCIATION_DOCUMENT',
            'externalSourceId': 'tenant',
            'externalDocumentId': 'doc',
            'sourceVersion': version,
            'title': 'Báo cáo đề tài',
            'excerpt': 'Nội dung nguồn thật.',
          },
      ],
    });
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Tham khảo (2 tài liệu)'));
    await tester.tap(find.text('Tham khảo (2 tài liệu)'));
    await tester.pumpAndSettle();
    expect(find.text('Báo cáo đề tài'), findsNWidgets(2));
    expect(find.text('Phiên bản 1'), findsOneWidget);
    expect(find.text('Phiên bản 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('MOB-AI-021 noEvidence answer keeps content without inventing a source', (
    tester,
  ) async {
    final repository = ChatRepository()..response = Completer<Json>();
    await mount(tester, repository);
    await send(tester, 'Tôi cần thêm thông tin');
    repository.response!.complete({
      'status': 'SUCCEEDED',
      'content': 'Phần tài liệu tra được chưa có thông tin.',
      'noEvidence': true,
      'citations': [],
    });
    await tester.pumpAndSettle();
    expect(find.text('Phần tài liệu tra được chưa có thông tin.'), findsOneWidget);
    expect(find.textContaining('Tham khảo ('), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('MOB-AI-022 receiving a response does not pull a reader away from older messages', (
    tester,
  ) async {
    final repository = ChatRepository()..response = Completer<Json>();
    await mount(tester, repository);
    await send(tester, 'Giải thích tài liệu');
    repository.response!.complete({
      'status': 'SUCCEEDED',
      'content': List.filled(
        25,
        'Đây là nội dung giải thích có căn cứ từ tài liệu của hiệp hội.',
      ).join('\n\n'),
    });
    await tester.pumpAndSettle();
    repository.response = Completer<Json>();
    await send(tester, 'Giải thích phần tiếp theo');
    await tester.pump(const Duration(milliseconds: 300));
    final finder = find.byKey(const ValueKey('assistant-messages'));
    await tester.drag(finder, const Offset(0, 450));
    await tester.pump(const Duration(milliseconds: 300));
    final controller = tester.widget<ListView>(finder).controller!;
    final before = controller.offset;
    expect(controller.position.extentAfter, greaterThan(48));
    repository.response!.complete({
      'status': 'SUCCEEDED',
      'content': 'Giải thích thêm từ nguồn hiện hành.',
    });
    await tester.pumpAndSettle();
    expect(controller.offset, closeTo(before, 1));
    expect(find.byTooltip('Xuống cuối cuộc trò chuyện'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('MOB-AI-023 retry completes the old question without clearing a newer draft', (
    tester,
  ) async {
    final repository = ChatRepository()..response = Completer<Json>();
    await mount(tester, repository);
    await send(tester, 'Câu hỏi cũ');
    repository.response!.completeError(const AppFailure(FailureCategory.network));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Bản nháp tiếp theo');
    await tester.pump();
    repository.response = Completer<Json>()
      ..complete({'status': 'SUCCEEDED', 'content': 'Đáp án đã xác thực.'});
    await tester.ensureVisible(find.text('Kiểm tra lại câu hỏi'));
    await tester.tap(find.text('Kiểm tra lại câu hỏi'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Bản nháp tiếp theo');
    expect(repository.questions, ['Câu hỏi cũ', 'Câu hỏi cũ']);
    expect(find.text('Câu hỏi cũ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
