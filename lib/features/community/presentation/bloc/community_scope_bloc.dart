import '../../../../core/bloc/bloc_reply.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../domain/community_repository.dart';
import '../../domain/community_models.dart';
import 'community_blocs_helpers.dart';

export '../../../../core/bloc/bloc_reply.dart';

part 'community_scope_event.dart';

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

  CommunityAssociation? resolve(String? tenantId) {
    if (tenantId == null) return current;
    final requested = tenantId.toLowerCase();
    if (requested.isEmpty) return null;
    return associations.where((item) => item.tenantId.toLowerCase() == requested).firstOrNull;
  }
}

/// Which association's community the BUSINESS_OWNER is browsing. The choice is only made among the
/// Company's own memberships; it never grants anything (Community re-verifies every request).
class CommunityScopeBloc extends Bloc<CommunityScopeEvent, CommunityScopeState> {
  CommunityScopeBloc(this._repository, this._companyId) : super(const CommunityScopeState()) {
    on<CommunityScopeLoadRequested>((event, emit) => event.settle(() => _onLoad(event, emit)));
    on<CommunityScopeSelectRequested>(_onSelect);
  }
  final CommunityRepository _repository;
  final String _companyId;
  String get companyId => _companyId;
  int _loadVersion = 0;

  Future<void> _onLoad(CommunityScopeLoadRequested event, Emitter<CommunityScopeState> emit) async {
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
        final failure = communityFailure(error);
        final denied =
            failure.category == FailureCategory.unauthorized ||
            failure.category == FailureCategory.forbidden;
        emit(
          CommunityScopeState(
            associations: denied ? const [] : state.associations,
            selectedTenantId: state.selectedTenantId,
            loading: false,
            failure: failure,
          ),
        );
      }
    }
  }

  void _onSelect(CommunityScopeSelectRequested event, Emitter<CommunityScopeState> emit) {
    if (state.loading || state.failure != null) return;
    final CommunityScopeSelectRequested(:tenantId) = event;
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
