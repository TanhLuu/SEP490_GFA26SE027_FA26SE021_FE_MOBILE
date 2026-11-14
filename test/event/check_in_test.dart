import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/event/domain/event_repository.dart';
import 'package:bizconnect_mobile/features/event/domain/event_models.dart';
import 'package:bizconnect_mobile/features/event/presentation/bloc/venue_check_in_cubit.dart';

class FakeEvents implements EventRepository {
  int calls = 0;
  bool duplicate = false;
  AppFailure? failure;
  @override
  Future<bool> venueCheckIn(String tenantId, String eventId, VenueCode code) async {
    calls++;
    if (failure != null) throw failure!;
    return duplicate;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const tenant = '11111111-1111-1111-1111-111111111111',
      event = '22222222-2222-2222-2222-222222222222';
  const code =
      'cevq1.11111111111111111111111111111111.22222222222222222222222222222222.fixture.signature';
  late FakeEvents repository;
  late VenueCheckInCubit cubit;
  int refreshed = 0;
  setUp(() {
    refreshed = 0;
    repository = FakeEvents();
    cubit = VenueCheckInCubit(
      repository,
      tenant,
      event,
      onCheckedIn: () async {
        refreshed++;
      },
    );
  });
  tearDown(() => cubit.close());
  test('MOB-EVENT-001 [A] business card QR cannot be used as event check-in', () async {
    await cubit.submit('bizconnect:company:v1:$tenant');
    expect(cubit.state.outcome, VenueCheckInOutcome.notVenueCode);
    expect(repository.calls, 0);
  });
  test('MOB-EVENT-002 [A] venue code for another event is rejected before API call', () async {
    await cubit.submit(
      code.replaceFirst('22222222222222222222222222222222', '33333333333333333333333333333333'),
    );
    expect(cubit.state.outcome, VenueCheckInOutcome.otherEvent);
    expect(repository.calls, 0);
  });
  test('MOB-EVENT-003 [N] accepted check-in refreshes attendance on the screen', () async {
    await cubit.submit(code);
    expect(cubit.state.outcome, VenueCheckInOutcome.checkedIn);
    expect(refreshed, 1);
  });
  test('MOB-EVENT-004 [N] server duplicate displays already checked in', () async {
    repository.duplicate = true;
    await cubit.submit(code);
    expect(cubit.state.outcome, VenueCheckInOutcome.alreadyCheckedIn);
  });
  test('MOB-EVENT-005 [A] server failure never displays successful check-in', () async {
    repository.failure = const AppFailure(FailureCategory.forbidden);
    await cubit.submit(code);
    expect(cubit.state.outcome, isNull);
    expect(cubit.state.failure!.category, FailureCategory.forbidden);
    expect(refreshed, 0);
  });
}
