import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Opens "Tài khoản" from the avatar menu of the Business header (no longer a bottom tab).
Future<void> openAccountFromMenu(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Menu người dùng'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Tài khoản').last);
}

/// The page's own vertical list: the shell's horizontal tab row is not the page content.
final pageScrollable = find.byWidgetPredicate(
  (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
);
