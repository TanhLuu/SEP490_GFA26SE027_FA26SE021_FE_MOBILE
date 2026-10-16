import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/membership/data/membership_repository.dart';
import 'package:bizconnect_mobile/features/membership/presentation/widgets/association_availability_notice.dart';
import '../../helpers/fake_http_adapter.dart';

class _Tokens implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'synthetic';
  @override
  Future<String?> refreshAccessToken() async => 'synthetic';
  @override
  Future<void> onAuthenticationLost() async {}
}

void main() {
  testWidgets('notice uses gateway tenant status and does not block another association', (
    tester,
  ) async {
    var state = 'SUSPENDED';
    final adapter = FakeHttpAdapter({
      'GET $associationDirectoryApi/tenant/availability': (_) =>
          (200, {'tenantId': 'tenant', 'status': state}),
      'GET $associationDirectoryApi/other/availability': (_) =>
          (200, {'tenantId': 'other', 'status': 'ACTIVE'}),
    });
    final dio = Dio()..httpClientAdapter = adapter;
    final repository = MembershipRepository(
      ApiClient(baseUrl: 'https://gateway.invalid', dio: dio)..tokens = _Tokens(),
    );
    Widget view() => RepositoryProvider.value(
      value: repository,
      child: MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              AssociationAvailabilityNotice(key: ValueKey(state), tenantId: 'tenant'),
              const AssociationAvailabilityNotice(tenantId: 'other'),
            ],
          ),
        ),
      ),
    );
    await tester.pumpWidget(view());
    await tester.pumpAndSettle();
    expect(find.textContaining('Hiệp hội đang tạm đình chỉ'), findsOneWidget);
    state = 'ACTIVE';
    await tester.pumpWidget(view());
    await tester.pumpAndSettle();
    expect(find.textContaining('Hiệp hội đang tạm đình chỉ'), findsNothing);
    dio.close(force: true);
  });
}
