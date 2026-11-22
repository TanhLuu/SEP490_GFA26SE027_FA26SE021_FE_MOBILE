import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../../../core/error/app_failure.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_models.dart';

part 'company_posts_event.dart';

class CompanyPostsState {
  const CompanyPostsState({this.page = 1, this.data, this.loading = true, this.failure});
  final int page;
  final CommunityPage<BusinessNeed>? data;
  final bool loading;
  final AppFailure? failure;
}

class CompanyPostsBloc extends Bloc<CompanyPostsEvent, CompanyPostsState> {
  CompanyPostsBloc(this.repository, this.tenant, this.company) : super(const CompanyPostsState()) {
    on<CompanyPostsLoadRequested>(_onLoad);
  }
  final NetworkingRepository repository;
  final String tenant, company;
  int _request = 0;
  Future<void> _onLoad(CompanyPostsLoadRequested event, Emitter<CompanyPostsState> emit) async {
    final CompanyPostsLoadRequested(:page) = event;
    final target = page ?? state.page;
    final request = ++_request;
    emit(CompanyPostsState(page: target, data: state.data));
    try {
      final data = await repository.companyPosts(tenant, company, target);
      if (!isClosed && request == _request) {
        emit(CompanyPostsState(page: target, data: data, loading: false));
      }
    } catch (error) {
      if (!isClosed && request == _request) {
        emit(CompanyPostsState(page: target, loading: false, failure: communityFailure(error)));
      }
    }
  }
}
