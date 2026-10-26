import 'dart:typed_data';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../data/verification_repository.dart';

const openVerificationStatuses = {'AWAITING_OWNER', 'SUBMITTED', 'UNDER_REVIEW'};

final class VerificationState {
  const VerificationState({
    this.cases = const [],
    this.changes = const [],
    this.loaded = false,
    this.loading = false,
    this.busy = false,
    this.failure,
  });
  final List<Json> cases;
  final List<Json> changes;
  final bool loaded;
  final bool loading;
  final bool busy;
  final AppFailure? failure;

  bool get writable => loaded && !loading && !busy;
  List<Json> get open =>
      cases.where((view) => openVerificationStatuses.contains(caseStatus(view))).toList();
  List<Json> get closed =>
      cases.where((view) => !openVerificationStatuses.contains(caseStatus(view))).toList();
  bool get hasOpenChangeRequest => open.any((view) => caseKind(view) == 'CHANGE_REQUEST');
  Json? get openReverification =>
      open.where((view) => caseKind(view) == 'REVERIFICATION').firstOrNull;

  VerificationState copyWith({
    List<Json>? cases,
    List<Json>? changes,
    bool? loaded,
    bool? loading,
    bool? busy,
    AppFailure? failure,
    bool clearFailure = false,
  }) => VerificationState(
    cases: cases ?? this.cases,
    changes: changes ?? this.changes,
    loaded: loaded ?? this.loaded,
    loading: loading ?? this.loading,
    busy: busy ?? this.busy,
    failure: clearFailure ? null : (failure ?? this.failure),
  );
}

Json caseOf(Json view) => jsonObject(view['case'] ?? {});
String caseStatus(Json view) => textOf(caseOf(view), 'status');
String caseKind(Json view) => textOf(caseOf(view), 'kind');

class VerificationCubit extends Cubit<VerificationState> {
  VerificationCubit(this.repository, this.companyId) : super(const VerificationState());
  final VerificationRepository repository;
  final String companyId;

  Future<void> load() async {
    if (state.loading || state.busy) return;
    emit(state.copyWith(loading: true));
    try {
      final cases = await repository.cases(companyId);
      final changes = await repository.profileChanges(companyId);
      if (!isClosed) {
        emit(VerificationState(cases: cases, changes: changes, loaded: true));
      }
    } catch (error) {
      if (!isClosed) emit(state.copyWith(loading: false, failure: _failure(error)));
    }
  }

  /// Runs one write and reloads the cases; true when the Company accepted it.
  Future<bool> _write(Future<void> Function() action) async {
    if (!state.writable) return false;
    emit(state.copyWith(busy: true, clearFailure: true));
    try {
      await action();
      final cases = await repository.cases(companyId);
      final changes = await repository.profileChanges(companyId);
      if (!isClosed) emit(VerificationState(cases: cases, changes: changes, loaded: true));
      return true;
    } catch (error) {
      if (!isClosed) emit(state.copyWith(busy: false, failure: _failure(error)));
      return false;
    }
  }

  Future<bool> createChangeRequest(Json values) =>
      _write(() => repository.createChangeRequest(companyId, values));
  Future<bool> updateChangeRequest(Json view, Json values) => _write(
    () => repository.updateChangeRequest(
      companyId,
      textOf(caseOf(view), 'caseId'),
      values,
      versionOf(caseOf(view)),
    ),
  );
  Future<bool> submit(Json view) => _write(
    () => repository.submit(companyId, textOf(caseOf(view), 'caseId'), versionOf(caseOf(view))),
  );
  Future<bool> cancel(Json view) => _write(
    () => repository.cancel(companyId, textOf(caseOf(view), 'caseId'), versionOf(caseOf(view))),
  );
  Future<bool> recall(Json view) => _write(
    () => repository.recall(companyId, textOf(caseOf(view), 'caseId'), versionOf(caseOf(view))),
  );
  Future<bool> upload(Json view, String documentType, String fileName, Uint8List bytes) => _write(
    () => repository.upload(
      companyId,
      textOf(caseOf(view), 'caseId'),
      versionOf(caseOf(view)),
      documentType,
      fileName,
      bytes,
    ),
  );
  Future<bool> deleteDocument(Json view, String documentId) => _write(
    () => repository.deleteDocument(
      companyId,
      textOf(caseOf(view), 'caseId'),
      documentId,
      versionOf(caseOf(view)),
    ),
  );

  AppFailure _failure(Object error) =>
      error is AppFailure ? error : const AppFailure(FailureCategory.unexpected);
}
