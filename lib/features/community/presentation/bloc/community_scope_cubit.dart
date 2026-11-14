import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../domain/community_repository.dart';
import '../../domain/community_models.dart';
import 'community_cubits_helpers.dart';

final class CommunityScopeState {
  const CommunityScopeState({
    this.associations = const [],
    this.selectedTenantId,
    this.loading = true,
    this.failure,
  });
  final List<CommunityAssociation> associations;
  final String? selectedTenantId;
  final bool loading;
  final AppFailure? failure;

  CommunityAssociation? get current {
    for (final association in associations) {
      if (association.tenantId == selectedTenantId) return association;
    }
    return associations.isEmpty ? null : associations.first;
  }
}

/// Which association's community the BUSINESS_OWNER is browsing. The choice is only made among the
/// Company's own memberships; it never grants anything (Community re-verifies every request).
class CommunityScopeCubit extends Cubit<CommunityScopeState> {
  CommunityScopeCubit(this._repository, this._companyId) : super(const CommunityScopeState());
  final CommunityRepository _repository;
  final String _companyId;
  int _loadVersion = 0;

  Future<void> load() async {
    final version = ++_loadVersion;
    emit(
      CommunityScopeState(
        associations: state.associations,
        selectedTenantId: state.selectedTenantId,
      ),
    );
    try {
      final associations = await _repository.associations(_companyId);
      if (!isClosed && version == _loadVersion) {
        emit(
          CommunityScopeState(
            associations: associations,
            selectedTenantId: state.selectedTenantId,
            loading: false,
          ),
        );
      }
    } catch (error) {
      if (!isClosed && version == _loadVersion) {
        emit(CommunityScopeState(loading: false, failure: communityFailure(error)));
      }
    }
  }

  void select(String tenantId) {
    if (state.associations.any((association) => association.tenantId == tenantId)) {
      emit(
        CommunityScopeState(
          associations: state.associations,
          selectedTenantId: tenantId,
          loading: false,
        ),
      );
    }
  }
}
