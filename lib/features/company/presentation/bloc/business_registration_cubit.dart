import 'dart:typed_data';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../data/business_registration_repository.dart';

AppFailure _failure(Object error) =>
    error is AppFailure ? error : const AppFailure(FailureCategory.unexpected);

final class RegistrationListState {
  const RegistrationListState({
    this.items = const [],
    this.page = 0,
    this.total = 0,
    this.loading = false,
    this.failure,
  });
  final List<Json> items;
  final int page, total;
  final bool loading;
  final AppFailure? failure;
}

class RegistrationListCubit extends Cubit<RegistrationListState> {
  RegistrationListCubit(this.repository) : super(const RegistrationListState());
  final BusinessRegistrationRepository repository;
  Future<void> load({bool more = false}) async {
    if (state.loading) return;
    final old = state;
    emit(RegistrationListState(items: old.items, page: old.page, total: old.total, loading: true));
    try {
      final result = await repository.mine(more ? old.page + 1 : 1);
      final items = jsonRows(result['items']);
      if (!isClosed) {
        emit(
          RegistrationListState(
            items: more ? [...old.items, ...items] : items,
            page: (result['page'] as num).toInt(),
            total: (result['total'] as num).toInt(),
          ),
        );
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          RegistrationListState(
            items: old.items,
            page: old.page,
            total: old.total,
            failure: _failure(error),
          ),
        );
      }
    }
  }
}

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
  final Json? view;
  final List<Json> documents, history;
  final bool loading, busy, reloadRequired;
  final AppFailure? failure;
  final String success;
  Json get registration => jsonObject(view?['registration'] ?? const <String, dynamic>{});
  Json get documentChecklist => jsonObject(view?['documentChecklist'] ?? const <String, dynamic>{});
  List<Json> get documentTypes => jsonRows(documentChecklist['types']);
  List<Json> get availableDocumentTypes => documentTypes
      .where((type) => !documents.any((doc) => doc['documentType'] == type['code']))
      .toList();
  List<Json> get missingDocumentTypes => jsonRows(documentChecklist['missingTypes']);
  bool get documentsComplete => documentChecklist['isComplete'] == true;
  Json get company => jsonObject(view?['company'] ?? const <String, dynamic>{});
  bool get editable =>
      const ['DRAFT', 'NEED_MORE_INFO', 'REJECTED'].contains(registration['status']);
  bool get writable => !loading && !busy && !reloadRequired;
}

class BusinessRegistrationCubit extends Cubit<BusinessRegistrationState> {
  BusinessRegistrationCubit(this.repository, this.id) : super(const BusinessRegistrationState());
  final BusinessRegistrationRepository repository;
  final String? id;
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
      repository.detail(id!),
      repository.documents(id!),
      repository.history(id!),
    ]);
    final view = result[0] as Json;
    versionOf(jsonObject(view['registration']));
    versionOf(jsonObject(view['company']));
    if (!isClosed) {
      emit(
        BusinessRegistrationState(
          view: view,
          documents: result[1] as List<Json>,
          history: result[2] as List<Json>,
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
        final mine = await repository.mine(1);
        final exists = (mine['total'] as num) > 0 || jsonRows(mine['items']).isNotEmpty;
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
      if (!isClosed) emit(_with(reloadRequired: true, failure: _failure(error)));
    }
  }

  Future<String?> create(Json fields) async {
    if (id != null || !state.writable) return null;
    emit(_with(busy: true));
    try {
      final result = await repository.create(fields);
      final created = textOf(jsonObject(result['registration']), 'registrationId');
      if (created.isEmpty) throw const AppFailure(FailureCategory.unexpected);
      if (!isClosed) emit(_with(reloadRequired: true));
      return created;
    } catch (error) {
      final failure = _failure(error);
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
      final failure = _failure(error);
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
    final version = versionOf(state.registration), companyVersion = versionOf(state.company);
    return _write(() => repository.save(id!, fields, version, companyVersion));
  }

  Future<bool> submit() {
    if (!state.documentsComplete) return Future.value(false);
    final version = versionOf(state.registration);
    final resubmit = state.registration['status'] != 'DRAFT';
    return _write(() => repository.submit(id!, version, resubmit: resubmit));
  }

  Future<bool> deleteDocument(String documentId) {
    final version = versionOf(state.registration);
    return _write(() => repository.deleteDocument(id!, documentId, version));
  }

  Future<bool> upload(String type, String name, Uint8List bytes) {
    final version = versionOf(state.registration);
    return _write(() => repository.upload(id!, version, type, name, bytes));
  }
}
