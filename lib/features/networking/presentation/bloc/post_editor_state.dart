part of 'post_editor_bloc.dart';

final class PostEditorState {
  const PostEditorState({
    this.result,
    this.copy,
    this.loading = false,
    this.busy = false,
    this.requiresReload = false,
    this.loadFailure,
    this.failure,
    this.message,
    this.revision = 0,
    this.savedRevision = 0,
  });
  final BusinessNeed? result, copy;
  final bool loading, busy, requiresReload;
  final AppFailure? loadFailure, failure;
  final String? message;
  final int revision, savedRevision;

  /// Commands retain the saved post, and clear feedback from the previous command.
  PostEditorState copyWith({
    BusinessNeed? result,
    BusinessNeed? copy,
    bool? loading,
    bool? busy,
    bool requiresReload = false,
    AppFailure? loadFailure,
    AppFailure? failure,
    String? message,
    int? revision,
    int? savedRevision,
  }) => PostEditorState(
    result: result ?? this.result,
    copy: copy ?? this.copy,
    loading: loading ?? this.loading,
    busy: busy ?? this.busy,
    requiresReload: requiresReload,
    loadFailure: loadFailure,
    failure: failure,
    message: message,
    revision: revision ?? this.revision,
    savedRevision: savedRevision ?? this.savedRevision,
  );
}
