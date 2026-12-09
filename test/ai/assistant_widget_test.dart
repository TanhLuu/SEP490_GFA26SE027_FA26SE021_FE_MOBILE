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

  testWidgets('MOB-AI-026 picker requires a document and preserves the draft on apply', (
    tester,
  ) async {
    final bloc = await mount(tester, ChatRepository());
    final composer = find.byKey(const ValueKey('assistant-composer'));
    await tester.enterText(composer, 'Bản nháp');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('assistant-choose-documents')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bỏ chọn tất cả'));
    await tester.pump();
    final apply = find.byKey(const ValueKey('assistant-documents-apply'));
    await tester.ensureVisible(apply);
    expect(tester.widget<FilledButton>(apply).onPressed, isNull);
    final first = find.byKey(const ValueKey('assistant-document-a'));
    await tester.ensureVisible(first);
    await tester.tap(first);
    await tester.pump();
    await tester.ensureVisible(apply);
    await tester.tap(apply);
    await tester.pumpAndSettle();
    expect(bloc.state.selectedDocumentIds, ['a']);
    expect(tester.widget<TextField>(composer).controller!.text, 'Bản nháp');
    expect(find.text('Đã chọn 1/2 tài liệu'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('MOB-AI-025 progress and paragraph sources stay scoped', (tester) async {
    final repository = ChatRepository()..response = Completer<Json>();
    await mount(tester, repository);
    await send(tester, 'So sánh hai quy chế');
    repository.reading?.call(const AssistantReadingProgress(AssistantReadStage.searching, 0, 0));
    await tester.pump();
    expect(find.text('Đang tìm nội dung liên quan…'), findsOneWidget);
    repository.reading?.call(const AssistantReadingProgress(AssistantReadStage.reading, 0, 3));
    await tester.pump();
    expect(find.text('Đang đối chiếu nguồn…'), findsOneWidget);
    expect(find.textContaining('0/3'), findsNothing);
    repository.reading?.call(const AssistantReadingProgress(AssistantReadStage.synthesizing, 3, 3));
    await tester.pump();
    expect(find.text('Đang tổng hợp câu trả lời…'), findsOneWidget);
    repository.response!.complete({
      'status': 'SUCCEEDED',
      'content': 'Quy chế A.\n\nQuy chế B.',
      'readCoverage': {
        'documentsSelected': 2,
        'documentsRead': 2,
        'chunksRead': 2,
        'chunksAvailable': 6,
        'readCalls': 1,
        'partial': true,
      },
      'citations': [
        {
          'title': 'Nguồn A',
          'externalDocumentId': 'a',
          'excerpt': 'Nội dung A.',
          'supports': ['Quy chế A.'],
        },
        {
          'title': 'Nguồn B',
          'externalDocumentId': 'b',
          'excerpt': 'Nội dung B.',
          'supports': ['Quy chế B.'],
        },
      ],
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('Chưa bao quát toàn bộ'), findsOneWidget);
    expect(find.text('Đang tổng hợp câu trả lời…'), findsNothing);
    expect(find.text('Nguồn đoạn này (1)'), findsNWidgets(2));
    expect(find.textContaining('Tài liệu tham khảo ('), findsNothing);
    final button = find.text('Nguồn đoạn này (1)').first;
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Nguồn A'), findsOneWidget);
    expect(find.text('Nguồn B'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('MOB-AI-020 source sheet groups chunks and separates versions', (tester) async {
    final secondExcerpt = List.filled(35, 'Đoạn nguồn thứ hai phải được giữ đầy đủ.').join(' ');
    final repository = ChatRepository()..response = Completer<Json>();
    await mount(tester, repository);
    await send(tester, 'Tên trong tài liệu là gì?');
    repository.response!.complete({
      'status': 'SUCCEEDED',
      'content': 'Tên dự án được ghi trong tài liệu.',
      'citations': [
        for (final (index, version) in ['1', '1', '2'].indexed)
          {
            'sourceType': 'ASSOCIATION_DOCUMENT',
            'externalSourceId': 'tenant',
            'externalDocumentId': 'doc',
            'sourceVersion': version,
            'title': 'Báo cáo đề tài',
            'excerpt': index == 1 ? secondExcerpt : 'Nội dung nguồn thật.',
          },
      ],
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('Nguồn đoạn này ('), findsNothing);
    await tester.ensureVisible(find.text('Tài liệu tham khảo (2)'));
    await tester.tap(find.text('Tài liệu tham khảo (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Báo cáo đề tài'), findsOneWidget);
    expect(find.text('Phiên bản 1'), findsOneWidget);
    expect(find.text(secondExcerpt), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Phiên bản 2'),
      300,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('assistant-source-list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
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
    expect(find.textContaining('Tài liệu tham khảo ('), findsNothing);
    expect(find.textContaining('Nguồn đoạn này ('), findsNothing);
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
