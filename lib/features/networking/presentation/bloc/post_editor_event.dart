part of 'post_editor_bloc.dart';

sealed class PostEditorEvent {
  const PostEditorEvent();
}

final class PostEditorSaveRequested extends PostEditorEvent with Reply<bool> {
  PostEditorSaveRequested(this.post, this.input);
  final String? post;
  final Map<String, Object?> input;
}

final class PostEditorTransitionRequested extends PostEditorEvent with Reply<bool> {
  PostEditorTransitionRequested(this.post, this.action);
  final BusinessNeed post;
  final String action;
}
