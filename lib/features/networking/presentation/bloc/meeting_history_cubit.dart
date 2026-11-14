import '../../domain/meeting_history_entry.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

class MeetingHistoryCubit extends LoadCubit<List<MeetingHistoryEntry>> {
  MeetingHistoryCubit(NetworkingRepository repository, String company, String meeting)
    : super(() => repository.meetingHistory(company, meeting));
}
