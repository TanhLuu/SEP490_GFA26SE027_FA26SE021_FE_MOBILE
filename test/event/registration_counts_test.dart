import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/event/domain/event_models.dart';
import 'package:bizconnect_mobile/features/event/domain/event_repository.dart';
import 'package:bizconnect_mobile/features/event/presentation/bloc/event_detail_bloc.dart';
import 'package:bizconnect_mobile/features/event/presentation/widgets/event_facts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> detailJson({
  int? capacity = 80,
  int? confirmed = 35,
  int? pending = 2,
  int? waiting = 5,
  bool paid = true,
}) => {
  'eventId': 'event',
  'title': 'Hội nghị',
  'status': 'OPEN',
  'visibility': 'MEMBERS_ONLY',
  'startsAt': DateTime.now().add(const Duration(days: 1)).toIso8601String(),
  'endsAt': DateTime.now().add(const Duration(days: 2)).toIso8601String(),
  'paymentRequired': paid,
  'feeAmount': paid ? 150000 : null,
  'capacity': capacity,
  'registeredCount': confirmed,
  'pendingPaymentCount': pending,
  'waitlistedCount': waiting,
};

class CountingEvents implements EventRepository {
  int confirmed = 1;
  int reads = 0;
  bool failRefresh = false;
  EventRegistration? registration;

  @override
  Future<EventDetail> event(String tenantId, String eventId) async {
    reads++;
    if (failRefresh && reads > 1) throw const AppFailure(FailureCategory.server);
    return EventDetail.fromJson(detailJson(confirmed: confirmed, pending: 0, waiting: 0));
  }

  @override
  Future<EventRegistration?> myRegistration(String tenantId, String eventId) async => registration;

  @override
  Future<AttendanceRecord?> myAttendance(String tenantId, String eventId) async => null;

  @override
  Future<EventRegistration> register(String tenantId, String eventId) async {
    confirmed++;
    return registration = EventRegistration(
      registrationId: 'registration',
      status: RegistrationStatus.confirmed,
      registeredAt: DateTime.now(),
      version: 1,
    );
  }

  @override
  Future<EventRegistration> cancelRegistration(String tenantId, String eventId, int version) async {
    confirmed--;
    return registration = EventRegistration(
      registrationId: 'registration',
      status: RegistrationStatus.cancelled,
      registeredAt: DateTime.now(),
      version: version + 1,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> showFacts(WidgetTester tester, EventDetail event) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(child: EventFacts(event: event)),
    ),
  ),
);

