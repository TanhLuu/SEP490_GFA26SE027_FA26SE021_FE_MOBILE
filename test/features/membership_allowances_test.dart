import 'package:bizconnect_mobile/features/membership/presentation/pages/membership_allowance_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'package labels from API distinguish disabled, unlimited and inherited AI allowances',
    (tester) async {
      final widgets = packageAllowanceWidgets(
        {
          'maxOpenBusinessNeeds': 0,
          'connectionRequestsPerMonth': null,
          'aiQuestionsPerMonth': null,
        },
        [
          {'fieldName': 'maxOpenBusinessNeeds', 'name': 'Bài đăng', 'unit': 'bài'},
          {'fieldName': 'connectionRequestsPerMonth', 'name': 'Kết nối', 'unit': 'lượt'},
          {'fieldName': 'aiQuestionsPerMonth', 'name': 'Hỏi AI', 'unit': 'câu'},
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: Column(children: widgets)),
        ),
      );
      expect(find.text('Bài đăng · Không cho dùng'), findsOneWidget);
      expect(find.text('Kết nối · Không giới hạn'), findsOneWidget);
      expect(find.text('Hỏi AI · Theo hạn mức gói hiệp hội'), findsOneWidget);
      expect(
        usageDescription({'name': 'AI', 'limit': 5, 'used': 2, 'remaining': 3, 'unit': 'câu'}),
        'Còn 3/5 câu',
      );
      expect(usageDescription({'name': 'AI', 'limit': 0}), 'Không cho dùng');
    },
  );
}
