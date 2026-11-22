import '../../../../core/bloc/bloc_reply.dart';

export '../../../../core/bloc/bloc_reply.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_models.dart';
import '../../../../core/bloc/command_bloc.dart';

part 'post_editor_event.dart';

class PostEditorBloc extends CommandBloc<PostEditorEvent, BusinessNeed> {
  PostEditorBloc(this.repository, this.company) {
    on<PostEditorSaveRequested>(_onSave);
    on<PostEditorTransitionRequested>(_onTransition);
    on<PostEditorDeleteRequested>(_onDelete);
  }
  final NetworkingRepository repository;
  final String company;
  Future<void> _onSave(PostEditorSaveRequested event, Emitter<CommandState<BusinessNeed>> emit) {
    final PostEditorSaveRequested(:post, :input) = event;
    return event.settle(() => run(emit, () => repository.savePost(company, post, input)));
  }

  Future<void> _onDelete(
    PostEditorDeleteRequested event,
    Emitter<CommandState<BusinessNeed>> emit,
  ) => event.settle(
    () => run(emit, () async {
      await repository.deletePost(company, event.post);
      return event.post;
    }),
  );

  Future<void> _onTransition(
    PostEditorTransitionRequested event,
    Emitter<CommandState<BusinessNeed>> emit,
  ) {
    final PostEditorTransitionRequested(:post, :action) = event;
    return event.settle(
      () => run(
        emit,
        () => action == 'renew-display'
            ? repository.changePostExpiry(company, post)
            : repository.transitionPost(company, post, action),
      ),
    );
  }
}
