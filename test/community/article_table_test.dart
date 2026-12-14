import 'package:bizconnect_mobile/features/community/domain/article.dart';
import 'package:bizconnect_mobile/features/community/presentation/widgets/article_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> render(WidgetTester tester, String content, {String format = 'MARKDOWN'}) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ArticleContent(
              article: Article(
                articleId: 'article',
                title: 'Tin tức',
                bodyFormat: format,
                body: content,
              ),
              tenantId: 'hn',
            ),
          ),
        ),
      );

  testWidgets('table cells render inline emphasis and a clickable HTTPS link', (tester) async {
    await render(
      tester,
      '| **Hội phí năm 2027** | Thông tin |\n'
      '| --- | --- |\n'
      '| *Áp dụng từ tháng 1* | [Xem chi tiết](https://example.com/tin) |',
    );
    final cells = tester.widgetList<Text>(
      find.descendant(of: find.byType(Table), matching: find.byType(Text)),
    );
    final spans = cells
        .map((cell) => cell.textSpan)
        .whereType<TextSpan>()
        .expand((span) => span.children ?? const <InlineSpan>[])
        .whereType<TextSpan>();
    expect(
      spans.singleWhere((span) => span.text == 'Hội phí năm 2027').style?.fontWeight,
      FontWeight.bold,
    );
    expect(
      spans.singleWhere((span) => span.text == 'Áp dụng từ tháng 1').style?.fontStyle,
      FontStyle.italic,
    );
    final link = find.widgetWithText(TextButton, 'Xem chi tiết');
    expect(tester.widget<TextButton>(link).onPressed, isNotNull);
    expect(link.hitTestable(), findsOneWidget);
  });

  testWidgets('non-HTTPS, embedded credentials, HTML and external images stay inert', (
    tester,
  ) async {
    await render(
      tester,
      '| Tên | Mô tả |\n| --- | --- |\n'
      '| [Đọc](http://example.com) | [Lạ](https://name@example.com) |\n'
      '| ![Ảnh](https://example.com/img.png) | <strong>Chữ</strong> |',
    );
    expect(find.byType(Table), findsOneWidget);
    expect(find.byType(TextButton), findsNothing);
    expect(find.byType(Image), findsNothing);
    expect(find.text('<strong>Chữ</strong>'), findsOneWidget);
  });

  testWidgets('plain text remains literal', (tester) async {
    const body = '| **Nội dung** | [Đọc](https://example.com) |\n| --- | --- |';
    await render(tester, body, format: 'TEXT');
    expect(find.text(body), findsOneWidget);
    expect(find.byType(Table), findsNothing);
    expect(find.byType(TextButton), findsNothing);
  });
}
