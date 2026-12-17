import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

export '../../../../core/bloc/bloc_reply.dart';

part 'connection_detail_event.dart';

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

class ConnectionDetailBloc extends Bloc<ConnectionDetailEvent, ConnectionDetailState> {
  ConnectionDetailBloc(this._repository, this.companyId, this._connectionId)
    : super(const ConnectionDetailState()) {
    on<ConnectionDetailLoadRequested>((event, emit) => event.settle(() => _onLoad(event, emit)));
    on<ConnectionDetailTransitionRequested>(
      (event, emit) => event.settle(() => _onTransition(event, emit)),
    );
    _statusTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!state.loading && !state.busy) add(ConnectionDetailLoadRequested(silent: true));
    });
  }
  Timer? _statusTimer;
  int _loadVersion = 0;
  bool _refreshing = false;
  final NetworkingRepository _repository;
  final String companyId;
  final String _connectionId;

  Future<void> _onLoad(
    ConnectionDetailLoadRequested event,
    Emitter<ConnectionDetailState> emit,
  ) async {
    final ConnectionDetailLoadRequested(:keepActionFailure, :silent) = event;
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

  Future<void> _onTransition(
    ConnectionDetailTransitionRequested event,
    Emitter<ConnectionDetailState> emit,
  ) async {
    final ConnectionDetailTransitionRequested(:command, :tenantId) = event;
    final detail = state.detail;
    if (detail == null || state.busy) return;
    if (event.expectedVersion != null && event.expectedVersion != detail.connection.version) {
      await _onLoad(
        ConnectionDetailLoadRequested(
          keepActionFailure: const AppFailure(
            FailureCategory.validation,
            code: 'CONNECTION_VERSION_CONFLICT',
          ),
        ),
        emit,
      );
      return;
    }
    ++_loadVersion;
    _refreshing = false;
    emit(ConnectionDetailState(detail: detail, loading: false, busy: true));
    try {
      if (command == 'request') {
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
          reason: event.reason,
        );
      } else {
        await _repository.transition(companyId, detail.connection, command);
      }
      if (!isClosed) await _onLoad(ConnectionDetailLoadRequested(), emit);
    } catch (error) {
      final failure = communityFailure(error);
      if (isClosed) return;
      if (isVersionConflict(failure)) {
        await _onLoad(ConnectionDetailLoadRequested(keepActionFailure: failure), emit);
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
