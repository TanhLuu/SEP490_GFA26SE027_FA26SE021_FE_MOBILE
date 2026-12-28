import 'package:bizconnect_mobile/core/network/request_cancellation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/networking/data/networking_repository.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/networking/domain/product_catalog.dart';
import 'package:bizconnect_mobile/features/networking/presentation/widgets/product_category_picker.dart';

const coffee = ProductCategorySummary(
  id: 'coffee',
  code: 'COFFEE',
  name: 'Cà phê',
  parentName: 'Nông sản',
);
const tree = [
  ProductCategoryNode(
    id: 'food',
    code: 'FOOD',
    name: 'Nông sản',
    children: [ProductCategoryNode(id: 'coffee', code: 'COFFEE', name: 'Cà phê')],
  ),
];

class CatalogApi implements ApiClient {
  int calls = 0;
  bool fail = false;
  @override
  Future<dynamic> get(
    String path, {
    Map<String, Object?>? query,
    bool authenticated = false,
    RequestCancellation? cancellation,
  }) async {
    calls++;
    expect(path, '/b2b-networking/api/product-categories');
    expect(authenticated, isTrue);
    if (fail) throw StateError('network');
    return [
      {'productCategoryId': 'empty', 'code': 'EMPTY', 'name': 'Empty', 'children': []},
      {
        'productCategoryId': 'food',
        'code': 'FOOD',
        'name': 'Nông sản',
        'children': [
          {'productCategoryId': 'coffee', 'code': 'COFFEE', 'name': 'Cà phê', 'children': []},
        ],
      },
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class PickerRepository implements NetworkingRepository {
  @override
  Future<List<ProductCategoryNode>> productCategories() async => tree;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  BusinessNeed post(
    String id, {
    String type = 'SELL',
    String status = 'ACTIVE',
    ProductCategorySummary? category = coffee,
    DateTime? expiresAt,
  }) => BusinessNeed(
    businessNeedId: id,
    companyId: 'company',
    title: 'Product',
    description: 'Description',
    needType: type,
    status: status,
    productCategory: category,
    expiresAt: expiresAt,
  );
  test('MOB-CATEGORY-001 [N] parses category path and preserves legacy null', () {
    final base = {
      'businessNeedId': 'post',
      'companyId': 'company',
      'title': 'Product',
      'needType': 'SELL',
      'status': 'ACTIVE',
    };
    expect(BusinessNeed.fromJson(base).productCategory, isNull);
    final parsed = BusinessNeed.fromJson({
      ...base,
      'productCategory': {
        'id': 'coffee',
        'code': 'COFFEE',
        'name': 'Cà phê',
        'parentName': 'Nông sản',
      },
    });
    expect(parsed.productCategory?.label, 'Nông sản › Cà phê');
  });
  test(
    'MOB-CATEGORY-002 [N] catalog shows BUY and SELL, excludes paused and expired posts; legacy group last',
    () {
      final groups = groupActiveProducts([
        post('old', category: null),
        post('sell'),
        post('buy', type: 'BUY'),
        post('paused', status: 'PAUSED'),
        post('expired', expiresAt: DateTime.utc(2020)),
      ]);
      expect(groups.map((x) => x.name), ['Nông sản › Cà phê', 'Chưa phân loại']);
      expect(groups.expand((x) => x.posts).map((x) => x.businessNeedId), ['sell', 'buy', 'old']);
    },
  );
  test(
    'MOB-CATEGORY-003 [N] concurrent reads share one request, hide empty groups and refresh on reopening',
    () async {
      final api = CatalogApi();
      final repository = ApiNetworkingRepository(api);
      final result = await Future.wait([
        repository.productCategories(),
        repository.productCategories(),
      ]);
      expect(api.calls, 1);
      expect(result.first.single.children.single.id, 'coffee');
      await repository.productCategories();
      expect(api.calls, 2);
    },
  );
  test('MOB-CATEGORY-004 [A] failed tree request can be retried', () async {
    final api = CatalogApi()..fail = true;
    final repository = ApiNetworkingRepository(api);
    await expectLater(repository.productCategories(), throwsStateError);
    api.fail = false;
    expect((await repository.productCategories()).single.id, 'food');
    expect(api.calls, 2);
  });
  testWidgets('MOB-CATEGORY-005 [A] required picker rejects legacy or inactive category', (
    tester,
  ) async {
    final form = GlobalKey<FormState>();
    await tester.pumpWidget(
      RepositoryProvider<NetworkingRepository>.value(
        value: PickerRepository(),
        child: MaterialApp(
          home: Scaffold(
            body: Form(
              key: form,
              child: ProductCategoryPicker(
                value: 'disabled-old',
                isRequired: true,
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(form.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Vui lòng chọn danh mục sản phẩm đang bật.'), findsOneWidget);
  });
  testWidgets('MOB-CATEGORY-006 [N] required picker accepts saved active leaf', (tester) async {
    final form = GlobalKey<FormState>();
    await tester.pumpWidget(
      RepositoryProvider<NetworkingRepository>.value(
        value: PickerRepository(),
        child: MaterialApp(
          home: Scaffold(
            body: Form(
              key: form,
              child: ProductCategoryPicker(value: 'coffee', isRequired: true, onChanged: (_) {}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(form.currentState!.validate(), isTrue);
    expect(find.text('Cà phê'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
