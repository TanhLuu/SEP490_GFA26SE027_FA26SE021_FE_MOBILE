import '../../../../core/bloc/bloc_reply.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';

import '../../../../core/error/as_failure.dart';

export '../../../../core/bloc/bloc_reply.dart';

part 'revocable_list_event.dart';

/// List with a per-item revoke action (sessions, devices).
final class RevocableListState<T> {
  const RevocableListState({
    this.loading = true,
    this.items = const [],
    this.loadFailure,
    this.revokingId,
    this.actionFailure,
  });

  final bool loading;
  final List<T> items;
  final AppFailure? loadFailure;
  final String? revokingId;
  final AppFailure? actionFailure;
}

class RevocableListBloc<T> extends Bloc<RevocableListEvent, RevocableListState<T>> {
  RevocableListBloc({required this._load, required this._revoke}) : super(RevocableListState<T>()) {
    on<RevocableListLoadRequested>((event, emit) => event.settle(() => _reload(emit)));
    on<RevocableListRevokeRequested>((event, emit) => event.settle(() => _onRevoke(event, emit)));
  }

  final Future<List<T>> Function() _load;
  final Future<void> Function(String id) _revoke;

  Future<void> _reload(Emitter<RevocableListState<T>> emit) async {
    emit(RevocableListState<T>(items: state.items));
    try {
      final items = await _load();
      if (!isClosed) emit(RevocableListState<T>(loading: false, items: items));
    } catch (error) {
      if (!isClosed) {
        emit(
          RevocableListState<T>(loading: false, items: state.items, loadFailure: asFailure(error)),
        );
      }
    }
  }

  Future<void> _onRevoke(
    RevocableListRevokeRequested event,
    Emitter<RevocableListState<T>> emit,
  ) async {
    final id = event.id;
    if (state.revokingId != null) return;
    emit(RevocableListState<T>(loading: false, items: state.items, revokingId: id));
    try {
      await _revoke(id);
      if (!isClosed) await _reload(emit);
    } catch (error) {
      if (!isClosed) {
        emit(
          RevocableListState<T>(
            loading: false,
            items: state.items,
            actionFailure: asFailure(error),
          ),
        );
      }
    }
  }
}
