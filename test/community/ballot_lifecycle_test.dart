import 'dart:async';

import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/ballot_bloc.dart';
import 'package:bizconnect_mobile/features/community/presentation/widgets/community_ballot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'participation_fake.dart';

VotingParticipation _session({
  String status = 'CLOSED',
  String? visibility = 'PUBLISHED_AFTER_CLOSE',
  String? closedAt,
  bool published = false,
  bool voted = false,
}) => VotingParticipation.fromJson({
  'votingSessionId': 'vote-a',
  'title': 'Kế hoạch hoạt động 2027',
  'status': status,
  'hasVoted': voted,
  'opensAt': '2026-10-29T00:00:00Z',
  'closesAt': '2026-10-29T12:00:02Z',
  'closedAt': ?closedAt,
  'resultVisibility': ?visibility,
  if (published) 'publishedAt': '2026-10-29T11:00:00Z',
  if (status == 'CANCELLED') 'cancellationReason': 'Cần họp lại.',
  if (status == 'CLOSED') 'closeReason': 'Đã hết thời gian họp.',
  'options': [
    {'votingOptionId': 'option-a', 'optionText': 'Đồng ý', 'sortOrder': 1},
  ],
});

void main() {
  late FakeCommunity repository;
  late BallotBloc bloc;

  setUp(() => repository = FakeCommunity());

  Future<void> show(WidgetTester tester, VotingParticipation initial) async {
    repository.ballotData = initial;
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) =>
              bloc = BallotBloc(repository, 'tenant-a', 'vote-a', clock: () => repository.now)
                ..add(const BallotLoadRequested()),
          child: CommunityBallot(associationName: 'Hà Nội', clock: () => repository.now),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> rejectWhileConfirming(WidgetTester tester, VotingParticipation updated) async {
    await show(tester, _session(status: 'OPEN'));
    expect(find.text('Phiên biểu quyết đang diễn ra.'), findsOneWidget);
    expect(repository.resultReads, 0);
    await tester.tap(find.text('Đồng ý'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gửi phiếu'));
    await tester.pumpAndSettle();
    repository.failure = const AppFailure(FailureCategory.conflict);
    repository.ballotData = updated;
    await tester.tap(find.text('Bỏ phiếu'));
    await tester.pumpAndSettle();
    expect(bloc.state.failure, isNull);
    expect(bloc.state.selectedOptionId, isNull);
    expect(bloc.state.votedNow, isFalse);
    expect(repository.ballotReads, 2);
    expect(repository.voteCalls, 1);
    expect(find.text('Gửi phiếu'), findsNothing);
  }

  testWidgets('closing while confirming shows no vote plus the reason and unpublished state', (
    tester,
  ) async {
    await rejectWhileConfirming(tester, _session(closedAt: '2026-10-29T10:00:00Z'));
    expect(find.textContaining('Đã đóng lúc 17:00 29/10/2026'), findsOneWidget);
    expect(find.textContaining('Dự kiến đóng lúc 19:00 29/10/2026'), findsOneWidget);
    expect(find.text('Phiên biểu quyết đã đóng'), findsOneWidget);
    expect(find.textContaining('Bạn chưa bỏ phiếu trong phiên này.'), findsOneWidget);
    expect(find.textContaining('Đã hết thời gian họp.'), findsOneWidget);
    expect(find.text('Doanh nghiệp đã bỏ phiếu'), findsNothing);
    expect(find.text('Hiệp hội chưa công bố kết quả.'), findsOneWidget);
    expect(repository.resultReads, 0);
  });

  testWidgets(
    'cancelled while confirming hides choices and results even with publication metadata',
    (tester) async {
      await rejectWhileConfirming(tester, _session(status: 'CANCELLED', published: true));
      expect(find.textContaining('Cần họp lại.'), findsOneWidget);
      expect(find.textContaining('Đóng lúc'), findsNothing);
      expect(find.text('Đồng ý'), findsNothing);
      expect(find.text('Doanh nghiệp đã bỏ phiếu'), findsNothing);
      expect(find.text('Kết quả đã công bố'), findsNothing);
      expect(repository.resultReads, 0);
    },
  );

  testWidgets('another device voted and results are internal', (tester) async {
    await rejectWhileConfirming(tester, _session(visibility: 'INTERNAL_ONLY', voted: true));
    expect(find.text('Doanh nghiệp đã bỏ phiếu'), findsOneWidget);
    expect(find.text('Kết quả chỉ dành cho ban quản trị hiệp hội.'), findsOneWidget);
    expect(find.textContaining('Bạn chưa bỏ phiếu'), findsNothing);
    expect(repository.resultReads, 0);
  });

  testWidgets('published results show turnout for a closed session', (tester) async {
    await show(tester, _session(published: true, voted: true));
    await tester.scrollUntilVisible(find.text('Tỷ lệ tham gia: 70.0%'), 180);
    expect(find.text('Kết quả đã công bố'), findsOneWidget);
    expect(repository.resultReads, 1);
  });

  testWidgets(
    'an older API still supports published results and handles a missing result neutrally',
    (tester) async {
      repository.resultFailure = const AppFailure(FailureCategory.notFound);
      await show(tester, _session(visibility: null));
      expect(find.textContaining('Đóng lúc 19:00 29/10/2026 (dự kiến)'), findsOneWidget);
      expect(find.textContaining('Đã đóng lúc'), findsNothing);
      expect(find.text('Hiện chưa có kết quả để hiển thị.'), findsOneWidget);
      expect(find.text('Hiệp hội chưa công bố kết quả.'), findsNothing);
      repository.resultFailure = null;
      bloc.add(const BallotLoadRequested());
      await tester.pump();
      await tester.pumpAndSettle();
      expect(bloc.state.results?.turnoutPercentage, 70);
      expect(repository.resultReads, 2);
    },
  );

  testWidgets('a result outage retains the closed ballot and offers a retry', (tester) async {
    repository.resultFailure = const AppFailure(FailureCategory.network);
    await show(tester, _session(published: true));
    expect(find.text('Phiên biểu quyết đã đóng'), findsOneWidget);
    repository.resultFailure = null;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(bloc.state.results?.totalVotesCast, 7);
    expect(repository.voteCalls, 0);
  });

  testWidgets('a timeout at closing never claims the vote failed or resends it', (tester) async {
    await show(tester, _session(status: 'OPEN'));
    repository.failure = const AppFailure(FailureCategory.network);
    bloc.add(const BallotChooseRequested('option-a'));
    bloc.add(BallotCastRequested());
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.textContaining('Chưa thể xác nhận phiếu'), findsOneWidget);
    expect(find.text('Gửi phiếu'), findsNothing);
    expect(tester.widget<RadioGroup<String>>(find.byType(RadioGroup<String>)).groupValue, isNull);
    bloc.add(BallotCastRequested());
    repository.readFailure = const AppFailure(FailureCategory.network);
    repository.now = repository.ballotData.closesAt;
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Phiên biểu quyết đã đóng'), findsOneWidget);
    expect(find.textContaining('Bạn chưa bỏ phiếu'), findsNothing);
    expect(find.text('Doanh nghiệp đã bỏ phiếu'), findsNothing);
    expect(repository.ballotReads, 2);
    repository.readFailure = null;
    repository.ballotData = _session(voted: true);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Doanh nghiệp đã bỏ phiếu'), findsOneWidget);
    expect(bloc.state.selectedOptionId, isNull);
    expect(repository.ballotReads, 3);
    expect(repository.voteCalls, 1);
  });

  testWidgets('the deadline checks once and a pull can fetch results after a late close', (
    tester,
  ) async {
    await show(tester, _session(status: 'OPEN'));
    expect(find.text('Gửi phiếu'), findsOneWidget);
    await tester.tap(find.text('Đồng ý'));
    await tester.pumpAndSettle();
    final options = find.byType(RadioGroup<String>);
    expect(tester.widget<RadioGroup<String>>(options).groupValue, 'option-a');
    repository.now = repository.ballotData.closesAt;
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Gửi phiếu'), findsNothing);
    expect(tester.widget<RadioGroup<String>>(options).groupValue, isNull);
    expect(repository.voteCalls, 0);
    expect(find.text('Phiên biểu quyết đã đóng'), findsOneWidget);
    expect(find.textContaining('Bạn chưa bỏ phiếu'), findsOneWidget);
    expect(find.textContaining('Kéo xuống để kiểm tra kết quả.'), findsOneWidget);
    expect(repository.ballotReads, 2);
    expect(repository.resultReads, 0);
    await tester.pump(const Duration(minutes: 2));
    expect(repository.ballotReads, 2);
    repository.ballotData = _session(published: true);
    await tester.drag(find.byType(ListView), const Offset(0, 350));
    await tester.pumpAndSettle();
    expect(repository.ballotReads, 3);
    expect(repository.resultReads, 1);
    expect(bloc.state.results?.turnoutPercentage, 70);
    expect(repository.voteCalls, 0);
  });

  testWidgets('the deadline loads published results with no duplicate on resume', (tester) async {
    await show(tester, _session(status: 'OPEN', voted: true));
    repository.now = repository.ballotData.closesAt;
    repository.ballotData = _session(
      published: true,
      voted: true,
      closedAt: '2026-10-29T12:00:08Z',
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.textContaining('Đã đóng lúc 19:00 29/10/2026'), findsOneWidget);
    expect(find.textContaining('Dự kiến đóng lúc'), findsNothing);
    await tester.scrollUntilVisible(find.text('Tỷ lệ tham gia: 70.0%'), 180);
    expect(find.text('Kết quả đã công bố'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(minutes: 5));
    expect(repository.ballotReads, 2);
    expect(repository.resultReads, 1);
  });

  testWidgets('a deadline in the background is checked once on resume', (tester) async {
    await show(tester, _session(status: 'OPEN'));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    repository.now = repository.ballotData.closesAt;
    repository.ballotData = _session(visibility: 'INTERNAL_ONLY');
    await tester.pump(const Duration(seconds: 10));
    expect(repository.ballotReads, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Kết quả chỉ dành cho ban quản trị hiệp hội.'), findsOneWidget);
    expect(repository.ballotReads, 2);
    expect(repository.resultReads, 0);
  });

  testWidgets('a pull in progress at closing counts as the deadline check', (tester) async {
    await show(tester, _session(status: 'OPEN'));
    final pending = Completer<void>();
    repository.pendingBallot = pending.future;
    await tester.drag(find.byType(ListView), const Offset(0, 350));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(repository.ballotReads, 2);
    repository.now = repository.ballotData.closesAt;
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Gửi phiếu'), findsNothing);
    pending.complete();
    await tester.pumpAndSettle();
    expect(repository.ballotReads, 2);
    expect(repository.resultReads, 0);
  });

  for (final conflict in [false, true]) {
    testWidgets('the deadline waits for a pending vote, conflict=$conflict', (tester) async {
      await show(tester, _session(status: 'OPEN'));
      final pending = Completer<void>();
      repository.pendingVote = pending.future;
      bloc.add(const BallotChooseRequested('option-a'));
      bloc.add(BallotCastRequested());
      await tester.pump();
      repository.now = repository.ballotData.closesAt;
      await tester.pump(const Duration(seconds: 2));
      expect(repository.ballotReads, 1);
      expect(find.textContaining('Bạn chưa bỏ phiếu'), findsNothing);
      if (conflict) repository.failure = const AppFailure(FailureCategory.conflict);
      repository.ballotData = _session(published: true, voted: !conflict);
      pending.complete();
      await tester.pumpAndSettle();
      expect(bloc.state.ballot?.hasVoted, !conflict);
      expect(repository.voteCalls, 1);
      expect(repository.ballotReads, 2);
      expect(repository.resultReads, 1);
    });
  }

  testWidgets('pull to refresh preserves an unsent option until the next device votes', (
    tester,
  ) async {
    await show(tester, _session(status: 'OPEN'));
    await tester.tap(find.text('Đồng ý'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 350));
    await tester.pumpAndSettle();
    expect(bloc.state.selectedOptionId, 'option-a');
    repository.ballotData = _session(status: 'OPEN', voted: true);
    await tester.drag(find.byType(ListView), const Offset(0, 350));
    await tester.pumpAndSettle();
    expect(bloc.state.selectedOptionId, isNull);
    expect(find.text('Doanh nghiệp đã bỏ phiếu'), findsOneWidget);
    expect(repository.ballotReads, 3);
    expect(repository.voteCalls, 0);
  });
}
