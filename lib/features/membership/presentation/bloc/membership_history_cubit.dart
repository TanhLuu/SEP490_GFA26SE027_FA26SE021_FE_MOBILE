import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/membership_repository.dart';

class MembershipHistoryCubit extends LoadCubit<List<MembershipHistoryEntry>> {
  MembershipHistoryCubit(MembershipRepository repository, String company, String membership)
    : super(() => repository.membershipHistory(company, membership));
  bool requested = false;
  @override
  Future<void> load() {
    requested = true;
    return super.load();
  }
}
