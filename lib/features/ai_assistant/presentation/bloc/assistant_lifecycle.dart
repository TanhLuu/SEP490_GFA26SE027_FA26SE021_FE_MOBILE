part of 'assistant_bloc.dart';

extension _AssistantLifecycle on AssistantBloc {
  Future<void> _resume(Emitter<AssistantState> emit) async {
    final backgroundedAt = _backgroundedAt;
    _backgroundedAt = null;
    if (backgroundedAt != null &&
        _now().difference(backgroundedAt) >= const Duration(minutes: 15)) {
      // Expiry is local and must work offline, without logging out or waiting for an API.
      // Invalidate first so a delayed response cannot enter the new conversation.
      final operation = _operation;
      _operation = null;
      operation?.cancel();
      _access?.cancel();
      _accessRevision++;
      _conversation = null;
      _attemptText = null;
      _attemptId = null;
      _turnId = null;
      emit(
        state.copy(
          phase: AssistantPhase.idle,
          messages: const [],
          failure: null,
          lastSubmittedText: null,
          resetCount: state.resetCount + 1,
          uncertain: false,
          readingProgress: null,
        ),
      );
    }
    await _loadAccess(emit);
  }
}
