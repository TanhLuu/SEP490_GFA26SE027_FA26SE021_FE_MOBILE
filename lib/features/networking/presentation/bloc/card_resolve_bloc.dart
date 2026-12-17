import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

import '../../domain/networking_models.dart';

export '../../../../core/bloc/bloc_reply.dart';

part 'card_resolve_event.dart';

final class CardResolveState {
  const CardResolveState({this.preview, this.busy = false, this.failure, this.connection});
  final CardPreview? preview;
  final bool busy;
  final AppFailure? failure;
  final Connection? connection;
}

/// Resolves the QR scanned from another company; the token stays internal to the scan flow.
class CardResolveBloc extends Bloc<CardResolveEvent, CardResolveState> {
  CardResolveBloc(this._repository, this._companyId, this._tenantId)
    : super(const CardResolveState()) {
    on<CardResolveResolveRequested>((event, emit) => event.settle(() => _onResolve(event, emit)));
    on<CardResolveConnectRequested>(_onConnect);
  }
  final NetworkingRepository _repository;
  final String _companyId;
  final String _tenantId;
  String _token = '';

  Future<void> _onResolve(CardResolveResolveRequested event, Emitter<CardResolveState> emit) async {
    final CardResolveResolveRequested(:token) = event;
    if (token.trim().isEmpty || state.busy) return;
    _token = token.trim();
    emit(const CardResolveState(busy: true));
    try {
      final preview = await _repository.resolveCard(_token);
      if (!isClosed) emit(CardResolveState(preview: preview));
    } catch (error) {
      if (!isClosed) emit(CardResolveState(failure: communityFailure(error)));
    }
  }

  Future<void> _onConnect(CardResolveConnectRequested event, Emitter<CardResolveState> emit) async {
    final CardResolveConnectRequested(:reason) = event;
    final preview = state.preview;
    if (preview == null || state.busy) return;
    emit(CardResolveState(preview: preview, busy: true));
    try {
      final connection = await _repository.connectFromCard(
        _companyId,
        _token,
        event.tenantId ?? _tenantId,
        reason.trim().isEmpty ? null : reason.trim(),
      );
      if (!isClosed) emit(CardResolveState(preview: preview, connection: connection));
    } catch (error) {
      if (!isClosed) emit(CardResolveState(preview: preview, failure: communityFailure(error)));
    }
  }
}
