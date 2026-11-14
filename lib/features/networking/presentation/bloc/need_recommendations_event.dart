part of 'need_recommendations_bloc.dart';

sealed class NeedRecommendationsEvent {
  const NeedRecommendationsEvent();
}

final class NeedRecommendationsLoadRequested extends NeedRecommendationsEvent {
  const NeedRecommendationsLoadRequested();
}

final class NeedRecommendationsRecomputeRequested extends NeedRecommendationsEvent {
  const NeedRecommendationsRecomputeRequested();
}

final class NeedRecommendationsDismissRequested extends NeedRecommendationsEvent {
  const NeedRecommendationsDismissRequested(this.item);
  final RecommendedCompany item;
}

final class NeedRecommendationsRestoreRequested extends NeedRecommendationsEvent {
  const NeedRecommendationsRestoreRequested();
}
