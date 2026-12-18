import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/features/ai_assistant/domain/assistant_models.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/assistant_answer_content.dart';

const first = 'Hội viên đóng hội phí hằng năm.';
const second = 'Hội viên được tham gia sự kiện.';

AssistantCitation citation(String id, List<String> supports) => AssistantCitation(
  title: 'Tài liệu $id',
  externalDocumentId: id,
  excerpt: 'Nội dung nguồn $id',
  supports: supports,
);

Future<void> mount(
  WidgetTester tester,
  List<AssistantCitation> citations, {
  String text = '$first\n\n$second',
  bool noEvidence = false,
}) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: SingleChildScrollView(
        child: AssistantAnswerContent(
          message: AssistantMessage(
            AssistantRole.assistant,
            text,
            id: 'answer',
            citations: citations,
            noEvidence: noEvidence,
          ),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('a single paragraph has only its own source button', (tester) async {
    await mount(tester, [
      citation('A', [first]),
    ], text: first);
    expect(find.text('Nguồn (1)'), findsOneWidget);
  });

  testWidgets('shared paragraph sources remain grouped without a duplicate footer', (tester) async {
    await mount(tester, [
      citation('A', [first]),
      const AssistantCitation(
        title: 'Tài liệu A',
        externalDocumentId: 'A',
        excerpt: 'Trích đoạn thứ hai',
        supports: [second],
      ),
    ]);
    expect(find.textContaining('Nguồn ('), findsOneWidget);
    await tester.tap(find.text('Nguồn (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Nội dung nguồn A'), findsOneWidget);
    expect(find.text('Trích đoạn thứ hai'), findsOneWidget);
  });

  for (final supports in [
    <String>[],
    ['Đoạn không khớp với câu trả lời.'],
  ]) {
    testWidgets('unmapped sources use one complete reference list: $supports', (tester) async {
      await mount(tester, [
        citation('A', [first]),
        citation('B', supports),
      ]);
      expect(find.textContaining('Nguồn ('), findsOneWidget);
      await tester.tap(find.text('Nguồn (2)'));
      await tester.pumpAndSettle();
      expect(find.text('Tài liệu A'), findsOneWidget);
      expect(find.text('Tài liệu B'), findsOneWidget);
      expect(find.text('Nội dung nguồn A'), findsOneWidget);
      expect(find.text('Nội dung nguồn B'), findsOneWidget);
    });
  }

  testWidgets('an answer without evidence never exposes source buttons', (tester) async {
    await mount(tester, [
      citation('A', [first]),
    ], noEvidence: true);
    expect(find.textContaining('Nguồn ('), findsNothing);
    expect(find.byTooltip('Sao chép câu trả lời'), findsOneWidget);
  });
}
