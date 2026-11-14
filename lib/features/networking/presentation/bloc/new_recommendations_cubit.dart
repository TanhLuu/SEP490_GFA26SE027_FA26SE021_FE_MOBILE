import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

class NewRecommendationsState {
  const NewRecommendationsState({this.count = 0, this.failure});
  final int count;
  final AppFailure? failure;
}

class NewRecommendationsCubit extends Cubit<NewRecommendationsState> {
  NewRecommendationsCubit(
    this.repository,
    this.company,
    this.tenant, {
    this.interval = const Duration(minutes: 1),
  }) : super(const NewRecommendationsState());
  final NetworkingRepository repository;
  final String company, tenant;
  final Duration interval;
  Timer? _timer;
  void start() {
    read();
    _timer = Timer.periodic(interval, (_) => read());
  }

  Future<void> read() async {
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
