import 'package:bizconnect_mobile/features/community/community_api.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/domain/community_repository.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_repository.dart';
import 'package:bizconnect_mobile/features/networking/domain/trade_details.dart';
import 'package:bizconnect_mobile/features/networking/presentation/networking_identity.dart';
import 'package:bizconnect_mobile/features/networking/presentation/networking_paths.dart';
import 'package:bizconnect_mobile/features/networking/presentation/bloc/post_editor_bloc.dart';
import 'package:bizconnect_mobile/features/networking/presentation/pages/post_editor_page.dart';
import 'package:bizconnect_mobile/features/networking/presentation/pages/post_pages_helpers.dart';
import 'package:bizconnect_mobile/features/networking/presentation/widgets/post_form.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'post_editor_flow_helpers.dart' show tapEditorAction;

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
    final draft = post(
      id ?? 'draft-${saved.length + 1}',
      'DRAFT',
      version: id == null ? 1 : posts[id]!.version + 1,
    );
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
    var returnedToList = false;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () async {
                await openOwnPost(context, 'closed-1');
                returnedToList = true;
              },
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
    await tapEditorAction(tester, 'Lưu bản nháp');

    // The same editor now manages the new draft instead of returning to the closed source.
    expect(repository.saved, hasLength(1));
    expect(repository.saved.single.$1, isNull);
    expect(find.text('Đăng lại'), findsNothing);
    expect(find.text('Quản lý bài đăng'), findsOneWidget);
    final editor = tester.element(find.byType(PostForm)).read<PostEditorBloc>();
    expect(editor.state.result?.businessNeedId, 'draft-2');
    expect(editor.state.result?.status, 'DRAFT');

    await tapEditorAction(tester, 'Lưu bản nháp');
    expect(repository.saved, hasLength(2));
    expect(repository.saved.last.$1, 'draft-2');
    expect(repository.saved.last.$2['expectedVersion'], 1);
    expect(editor.state.result?.version, 2);
    expect(repository.posts['closed-1']?.status, 'CLOSED');

    // Back leaves the draft for the page that opened the closed post.
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Bài của tôi'), findsOneWidget);
    expect(returnedToList, isTrue);
    expect(find.text('Đăng lại'), findsNothing);
    expect(repository.saved, hasLength(2));
  });
}