void main() {
  test('online format is visible in list and detail before the link is revealed', () {
    final row = {...detailJson(), 'eventFormat': 'ONLINE', 'onlineUrlHidden': true};
    expect(EventSummary.fromJson(row).eventFormat, EventFormat.online);
    expect(EventDetail.fromJson(row).eventFormat, EventFormat.online);
  });

  test('meeting links require confirmation, HTTPS and a current event', () {
    final row = {
      ...detailJson(),
      'eventFormat': 'ONLINE',
      'onlineUrl': 'https://meet.example.org/new',
    };
    final event = EventDetail.fromJson(row);
    final now = DateTime.now();
    expect(event.meetingLinkAt(now, RegistrationStatus.confirmed)?.path, '/new');
    for (final status in [
      null,
      RegistrationStatus.pendingPayment,
      RegistrationStatus.waitlisted,
      RegistrationStatus.cancelled,
    ]) {
      expect(event.meetingLinkAt(now, status), isNull);
    }
    expect(event.meetingLinkAt(event.endsAt, RegistrationStatus.confirmed), isNull);
    for (final changes in [
      {'status': 'CANCELLED'},
      {'status': 'CANCELLING'},
      {'status': 'COMPLETED'},
      {'onlineUrl': 'http://example.org'},
      {'onlineUrlHidden': true},
      {'eventFormat': 'OFFLINE'},
    ]) {
      expect(
        EventDetail.fromJson({...row, ...changes}).meetingLinkAt(now, RegistrationStatus.confirmed),
        isNull,
      );
    }
  });

  testWidgets('online event with hidden link explains confirmation before registration', (
    tester,
  ) async {
    await showFacts(
      tester,
      EventDetail.fromJson({...detailJson(), 'eventFormat': 'ONLINE', 'onlineUrlHidden': true}),
    );
    expect(find.text('Trực tuyến'), findsOneWidget);
    expect(find.textContaining('Đường dẫn tham gia hiện'), findsOneWidget);
    expect(find.text('Tham gia trực tuyến'), findsNothing);
  });

  test('A cancelling event does not accept registrations', () {
    final event = EventDetail.fromJson({...detailJson(), 'status': 'CANCELLING'});
    expect(event.registrationOpenAt(DateTime.now()), isFalse);
  });

  test('remaining seats subtract confirmed registrations and pending payment holds only', () {
    final event = EventDetail.fromJson(detailJson());
    expect(event.registeredCount, 35);
    expect(event.pendingPaymentCount, 2);
    expect(event.waitlistedCount, 5);
    expect(event.remainingSeats, 43);
    expect(EventDetail.fromJson(detailJson(capacity: 1)).remainingSeats, 0);
    expect(EventDetail.fromJson(detailJson(capacity: null)).remainingSeats, isNull);
  });

  testWidgets('event detail shows counts and available seats without opening participant data', (
    tester,
  ) async {
    await showFacts(tester, EventDetail.fromJson(detailJson()));
    expect(find.text('Đã xác nhận: 35 / 80 chỗ'), findsOneWidget);
    expect(find.textContaining('Giữ chỗ chờ thanh toán: 2'), findsOneWidget);
    expect(find.textContaining('Danh sách chờ: 5'), findsOneWidget);
    expect(find.textContaining('Còn 43 chỗ'), findsOneWidget);
  });

  testWidgets('unlimited free event hides empty queues and does not invent a remaining capacity', (
    tester,
  ) async {
    await showFacts(
      tester,
      EventDetail.fromJson(
        detailJson(capacity: null, confirmed: 0, pending: 0, waiting: 0, paid: false),
      ),
    );
    expect(find.text('Đã xác nhận: 0 người'), findsOneWidget);
    expect(find.textContaining('Giữ chỗ chờ thanh toán'), findsNothing);
    expect(find.textContaining('Danh sách chờ'), findsNothing);
    expect(find.textContaining('Còn '), findsNothing);
  });

  testWidgets('missing counts are not presented as zero registrations or available seats', (
    tester,
  ) async {
    final row = detailJson()..removeWhere((key, _) => key.endsWith('Count'));
    final event = EventDetail.fromJson(row);
    expect(event.remainingSeats, isNull);
    await showFacts(tester, event);
    expect(find.textContaining('Đã xác nhận:'), findsNothing);
    expect(find.textContaining('Còn '), findsNothing);
    expect(find.text('80 chỗ'), findsOneWidget);
  });

  test('registration and cancellation reload counts from the server', () async {
    final repository = CountingEvents();
    final bloc = EventDetailBloc(repository, 'tenant', 'event');
    addTearDown(bloc.close);
    await bloc.ask(EventDetailLoadRequested());
    final registered = bloc.stream.firstWhere(
      (state) => !state.loading && state.event?.registeredCount == 2,
    );
    bloc.add(const EventDetailRegisterRequested());
    await registered;
    expect(bloc.state.registration?.status, RegistrationStatus.confirmed);
    await bloc.ask(EventDetailCancelRequested());
    expect(bloc.state.event?.registeredCount, 1);
    expect(bloc.state.registration?.status, RegistrationStatus.cancelled);
    expect(repository.reads, 3);
  });

  test(
    'a failed count refresh retains a successful registration and displays the failure',
    () async {
      final repository = CountingEvents();
      final bloc = EventDetailBloc(repository, 'tenant', 'event');
      addTearDown(bloc.close);
      await bloc.ask(EventDetailLoadRequested());
      repository.failRefresh = true;
      final failed = bloc.stream.firstWhere((state) => state.failure != null);
      bloc.add(const EventDetailRegisterRequested());
      await failed;
      expect(bloc.state.registration?.status, RegistrationStatus.confirmed);
      expect(bloc.state.failure?.category, FailureCategory.server);
    },
  );
}
