part of 'post_editor_bloc.dart';

sealed class PostEditorEvent {
  const PostEditorEvent();
}

final class PostEditorLoadRequested extends PostEditorEvent with Reply<void> {}

final class PostEditorSaveRequested extends PostEditorEvent with Reply<bool> {
  PostEditorSaveRequested(this.post, this.input, {this.publish = false});
  final String? post;
  final Map<String, Object?> input;
  final bool publish;
}

/// Deletes the draft [post]; the page leaves the editor when it succeeds.
final class PostEditorDeleteRequested extends PostEditorEvent with Reply<bool> {
  PostEditorDeleteRequested(this.post);
  final BusinessNeed post;
}

final class PostEditorTransitionRequested extends PostEditorEvent with Reply<bool> {
  PostEditorTransitionRequested(this.post, this.action);
  final BusinessNeed post;
  final String action;
}
