import '../../community/domain/community_models.dart';
import 'event_models.dart';

/// Business Owner event participation: registration, cancellation and venue check-in.
abstract interface class EventRepository {
  Future<CommunityPage<EventSummary>> events(String tenantId, int page, {String view = 'upcoming'});
  Future<EventDetail> event(String tenantId, String eventId);
  Future<EventRegistration?> myRegistration(String tenantId, String eventId);
  Future<EventRegistration> register(String tenantId, String eventId);
  Future<EventRegistration> cancelRegistration(String tenantId, String eventId, int version);
  Future<AttendanceRecord?> myAttendance(String tenantId, String eventId);
  Future<bool> venueCheckIn(String tenantId, String eventId, VenueCode code);
}
