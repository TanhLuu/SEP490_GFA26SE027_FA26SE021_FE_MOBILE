import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/event_repository.dart';
import '../../domain/event_models.dart';

export '../../../../core/bloc/bloc_reply.dart';

part 'event_detail_event.dart';

final class EventDetailState {
  const EventDetailState({
    this.event,
    this.registration,
    this.attendance,
    this.loading = true,
    this.busy = false,
    this.failure,
    this.actionFailure,
  });
  final EventDetail? event;
  final EventRegistration? registration;
  final AttendanceRecord? attendance;
  final bool loading;
  final bool busy;

  /// Load failure (replaces the screen); [actionFailure] keeps the screen and explains the outcome.
  final AppFailure? failure;
  final AppFailure? actionFailure;
}

class EventDetailBloc extends Bloc<EventDetailEvent, EventDetailState> {
  EventDetailBloc(this._repository, this._tenantId, this._eventId)
    : super(const EventDetailState()) {
    on<EventDetailLoadRequested>((event, emit) => event.settle(() => _onLoad(event, emit)));
    on<EventDetailRegisterRequested>(_onRegister);
    on<EventDetailCancelRequested>((event, emit) => event.settle(() => _onCancel(event, emit)));
  }
  final EventRepository _repository;
  final String _tenantId;
  final String _eventId;
  Timer? _refresh;

  /// Consecutive failed reloads; polling backs off and stops after [_maxFailures].
  int _failures = 0;
  static const _maxFailures = 5;

  /// Re-reads while the server may still change the company's state: a payment or waitlist move, or
  /// (during the event) a manual check-in or its revocation.
  void _scheduleRefresh({bool afterFailure = false}) {
    _refresh?.cancel();
    final registration = state.registration;
    final event = state.event;
    final now = DateTime.now();
    if (event?.readOnly ?? false) return;
    final waiting =
        registration?.status == RegistrationStatus.pendingPayment ||
        registration?.status == RegistrationStatus.waitlisted;
    final live =
        event != null &&
        registration?.status == RegistrationStatus.confirmed &&
        (state.attendance == null || state.attendance?.method == 'MANUAL') &&
        !now.isBefore(event.startsAt) &&
        now.isBefore(event.endsAt);
    final meeting =
        event != null &&
        event.meetingAvailableAt(now) &&
        registration?.status == RegistrationStatus.confirmed;
    if (!waiting && !live && !meeting) return;
    if (afterFailure && _failures > _maxFailures) return;
    final awaitingInvoice =
        registration?.status == RegistrationStatus.pendingPayment &&
        registration?.billingInvoiceId == null;
    final base = Duration(seconds: awaitingInvoice ? 2 : (waiting ? 15 : 30));
    final delay = afterFailure ? base * (1 << _failures.clamp(0, 4)) : base;
    final untilEnd = meeting ? event.endsAt.difference(now) : null;
    _refresh = Timer(untilEnd != null && untilEnd < delay ? untilEnd : delay, () {
      if (!isClosed && !state.busy && !state.loading) {
        add(EventDetailLoadRequested());
      } else if (!isClosed) {
        _scheduleRefresh();
      }
    });
  }

  @override
  Future<void> close() {
    _refresh?.cancel();
    return super.close();
  }

  /// The selected association scope this screen operates in (from the Community scope, not input).
  String get tenantId => _tenantId;

  Future<void> _onLoad(EventDetailLoadRequested event, Emitter<EventDetailState> emit) async {
    final EventDetailLoadRequested(:actionFailure) = event;
    _refresh?.cancel();
    emit(
      EventDetailState(
        event: state.event,
        registration: state.registration,
        attendance: state.attendance,
        actionFailure: actionFailure,
      ),
    );
    try {
      final event = await _repository.event(_tenantId, _eventId);
      final registration = await _repository.myRegistration(_tenantId, _eventId);
      AttendanceRecord? attendance;
      if (registration?.status == RegistrationStatus.confirmed) {
        attendance = await _repository.myAttendance(_tenantId, _eventId);
      }
      if (!isClosed) {
        emit(
          EventDetailState(
            event: event,
            registration: registration,
            attendance: attendance,
            loading: false,
            actionFailure: actionFailure,
          ),
        );
        _failures = 0;
        _scheduleRefresh();
      }
    } catch (error) {
      if (!isClosed) {
        final failure = communityFailure(error);
        final inactive = failure.code == 'TENANT_NOT_ACTIVE';
        emit(
          EventDetailState(
            event: inactive ? null : state.event,
            registration: inactive ? null : state.registration,
            attendance: inactive ? null : state.attendance,
            loading: false,
            failure: failure,
          ),
        );
        // A dropped connection must not stop a waiting screen from catching up.
        _failures++;
        _scheduleRefresh(afterFailure: true);
      }
    }
  }

  Future<void> _mutate(
    Emitter<EventDetailState> emit,
    Future<EventRegistration> Function() action,
  ) async {
    if (state.busy || state.event == null) return;
    emit(
      EventDetailState(
        event: state.event,
        registration: state.registration,
        attendance: state.attendance,
        loading: false,
        busy: true,
      ),
    );
    try {
      final registration = await action();
      if (!isClosed) {
        emit(EventDetailState(event: state.event, registration: registration, loading: false));
        await _onLoad(EventDetailLoadRequested(), emit);
      }
    } catch (error) {
      final failure = communityFailure(error);
      if (isClosed) return;
      // Conflicts mean server state moved (already registered, window closed, association suspended): reload it.
      if (failure.category == FailureCategory.conflict || failure.code == 'TENANT_NOT_ACTIVE') {
        await _onLoad(EventDetailLoadRequested(actionFailure: failure), emit);
      } else {
        emit(
          EventDetailState(
            event: state.event,
            registration: state.registration,
            attendance: state.attendance,
            loading: false,
            actionFailure: failure,
          ),
        );
      }
    }
  }

  Future<void> _onRegister(EventDetailRegisterRequested event, Emitter<EventDetailState> emit) =>
      _mutate(emit, () => _repository.register(_tenantId, _eventId));

  Future<void> _onCancel(EventDetailCancelRequested event, Emitter<EventDetailState> emit) {
    final registration = state.registration;
    if (registration == null) return Future.value();
    return _mutate(
      emit,
      () => _repository.cancelRegistration(_tenantId, _eventId, registration.version),
    );
  }
}
