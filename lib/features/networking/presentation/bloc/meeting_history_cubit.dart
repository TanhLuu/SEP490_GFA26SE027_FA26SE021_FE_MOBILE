import '../../../../core/network/json_readers.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../data/networking_repository.dart';

class MeetingHistoryCubit extends LoadCubit<List<Json>> {
  MeetingHistoryCubit(NetworkingRepository repository, String company, String meeting)
    : super(() => repository.meetingHistory(company, meeting));
}
