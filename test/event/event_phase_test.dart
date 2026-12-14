import 'package:bizconnect_mobile/features/event/domain/event_models.dart';
import 'package:bizconnect_mobile/features/event/presentation/widgets/event_join_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 20, 8);
  EventPhase phase(
    String status, {
    int startsIn = 24,
    DateTime? opensAt,
    DateTime? closesAt,
    int? capacity,
    int? taken,
  }) => EventPhase.of(
    status: status,
    startsAt: now.add(Duration(hours: startsIn)),
    endsAt: now.add(Duration(hours: startsIn + 3)),
    now: now,
    opensAt: opensAt,
    closesAt: closesAt,
    capacity: capacity,
    taken: taken,
  );

  test('MOB-EVENT-020 [N] a participant sees where the event stands, not its workflow state', () {
    expect(
      phase('PUBLISHED', opensAt: now.add(const Duration(hours: 2))),
      EventPhase.registrationSoon,
    );
    expect(phase('OPEN', capacity: 100, taken: 99), EventPhase.open);
    expect(
      phase('OPEN', closesAt: now.subtract(const Duration(minutes: 1))),
      EventPhase.registrationClosed,
    );
    expect(phase('CLOSED', startsIn: -1), EventPhase.live);
    expect(phase('CLOSED', startsIn: -5), EventPhase.ended);
    expect(phase('CANCELLING'), EventPhase.cancelling);
  });

  test(
    'MOB-EVENT-021 [B] seats held for payment count: 95 confirmed and 5 pending fill 100 seats',
    () {
      final row = EventSummary.fromJson({
        'eventId': 'e',
        'title': 'Hội thảo',
        'status': 'OPEN',
        'visibility': 'PUBLIC',
        'startsAt': now.add(const Duration(days: 1)).toIso8601String(),
        'endsAt': now.add(const Duration(days: 1, hours: 3)).toIso8601String(),
        'paymentRequired': true,
        'capacity': 100,
        'registeredCount': 95,
        'pendingPaymentCount': 5,
        'registrationStatus': 'WAITLISTED',
      });
      expect(row.phaseAt(now), EventPhase.full);
      expect(row.participation, Participation.waitlisted);
    },
  );

  test(
    'MOB-EVENT-022 [N] a check-in outranks the registration status; no registration shows nothing',
    () {
      expect(
        Participation.of(RegistrationStatus.confirmed, checkedInAt: now),
        Participation.checkedIn,
      );
      expect(Participation.of(RegistrationStatus.pendingPayment), Participation.pendingPayment);
      expect(Participation.of(RegistrationStatus.tryParse(null)), isNull);
    },
  );

  testWidgets('MOB-EVENT-023 [B] a full event offers its waitlist, a free public event says so', (
    tester,
  ) async {
    final event = EventDetail.fromJson({
      'eventId': 'e',
      'title': 'Hội thảo',
      'status': 'OPEN',
      'visibility': 'PUBLIC',
      'startsAt': DateTime.now().add(const Duration(days: 1)).toIso8601String(),
      'endsAt': DateTime.now().add(const Duration(days: 1, hours: 3)).toIso8601String(),
      'paymentRequired': false,
      'capacity': 10,
      'registeredCount': 10,
      'pendingPaymentCount': 0,
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EventJoinBar(event: event, busy: false, onJoin: () {}),
        ),
      ),
    );
    expect(find.text('Vào danh sách chờ'), findsOneWidget);
    expect(find.text('sự kiện công khai'), findsOneWidget);
  });
}
