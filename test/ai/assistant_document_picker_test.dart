import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/features/ai_assistant/domain/assistant_document.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/assistant_document_picker.dart';

void main() {
  testWidgets('document picker scrolls at 320px with large text and keyboard', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                builder: (_) => AssistantDocumentPicker(
                  documents: const [
                    AssistantDocument('a', 'Quy chế A', 1),
                    AssistantDocument('b', 'Báo cáo B', 1),
                  ],
                  apply: (_) async => true,
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    await tester.pumpAndSettle();
    final apply = find.byKey(const ValueKey('assistant-documents-apply'));
    await tester.scrollUntilVisible(
      apply,
      150,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('assistant-document-picker-list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(apply).onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });
}
