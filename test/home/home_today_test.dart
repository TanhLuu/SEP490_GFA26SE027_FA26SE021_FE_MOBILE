import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/domain/community_repository.dart';
import 'package:bizconnect_mobile/features/event/domain/event_models.dart';
import 'package:bizconnect_mobile/features/event/domain/event_repository.dart';
import 'package:bizconnect_mobile/features/home/domain/today_plan.dart';
import 'package:bizconnect_mobile/features/home/presentation/bloc/home_today_bloc.dart';
import 'package:bizconnect_mobile/features/home/presentation/widgets/today_hero.dart';
import 'package:bizconnect_mobile/features/home/presentation/widgets/today_week.dart';
import 'package:bizconnect_mobile/features/membership/domain/membership_repository.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 11, 14, 10, 30);
DateTime _at(int hour, [int day = 14]) => DateTime(2026, 11, day, hour);

TodayItem _item(TodayKind kind, String title, [DateTime? at]) =>
    TodayItem(kind: kind, title: title, detail: 'chi tiết', path: '/x', at: at);

class _Memberships implements MembershipRepository {
  _Memberships({this.suspended = const {}});
  final Set<String> suspended;

  @override
  Future<AssociationAvailability> readAssociationAvailability(String tenant) async =>
      AssociationAvailability(status: suspended.contains(tenant) ? 'SUSPENDED' : 'ACTIVE');
  @override
  Future<MembershipResultPage<MembershipRecord>> entries(
    String company,
    int page, {
    bool applications = false,
    bool invitations = false,
  }) async => MembershipResultPage(
    applications || invitations
        ? const []
        : const [
            MembershipRecord(tenantId: 't1', tenantName: 'HH Hòa Bình', status: 'ACTIVE'),
            MembershipRecord(
              membershipId: 'm2',
              tenantId: 't2',
              tenantName: 'TanhTest',
              status: 'PENDING_FEE',
              billingInvoiceId: 'inv',
            ),
          ],
    1,
    2,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Events implements EventRepository {
  String? view;
  @override
  Future<CommunityPage<EventSummary>> events(
    String tenant,
    int page, {
    String view = 'upcoming',
  }) async {
    this.view = view;
    return CommunityPage(
      [
        EventSummary(
          eventId: 'e1',
          title: 'Hội thảo xuất khẩu',
          status: 'PUBLISHED',
          visibility: 'MEMBERS',
          startsAt: _at(14),
          paymentRequired: false,
        ),
      ],
      1,
      page,
      20,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Community implements CommunityRepository {
  @override
  Future<CommunityPage<VotingSummary>> votingSessions(
    String tenant,
    int page, {
    String view = 'pending',
  }) async => CommunityPage(
    [VotingSummary(votingSessionId: 'v1', title: 'Bầu BCH', status: 'OPEN', closesAt: _at(17))],
    1,
    page,
    20,
  );

  @override
  Future<CommunityPage<MemberNotice>> notices(String tenant, int page) async => CommunityPage(
    [
      MemberNotice(
        noticeId: 'n-read',
        tenantId: tenant,
        title: 'Lịch nghỉ lễ',
        body: '',
        important: false,
        deliveredAt: _at(8),
        readAt: _at(9),
      ),
      MemberNotice(
        noticeId: 'n-new',
        tenantId: tenant,
        title: 'Đóng hội phí trước 30/11',
        body: '',
        important: true,
        deliveredAt: _at(7),
      ),
    ],
    2,
    page,
    20,
  );

  @override
  Future<CommunityPage<SurveySummary>> surveys(
    String tenant,
    int page, {
    String view = 'pending',
  }) => throw const AppFailure(FailureCategory.network);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Networking implements NetworkingRepository {
  @override
  Future<CommunityPage<Meeting>> meetings(
    String companyId,
    int page, {
    String? status,
    String? view,
    DateTime? from,
    DateTime? to,
  }) async => CommunityPage(
    [
      if (status == 'CONFIRMED')
        Meeting(
          meetingId: 'mt1',
          connectionId: 'c',
          title: 'Gặp Cty An Phát',
          meetingType: 'ONLINE',
          status: 'CONFIRMED',
          version: 1,
          createdByAccountId: 'a',
          startsAt: _at(9),
        ),
    ],
    1,
    page,
    20,
  );

  @override
  Future<CommunityPage<Connection>> connections(
    String companyId,
    int page, {
    String? status,
    String? direction,
    String? keyword,
    String? tenantId,
    bool messaging = false,
  }) async => status == 'CONNECTED'
      ? CommunityPage(
          const [
            Connection(
              connectionId: 'c',
              companyAId: 'company',
              companyBId: 'partner',
              requestedByCompanyId: 'company',
              status: 'CONNECTED',
              version: 1,
              tenantIds: ['T1'],
            ),
          ],
          1,
          page,
          20,
        )
      : CommunityPage(const [], 3, page, 20);

  @override
  Future<CommunityPage<BusinessNeed>> myPosts(
    String companyId,
    int page, {
    String? status,
    String? productCategoryId,
  }) => throw const AppFailure(FailureCategory.network);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'Today reuses 45-second state, supports force, expires, and never shares across blocs',
    () async {
      var now = _now;
      final members = _CountingMemberships();
      final bloc = HomeTodayBloc(companyId: 'company', memberships: members, clock: () => now);
      addTearDown(bloc.close);
      await bloc.ask(HomeTodayLoadRequested());
      final first = members.calls;
      expect(first, greaterThan(0));
      await bloc.ask(HomeTodayLoadRequested());
      expect(members.calls, first);
      await bloc.ask(HomeTodayLoadRequested(force: true));
      expect(members.calls, greaterThan(first));
      final forced = members.calls;
      now = now.add(const Duration(seconds: 46));
      await bloc.ask(HomeTodayLoadRequested());
      expect(members.calls, greaterThan(forced));
      final expired = members.calls;
      final other = HomeTodayBloc(companyId: 'other', memberships: members, clock: () => now);
      addTearDown(other.close);
      await other.ask(HomeTodayLoadRequested());
      expect(members.calls, greaterThan(expired));
    },
  );
  test('Suspended associations contribute no community or tenant tasks to Today', () async {
    final bloc = HomeTodayBloc(
      companyId: 'company',
      memberships: _Memberships(suspended: {'t1', 't2'}),
      events: _Events(),
      community: _Community(),
      networking: _Networking(),
      clock: () => _now,
    );
    addTearDown(bloc.close);
    await bloc.ask(HomeTodayLoadRequested());
    expect(bloc.state.failure, isNull);
    expect(bloc.state.plan.dated.where((item) => item.tenantId != null), isEmpty);
    expect(bloc.state.plan.tasks.where((item) => item.tenantId != null), isEmpty);
    expect(bloc.state.notices, isEmpty);
    expect(bloc.state.memberships, hasLength(2));
    expect(bloc.state.plan.tasks.any((item) => item.kind == TodayKind.connection), isTrue);
  });
  test(
    'The week lists each day in time order; actions put fees, then the open deadlines of today',
    () {
      final plan = TodayPlan.of([
        _item(TodayKind.event, 'Tối', _at(19)),
        _item(TodayKind.meeting, 'Sáng', _at(9)),
        _item(TodayKind.vote, 'Bỏ phiếu', _at(17)),
        _item(TodayKind.survey, 'Khảo sát đã đóng', _at(8)),
        _item(TodayKind.connection, 'Kết nối'),
        _item(TodayKind.fee, 'Hội phí'),
        _item(TodayKind.event, 'Ngày mai', _at(8, 15)),
      ], _now);

      expect(plan.week.first, DateTime(2026, 11, 9));
      expect(plan.week.last, DateTime(2026, 11, 15));
      expect(plan.on(plan.today).map((i) => i.title), [
        'Khảo sát đã đóng',
        'Sáng',
        'Bỏ phiếu',
        'Tối',
      ]);
      expect(plan.actions.map((i) => i.title), ['Hội phí', 'Bỏ phiếu', 'Kết nối']);
      expect(plan.nextAfter(plan.today)?.title, 'Ngày mai');
      expect(plan.nextAfter(DateTime(2026, 11, 15)), isNull);
    },
  );

  test('Home gathers every source and drops only the ones that fail', () async {
    final events = _Events();
    final bloc = HomeTodayBloc(
      companyId: 'company',
      memberships: _Memberships(),
      events: events,
      community: _Community(),
      networking: _Networking(),
      clock: () => _now,
    );
    addTearDown(bloc.close);

    await bloc.ask(HomeTodayLoadRequested());

    final plan = bloc.state.plan;
    expect(bloc.state.failure, isNull);
    expect(events.view, 'registered');
    expect(plan.on(plan.today).map((i) => i.title), [
      'Gặp Cty An Phát',
      'Hội thảo xuất khẩu',
      'Hạn bỏ phiếu: Bầu BCH',
    ]);
    expect(plan.on(plan.today)[1].tenantId, 't1');
    // Every line says where it comes from: the association, or the trade network.
    expect(plan.on(plan.today).map((i) => i.source), ['HH Hòa Bình', 'HH Hòa Bình', 'HH Hòa Bình']);
    expect(bloc.state.notices.map((n) => (n.title, n.source, n.unread)), [
      ('Đóng hội phí trước 30/11', 'HH Hòa Bình', true),
      ('Lịch nghỉ lễ', 'HH Hòa Bình', false),
    ]);
    expect(plan.actions.map((i) => i.source), ['TanhTest', 'HH Hòa Bình', 'Thị trường']);
    expect(plan.actions.map((t) => t.title), [
      'Đóng hội phí',
      'Hạn bỏ phiếu: Bầu BCH',
      '3 yêu cầu kết nối mới',
    ]);
  });

  test('A line is live between its start and end, and over only after its end or deadline', () {
    TodayItem event(DateTime? endsAt) => TodayItem(
      kind: TodayKind.event,
      title: 'Hội thảo',
      detail: 'Sự kiện',
      path: '/x',
      at: _at(10),
      endsAt: endsAt,
    );

    expect(event(_at(12)).timingAt(_at(9)), TodayTiming.upcoming);
    expect(event(_at(12)).timingAt(_now), TodayTiming.live);
    expect(event(_at(12)).timingAt(_at(12)), TodayTiming.ended);
    // A deadline (no end) is over once its moment passes.
    expect(event(null).timingAt(_now), TodayTiming.ended);
    expect(_item(TodayKind.fee, 'Hội phí').timingAt(_now), TodayTiming.upcoming);
  });

  testWidgets('A running event is marked live and not dimmed; a finished one says it ended', (
    tester,
  ) async {
    final plan = TodayPlan.of([
      TodayItem(
        kind: TodayKind.meeting,
        title: 'Gặp sáng',
        detail: 'Lịch hẹn',
        path: '/x',
        at: _at(8),
        endsAt: _at(9),
      ),
      TodayItem(
        kind: TodayKind.event,
        title: 'Hội thảo đang chạy',
        detail: 'Sự kiện',
        path: '/x',
        at: _at(10),
        endsAt: _at(12),
      ),
    ], _now);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(children: [TodayWeek(plan: plan)]),
        ),
      ),
    );

    expect(find.text('Đang diễn ra'), findsOneWidget);
    expect(find.text('→ 12:00'), findsOneWidget);
    expect(find.text('đã kết thúc'), findsOneWidget);
    expect(find.text('đã qua'), findsNothing);
    final dimmed = tester.widgetList<Opacity>(find.byType(Opacity)).map((o) => o.opacity);
    expect(dimmed, [.5, 1]);
  });

  testWidgets('The hero shows the next action; the week shows the chosen day or what is next', (
    tester,
  ) async {
    final plan = TodayPlan.of([
      _item(TodayKind.meeting, 'Gặp Cty An Phát', _at(9)),
      _item(TodayKind.event, 'Hội thảo XK', _at(14, 17)),
      _item(TodayKind.fee, 'Đóng hội phí HH Hòa Bình'),
    ], _now);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              TodayHero(name: 'Test', actions: plan.actions),
              TodayWeek(plan: plan),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Xin chào, Test'), findsOneWidget);
    expect(find.text('1 việc cần làm'), findsOneWidget);
    expect(find.text('Thanh toán hội phí'), findsOneWidget);
    expect(find.text('09:00'), findsOneWidget);
    expect(find.text('đã qua'), findsOneWidget);

    await tester.tap(find.text('15'));
    await tester.pump();
    expect(
      find.textContaining('Thứ Ba 17/11, 14:00 · Hội thảo XK', findRichText: true),
      findsOneWidget,
    );

    await tester.tap(find.text('13'));
    await tester.pump();
    expect(
      find.textContaining('Thứ Bảy 14/11, 09:00 · Gặp Cty An Phát', findRichText: true),
      findsOneWidget,
    );
  });
}

class _CountingMemberships extends _Memberships {
  int calls = 0;
  @override
  Future<MembershipResultPage<MembershipRecord>> entries(
    String company,
    int page, {
    bool applications = false,
    bool invitations = false,
  }) {
    calls++;
    return super.entries(company, page, applications: applications, invitations: invitations);
  }
}
