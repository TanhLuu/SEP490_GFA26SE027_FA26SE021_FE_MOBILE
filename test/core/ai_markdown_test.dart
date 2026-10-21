import 'package:bizconnect_mobile/core/widgets/ai_markdown.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/assistant_cubit.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/assistant_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';

String renderedText(WidgetTester tester) => [
  ...tester.widgetList<RichText>(find.byType(RichText)).map((w) => w.text.toPlainText()),
  ...tester
      .widgetList<SelectableText>(find.byType(SelectableText))
      .map((w) => w.data ?? w.textSpan?.toPlainText() ?? ''),
  ...tester
      .widgetList<Text>(find.byType(Text))
      .map((w) => w.data ?? w.textSpan?.toPlainText() ?? ''),
].join('\n');

void main() {
  testWidgets(
    'renders emphasis, headings, nested lists, quote and line breaks without raw markers',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AiMarkdown(
              data: '''## Cầu nối xanh

1. **Phí tham dự:** *Miễn phí*, **không _đặt cọc_**.
2. Tối đa 2 người.
   - Mang thông tin liên hệ.

> Giờ Việt Nam.

~~Thông tin cũ~~

Dòng một
Dòng hai''',
            ),
          ),
        ),
      );
      final text = renderedText(tester);
      expect(text, contains('Phí tham dự:'));
      expect(text, contains('Miễn phí'));
      expect(text, contains('không đặt cọc'));
      expect(text, contains('Giờ Việt Nam.'));
      expect(text, contains('Dòng một\nDòng hai'));
      expect(text, isNot(contains('**')));
      expect(text, isNot(contains('##')));
      expect(text, isNot(contains('~~')));
      expect(find.byType(SelectableText), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('tables and code scroll locally on a narrow screen with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(1.4)),
            child: SingleChildScrollView(
              child: AiMarkdown(
                data: '''| Nội dung | Số lượng | Ghi chú |
| --- | --- | --- |
| Doanh nghiệp tham gia chương trình | **18** | Không đặt cọc |

```html
<script>**giữ nguyên trong mã rất dài để kiểm tra cuộn ngang**</script>
```

Giá 1.200.000 đồng và `**mã**`.
''',
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(Table), findsOneWidget);
    expect(
      tester
          .widgetList<SingleChildScrollView>(find.byType(SingleChildScrollView))
          .any((w) => w.scrollDirection == Axis.horizontal),
      isTrue,
    );
    expect(renderedText(tester), contains('1.200.000 đồng'));
    expect(renderedText(tester), contains('**mã**'));
    expect(renderedText(tester), contains('<script>**giữ nguyên'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('does not load model images and tolerates malformed or escaped markdown', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AiMarkdown(
            data: r'''
![Ảnh ngoài](https://tracking.example/pixel)

<img src="https://tracking.example/raw" onerror="alert(1)">

\*\*Dấu nguyên văn\*\*

**Chưa hoàn tất
''',
          ),
        ),
      ),
    );
    expect(find.byType(Image), findsNothing);
    expect(renderedText(tester), contains('Ảnh ngoài'));
    expect(renderedText(tester), contains('**Dấu nguyên văn**'));
    expect(tester.takeException(), isNull);
  });

  test('navigation accepts only absolute credential-free HTTP(S) URLs', () {
    expect(aiLinkUri('https://example.com/path')?.host, 'example.com');
    expect(aiLinkUri('http://example.com')?.scheme, 'http');
    for (final url in <String?>[
      null,
      '',
      '/admin',
      '//example.com',
      'javascript:alert(1)',
      'data:text/html,unsafe',
      'file:///storage/secrets',
      'mailto:user@example.com',
      'https://user:secret@example.com',
      'https://example.com\nunsafe',
    ]) {
      expect(aiLinkUri(url), isNull, reason: 'Unsafe or non-HTTP link must not navigate');
    }
  });

  testWidgets('assistant cards format only the AI answer; user question stays literal', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              AssistantMessageCard(message: AssistantMessage('Bạn', '**Câu hỏi nguyên văn**')),
              AssistantMessageCard(
                message: AssistantMessage('Trợ lý AI', '**Phí tham dự:** Miễn phí.'),
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(MarkdownBody), findsOneWidget);
    expect(renderedText(tester), contains('**Câu hỏi nguyên văn**'));
    expect(renderedText(tester), contains('Phí tham dự: Miễn phí.'));
    expect(renderedText(tester), isNot(contains('**Phí tham dự:**')));
  });
}
