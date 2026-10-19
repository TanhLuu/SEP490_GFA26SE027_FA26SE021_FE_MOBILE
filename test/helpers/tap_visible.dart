import 'package:flutter_test/flutter_test.dart';

/// Scrolls [finder] into view and lets the new scroll offset lay out before tapping it: content
/// taller than the 800×600 test window must be reached like a user would scroll to it.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
}

/// Like [tapVisible] for items of a lazy list that are not built yet: scrolls [scrollable] until
/// [finder] exists, lets the scroll settle, then taps it.
Future<void> scrollAndTap(WidgetTester tester, Finder finder, Finder scrollable) async {
  await tester.scrollUntilVisible(finder, 120, scrollable: scrollable);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}
