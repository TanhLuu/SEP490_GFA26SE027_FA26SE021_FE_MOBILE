import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_models.dart';

class DirectoryPreviewCubit extends LoadCubit<List<CompanyProfile>> {
  DirectoryPreviewCubit(NetworkingRepository repository, String tenant, String own)
    : super(
        () => repository
            .companies(tenant, 1, '')
            .then(
              (page) => page.items
                  .where((company) => company.companyId.toLowerCase() != own.toLowerCase())
                  .take(4)
                  .toList(),
            ),
      );
}
