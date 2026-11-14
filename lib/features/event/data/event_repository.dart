import '../../../core/error/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../community/data/community_repository.dart';
import '../../community/domain/community_models.dart';
import '../domain/event_models.dart';
import '../domain/event_repository.dart';

export '../domain/event_repository.dart';

/// BUSINESS_OWNER event participation. Payment completion is owned by Billing: a paid event's
/// registration stays PENDING_PAYMENT until the Backend records the verified payment.
class ApiEventRepository implements EventRepository {
  const ApiEventRepository(this.api);
  final ApiClient api;

  @override
  Future<CommunityPage<EventSummary>> events(
    String tenantId,
    int page, {
    String view = 'upcoming',
  }) async => CommunityPage.fromJson(
    await api.get(
      communityPath(tenantId, '/events/available'),
      query: {'page': page, 'pageSize': 20, 'view': view},
      authenticated: true,
    ),
    EventSummary.fromJson,
  );

  @override
  Future<EventDetail> event(String tenantId, String eventId) async => EventDetail.fromJson(
    await api.get(communityPath(tenantId, '/events/$eventId'), authenticated: true),
  );

  /// `registrations/me` answers 404 when the Company has not registered: that is "none".
  @override
  Future<EventRegistration?> myRegistration(String tenantId, String eventId) async {
    try {
      return EventRegistration.fromJson(
        await api.get(
          communityPath(tenantId, '/events/$eventId/registrations/me'),
          authenticated: true,
        ),
      );
    } on AppFailure catch (failure) {
      if (failure.category == FailureCategory.notFound) return null;
      rethrow;
    }
  }

  @override
  Future<EventRegistration> register(String tenantId, String eventId) async =>
      EventRegistration.fromJson(
        await api.post(
          communityPath(tenantId, '/events/$eventId/registrations'),
          body: {},
          authenticated: true,
          replayOnUnauthorized: false,
        ),
      );

  @override
  Future<EventRegistration> cancelRegistration(
    String tenantId,
    String eventId,
    int version,
  ) async => EventRegistration.fromJson(
    await api.post(
      communityPath(tenantId, '/events/$eventId/registrations/me/cancel'),
      body: {'version': version},
      authenticated: true,
      replayOnUnauthorized: false,
    ),
  );

  /// Own attendance; the Backend answers 204 (no body) before check-in.
  @override
  Future<AttendanceRecord?> myAttendance(String tenantId, String eventId) async {
    final body = await api.get(
      communityPath(tenantId, '/events/$eventId/registrations/me/attendance'),
      authenticated: true,
    );
    return body is Map ? AttendanceRecord.fromJson(body) : null;
  }

  /// Self check-in with the organizer's venue QR. Idempotent on the Backend (a repeat scan reports
  /// the earlier attendance), so a replay after a session refresh is safe. Returns `duplicate`.
  @override
  Future<bool> venueCheckIn(String tenantId, String eventId, VenueCode code) async {
    final body = await api.post(
      communityPath(tenantId, '/events/$eventId/check-in/venue'),
      body: {'code': code.value},
      authenticated: true,
    );
    if (body is! Map || body['accepted'] != true) {
      throw const AppFailure(FailureCategory.unexpected);
    }
    return body['duplicate'] == true;
  }
}
