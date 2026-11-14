import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

final class ConnectionDetailState {
  const ConnectionDetailState({
    this.detail,
    this.loading = true,
    this.busy = false,
    this.failure,
    this.actionFailure,
  });
  final ConnectionDetail? detail;
  final bool loading;
  final bool busy;
  final AppFailure? failure;
  final AppFailure? actionFailure;
}

class ConnectionDetailCubit extends Cubit<ConnectionDetailState> {
  ConnectionDetailCubit(this._repository, this.companyId, this._connectionId)
    : super(const ConnectionDetailState()) {
    _statusTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!state.loading && !state.busy) load(silent: true);
    });
  }
  Timer? _statusTimer;
  int _loadVersion = 0;
  bool _refreshing = false;
  final NetworkingRepository _repository;
  final String companyId;
  final String _connectionId;

  Future<void> load({AppFailure? keepActionFailure, bool silent = false}) async {
    if (silent && _refreshing) return;
    final version = ++_loadVersion;
    _refreshing = true;
    if (!silent) {
      emit(ConnectionDetailState(detail: state.detail, actionFailure: keepActionFailure));
    }
    try {
      final detail = await _repository.connection(companyId, _connectionId);
      if (!isClosed && version == _loadVersion) {
        emit(
          ConnectionDetailState(detail: detail, loading: false, actionFailure: keepActionFailure),
        );
      }
    } catch (error) {
      if (!isClosed && version == _loadVersion) {
        emit(
          ConnectionDetailState(
            detail: state.detail,
            loading: false,
            failure: communityFailure(error),
          ),
        );
      }
    } finally {
      if (version == _loadVersion) _refreshing = false;
    }
  }

  /// Sends the current version; a version conflict reloads the latest state and explains why.
  Future<void> transition(String command, {String? tenantId}) async {
    final detail = state.detail;
    if (detail == null || state.busy) return;
    ++_loadVersion;
    _refreshing = false;
    emit(ConnectionDetailState(detail: detail, loading: false, busy: true));
    try {
      if (command == 'request-again') {
        if (tenantId == null) {
          throw const AppFailure(
            FailureCategory.validation,
            code: 'MEMBERSHIP_BENEFIT_TENANT_REQUIRED',
          );
        }
        await _repository.requestConnection(
          companyId,
          tenantId: tenantId,
          targetCompanyId: detail.connection.counterpartOf(companyId),
          sourceType: 'DIRECT',
        );
      } else {
        await _repository.transition(companyId, detail.connection, command);
      }
      if (!isClosed) await load();
    } catch (error) {
      final failure = communityFailure(error);
      if (isClosed) return;
      if (isVersionConflict(failure)) {
        await load(keepActionFailure: failure);
      } else {
        emit(ConnectionDetailState(detail: detail, loading: false, actionFailure: failure));
      }
    }
  }

  @override
  Future<void> close() {
    _statusTimer?.cancel();
    return super.close();
  }
}
