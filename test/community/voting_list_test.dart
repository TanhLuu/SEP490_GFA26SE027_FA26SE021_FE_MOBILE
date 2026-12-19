import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/domain/community_repository.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/community_scope_bloc.dart';
import 'package:bizconnect_mobile/features/community/presentation/pages/voting_list_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _Sessions implements CommunityRepository {
  final requests = <String>[];
  DateTime deadline = DateTime.utc(2026, 12, 20, 10);
  DateTime? opensAt;
  DateTime now = DateTime.utc(2026, 12, 20, 9, 59, 55);

  @override
  Future<List<CommunityAssociation>> associations(String companyId) async => const [
    CommunityAssociation(tenantId: 'hn', name: 'Hà Nội', membershipStatus: 'ACTIVE'),
  ];

  VotingSummary session(
    String title, {
    bool voted = false,
    String status = 'OPEN',
    DateTime? closedAt,
  }) => VotingSummary.fromJson({
    'votingSessionId': title,
    'title': title,
    'status': status,
    'hasVoted': voted,
    'opensAt': '2026-12-01T00:00:00Z',
    'closesAt': deadline.toIso8601String(),
    'closedAt': ?closedAt?.toIso8601String(),
  });

  @override
  Future<CommunityPage<VotingSummary>> votingSessions(
    String tenantId,
    int page, {
    String view = 'pending',
  }) async {
    requests.add(view);
    final items = [
      if (view == 'pending' &&
          now.isBefore(deadline) &&
          (opensAt == null || !now.isBefore(opensAt!)))
        session('Hội phí'),
      if (view == 'voted') session('Kế hoạch', voted: true),
      if (view == 'closed') ...[
        if (!now.isBefore(deadline)) session('Hội phí'),
        session('Đào tạo', status: 'CLOSED', closedAt: deadline.subtract(const Duration(hours: 2))),
        session('Bầu ban chấp hành', status: 'CANCELLED'),
      ],
    ];
    return CommunityPage(items, items.length, page, 20);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Sessions source;
  Future<void> show(WidgetTester tester, {DateTime? opensAt}) async {
    source = _Sessions()..opensAt = opensAt;
    if (opensAt != null) source.deadline = opensAt.add(const Duration(minutes: 1));
    await tester.pumpWidget(
      RepositoryProvider<CommunityRepository>.value(
        value: source,
        child: BlocProvider(
          create: (_) => CommunityScopeBloc(source, 'company')..add(CommunityScopeLoadRequested()),
          child: MaterialApp(home: VotingListPage(clock: () => source.now)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> select(WidgetTester tester, String from, String to) async {
    await tester.tap(find.text(from));
    await tester.pumpAndSettle();
    await tester.tap(find.text(to).last);
    await tester.pumpAndSettle();
  }

  testWidgets('an empty pending list refreshes when a scheduled voting starts', (tester) async {
    final opensAt = DateTime.utc(2026, 12, 20, 9, 59, 55).add(const Duration(seconds: 15));
    await show(tester, opensAt: opensAt);
    expect(find.text('Hội phí'), findsNothing);
    expect(source.requests, ['pending']);

    source.now = opensAt;
    await tester.pump(const Duration(seconds: 15));
    await tester.pumpAndSettle();

    expect(find.text('Hội phí'), findsOneWidget);
    expect(source.requests, ['pending', 'pending']);
  });

  testWidgets('the current voted view changes label even when the database still says OPEN', (
    tester,
  ) async {
    await show(tester);
    expect(find.textContaining('Đang mở · Chưa bỏ phiếu'), findsOneWidget);
    expect(find.textContaining('Đóng lúc 17:00 20/12/2026 (dự kiến)'), findsOneWidget);
    await select(tester, 'Chờ bỏ phiếu', 'Đã bỏ phiếu');
    expect(find.textContaining('Đang mở · Đã bỏ phiếu'), findsOneWidget);
    source.now = source.deadline;
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.textContaining('Đã kết thúc · Đã bỏ phiếu'), findsOneWidget);
    expect(source.requests, ['pending', 'voted']);
    await tester.pump(const Duration(minutes: 5));
    expect(source.requests, ['pending', 'voted']);
  });

  testWidgets('early closure shows the actual time first and retains the original schedule', (
    tester,
  ) async {
    await show(tester);
    await select(tester, 'Chờ bỏ phiếu', 'Đã kết thúc');
    expect(find.text('Đào tạo'), findsOneWidget);
    expect(
      find.text(
        'Đã kết thúc · Chưa bỏ phiếu\nĐã đóng lúc 15:00 20/12/2026\nDự kiến đóng lúc 17:00 20/12/2026',
      ),
      findsOneWidget,
    );
    expect(find.text('Đã hủy'), findsOneWidget);
  });

  testWidgets('a hidden voting list waits for the user to come back before refreshing', (
    tester,
  ) async {
    await show(tester);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('Chi tiết'))));
    await tester.pumpAndSettle();
    source.now = source.deadline;
    await tester.pump(const Duration(seconds: 5));
    expect(source.requests, ['pending']);
    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.text('Hội phí'), findsNothing);
    expect(source.requests, ['pending', 'pending']);
  });

  testWidgets('a deadline moves open sessions out of pending and invalidates cached history', (
    tester,
  ) async {
    await show(tester);
    await select(tester, 'Chờ bỏ phiếu', 'Đã kết thúc');
    expect(find.text('Đã hủy'), findsOneWidget);
    expect(find.text('Hội phí'), findsNothing);
    await select(tester, 'Đã kết thúc', 'Chờ bỏ phiếu');
    expect(source.requests, ['pending', 'closed']);
    source.now = source.deadline;
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Hội phí'), findsNothing);
    expect(source.requests, ['pending', 'closed', 'pending']);
    await select(tester, 'Chờ bỏ phiếu', 'Đã kết thúc');
    expect(find.text('Hội phí'), findsOneWidget);
    expect(
      find.textContaining('Đã kết thúc · Chưa bỏ phiếu\nĐóng lúc 17:00 20/12/2026 (dự kiến)'),
      findsOneWidget,
    );
    expect(find.text('Đã hủy'), findsOneWidget);
    expect(source.requests, ['pending', 'closed', 'pending', 'closed']);
  });

  testWidgets('resuming past a deadline reconciles the list only once', (tester) async {
    await show(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    source.now = source.deadline.add(const Duration(minutes: 1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Hội phí'), findsNothing);
    expect(source.requests, ['pending', 'pending']);
    await tester.pump(const Duration(seconds: 14));
    expect(source.requests, ['pending', 'pending']);
    // The empty pending list is then polled for scheduled votings; the deadline itself is not reloaded again.
    await tester.pump(const Duration(seconds: 1));
    expect(source.requests, ['pending', 'pending', 'pending']);
  });
}
