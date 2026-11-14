import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';

import '../../../../core/error/as_failure.dart';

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

class RevocableListCubit<T> extends Cubit<RevocableListState<T>> {
  RevocableListCubit({required this._load, required this._revoke}) : super(RevocableListState<T>());

  final Future<List<T>> Function() _load;
  final Future<void> Function(String id) _revoke;

  Future<void> load() async {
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

  Future<void> revoke(String id) async {
    if (state.revokingId != null) return;
    emit(RevocableListState<T>(loading: false, items: state.items, revokingId: id));
    try {
      await _revoke(id);
      if (!isClosed) await load();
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
