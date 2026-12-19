part of 'assistant_bloc.dart';

extension _AssistantAccess on AssistantBloc {
  Future<void> _loadAccess(Emitter<AssistantState> emit, {bool withDocuments = true}) async {
    if (!_alive) return;
    _access?.cancel();
    final cancellation = RequestCancellation();
    _access = cancellation;
    final revision = ++_accessRevision;
    emit(state.copy(checkingAccess: true));
    final allowanceJob = _capture(
      repository.allowance(company, tenant, cancellation: cancellation),
    );
    final documentsJob = _capture(
      withDocuments
          ? repository.documents(company, tenant, cancellation: cancellation)
          : Future.value(state.documents),
    );
    final (allowance, allowanceFailure) = await allowanceJob;
    final (documents, documentsFailure) = await documentsJob;
    if (!_alive || cancellation.isCancelled || revision != _accessRevision) return;
    final accessRestored =
        allowanceFailure == null &&
        allowance != null &&
        allowance.included &&
        allowance.remaining > 0;
    emit(
      state.copy(
        checkingAccess: false,
        documents: documents,
        documentsReady: withDocuments
            ? documentsFailure == null && documents != null
            : state.documentsReady,
        documentsFailure: withDocuments ? documentsFailure : state.documentsFailure,
        allowance: allowance,
        allowanceFailure: allowanceFailure,
        failure: accessRestored && assistantAccessCodes.contains(state.failure?.code)
            ? null
            : state.failure,
      ),
    );
  }

  Future<bool> _selectDocuments(
    AssistantDocumentsSelected event,
    Emitter<AssistantState> emit,
  ) async {
    if (state.busy ||
        state.uncertain ||
        state.checkingAccess ||
        !state.documentsReady ||
        state.documentsFailure != null ||
        state.documents.isEmpty) {
      return false;
    }
    final ids = event.ids?.toSet().toList();
    ids?.sort();
    if (ids != null &&
        (ids.isEmpty ||
            ids.length > 5 ||
            ids.any((id) => !state.documents.any((d) => d.id == id)))) {
      return false;
    }
    final chosen = ids != null && ids.length == state.documents.length ? null : ids;
    final previous = state.selectedDocumentIds?.toList();
    previous?.sort();
    if (chosen?.join(',') == previous?.join(',')) return true;
    await _reset(const AssistantResetRequested(), emit, preserveDraft: true);
    if (!_alive || state.failure != null) return false;
    emit(state.copy(selectedDocumentIds: chosen));
    return true;
  }
}
