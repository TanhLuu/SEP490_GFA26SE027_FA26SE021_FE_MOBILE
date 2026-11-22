import '../../../../core/bloc/load_bloc.dart';
import '../../domain/networking_repository.dart';
import 'recommendation_explanation_cache.dart';

class RecommendationExplanationBloc extends LoadBloc<String> {
  RecommendationExplanationBloc(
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
        initial: const LoadState(loading: false),
      );
}
