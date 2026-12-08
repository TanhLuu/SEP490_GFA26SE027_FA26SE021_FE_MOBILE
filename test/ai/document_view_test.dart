import 'dart:async';
import 'package:bizconnect_mobile/core/widgets/protected_document_view.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/assistant_document_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('vn.bizconnect/document-protection');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  testWidgets('content stays unmounted until secure mode is enabled and releases on exit', (
    tester,
  ) async {
    final ready = Completer<bool>();
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return call.method == 'acquire' ? ready.future : true;
    });
    await tester.pumpWidget(const MaterialApp(home: ProtectedDocumentView(child: Text('private'))));
    expect(find.text('private'), findsNothing);
    ready.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('private'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(calls.map((call) => call.method), ['acquire', 'release']);
    expect(calls[0].arguments, calls[1].arguments);
  });

  testWidgets('failed protection never mounts private content', (tester) async {
    messenger.setMockMethodCallHandler(channel, (_) async => false);
    await tester.pumpWidget(const MaterialApp(home: ProtectedDocumentView(child: Text('private'))));
    await tester.pumpAndSettle();
    expect(find.text('private'), findsNothing);
    expect(find.textContaining('Chưa thể bật'), findsOneWidget);
  });

  testWidgets('leaving while secure mode is pending still releases its lease', (tester) async {
    final ready = Completer<bool>();
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return call.method == 'acquire' ? ready.future : true;
    });
    await tester.pumpWidget(const MaterialApp(home: ProtectedDocumentView(child: Text('private'))));
    await tester.pumpWidget(const SizedBox());
    ready.complete(true);
    await tester.pumpAndSettle();
    expect(calls.map((call) => call.method), ['acquire', 'release']);
  });

  test('long text is preserved without splitting emoji surrogate pairs', () {
    final text = '${'a' * 3999}😀Tiếng Việt\n${'b' * 9000}';
    final blocks = documentBlocks(text);
    expect(blocks.join(), text);
    expect(blocks.every((block) => block.length <= 4000), isTrue);
    expect(blocks.first, 'a' * 3999);
    expect(blocks[1].startsWith('😀'), isTrue);
  });
}
