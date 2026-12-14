import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/features/membership/data/package_mapping.dart';
import 'package:bizconnect_mobile/features/membership/domain/allowance_field.dart';
import 'package:bizconnect_mobile/features/membership/presentation/widgets/membership_allowance_usage_list.dart';

void main() {
  const questions = AllowanceField(
    fieldName: 'aiQuestionsPerMonth',
    name: 'Câu hỏi AI',
    unit: 'câu/tháng',
  );

  Future<void> show(WidgetTester tester, Map<String, Object?> json) => tester.pumpWidget(
    MaterialApp(
      home: Column(
        children: packageAllowanceWidgets(packageOfferFromJson(json), const [questions]),
      ),
    ),
  );

  testWidgets('the offer shows the questions the association plan really allows', (tester) async {
    await show(tester, {
      'name': 'Vàng',
      'aiQuestionsPerMonth': 100,
      'effectiveAiQuestionsPerMonth': 30,
    });

    expect(find.text('Câu hỏi AI · 30 câu/tháng'), findsOneWidget);
  });

  testWidgets('without the platform ceiling the package value is shown', (tester) async {
    await show(tester, {'name': 'Vàng', 'aiQuestionsPerMonth': 100});

    expect(find.text('Câu hỏi AI · 100 câu/tháng'), findsOneWidget);
  });
}
