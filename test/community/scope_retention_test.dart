import 'dart:async';

import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/domain/community_repository.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/community_blocs.dart';
import 'package:bizconnect_mobile/features/community/presentation/widgets/community_scope_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

const _associations = [
  CommunityAssociation(tenantId: 'a', name: 'Hiệp hội A', membershipStatus: 'ACTIVE'),
  CommunityAssociation(tenantId: 'b', name: 'Hiệp hội B', membershipStatus: 'ACTIVE'),
];

class _Repository implements CommunityRepository {
  Completer<List<CommunityAssociation>>? pending;
  @override
  Future<List<CommunityAssociation>> associations(String companyId) async =>
      pending == null ? _associations : await pending!.future;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// Local state represents any feature's filter, unsent form and scroll position.
class _Page extends StatefulWidget {
  const _Page(this.tenant);
  final String tenant;
  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  final draft = TextEditingController();
  final scroll = ScrollController();
  @override
  void dispose() {
    draft.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListView(
      controller: scroll,
      children: [
        TextField(controller: draft),
        for (var i = 0; i < 50; i++) ListTile(title: Text('${widget.tenant} - $i')),
      ],
    ),
  );
}

void main() {
  late _Repository repository;
  late CommunityScopeBloc scope;
  setUp(() {
    repository = _Repository();
  });
  tearDown(() => scope.close());

  Future<void> mount(WidgetTester tester, [CommunityScopeBloc? replacement]) async {
    if (replacement == null) {
      scope = CommunityScopeBloc(repository, 'company')..add(CommunityScopeLoadRequested());
      await tester.pump();
    }
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: BlocProvider.value(
          value: replacement ?? scope,
          child: CommunityScopeGate(title: 'Cộng đồng', child: (_, a) => _Page(a.tenantId)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  _PageState page(WidgetTester tester) => tester.state<_PageState>(find.byType(_Page));

  testWidgets('refresh and a recoverable failure preserve page, draft and scroll', (tester) async {
    await mount(tester);
    final before = page(tester);
    await tester.enterText(find.byType(TextField), 'Bản nháp chưa gửi');
    FocusManager.instance.primaryFocus?.unfocus();
    before.scroll.jumpTo(500);
    repository.pending = Completer<List<CommunityAssociation>>();
    scope.add(CommunityScopeLoadRequested());
    await tester.pump();
    await tester.pump();
    expect(page(tester), same(before));
    expect(
      tester.widgetList<AbsorbPointer>(find.byType(AbsorbPointer)).any((w) => w.absorbing),
      isTrue,
    );
    repository.pending!.completeError(const AppFailure(FailureCategory.network));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(page(tester), same(before));
    expect(scope.state.current?.tenantId, 'a');
    repository.pending = Completer<List<CommunityAssociation>>();
    scope.add(CommunityScopeLoadRequested());
    await tester.pump();
    repository.pending!.complete(_associations);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(page(tester), same(before));
    expect(before.draft.text, 'Bản nháp chưa gửi');
    expect(before.scroll.offset, closeTo(500, 1));
    expect(tester.widget<AbsorbPointer>(find.byType(AbsorbPointer).last).absorbing, isFalse);
  });

  testWidgets('confirmed membership removal disposes cached page', (tester) async {
    await mount(tester);
    final before = page(tester);
    repository.pending = Completer<List<CommunityAssociation>>();
    scope.add(CommunityScopeLoadRequested());
    await tester.pump();
    repository.pending!.complete([]);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byType(_Page), findsNothing);
    expect(before.mounted, isFalse);
  });

  for (final category in [FailureCategory.unauthorized, FailureCategory.forbidden]) {
    testWidgets('$category discards cached associations and page', (tester) async {
      await mount(tester);
      final before = page(tester);
      repository.pending = Completer<List<CommunityAssociation>>();
      scope.add(CommunityScopeLoadRequested());
      await tester.pump();
      repository.pending!.completeError(AppFailure(category));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(scope.state.associations, isEmpty);
      expect(find.byType(_Page), findsNothing);
      expect(before.mounted, isFalse);
    });
  }

  testWidgets('switching tenant or account never carries over a private draft', (tester) async {
    await mount(tester);
    final before = page(tester);
    await tester.enterText(find.byType(TextField), 'Nội dung riêng của A');
    scope.add(const CommunityScopeSelectRequested('b'));
    await tester.pumpAndSettle();
    expect(page(tester), isNot(same(before)));
    expect(page(tester).draft.text, isEmpty);
    expect(before.mounted, isFalse);
    final second = page(tester);
    await tester.enterText(find.byType(TextField), 'Nội dung tài khoản cũ');
    final other = CommunityScopeBloc(_Repository(), 'other-company');
    addTearDown(() => other.close());
    await other.ask(CommunityScopeLoadRequested());
    other.add(const CommunityScopeSelectRequested('b'));
    await tester.pump();
    await tester.pump();
    await mount(tester, other);
    expect(page(tester), isNot(same(second)));
    expect(page(tester).draft.text, isEmpty);
  });
}
