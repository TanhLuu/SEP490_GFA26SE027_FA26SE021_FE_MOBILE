import 'package:bizconnect_mobile/core/bloc/load_bloc.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/domain/community_repository.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/event/domain/event_repository.dart';
import 'package:bizconnect_mobile/features/event/domain/event_models.dart';
import 'package:bizconnect_mobile/features/home/presentation/bloc/home_upcoming_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _Events implements EventRepository {
  bool fail = false;
  @override
  Future<CommunityPage<EventSummary>> events(
    String tenant,
    int page, {
    String view = 'upcoming',
  }) async {
    if (fail) throw const AppFailure(FailureCategory.network);
    return CommunityPage(
      [
        EventSummary(
          eventId: 'event',
          title: 'Sự kiện mẫu',
          status: 'PUBLISHED',
          visibility: 'MEMBERS',
          startsAt: DateTime.utc(2030),
          paymentRequired: true,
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
    [
      VotingSummary(
        votingSessionId: 'vote',
        title: 'Biểu quyết mẫu',
        status: 'OPEN',
        closesAt: DateTime.utc(2030, 2),
      ),
    ],
    1,
    page,
    20,
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('Home aggregates events and votes with their existing destinations', () async {
    final bloc = HomeUpcomingBloc(_Events(), _Community(), 'tenant');
    addTearDown(bloc.close);
    bloc.add(LoadRequested());
    await pumpEventQueue();
    expect(bloc.state.data!.map((item) => item.title), ['Sự kiện mẫu', 'Biểu quyết mẫu']);
    expect(bloc.state.data!.first.flag, 'có phí tham dự');
    expect(bloc.state.data!.first.path, contains('event'));
  });
  test('An unavailable event source still leaves voting activities visible', () async {
    final bloc = HomeUpcomingBloc(_Events()..fail = true, _Community(), 'tenant');
    addTearDown(bloc.close);
    bloc.add(LoadRequested());
    await pumpEventQueue();
    expect(bloc.state.data!.single.title, 'Biểu quyết mẫu');
    expect(bloc.state.failure, isNull);
  });
}
