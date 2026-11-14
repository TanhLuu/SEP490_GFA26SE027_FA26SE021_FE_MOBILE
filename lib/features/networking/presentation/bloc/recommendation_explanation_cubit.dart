import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../data/networking_repository.dart';
import '../../data/recommendation_explanation_cache.dart';

class RecommendationExplanationCubit extends LoadCubit<String> {
  RecommendationExplanationCubit(
    NetworkingRepository repository,
    String company,
    String tenant,
    String need,
    String partner,
    String snapshot,
  ) : super(
        () => RecommendationExplanationCache.read(
          repository,
          company,
          tenant,
          need,
          partner,
          snapshot,
        ),
      ) {
    emit(const LoadState(loading: false));
  }
}
