import '../../domain/verification_case.dart';
import '../../domain/verification_case_view.dart';
import '../../domain/company_profile_change.dart';
import 'dart:typed_data';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../domain/verification_repository.dart';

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
  final List<VerificationCaseView> cases;
  final List<CompanyProfileChange> changes;
  final bool loaded;
  final bool loading;
  final bool busy;
  final AppFailure? failure;

  bool get writable => loaded && !loading && !busy;
  List<VerificationCaseView> get open =>
      cases.where((view) => openVerificationStatuses.contains(caseStatus(view))).toList();
  List<VerificationCaseView> get closed =>
      cases.where((view) => !openVerificationStatuses.contains(caseStatus(view))).toList();
  bool get hasOpenChangeRequest => open.any((view) => caseKind(view) == 'CHANGE_REQUEST');
  VerificationCaseView? get openReverification =>
      open.where((view) => caseKind(view) == 'REVERIFICATION').firstOrNull;

  VerificationState copyWith({
    List<VerificationCaseView>? cases,
    List<CompanyProfileChange>? changes,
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

VerificationCase caseOf(VerificationCaseView view) => view.record;
String caseStatus(VerificationCaseView view) => view.record.status;
String caseKind(VerificationCaseView view) => view.record.kind;

class VerificationCubit extends Cubit<VerificationState> {
  VerificationCubit(this.repository, this.companyId) : super(const VerificationState());
  final VerificationRepository repository;
  final String companyId;
  Future<Uint8List> document(VerificationCaseView view, String documentId) =>
      repository.document(companyId, view.record.caseId, documentId);

  Future<void> load() async {
    if (state.loading || state.busy) return;
    emit(state.copyWith(loading: true));
    try {
      final cases = await repository.caseViews(companyId);
      final changes = await repository.changes(companyId);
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
      final cases = await repository.caseViews(companyId);
      final changes = await repository.changes(companyId);
      if (!isClosed) emit(VerificationState(cases: cases, changes: changes, loaded: true));
      return true;
    } catch (error) {
      if (!isClosed) emit(state.copyWith(busy: false, failure: _failure(error)));
      return false;
    }
  }

  Future<bool> createChangeRequest(Json values) =>
      _write(() => repository.createChangeRequest(companyId, values));
  Future<bool> updateChangeRequest(VerificationCaseView view, Json values) => _write(
    () => repository.updateChangeRequest(
      companyId,
      view.record.caseId,
      values,
      _verificationVersion(view.record.version),
    ),
  );
  Future<bool> submit(VerificationCaseView view) => _write(
    () =>
        repository.submit(companyId, view.record.caseId, _verificationVersion(view.record.version)),
  );
  Future<bool> cancel(VerificationCaseView view) => _write(
    () =>
        repository.cancel(companyId, view.record.caseId, _verificationVersion(view.record.version)),
  );
  Future<bool> upload(
    VerificationCaseView view,
    String documentType,
    String fileName,
    Uint8List bytes,
  ) => _write(
    () => repository.upload(
      companyId,
      view.record.caseId,
      _verificationVersion(view.record.version),
      documentType,
      fileName,
      bytes,
    ),
  );
  Future<bool> deleteDocument(VerificationCaseView view, String documentId) => _write(
    () => repository.deleteDocument(
      companyId,
      view.record.caseId,
      documentId,
      _verificationVersion(view.record.version),
    ),
  );

  AppFailure _failure(Object error) =>
      error is AppFailure ? error : const AppFailure(FailureCategory.unexpected);
}

int _verificationVersion(int? version) {
  if (version == null || version < 0) throw const AppFailure(FailureCategory.unexpected);
  return version;
}
