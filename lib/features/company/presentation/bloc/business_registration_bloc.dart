import '../../../../core/bloc/bloc_reply.dart';

export '../../../../core/bloc/bloc_reply.dart';
export 'registration_list_bloc.dart';
import '../../domain/company_record.dart';
import '../../domain/registration_record.dart';
import '../../domain/registration_view.dart';
import '../../domain/document_requirement.dart';
import '../../domain/company_document.dart';
import '../../domain/registration_history_entry.dart';
import '../../domain/registration_document_policy.dart';
import 'dart:typed_data';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../domain/business_registration_repository.dart';
import '../../../../core/error/as_failure.dart';

part 'business_registration_event.dart';

final class BusinessRegistrationState {
  const BusinessRegistrationState({
    this.view,
    this.documents = const [],
    this.history = const [],
    this.loading = false,
    this.busy = false,
    this.reloadRequired = false,
    this.failure,
    this.success = '',
  });
  final RegistrationView? view;
  final List<CompanyDocument> documents;
  final List<RegistrationHistoryEntry> history;
  final bool loading, busy, reloadRequired;
  final AppFailure? failure;
  final String success;
  RegistrationRecord get registration => view?.registration ?? const RegistrationRecord();
  RegistrationChecklist get documentChecklist => view?.checklist ?? const RegistrationChecklist();
  List<DocumentRequirement> get documentTypes => documentChecklist.types;
  List<DocumentRequirement> get availableDocumentTypes =>
      documentTypes.where((type) => roomFor(type.code) > 0).toList();

  int get remainingFiles => (RegistrationDocumentPolicy.maxFiles - documents.length).clamp(
    0,
    RegistrationDocumentPolicy.maxFiles,
  );
  int countFor(String type) => documents.where((doc) => doc.documentType == type).length;
  int roomFor(String type) =>
      (RegistrationDocumentPolicy.maxFilesPerType - countFor(type)).clamp(0, remainingFiles);
  List<DocumentRequirement> get missingDocumentTypes => documentChecklist.missingTypes;
  bool get documentsComplete => documentChecklist.isComplete;
  CompanyRecord get company => view?.company ?? const CompanyRecord();
  bool get editable => const ['DRAFT', 'NEED_MORE_INFO'].contains(registration.status);
  bool get writable => !loading && !busy && !reloadRequired;
}

class BusinessRegistrationBloc extends Bloc<BusinessRegistrationEvent, BusinessRegistrationState> {
  BusinessRegistrationBloc(this.repository, this.id) : super(const BusinessRegistrationState()) {
    on<BusinessRegistrationDownloadRequested>(_onDownload);
    on<BusinessRegistrationLoadRequested>(
      (event, emit) => event.settle(() => _onLoad(event, emit)),
    );
    on<BusinessRegistrationCreateRequested>(_onCreate);
    on<BusinessRegistrationSaveRequested>(_onSave);
    on<BusinessRegistrationSubmitted>(_onSubmit);
    on<BusinessRegistrationCancelRequested>(_onCancel);
    on<BusinessRegistrationDeleteDocumentRequested>(_onDeleteDocument);
    on<BusinessRegistrationUploadRequested>(_onUpload);
  }
  final BusinessRegistrationRepository repository;
  final String? id;
  Future<void> _onDownload(
    BusinessRegistrationDownloadRequested event,
    Emitter<BusinessRegistrationState> emit,
  ) {
    final BusinessRegistrationDownloadRequested(:document) = event;
    return event.settle(() => repository.download(id!, document));
  }

  BusinessRegistrationState _with({
    bool loading = false,
    bool busy = false,
    bool reloadRequired = false,
    AppFailure? failure,
    String success = '',
  }) => BusinessRegistrationState(
    view: state.view,
    documents: state.documents,
    history: state.history,
    loading: loading,
    busy: busy,
    reloadRequired: reloadRequired,
    failure: failure,
    success: success,
  );
  Future<void> _read(Emitter<BusinessRegistrationState> emit, {String success = ''}) async {
    final result = await Future.wait<Object>([
      repository.detailView(id!),
      repository.documentRecords(id!),
      repository.historyEntries(id!),
    ]);
    final view = result[0] as RegistrationView;
    _requireRegistrationVersion(view.registration.version);
    _requireRegistrationVersion(view.company.version);
    if (!isClosed) {
      emit(
        BusinessRegistrationState(
          view: view,
          documents: result[1] as List<CompanyDocument>,
          history: result[2] as List<RegistrationHistoryEntry>,
          success: success,
        ),
      );
    }
  }

  Future<void> _onLoad(
    BusinessRegistrationLoadRequested event,
    Emitter<BusinessRegistrationState> emit,
  ) async {
    if (state.loading || state.busy) return;
    emit(_with(loading: true));
    try {
      if (id == null) {
        final exists = await _hasRegistration();
        if (!isClosed) {
          emit(
            _with(
              reloadRequired: exists,
              failure: exists
                  ? const AppFailure(
                      FailureCategory.conflict,
                      statusCode: 409,
                      code: 'REGISTRATION_ALREADY_EXISTS',
                    )
                  : null,
            ),
          );
        }
        return;
      }
      await _read(emit);
    } catch (error) {
      if (!isClosed) emit(_with(reloadRequired: true, failure: asFailure(error)));
    }
  }

