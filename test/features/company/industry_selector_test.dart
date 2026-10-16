import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/core/network/json_readers.dart';
import 'package:bizconnect_mobile/features/company/data/company_repository.dart';
import 'package:bizconnect_mobile/features/company/presentation/widgets/industry_selector.dart';
import '../../helpers/fake_http_adapter.dart';

class _Tokens implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'test-only';
  @override
  Future<String?> refreshAccessToken() async => 'test-only';
  @override
  Future<void> onAuthenticationLost() async {}
}

void main() {
  testWidgets('selects a catalog industry by name and keeps its ID internal', (tester) async {
    const industryId = '44444444-4444-4444-8444-444444444444';
    final adapter = FakeHttpAdapter({
      'GET /company-membership/api/industries': (_) => (
        200,
        [
          {'industryId': industryId, 'name': 'Công nghệ', 'code': 'TECH', 'status': 'ACTIVE'},
        ],
      ),
    });
    final dio = Dio(BaseOptions(baseUrl: 'https://gateway.test'))..httpClientAdapter = adapter;
    final repository = CompanyRepository(
      ApiClient(baseUrl: 'https://gateway.test', dio: dio)..tokens = _Tokens(),
    );
    Json? selected;
    await tester.pumpWidget(
      RepositoryProvider.value(
        value: repository,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  selected = await showIndustrySelector(context);
                },
                child: const Text('Chọn'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Chọn'));
    await tester.pumpAndSettle();
    expect(find.text('Công nghệ'), findsOneWidget);
    expect(find.text(industryId), findsNothing);
    await tester.tap(find.text('Công nghệ'));
    await tester.pumpAndSettle();
    expect(selected?['industryId'], industryId);
    expect(
      adapter.callsTo('GET /company-membership/api/industries').single.authorization,
      'Bearer test-only',
    );
  });
}
