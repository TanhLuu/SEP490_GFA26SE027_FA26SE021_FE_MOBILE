import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/domain/community_repository.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/event/domain/event_repository.dart';
import 'package:bizconnect_mobile/features/event/domain/event_models.dart';
import 'package:bizconnect_mobile/features/home/presentation/bloc/home_upcoming_cubit.dart';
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
    final cubit = HomeUpcomingCubit(_Events(), _Community(), 'tenant');
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.data!.map((item) => item.title), ['Sự kiện mẫu', 'Biểu quyết mẫu']);
    expect(cubit.state.data!.first.flag, 'có phí tham dự');
    expect(cubit.state.data!.first.path, contains('event'));
  });
  test('An unavailable event source still leaves voting activities visible', () async {
    final cubit = HomeUpcomingCubit(_Events()..fail = true, _Community(), 'tenant');
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.data!.single.title, 'Biểu quyết mẫu');
    expect(cubit.state.failure, isNull);
  });
}
