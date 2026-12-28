import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/core/bloc/load_bloc.dart';
import 'package:bizconnect_mobile/core/bloc/paged_bloc.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/domain/community_repository.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/community_blocs.dart';
import 'package:bizconnect_mobile/features/community/presentation/widgets/community_scope_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

const inactive = AppFailure(FailureCategory.forbidden, code: 'TENANT_NOT_ACTIVE', statusCode: 403);

class _Associations implements CommunityRepository {
  String status = 'ACTIVE';
  @override
  Future<List<CommunityAssociation>> associations(String companyId) async => [
    CommunityAssociation(
      tenantId: 'tenant',
      name: 'Hiệp hội A',
      membershipStatus: 'ACTIVE',
      associationStatus: status,
    ),
  ];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('Revoked tenant content is discarded after a detail reload', () async {
    var allowed = true;
    final bloc = LoadBloc<String>(() async {
      if (!allowed) throw inactive;
      return 'Nội dung cũ';
    });
    addTearDown(bloc.close);
    await bloc.ask(LoadRequested());
    expect(bloc.state.data, 'Nội dung cũ');
    allowed = false;
    await bloc.ask(LoadRequested());
    expect(bloc.state.data, isNull);
    expect(bloc.state.failure?.code, 'TENANT_NOT_ACTIVE');
  });

  test('Revoked tenant rows are discarded instead of retaining a previous page', () async {
    var allowed = true;
    final bloc = PagedBloc<String>((page) async {
      if (!allowed) throw inactive;
      return CommunityPage(['Nội dung cũ'], 2, page, 1);
    });
    addTearDown(bloc.close);
    await bloc.ask(PageRefreshRequested());
    expect(bloc.state.items, ['Nội dung cũ']);
    allowed = false;
    await bloc.ask(PageRefreshRequested());
    expect(bloc.state.items, isEmpty);
    expect(bloc.state.hasMore, isFalse);
    expect(bloc.state.failure?.code, 'TENANT_NOT_ACTIVE');
  });

  testWidgets('Suspension replaces community content and restoration makes it available again', (
    tester,
  ) async {
    final repository = _Associations();
    final scope = CommunityScopeBloc(repository, 'company');
    addTearDown(() => scope.close().ignore());
    scope.add(CommunityScopeLoadRequested());
    await tester.pump();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.forBrightness(Brightness.light),
        home: BlocProvider.value(
          value: scope,
          child: CommunityScopeGate(
            title: 'Tin tức',
            child: (_, _) => const Scaffold(body: Text('Nội dung cộng đồng')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Nội dung cộng đồng'), findsOneWidget);
    repository.status = 'SUSPENDED';
    scope.add(CommunityScopeLoadRequested());
    await tester.pumpAndSettle();
    expect(find.text('Nội dung cộng đồng'), findsNothing);
    expect(
      find.text('Hiệp hội đang tạm ngưng nên chưa xem được nội dung cộng đồng.'),
      findsOneWidget,
    );
    repository.status = 'ACTIVE';
    await tester.tap(find.text('Tải lại'));
    await tester.pumpAndSettle();
    expect(find.text('Nội dung cộng đồng'), findsOneWidget);
  });
}
