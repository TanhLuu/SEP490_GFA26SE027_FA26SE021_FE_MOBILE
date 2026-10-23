import 'package:bizconnect_mobile/core/widgets/ai_markdown.dart';
import 'package:flutter/material.dart';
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
}
