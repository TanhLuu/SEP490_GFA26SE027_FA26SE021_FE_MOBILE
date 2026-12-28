import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/domain/community_repository.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/community_scope_bloc.dart';
import 'package:bizconnect_mobile/features/community/presentation/community_routes.dart';
import 'package:bizconnect_mobile/features/event/domain/event_models.dart';
import 'package:bizconnect_mobile/features/event/domain/event_repository.dart';
import 'package:bizconnect_mobile/features/notification/domain/notification_models.dart';
import 'package:bizconnect_mobile/features/notification/presentation/notification_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _Content implements CommunityRepository, EventRepository {
  final reads = <String>[];
  bool denied = false;
  bool suspended = false;
  bool currentSuspended = false;

  @override
  Future<List<CommunityAssociation>> associations(String companyId) async => [
    CommunityAssociation(
      tenantId: 'hn',
      name: 'Hà Nội',
      membershipStatus: 'ACTIVE',
      associationStatus: suspended ? 'SUSPENDED' : 'ACTIVE',
    ),
    CommunityAssociation(
      tenantId: 'hb',
      name: 'Hòa Bình',
      membershipStatus: 'ACTIVE',
      associationStatus: currentSuspended ? 'SUSPENDED' : 'ACTIVE',
    ),
  ];

  @override
  Future<VotingParticipation> ballot(String tenantId, String sessionId) async {
    reads.add('vote/$tenantId/$sessionId');
    if (denied) throw const AppFailure(FailureCategory.forbidden);
    return VotingParticipation(
      votingSessionId: sessionId,
      title: 'Biểu quyết $tenantId',
      status: 'CLOSED',
      hasVoted: false,
      resultVisibility: 'INTERNAL_ONLY',
      opensAt: DateTime.utc(2026, 10, 1),
      closesAt: DateTime.utc(2026, 11, 1),
      options: const [],
    );
  }

  @override
  Future<SurveyParticipation> survey(String tenantId, String surveyId) async {
    reads.add('survey/$tenantId/$surveyId');
    return SurveyParticipation(
      surveyId: surveyId,
      title: 'Khảo sát $tenantId',
      status: 'CLOSED',
      anonymousResponse: false,
      questions: const [],
    );
  }

  @override
  Future<Article> article(String tenantId, String articleId) async {
    reads.add('article/$tenantId/$articleId');
    return Article(articleId: articleId, title: 'Bài viết $tenantId', body: 'Nội dung');
  }

  @override
  Future<void> readArticle(String tenant, String article) async =>
      reads.add('read/$tenant/$article');

  @override
  Future<EventDetail> event(String tenantId, String eventId) async {
    reads.add('event/$tenantId/$eventId');
    return EventDetail(
      eventId: eventId,
      title: 'Sự kiện $tenantId',
      status: 'CLOSED',
      visibility: 'MEMBERS',
      startsAt: DateTime.utc(2026, 12, 10),
      endsAt: DateTime.utc(2026, 12, 11),
      paymentRequired: false,
    );
  }

  @override
  Future<EventRegistration?> myRegistration(String tenantId, String eventId) async {
    reads.add('registration/$tenantId/$eventId');
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

String _target(String type, {String? tenant = 'HN', String id = 'detail'}) => notificationTarget(
  InAppNotification(
    id: 'notification',
    topicCode: 'topic',
    title: 'Thông báo',
    body: 'Nội dung',
    createdAt: DateTime.utc(2026, 12, 10),
    tenantId: tenant,
    objectType: type,
    objectId: id,
  ),
)!;

void main() {
  late _Content source;
  late CommunityScopeBloc scope;
  late GoRouter router;

  Future<void> open(
    WidgetTester tester,
    String path, {
    bool suspended = false,
    bool currentSuspended = false,
    bool denied = false,
  }) async {
    source = _Content()
      ..suspended = suspended
      ..currentSuspended = currentSuspended
      ..denied = denied;
    router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('Hộp thư')),
        ),
        ...communityRoutes(),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<CommunityRepository>.value(value: source),
          RepositoryProvider<EventRepository>.value(value: source),
        ],
        child: BlocProvider(
          lazy: false,
          create: (_) =>
              scope = CommunityScopeBloc(source, 'company')..add(CommunityScopeLoadRequested()),
          child: MaterialApp.router(routerConfig: router),
        ),
      ),
    );
    await tester.pumpAndSettle();
    scope.add(const CommunityScopeSelectRequested('hb'));
    await tester.pump();
    expect(scope.state.current?.name, 'Hòa Bình');
    router.push(path);
    await tester.pumpAndSettle();
  }

  for (final (type, title, expected) in [
    ('VOTING_SESSION', 'Biểu quyết hn', ['vote/hn/detail']),
    ('SURVEY', 'Khảo sát hn', ['survey/hn/detail']),
    ('ARTICLE', 'Bài viết hn', ['article/hn/detail', 'read/hn/detail']),
    ('EVENT', 'Sự kiện hn', ['event/hn/detail', 'registration/hn/detail']),
  ]) {
    testWidgets('$type notification opens Hà Nội without changing Hòa Bình', (tester) async {
      await open(tester, _target(type));
      expect(find.text(title), findsOneWidget);
      expect(source.reads, expected);
      if (type == 'VOTING_SESSION') expect(find.text('Hà Nội'), findsOneWidget);
      expect(scope.state.selectedTenantId, 'hb');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Hộp thư'), findsOneWidget);
      expect(scope.state.current?.name, 'Hòa Bình');
    });
  }

  testWidgets('without tenantId a legacy route still uses the chosen association', (tester) async {
    await open(tester, _target('VOTING_SESSION', tenant: null));
    expect(source.reads, ['vote/hb/detail']);
  });

  testWidgets('an unknown target cannot fall back to a different association', (tester) async {
    await open(tester, _target('EVENT', tenant: 'not-member'));
    expect(find.text('Không có quyền truy cập'), findsOneWidget);
    expect(source.reads, isEmpty);
    expect(scope.state.selectedTenantId, 'hb');
  });

  testWidgets('a suspended target is blocked and can be rechecked after reactivation', (
    tester,
  ) async {
    await open(tester, _target('ARTICLE'), suspended: true);
    expect(
      find.text('Hiệp hội đang tạm ngưng nên chưa xem được nội dung cộng đồng.'),
      findsOneWidget,
    );
    expect(find.text('Hà Nội'), findsOneWidget);
    expect(source.reads, isEmpty);
    source.suspended = false;
    await tester.tap(find.text('Tải lại'));
    await tester.pumpAndSettle();
    expect(find.text('Bài viết hn'), findsOneWidget);
    expect(scope.state.selectedTenantId, 'hb');
  });

  testWidgets('an inactive current scope does not block an active notification target', (
    tester,
  ) async {
    await open(tester, _target('SURVEY'), currentSuspended: true);
    expect(find.text('Khảo sát hn'), findsOneWidget);
    expect(source.reads, ['survey/hn/detail']);
  });

  testWidgets('participation denied by the association is clearly explained', (tester) async {
    await open(tester, _target('VOTING_SESSION'), denied: true);
    expect(find.textContaining('không có quyền biểu quyết'), findsOneWidget);
    expect(find.text('Gửi phiếu'), findsNothing);
    expect(scope.state.current?.name, 'Hòa Bình');
  });

  test('event links encode the resource and tenant separately', () {
    expect(_target('EVENT', tenant: 'a/b', id: 'e/1'), '/community/events/e%2F1?tenantId=a%2Fb');
    expect(_target('EVENT', tenant: null), '/community/events/detail');
  });
}
