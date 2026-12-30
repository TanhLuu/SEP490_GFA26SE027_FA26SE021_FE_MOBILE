import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/features/event/domain/event_models.dart';
import 'package:bizconnect_mobile/features/event/domain/event_repository.dart';
import 'package:bizconnect_mobile/features/event/presentation/bloc/event_detail_bloc.dart';
import 'package:bizconnect_mobile/features/event/presentation/widgets/event_detail_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _Events implements EventRepository {
  EventRegistration? registration;

  @override
  Future<EventDetail> event(String tenantId, String eventId) async => EventDetail(
    eventId: eventId,
    title: 'Hội thảo',
    status: 'OPEN',
    visibility: 'PUBLIC',
    startsAt: DateTime.now().add(const Duration(days: 1)),
    endsAt: DateTime.now().add(const Duration(days: 1, hours: 2)),
    paymentRequired: false,
  );

  @override
  Future<EventRegistration?> myRegistration(String tenantId, String eventId) async => registration;

  @override
  Future<AttendanceRecord?> myAttendance(String tenantId, String eventId) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const register = 'Đăng ký tham gia';
  const membersOnly = 'Chỉ hội viên đang hoạt động mới đăng ký được sự kiện.';

  Future<void> show(
    WidgetTester tester, {
    required bool membershipActive,
    EventRegistration? registration,
  }) async {
    final repository = _Events()..registration = registration;
    final bloc = EventDetailBloc(repository, 'tenant', 'event')..add(EventDetailLoadRequested());
    addTearDown(bloc.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.forBrightness(Brightness.light),
        home: RepositoryProvider<EventRepository>.value(
          value: repository,
          child: BlocProvider.value(
            value: bloc,
            child: EventDetailView(
              associationName: 'Hiệp hội',
              tenantId: 'tenant',
              membershipActive: membershipActive,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('Đăng ký của doanh nghiệp'),
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('MOB-EVENT-024 [N] an active member may register for a public event', (tester) async {
    await show(tester, membershipActive: true);
    expect(find.text(register), findsOneWidget);
    expect(find.text(membersOnly), findsNothing);
  });

  testWidgets('MOB-EVENT-025 [A] an inactive member reads why instead of the register button', (
    tester,
  ) async {
    await show(tester, membershipActive: false);
    expect(find.text(register), findsNothing);
    expect(find.text(membersOnly), findsOneWidget);
    expect(find.text('Xem gói và hội phí'), findsOneWidget);
  });

  testWidgets('MOB-EVENT-026 [B] a seat taken before the membership ended stays shown', (
    tester,
  ) async {
    await show(
      tester,
      membershipActive: false,
      registration: EventRegistration(
        registrationId: 'registration-1',
        status: RegistrationStatus.confirmed,
        registeredAt: DateTime.utc(2026, 12, 20),
        version: 1,
      ),
    );
    expect(find.text(membersOnly), findsNothing);
    expect(find.text('Hủy đăng ký'), findsOneWidget);
  });
}
