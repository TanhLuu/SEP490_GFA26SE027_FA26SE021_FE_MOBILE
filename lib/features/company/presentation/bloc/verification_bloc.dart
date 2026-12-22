import '../../../../core/bloc/bloc_reply.dart';

export '../../../../core/bloc/bloc_reply.dart';
import '../../domain/verification_case.dart';
import '../../domain/verification_case_view.dart';
import '../../domain/company_documents.dart';
import '../../domain/company_profile_change.dart';
import 'dart:typed_data';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../domain/verification_repository.dart';

part 'verification_event.dart';

const openVerificationStatuses = {'AWAITING_OWNER', 'SUBMITTED', 'UNDER_REVIEW'};

final class VerificationState {
  const VerificationState({
    this.cases = const [],
    this.changes = const [],
    this.documents,
    this.documentsFailed = false,
    this.loaded = false,
    this.loading = false,
    this.busy = false,
    this.failure,
  });
  final List<VerificationCaseView> cases;
  final List<CompanyProfileChange> changes;

  /// Null while it is loading or when it could not be read ([documentsFailed]).
  final CompanyDocuments? documents;
  final bool documentsFailed;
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

  /// The owner's own optional documents, still being prepared.
  VerificationCaseView? get selfDraft =>
      open.where((view) => view.selfSubmitted && caseStatus(view) == 'AWAITING_OWNER').firstOrNull;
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
    documents: documents,
    documentsFailed: documentsFailed,
    loaded: loaded ?? this.loaded,
    loading: loading ?? this.loading,
    busy: busy ?? this.busy,
    failure: clearFailure ? null : (failure ?? this.failure),
  );
}

VerificationCase caseOf(VerificationCaseView view) => view.record;
String caseStatus(VerificationCaseView view) => view.record.status;
String caseKind(VerificationCaseView view) => view.record.kind;

class VerificationBloc extends Bloc<VerificationEvent, VerificationState> {
  VerificationBloc(this.repository, this.companyId) : super(const VerificationState()) {
    on<VerificationDocumentRequested>(_onDocument);
    on<VerificationLoadRequested>((event, emit) => event.settle(() => _onLoad(event, emit)));
    on<VerificationCreateChangeRequestRequested>(_onCreateChangeRequest);
    on<VerificationUpdateChangeRequestRequested>(_onUpdateChangeRequest);
    on<VerificationSubmitted>(_onSubmit);
    on<VerificationCancelRequested>(_onCancel);
    on<VerificationUploadRequested>(_onUpload);
    on<VerificationDeleteDocumentRequested>(_onDeleteDocument);
    on<VerificationSelfSubmissionStarted>(_onStart);
    on<VerificationApprovedFileRequested>(
      (event, emit) => event.settle(() => repository.approvedFile(companyId, event.file)),
    );
  }
  final VerificationRepository repository;
  final String companyId;
  Future<void> _onDocument(VerificationDocumentRequested event, Emitter<VerificationState> emit) {
    final VerificationDocumentRequested(:view, :documentId) = event;
    return event.settle(() => repository.document(companyId, view.record.caseId, documentId));
  }

  Future<void> _onLoad(VerificationLoadRequested event, Emitter<VerificationState> emit) async {
    if (state.loading || state.busy) return;
    emit(state.copyWith(loading: true));
    try {
      final next = await _read();
      if (!isClosed) {
        emit(next);
      }
    } catch (error) {
      if (!isClosed) emit(state.copyWith(loading: false, failure: _failure(error)));
    }
  }

  /// The document list is read on its own: when it fails, the open cases stay usable and the page offers a retry.
  Future<VerificationState> _read() async {
    final cases = await repository.caseViews(companyId);
    final changes = await repository.changes(companyId);
    CompanyDocuments? documents;
    try {
      documents = await repository.documents(companyId);
    } catch (_) {}
    return VerificationState(
      cases: cases,
      changes: changes,
      documents: documents,
      documentsFailed: documents == null,
      loaded: true,
    );
  }

  /// Runs one write and reloads the cases; true when the Company accepted it.
  Future<bool> _write(Emitter<VerificationState> emit, Future<void> Function() action) async {
    if (!state.writable) return false;
    emit(state.copyWith(busy: true, clearFailure: true));
    try {
      await action();
      final next = await _read();
      if (!isClosed) emit(next);
      return true;
    } catch (error) {
      if (!isClosed) emit(state.copyWith(busy: false, failure: _failure(error)));
      return false;
    }
  }

  Future<void> _onCreateChangeRequest(
    VerificationCreateChangeRequestRequested event,
    Emitter<VerificationState> emit,
  ) {
    final VerificationCreateChangeRequestRequested(:values) = event;
    return event.settle(
      () => _write(emit, () => repository.createChangeRequest(companyId, values)),
    );
  }

  Future<void> _onUpdateChangeRequest(
    VerificationUpdateChangeRequestRequested event,
    Emitter<VerificationState> emit,
  ) {
    final VerificationUpdateChangeRequestRequested(:view, :values) = event;
    return event.settle(
      () => _write(
        emit,
        () => repository.updateChangeRequest(
          companyId,
          view.record.caseId,
          values,
          _verificationVersion(view.record.version),
        ),
      ),
    );
  }

  Future<void> _onSubmit(VerificationSubmitted event, Emitter<VerificationState> emit) {
    final VerificationSubmitted(:view) = event;
    return event.settle(
      () => _write(
        emit,
        () => repository.submit(
          companyId,
          view.record.caseId,
          _verificationVersion(view.record.version),
        ),
      ),
    );
  }

  Future<void> _onCancel(VerificationCancelRequested event, Emitter<VerificationState> emit) {
    final VerificationCancelRequested(:view) = event;
    return event.settle(
      () => _write(
        emit,
        () => repository.cancel(
          companyId,
          view.record.caseId,
          _verificationVersion(view.record.version),
        ),
      ),
    );
  }

  Future<void> _onUpload(VerificationUploadRequested event, Emitter<VerificationState> emit) {
    final VerificationUploadRequested(:view, :documentType, :fileName, :bytes) = event;
    return event.settle(() async {
      var saved = false;
      await _write(emit, () async {
        await repository.upload(
          companyId,
          view.record.caseId,
          _verificationVersion(view.record.version),
          documentType,
          fileName,
          bytes,
        );
        saved = true;
      });
      return saved;
    });
  }

  Future<void> _onStart(VerificationSelfSubmissionStarted event, Emitter<VerificationState> emit) {
    final VerificationSelfSubmissionStarted(:documentType, :fileName, :bytes) = event;
    return event.settle(() async {
      String? caseId;
      // The file is saved even when reading the page again fails, so the answer never depends on that.
      await _write(emit, () async {
        caseId = await repository.startSelfSubmission(companyId, documentType, fileName, bytes);
      });
      return caseId;
    });
  }

  Future<void> _onDeleteDocument(
    VerificationDeleteDocumentRequested event,
    Emitter<VerificationState> emit,
  ) {
    final VerificationDeleteDocumentRequested(:view, :documentId) = event;
    return event.settle(
      () => _write(
        emit,
        () => repository.deleteDocument(
          companyId,
          view.record.caseId,
          documentId,
          _verificationVersion(view.record.version),
        ),
      ),
    );
  }

  AppFailure _failure(Object error) =>
      error is AppFailure ? error : const AppFailure(FailureCategory.unexpected);
}

int _verificationVersion(int? version) {
  if (version == null || version < 0) throw const AppFailure(FailureCategory.unexpected);
  return version;
}
