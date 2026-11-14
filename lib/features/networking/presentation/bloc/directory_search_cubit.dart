import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../../../core/error/app_failure.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_models.dart';

class DirectorySearchState {
  const DirectorySearchState({
    this.started = false,
    this.loading = false,
    this.items = const [],
    this.failure,
  });
  final bool started, loading;
  final List<CompanyProfile> items;
  final AppFailure? failure;
}

class DirectorySearchCubit extends Cubit<DirectorySearchState> {
  DirectorySearchCubit(this.repository, this.tenant) : super(const DirectorySearchState());
  final NetworkingRepository repository;
  final String tenant;
  int _request = 0;
  Future<void> search(String query) async {
    final request = ++_request;
    emit(const DirectorySearchState(started: true, loading: true));
    try {
      final page = await repository.companies(tenant, 1, query);
      if (!isClosed && request == _request) {
        emit(DirectorySearchState(started: true, items: page.items.take(10).toList()));
      }
    } catch (error) {
      if (!isClosed && request == _request) {
        emit(DirectorySearchState(started: true, failure: communityFailure(error)));
      }
    }
  }
}
