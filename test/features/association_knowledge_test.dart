import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/assistant_cubit.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/assistant_page.dart';
import 'package:bizconnect_mobile/features/membership/presentation/pages/membership_benefit_widgets.dart';

void main() {
  testWidgets('answer displays policy without any source controls', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AssistantMessageCard(
            message: AssistantMessage(
              'AI',
              'Câu trả lời',
              disclaimer: 'Policy configured by association',
            ),
          ),
        ),
      ),
    );
    expect(find.text('Câu trả lời'), findsOneWidget);
    expect(find.text('Policy configured by association'), findsOneWidget);
    expect(find.byType(TextButton), findsNothing);
  });
  testWidgets('benefit names units usage and unlimited limits come from API', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              ...packageBenefitWidgets(
                [
                  {'benefitCode': 'CUSTOM', 'included': true, 'limitValue': null},
                ],
                [
                  {'code': 'CUSTOM', 'name': 'Dynamic catalog name', 'unit': 'custom unit'},
                ],
              ),
              const MembershipBenefitUsageList(
                usage: [
                  {
                    'code': 'CUSTOM',
                    'name': 'Dynamic usage name',
                    'included': true,
                    'limit': 9,
                    'used': 4,
                    'unit': 'custom unit',
                  },
                ],
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Dynamic catalog name · Không giới hạn'), findsOneWidget);
    expect(find.text('Dynamic usage name'), findsOneWidget);
    expect(find.text('Đã dùng 4 / 9 custom unit'), findsOneWidget);
  });
}
