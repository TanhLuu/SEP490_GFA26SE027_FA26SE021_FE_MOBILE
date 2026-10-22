import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/networking/data/networking_repository.dart';
import 'package:bizconnect_mobile/features/networking/domain/company_catalog.dart';
import 'package:bizconnect_mobile/features/networking/presentation/widgets/company_catalog.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/fake_http_adapter.dart';

class _Tokens implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'catalog-test-only';
  @override
  Future<String?> refreshAccessToken() async => null;
  @override
  Future<void> onAuthenticationLost() async {}
}

const _root = '/b2b-networking/api/companies/company/b2b/catalog';
Map<String, Object?> _item({String status = 'ACTIVE', int version = 3}) => {
  'catalogItemId': 'item',
  'companyId': 'company',
  'kind': 'PRODUCT',
  'name': 'Bao bì giấy',
  'price': 12000,
  'description': null,
  'unitId': null,
  'unitName': null,
  'status': status,
  'version': version,
};
Map<String, Object?> _page(List<Map<String, Object?>> items) => {
  'items': items,
  'totalCount': items.length,
  'page': 1,
  'pageSize': 20,
};
NetworkingRepository _repository(FakeHttpAdapter adapter) {
  final dio = Dio()..httpClientAdapter = adapter;
  return NetworkingRepository(
    ApiClient(baseUrl: 'https://catalog.test', dio: dio)..tokens = _Tokens(),
  );
}

Widget _screen(NetworkingRepository repository, {bool owner = true}) => RepositoryProvider.value(
  value: repository,
  child: MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: CompanyCatalogSection(
          key: ValueKey(owner),
          companyId: 'company',
          tenantId: owner ? null : 'tenant',
          owner: owner,
        ),
      ),
    ),
  ),
);

void main() {
  test('catalog DTO refuses invalid prices instead of showing corrupted data', () {
    expect(() => CompanyCatalogItem.fromJson({..._item(), 'price': -1}), throwsA(isA<Exception>()));
    expect(CompanyCatalogItem.fromJson(_item(status: 'HIDDEN')).status, 'HIDDEN');
  });
  test('repository uses the selected association for discovery and keeps write versions', () async {
    final adapter = FakeHttpAdapter({
      'GET /b2b-networking/api/tenants/tenant/b2b/companies/partner/catalog': (_) =>
          (200, _page([_item()])),
      'PUT $_root/item': (_) => (200, _item(status: 'HIDDEN', version: 4)),
    });
    final repository = _repository(adapter);
    await repository.catalog('partner', 2, tenantId: 'tenant');
    await repository.saveCatalog(
      'company',
      CompanyCatalogItem.fromJson(_item()).input(status: 'HIDDEN'),
      itemId: 'item',
    );
    expect(adapter.requests.first.query['page'], 2);
    expect((adapter.requests.last.body as Map)['expectedVersion'], 3);
    expect((adapter.requests.last.body as Map)['status'], 'HIDDEN');
  });
  testWidgets('owner hides a product and discovery has no mutation controls', (tester) async {
    var hidden = false;
    final adapter = FakeHttpAdapter({
      'GET $_root': (_) =>
          (200, _page([_item(status: hidden ? 'HIDDEN' : 'ACTIVE', version: hidden ? 4 : 3)])),
      'PUT $_root/item': (_) {
        hidden = true;
        return (200, _item(status: 'HIDDEN', version: 4));
      },
      'GET /b2b-networking/api/tenants/tenant/b2b/companies/company/catalog': (_) =>
          (200, _page([])),
    });
    final repository = _repository(adapter);
    await tester.pumpWidget(_screen(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ẩn'));
    await tester.pumpAndSettle();
    expect(find.text('Hiện lại'), findsOneWidget);
    expect(
      (adapter.requests.firstWhere((r) => r.method == 'PUT').body as Map)['expectedVersion'],
      3,
    );
    await tester.pumpWidget(_screen(repository, owner: false));
    await tester.pumpAndSettle();
    expect(find.text('Sửa'), findsNothing);
    expect(find.text('Hiện lại'), findsNothing);
    expect(find.text('Thêm sản phẩm / dịch vụ'), findsNothing);
  });
  testWidgets('new product keeps optional fields empty and rejects a negative price', (
    tester,
  ) async {
    final adapter = FakeHttpAdapter({
      'GET $_root': (_) => (200, _page([])),
      'POST $_root': (_) => (201, _item()),
    });
    await tester.pumpWidget(_screen(_repository(adapter)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thêm sản phẩm / dịch vụ'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Tên sản phẩm / dịch vụ'),
      'Bao bì giấy',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Giá tham khảo (₫, không bắt buộc)'),
      '-1',
    );
    await tester.ensureVisible(find.text('Lưu'));
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(adapter.callsTo('POST $_root'), isEmpty);
    expect(find.text('Giá không âm, tối đa 2 chữ số thập phân.'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Giá tham khảo (₫, không bắt buộc)'),
      '',
    );
    await tester.ensureVisible(find.text('Lưu'));
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(adapter.callsTo('POST $_root').single.body, {
      'kind': 'PRODUCT',
      'name': 'Bao bì giấy',
      'description': null,
      'price': null,
      'unitId': null,
    });
  });
}
