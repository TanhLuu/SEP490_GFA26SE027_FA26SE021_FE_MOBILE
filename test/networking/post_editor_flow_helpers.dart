import 'dart:async';

import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/domain/community_repository.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_repository.dart';
import 'package:bizconnect_mobile/features/networking/presentation/bloc/post_editor_bloc.dart';
import 'package:bizconnect_mobile/features/networking/presentation/networking_identity.dart';
import 'package:bizconnect_mobile/features/networking/presentation/networking_paths.dart';
import 'package:bizconnect_mobile/features/networking/presentation/pages/post_editor_page.dart';
import 'package:bizconnect_mobile/features/networking/presentation/widgets/post_form.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class EditorAssociations implements CommunityRepository {
  @override
  Future<List<CommunityAssociation>> associations(String companyId) async => const [
    CommunityAssociation(tenantId: 'tenant-a', name: 'Hiệp hội A', membershipStatus: 'ACTIVE'),
  ];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

BusinessNeed editorPost(String id, {String status = 'DRAFT', int version = 0, String? title}) =>
    BusinessNeed(
      businessNeedId: id,
      companyId: 'company-a',
      title: title ?? 'Mua cà phê nhân',
      description: 'Cà phê Robusta loại 1',
      needType: 'BUY',
      status: status,
      version: version,
      associationScopeTenantIds: const ['tenant-a'],
      productCategory: const ProductCategorySummary(
        id: 'coffee',
        code: 'COFFEE',
        name: 'Cà phê',
        parentName: 'Nông sản',
      ),
    );

class EditorPosts implements NetworkingRepository {
  final posts = <String, BusinessNeed>{};
  final saves = <(String?, Map<String, Object?>)>[];
  final transitions = <(String, int, String)>[];
  final reads = <String>[];
  AppFailure? activationFailure;
  AppFailure? readFailure;
  bool activationCommittedBeforeFailure = false;
  Completer<void>? saveGate;
  int created = 0;

  @override
  Future<BusinessNeed> ownPost(String companyId, String id) async {
    reads.add(id);
    if (readFailure != null) throw readFailure!;
    return posts[id]!;
  }

  @override
  Future<BusinessNeed> savePost(String companyId, String? id, Map<String, Object?> input) async {
    saves.add((id, Map.of(input)));
    await saveGate?.future;
    final old = id == null ? null : posts[id]!;
    if (old != null && input['expectedVersion'] != old.version) {
      throw const AppFailure(FailureCategory.conflict, code: 'NEED_VERSION_CONFLICT');
    }
    final saved = editorPost(
      id ?? 'draft-${++created}',
      status: old?.status ?? 'DRAFT',
      version: old == null ? 0 : old.version + 1,
      title: input['title']! as String,
    );
    return posts[saved.businessNeedId] = saved;
  }

  @override
  Future<BusinessNeed> transitionPost(String companyId, BusinessNeed post, String action) async {
    transitions.add((post.businessNeedId, post.version, action));
    if (activationFailure != null && !activationCommittedBeforeFailure) throw activationFailure!;
    final old = posts[post.businessNeedId]!;
    if (post.version != old.version) {
      throw const AppFailure(FailureCategory.conflict, code: 'NEED_VERSION_CONFLICT');
    }
    final published = editorPost(
      old.businessNeedId,
      status: 'ACTIVE',
      version: old.version + 1,
      title: old.title,
    );
    posts[published.businessNeedId] = published;
    if (activationFailure != null) throw activationFailure!;
    return published;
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

Future<GoRouter> openEditor(WidgetTester tester, EditorPosts repository, {String? id}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  final route = '$networkingMyPostsPath/${id ?? 'new'}';
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: TextButton(
            onPressed: () => context.push(route),
            child: const Text('Mở trình soạn bài'),
          ),
        ),
      ),
      GoRoute(path: '$networkingMyPostsPath/new', builder: (_, _) => const PostEditorPage()),
      GoRoute(
        path: '$networkingMyPostsPath/:id',
        builder: (_, s) => PostEditorPage(postId: s.pathParameters['id']!),
      ),
    ],
  );
  addTearDown(router.dispose);
  final scope = CommunityScopeBloc(EditorAssociations(), 'company-a')
    ..add(CommunityScopeLoadRequested());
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
  await tester.tap(find.text('Mở trình soạn bài'));
  await tester.pumpAndSettle();
  return router;
}

PostEditorBloc currentEditor(WidgetTester tester) =>
    tester.element(find.byType(PostForm)).read<PostEditorBloc>();

Future<void> tapEditorAction(WidgetTester tester, String label) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  final scroll = find
      .byWidgetPredicate(
        (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
      )
      .first;
  await tester.scrollUntilVisible(find.text(label), 300, scrollable: scroll);
  await Scrollable.ensureVisible(tester.element(find.text(label)), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).hitTestable());
  await tester.pumpAndSettle();
}

Future<void> fillNewPost(WidgetTester tester) async {
  await tester.enterText(find.widgetWithText(TextFormField, 'Tiêu đề'), 'Mua cà phê nhân');
  await tester.enterText(find.widgetWithText(TextFormField, 'Mô tả'), 'Cà phê Robusta loại 1');
  await tapEditorAction(tester, 'Nhóm sản phẩm');
  await tester.tap(find.text('Nông sản').last);
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(DropdownButtonFormField<String>, 'Danh mục sản phẩm'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Cà phê').last);
  await tester.pumpAndSettle();
}

Future<void> editTitle(WidgetTester tester, String title) async {
  final scroll = find
      .byWidgetPredicate(
        (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
      )
      .first;
  final field = find.widgetWithText(TextFormField, 'Tiêu đề');
  await tester.scrollUntilVisible(field, -300, scrollable: scroll);
  await tester.enterText(field, title);
  await tester.pump();
}