  Future<bool> _hasRegistration() async =>
      (await repository.minePage(1)).items.any((item) => !item.cancelled);

  Future<void> _onCreate(
    BusinessRegistrationCreateRequested event,
    Emitter<BusinessRegistrationState> emit,
  ) {
    final BusinessRegistrationCreateRequested(:fields) = event;
    return event.settle(() async {
      // After an answer that never came, sending again first checks what the server holds.
      final recheck = state.reloadRequired;
      if (id != null || state.loading || state.busy || (recheck && state.failure == null)) {
        return null;
      }
      emit(_with(busy: true, reloadRequired: recheck));
      try {
        if (recheck && await _hasRegistration()) {
          throw const AppFailure(
            FailureCategory.conflict,
            statusCode: 409,
            code: 'REGISTRATION_ALREADY_EXISTS',
          );
        }
        final result = await repository.createView(fields);
        final created = result.registration.registrationId;
        if (created.isEmpty) throw const AppFailure(FailureCategory.unexpected);
        if (!isClosed) emit(_with(reloadRequired: true));
        return created;
      } catch (error) {
        final failure = asFailure(error);
        final uncertain =
            failure.code == 'REGISTRATION_ALREADY_EXISTS' ||
            failure.statusCode == null ||
            failure.statusCode! >= 500 ||
            failure.statusCode == 401;
        if (!isClosed) emit(_with(reloadRequired: uncertain, failure: failure));
        return null;
      }
    });
  }

  Future<bool> _write(
    Emitter<BusinessRegistrationState> emit,
    Future<void> Function() action, {
    bool? allowed,
    String success = 'Đã lưu thay đổi.',
  }) async {
    if (id == null || state.view == null || !state.writable || !(allowed ?? state.editable)) {
      return false;
    }
    emit(_with(busy: true));
    var saved = false;
    try {
      await action();
      saved = true;
      await _read(emit, success: success);
      return true;
    } catch (error) {
      final failure = asFailure(error);
      if (failure.code == 'REGISTRATION_DOCUMENTS_REQUIRED') {
        try {
          await _read(emit);
        } catch (_) {
          /* Preserve the original failure; retry reads through add(BusinessRegistrationLoadRequested()). */
        }
      }
      // A tax ID held by another company says nothing about this registration: what is on screen
      // is still current, so it can be corrected right away.
      final taxIdTaken = failure.code == 'COMPANY_TAX_ID_IN_USE';
      if (!isClosed) {
        emit(
          _with(
            reloadRequired:
                saved ||
                failure.statusCode == null ||
                (failure.statusCode == 409 && !taxIdTaken) ||
                failure.statusCode == 401 ||
                failure.statusCode! >= 500,
            failure: failure,
          ),
        );
      }
      return saved;
    }
  }

  Future<void> _onSave(
    BusinessRegistrationSaveRequested event,
    Emitter<BusinessRegistrationState> emit,
  ) {
    final BusinessRegistrationSaveRequested(:fields) = event;
    return event.settle(() {
      final version = _requireRegistrationVersion(state.registration.version),
          companyVersion = _requireRegistrationVersion(state.company.version);
      return _write(emit, () => repository.save(id!, fields, version, companyVersion));
    });
  }

  Future<void> _onSubmit(
    BusinessRegistrationSubmitted event,
    Emitter<BusinessRegistrationState> emit,
  ) => event.settle(() {
    if (!state.documentsComplete) return Future.value(false);
    final version = _requireRegistrationVersion(state.registration.version);
    final resubmit = state.registration.status != 'DRAFT';
    return _write(
      emit,
      () => repository.submit(id!, version, resubmit: resubmit),
      success: 'Đã nộp hồ sơ.',
    );
  });

  Future<void> _onCancel(
    BusinessRegistrationCancelRequested event,
    Emitter<BusinessRegistrationState> emit,
  ) => event.settle(() {
    final version = _requireRegistrationVersion(state.registration.version);
    return _write(
      emit,
      () => repository.cancel(id!, version),
      allowed: state.registration.cancellable,
      success: 'Đã hủy hồ sơ.',
    );
  });

  Future<void> _onDeleteDocument(
    BusinessRegistrationDeleteDocumentRequested event,
    Emitter<BusinessRegistrationState> emit,
  ) {
    final BusinessRegistrationDeleteDocumentRequested(:documentId) = event;
    return event.settle(() {
      final version = _requireRegistrationVersion(state.registration.version);
      return _write(emit, () => repository.deleteDocument(id!, documentId, version));
    });
  }

  Future<void> _onUpload(
    BusinessRegistrationUploadRequested event,
    Emitter<BusinessRegistrationState> emit,
  ) {
    final BusinessRegistrationUploadRequested(:type, :name, :bytes) = event;
    return event.settle(() {
      final version = _requireRegistrationVersion(state.registration.version);
      return _write(emit, () => repository.upload(id!, version, type, name, bytes));
    });
  }
}

int _requireRegistrationVersion(int? version) {
  if (version == null || version < 0) throw const AppFailure(FailureCategory.unexpected);
  return version;
}
