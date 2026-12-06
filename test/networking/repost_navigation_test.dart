import 'package:bizconnect_mobile/features/community/community_api.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/domain/community_repository.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_repository.dart';
import 'package:bizconnect_mobile/features/networking/domain/trade_details.dart';
import 'package:bizconnect_mobile/features/networking/presentation/networking_identity.dart';
import 'package:bizconnect_mobile/features/networking/presentation/networking_paths.dart';
import 'package:bizconnect_mobile/features/networking/presentation/pages/post_editor_page.dart';
import 'package:bizconnect_mobile/features/networking/presentation/pages/post_pages_helpers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _Community implements CommunityRepository {
  @override
  Future<List<CommunityAssociation>> associations(String companyId) async => const [
    CommunityAssociation(tenantId: 'tenant-a', name: 'Hiệp hội A', membershipStatus: 'ACTIVE'),
  ];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Posts implements NetworkingRepository {
  final saved = <(String?, Map<String, Object?>)>[];
  final posts = <String, BusinessNeed>{
    'closed-1': post('closed-1', 'CLOSED', expiresAt: DateTime.utc(2026, 11, 1)),
  };

  static BusinessNeed post(String id, String status, {DateTime? expiresAt, int version = 1}) =>
      BusinessNeed(
        businessNeedId: id,
        companyId: 'company-a',
        title: 'Bán cà phê nhân',
        description: 'Cà phê Robusta loại 1',
        needType: 'SELL',
        status: status,
        expiresAt: expiresAt,
        version: version,
        unitName: 'Cái',
        trade: const TradeDetails(
          priceBasis: 'PER_UNIT',
          price: 2500,
          quantity: 100,
          unitId: 'cai',
        ),
        associationScopeTenantIds: const ['tenant-a'],
        productCategory: const ProductCategorySummary(
          id: 'coffee',
          code: 'COFFEE',
          name: 'Cà phê',
          parentName: 'Nông sản',
        ),
      );

  @override
  Future<BusinessNeed> ownPost(String companyId, String id) async => posts[id]!;
  @override
  Future<BusinessNeed> savePost(String companyId, String? id, Map<String, Object?> input) async {
    saved.add((id, input));
    final draft = post('draft-${saved.length + 1}', 'DRAFT');
    return posts[draft.businessNeedId] = draft;
  }

  @override
  Future<List<ProductCategoryNode>> productCategories() async => const [
    ProductCategoryNode(
      id: 'farm',
      code: 'FARM',
      name: 'Nông sản',
      children: [ProductCategoryNode(id: 'coffee', code: 'COFFEE', name: 'Cà phê')],
    ),
  ];
  @override
  void clearProductCategoryCache() {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('Reposting a closed post opens the new draft instead of the repost button again', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final repository = _Posts();
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => openOwnPost(context, 'closed-1'),
              child: const Text('Bài của tôi'),
            ),
          ),
        ),
        GoRoute(
          path: '$networkingMyPostsPath/new',
          builder: (_, s) => PostEditorPage(copyFrom: s.uri.queryParameters['copyFrom']),
        ),
        GoRoute(
          path: '$networkingMyPostsPath/:id',
          builder: (_, s) => PostEditorPage(postId: s.pathParameters['id']!),
        ),
      ],
    );
    addTearDown(router.dispose);
    final scope = CommunityScopeBloc(_Community(), 'company-a')..add(CommunityScopeLoadRequested());
    addTearDown(scope.close);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<NetworkingRepository>.value(value: repository),
          RepositoryProvider.value(value: const NetworkingIdentity(companyId: 'company-a')),
        ],
        child: BlocProvider.value(
          value: scope,
          child: MaterialApp.router(routerConfig: router),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bài của tôi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đăng lại'));
    await tester.pumpAndSettle();
    expect(find.text('Đăng bài B2B'), findsOneWidget);
    final form = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(find.text('Lưu bản nháp'), 300, scrollable: form.first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu bản nháp'));
    await tester.pumpAndSettle();

    // One draft, and the business lands on it (to publish it), not on the closed post again.
    expect(repository.saved, hasLength(1));
    expect(repository.saved.single.$1, isNull);
    expect(find.text('Đăng lại'), findsNothing);
    expect(find.text('Quản lý bài đăng'), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is PostEditorPage && w.postId == 'draft-2'),
      findsOneWidget,
    );

    // Back leaves the draft for the page that opened the closed post.
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Bài của tôi'), findsOneWidget);
    expect(find.text('Đăng lại'), findsNothing);
    expect(repository.saved, hasLength(1));
  });
}
