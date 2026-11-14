part of 'new_recommendations_bloc.dart';

sealed class NewRecommendationsEvent {
  const NewRecommendationsEvent();
}

final class NewRecommendationsStartRequested extends NewRecommendationsEvent {
  const NewRecommendationsStartRequested();
}

final class NewRecommendationsReadRequested extends NewRecommendationsEvent {
  const NewRecommendationsReadRequested();
}
