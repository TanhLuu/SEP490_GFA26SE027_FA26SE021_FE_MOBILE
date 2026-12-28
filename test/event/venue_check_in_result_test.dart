import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/features/event/domain/event_models.dart';
import 'package:bizconnect_mobile/features/event/domain/event_repository.dart';
import 'package:bizconnect_mobile/features/event/presentation/bloc/event_detail_bloc.dart';
import 'package:bizconnect_mobile/features/event/presentation/bloc/venue_check_in_bloc.dart';
import 'package:bizconnect_mobile/features/event/presentation/widgets/event_registration_card.dart';
import 'package:bizconnect_mobile/features/event/presentation/widgets/event_venue_scan_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

const _tenant = '11111111-1111-1111-1111-111111111111';
const _eventId = '22222222-2222-2222-2222-222222222222';
const _code =
    'cevq1.11111111111111111111111111111111.22222222222222222222222222222222.fixture.signature';

class _Events implements EventRepository {
  bool duplicate = false;
  @override
  Future<bool> venueCheckIn(String tenantId, String eventId, VenueCode code) async => duplicate;

  // The accepted scan reloads the event screen.
  @override
  Future<EventDetail> event(String tenantId, String eventId) async =>
      _event(startsAt: DateTime.now().subtract(const Duration(minutes: 5)));

  @override
  Future<EventRegistration?> myRegistration(String tenantId, String eventId) async => _registration;

  @override
  Future<AttendanceRecord?> myAttendance(String tenantId, String eventId) async =>
      AttendanceRecord(DateTime.now(), 'QR');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

EventDetail _event({required DateTime startsAt}) => EventDetail(
  eventId: _eventId,
  title: 'Hội thảo',
  status: 'OPEN',
  visibility: 'MEMBERS_ONLY',
  startsAt: startsAt,
  endsAt: startsAt.add(const Duration(hours: 2)),
  paymentRequired: false,
);

final _registration = EventRegistration(
  registrationId: 'registration-1',
  status: RegistrationStatus.confirmed,
  registeredAt: DateTime.utc(2026, 11, 20),
  version: 1,
);

void main() {
  late _Events repository;
  late EventDetailBloc detail;
  setUp(() {
    repository = _Events();
    detail = EventDetailBloc(repository, _tenant, _eventId);
  });
  tearDown(() => detail.close());

  Future<void> show(WidgetTester tester, EventDetail event, {AttendanceRecord? attendance}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.forBrightness(Brightness.light),
          home: Scaffold(
            body: RepositoryProvider<EventRepository>.value(
              value: repository,
              child: BlocProvider.value(
                value: detail,
                child: SingleChildScrollView(
                  child: EventRegistrationCard(
                    state: EventDetailState(
                      event: event,
                      registration: _registration,
                      attendance: attendance,
                      loading: false,
                    ),
                    event: event,
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  Future<void> scan(WidgetTester tester) async {
    final venue = tester.element(find.byType(EventVenueScanSection)).read<VenueCheckInBloc>();
    venue.add(VenueCheckInSubmitted(_code));
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
  }

  testWidgets('MOB-EVENT-006 [N] accepted scan hides the scanner immediately and after refresh', (
    tester,
  ) async {
    final event = _event(startsAt: DateTime.now().subtract(const Duration(minutes: 5)));
    await show(tester, event);
    await scan(tester);
    expect(find.text('Điểm danh thành công.'), findsOneWidget);

    expect(find.text('Quét QR tại sự kiện'), findsNothing);

    // The scan reloads the event; the reloaded screen now carries the recorded attendance.
    await show(tester, event, attendance: AttendanceRecord(DateTime.now(), 'QR'));
    expect(find.textContaining('Đã điểm danh lúc'), findsOneWidget);
    expect(find.textContaining('(quét QR)'), findsOneWidget);
    expect(find.text('Quét QR tại sự kiện'), findsNothing);
  });

  testWidgets('MOB-EVENT-007 [A] a stale registration shows MSG52 and hides the scanner', (
    tester,
  ) async {
    final event = _event(startsAt: DateTime.now().subtract(const Duration(minutes: 5)));
    await show(tester, event);
    repository.duplicate = true;
    await scan(tester);
    expect(find.text('Doanh nghiệp đã được điểm danh trước đó.'), findsOneWidget);
    expect(find.text('Điểm danh thành công.'), findsNothing);
    expect(find.text('Quét QR tại sự kiện'), findsNothing);
  });

  testWidgets('manual attendance replaces the scanner while the event is live', (tester) async {
    final event = _event(startsAt: DateTime.now().subtract(const Duration(minutes: 5)));
    await show(tester, event);
    expect(find.text('Quét QR tại sự kiện'), findsOneWidget);
    await show(tester, event, attendance: AttendanceRecord(DateTime.now(), 'MANUAL'));
    expect(find.textContaining('(thủ công)'), findsOneWidget);
    expect(find.byType(EventVenueScanSection), findsNothing);
  });

  testWidgets('an invalid code leaves the scanner available for retry', (tester) async {
    await show(tester, _event(startsAt: DateTime.now().subtract(const Duration(minutes: 5))));
    final venue = tester.element(find.byType(EventVenueScanSection)).read<VenueCheckInBloc>();
    venue.add(VenueCheckInSubmitted('invalid'));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('Mã QR không hợp lệ hoặc đã hết hạn.'), findsOneWidget);
    expect(find.text('Quét QR tại sự kiện'), findsOneWidget);
  });

  testWidgets('MOB-EVENT-008 [B] no scanner before the check-in window opens', (tester) async {
    await show(tester, _event(startsAt: DateTime.now().add(const Duration(hours: 1))));
    expect(find.text('Quét QR tại sự kiện'), findsNothing);
    expect(find.textContaining('Điểm danh mở từ'), findsOneWidget);
  });
}
