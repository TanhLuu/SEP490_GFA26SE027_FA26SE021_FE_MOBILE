import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

part 'new_recommendations_event.dart';

class NewRecommendationsState {
  const NewRecommendationsState({this.count = 0, this.failure});
  final int count;
  final AppFailure? failure;
}

class NewRecommendationsBloc extends Bloc<NewRecommendationsEvent, NewRecommendationsState> {
  NewRecommendationsBloc(
    this.repository,
    this.company,
    this.tenant, {
    this.interval = const Duration(minutes: 1),
  }) : super(const NewRecommendationsState()) {
    on<NewRecommendationsStartRequested>(_onStart);
    on<NewRecommendationsReadRequested>(_onRead);
  }
  final NetworkingRepository repository;
  final String company, tenant;
  final Duration interval;
  Timer? _timer;
  void _onStart(NewRecommendationsStartRequested event, Emitter<NewRecommendationsState> emit) {
    add(const NewRecommendationsReadRequested());
    _timer = Timer.periodic(interval, (_) => add(const NewRecommendationsReadRequested()));
  }

  Future<void> _onRead(
    NewRecommendationsReadRequested event,
    Emitter<NewRecommendationsState> emit,
  ) async {
    try {
      final count = await repository.newRecommendationCount(company, tenant);
      if (!isClosed) emit(NewRecommendationsState(count: count));
    } catch (error) {
      if (!isClosed) {
        emit(NewRecommendationsState(count: state.count, failure: communityFailure(error)));
      }
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
