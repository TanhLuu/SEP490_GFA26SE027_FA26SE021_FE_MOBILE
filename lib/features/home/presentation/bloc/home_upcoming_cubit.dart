import '../../../../core/bloc/load_cubit.dart';
import '../../../community/domain/community_repository.dart';
import '../../../event/domain/event_repository.dart';
import '../../../community/community_api.dart' show communityEventPath, communityBallotPath;
import '../pages/business_home_page_helpers.dart';

class HomeUpcomingCubit extends LoadCubit<List<BusinessHomeUpcomingItem>> {
  HomeUpcomingCubit(EventRepository events, CommunityRepository community, String tenantId)
    : super(() => _upcoming(events, community, tenantId));
}

Future<List<BusinessHomeUpcomingItem>> _upcoming(
  EventRepository events,
  CommunityRepository community,
  String tenantId,
) async {
  final found = <BusinessHomeUpcomingItem>[];
  try {
    final page = await events.events(tenantId, 1);
    for (final event in page.items.take(5)) {
      final at = event.startsAt.toLocal();
      found.add((
        date: at,
        title: event.title,
        detail: 'Sự kiện · ${businessHomeTime(at)}',
        flag: event.paymentRequired ? 'có phí tham dự' : null,
        path: communityEventPath(event.eventId),
      ));
    }
  } catch (_) {}
  try {
    final page = await community.votingSessions(tenantId, 1);
    for (final vote in page.items.take(5)) {
      final at = vote.closesAt.toLocal();
      found.add((
        date: at,
        title: vote.title,
        detail: 'Biểu quyết · đóng lúc ${businessHomeTime(at)}',
        flag: 'chưa bỏ phiếu',
        path: communityBallotPath(vote.votingSessionId),
      ));
    }
  } catch (_) {}
  return found;
}
