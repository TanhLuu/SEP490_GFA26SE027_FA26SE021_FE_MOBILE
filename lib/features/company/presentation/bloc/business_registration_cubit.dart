export 'registration_list_cubit.dart';
import '../../domain/company_record.dart';
import '../../domain/registration_record.dart';
import '../../domain/registration_view.dart';
import '../../domain/document_requirement.dart';
import '../../domain/company_document.dart';
import '../../domain/registration_history_entry.dart';
import 'dart:typed_data';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../domain/business_registration_repository.dart';
import '../../../../core/error/as_failure.dart';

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
  List<DocumentRequirement> get availableDocumentTypes => documentTypes
      .where((type) => !documents.any((doc) => doc.documentType == type.code))
      .toList();
  List<DocumentRequirement> get missingDocumentTypes => documentChecklist.missingTypes;
  bool get documentsComplete => documentChecklist.isComplete;
  CompanyRecord get company => view?.company ?? const CompanyRecord();
  bool get editable => const ['DRAFT', 'NEED_MORE_INFO'].contains(registration.status);
  bool get writable => !loading && !busy && !reloadRequired;
}

class BusinessRegistrationCubit extends Cubit<BusinessRegistrationState> {
  BusinessRegistrationCubit(this.repository, this.id) : super(const BusinessRegistrationState());
  final BusinessRegistrationRepository repository;
  final String? id;
  Future<Uint8List> download(String document) => repository.download(id!, document);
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
  Future<void> _read({String success = ''}) async {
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

  Future<void> load() async {
    if (state.loading || state.busy) return;
    emit(_with(loading: true));
    try {
      if (id == null) {
        final mine = await repository.minePage(1);
        final exists = mine.total > 0 || mine.items.isNotEmpty;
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
      await _read();
    } catch (error) {
      if (!isClosed) emit(_with(reloadRequired: true, failure: asFailure(error)));
    }
  }

  Future<String?> create(Json fields) async {
    if (id != null || !state.writable) return null;
    emit(_with(busy: true));
    try {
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
  }

  Future<bool> _write(Future<void> Function() action) async {
    if (id == null || state.view == null || !state.writable || !state.editable) return false;
    emit(_with(busy: true));
    var saved = false;
    try {
      await action();
      saved = true;
      await _read(success: 'Đã lưu thay đổi.');
      return true;
    } catch (error) {
      final failure = asFailure(error);
      if (failure.code == 'REGISTRATION_DOCUMENTS_REQUIRED') {
        try {
          await _read();
        } catch (_) {
          /* Preserve the original failure; retry reads through load(). */
        }
      }
      if (!isClosed) {
        emit(
          _with(
            reloadRequired:
                saved ||
                failure.statusCode == null ||
                failure.statusCode == 409 ||
                failure.statusCode == 401 ||
                failure.statusCode! >= 500,
            failure: failure,
          ),
        );
      }
      return saved;
    }
  }

  Future<bool> save(Json fields) {
    final version = _requireRegistrationVersion(state.registration.version),
        companyVersion = _requireRegistrationVersion(state.company.version);
    return _write(() => repository.save(id!, fields, version, companyVersion));
  }

  Future<bool> submit() {
    if (!state.documentsComplete) return Future.value(false);
    final version = _requireRegistrationVersion(state.registration.version);
    final resubmit = state.registration.status != 'DRAFT';
    return _write(() => repository.submit(id!, version, resubmit: resubmit));
  }

  Future<bool> deleteDocument(String documentId) {
    final version = _requireRegistrationVersion(state.registration.version);
    return _write(() => repository.deleteDocument(id!, documentId, version));
  }

  Future<bool> upload(String type, String name, Uint8List bytes) {
    final version = _requireRegistrationVersion(state.registration.version);
    return _write(() => repository.upload(id!, version, type, name, bytes));
  }
}

int _requireRegistrationVersion(int? version) {
  if (version == null || version < 0) throw const AppFailure(FailureCategory.unexpected);
  return version;
}
