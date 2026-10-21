import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/networking/presentation/widgets/trade_conditions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('recommendations read the compared trade terms and ignore malformed ones', () {
    final item = RecommendedCompany.fromJson({
      'companyId': '11111111-2222-4333-8444-555555555555',
      'displayName': 'An Phát',
      'description': '',
      'industries': const [],
      'rank': 1,
      'lexicalScore': 0.8,
      'scoreKind': 'EMBEDDING_COSINE',
      'conditions': [
        {
          'code': 'PRICE',
          'status': 'MET',
          'detail': 'Giá chào 12.000 đ/thùng nằm trong ngân sách.',
        },
        'not a condition',
      ],
    });
    expect(item.conditions.single.code, 'PRICE');
    expect(item.conditions.single.status, 'MET');
  });

  testWidgets('each term shows its own status; missing data is not a failure', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TradeConditionList(
            conditions: [
              TradeCondition('PRICE', 'MET', 'Giá chào trong ngân sách.'),
              TradeCondition('QUANTITY', 'NOT_MET', 'Bên bán có ít hơn nhu cầu.'),
              TradeCondition('TIME', 'UNKNOWN', 'Chưa đủ thông tin thời gian.'),
              TradeCondition('LOCATION', 'MET', 'Không còn đối chiếu địa điểm.'),
              TradeCondition('OTHER', 'MET', 'bỏ qua'),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Đáp ứng'), findsOneWidget);
    expect(find.text('Không đáp ứng'), findsOneWidget);
    expect(find.text('Chưa đủ thông tin'), findsOneWidget);
    expect(find.text('bỏ qua'), findsNothing);
    expect(find.text('Không còn đối chiếu địa điểm.'), findsNothing);
    expect(find.textContaining('%'), findsNothing);
  });
}
