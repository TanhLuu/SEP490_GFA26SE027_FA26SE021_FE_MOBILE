import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/realtime_hub.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

import '../../domain/networking_models.dart';

part 'need_recommendations_event.dart';

final class NeedRecommendationsState {
  const NeedRecommendationsState({
    this.data,
    this.loading = false,
    this.busy = false,
    this.failure,
    this.hidden,
  });
  final StoredRecommendations? data;
  final bool loading;

  /// A recompute or dismissal is in flight.
  final bool busy;
  final AppFailure? failure;

  /// Partner just hidden by the owner, offered for undo.
  final RecommendedCompany? hidden;

  NeedRecommendationsState copy({
    StoredRecommendations? data,
    bool? loading,
    bool? busy,
    AppFailure? failure,
    bool clearFailure = false,
    RecommendedCompany? hidden,
    bool clearHidden = false,
  }) => NeedRecommendationsState(
    data: data ?? this.data,
    loading: loading ?? this.loading,
    busy: busy ?? this.busy,
    failure: clearFailure ? null : failure ?? this.failure,
    hidden: clearHidden ? null : hidden ?? this.hidden,
  );
}

/// Stored suggestions of one own need in one association: re-reads while the Backend prepares or
/// refreshes the list (bounded), reports new partners as seen once, and supports hide/undo.
class NeedRecommendationsBloc extends Bloc<NeedRecommendationsEvent, NeedRecommendationsState> {
  NeedRecommendationsBloc(
    this._repository,
    this._companyId,
    this._needId,
    this._tenantId, {
    this.pollInterval = const Duration(seconds: 15),
  }) : super(const NeedRecommendationsState()) {
    on<NeedRecommendationsLoadRequested>(_onLoad);
    on<NeedRecommendationsRecomputeRequested>(_onRecompute);
    on<NeedRecommendationsDismissRequested>(_onDismiss);
    on<NeedRecommendationsRestoreRequested>(_onRestore);
  }

  static const maxPolls = 20;
  final NetworkingRepository _repository;
  final String _companyId;
  final String _needId;
  final String _tenantId;
  final Duration pollInterval;
  Timer? _timer;
  int _polls = 0;
  final _seenReported = <String>{};

  RealtimeSubscription? _realtime;
  bool _watching = false;

  Future<void> _onLoad(
    NeedRecommendationsLoadRequested event,
    Emitter<NeedRecommendationsState> emit,
  ) async {
    _timer?.cancel();
    emit(state.copy(loading: true, clearFailure: true));
    if (!_watching) {
      _watching = true;
      // The hub announces a newly stored list; re-read it immediately instead of waiting a poll.
      _repository
          .watchRecommendations(_companyId, () {
            if (!isClosed) {
              _polls = 0;
              add(const NeedRecommendationsLoadRequested());
            }
          })
          .then((subscription) {
            if (isClosed) {
              subscription?.cancel();
            } else {
              _realtime = subscription;
            }
          });
    }
    try {
      final data = await _repository.needRecommendations(_companyId, _needId, tenantId: _tenantId);
      if (isClosed) return;
      emit(state.copy(data: data, loading: false));
      _reportSeen(data);
      if (data.waiting && _polls < maxPolls) {
        _timer = Timer(pollInterval, () {
          _polls++;
          if (!isClosed) add(const NeedRecommendationsLoadRequested());
        });
      }
    } catch (error) {
      if (!isClosed) emit(state.copy(loading: false, failure: communityFailure(error)));
    }
  }

  void _reportSeen(StoredRecommendations data) {
    final ids = data.items
        .where((item) => item.isNew && !_seenReported.contains(item.company.companyId))
        .map((item) => item.company.companyId)
        .toList();
    if (ids.isEmpty) return;
    _seenReported.addAll(ids);
    // Badges stay on this screen; only the displayed partners are marked seen.
    _repository.markRecommendationsSeen(_companyId, _needId, _tenantId, ids).catchError((Object _) {
      _seenReported.removeAll(ids);
    });
  }

  Future<void> _onRecompute(
    NeedRecommendationsRecomputeRequested event,
    Emitter<NeedRecommendationsState> emit,
  ) => _command(emit, () async {
    await _repository.recommendForNeed(_companyId, _needId, tenantId: _tenantId);
    _polls = 0;
    await _onLoad(const NeedRecommendationsLoadRequested(), emit);
  });

  Future<void> _onDismiss(
    NeedRecommendationsDismissRequested event,
    Emitter<NeedRecommendationsState> emit,
  ) {
    final NeedRecommendationsDismissRequested(:item) = event;
    return _command(emit, () async {
      await _repository.dismissRecommendation(_companyId, _needId, item.company.companyId);
      if (isClosed) return;
      final data = state.data;
      emit(state.copy(data: data?.without(item.company.companyId), hidden: item));
      _polls = 0;
      await _onLoad(const NeedRecommendationsLoadRequested(), emit);
    });
  }

  Future<void> _onRestore(
    NeedRecommendationsRestoreRequested event,
    Emitter<NeedRecommendationsState> emit,
  ) => _command(emit, () async {
    final hidden = state.hidden;
    if (hidden == null) return;
    await _repository.restoreRecommendation(_companyId, _needId, hidden.company.companyId);
    if (isClosed) return;
    emit(state.copy(clearHidden: true));
    _polls = 0;
    await _onLoad(const NeedRecommendationsLoadRequested(), emit);
  });

  Future<void> _command(
    Emitter<NeedRecommendationsState> emit,
    Future<void> Function() action,
  ) async {
    if (state.busy) return;
    emit(state.copy(busy: true, clearFailure: true));
    try {
      await action();
      if (!isClosed) emit(state.copy(busy: false));
    } catch (error) {
      if (!isClosed) emit(state.copy(busy: false, failure: communityFailure(error)));
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    _realtime?.cancel();
    return super.close();
  }
}
