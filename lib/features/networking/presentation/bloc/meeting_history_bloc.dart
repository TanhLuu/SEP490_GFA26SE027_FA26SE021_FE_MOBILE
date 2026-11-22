import '../../../../core/bloc/load_bloc.dart';
import '../../domain/meeting_history_entry.dart';
import '../../domain/networking_repository.dart';

class MeetingHistoryBloc extends LoadBloc<List<MeetingHistoryEntry>> {
  MeetingHistoryBloc(NetworkingRepository repository, String company, String meeting)
    : super(() => repository.meetingHistory(company, meeting));
}
