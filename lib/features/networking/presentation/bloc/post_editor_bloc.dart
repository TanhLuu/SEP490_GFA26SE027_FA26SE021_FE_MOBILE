import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/bloc_reply.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/error/as_failure.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_models.dart';

export '../../../../core/bloc/bloc_reply.dart';

part 'post_editor_event.dart';
part 'post_editor_state.dart';

class PostEditorBloc extends Bloc<PostEditorEvent, PostEditorState> {
  PostEditorBloc(this.repository, this.company, {this.postId, this.copyFrom})
    : super(const PostEditorState()) {
    on<PostEditorLoadRequested>((event, emit) => event.settle(() => _load(emit)));
    on<PostEditorSaveRequested>((event, emit) => event.settle(() => _save(event, emit)));
    on<PostEditorTransitionRequested>(
      (event, emit) => event.settle(() => _transition(event, emit)),
    );
    on<PostEditorDeleteRequested>((event, emit) => event.settle(() => _delete(event, emit)));
  }
  final NetworkingRepository repository;
  final String company;
  final String? postId, copyFrom;

  Future<void> _load(Emitter<PostEditorState> emit) async {
    if (state.busy || state.loading) return;
    emit(state.copyWith(loading: true));
    try {
      final id = state.result?.businessNeedId ?? postId ?? copyFrom;
      final post = id == null ? null : await repository.ownPost(company, id);
      emit(
        state.copyWith(
          result: state.result != null || postId != null ? post : null,
          copy: state.result == null && postId == null ? post : null,
          loading: false,
          revision: state.revision + 1,
        ),
      );
    } catch (error) {
      emit(state.copyWith(loading: false, loadFailure: asFailure(error)));
    }
  }

  Future<bool> _save(PostEditorSaveRequested event, Emitter<PostEditorState> emit) async {
    if (state.busy || state.loading || state.requiresReload) return false;
    emit(state.copyWith(busy: true));
    var saved = false;
    try {
      final current = state.result;
      final post = await repository.savePost(company, current?.businessNeedId ?? event.post, {
        ...event.input,
        if (current != null) 'expectedVersion': current.version,
      });
      saved = true;
      emit(state.copyWith(result: post, busy: true, savedRevision: state.savedRevision + 1));
      if (event.publish) {
        final active = await repository.transitionPost(company, post, 'activate');
        emit(state.copyWith(result: active, busy: false, message: 'Đã đăng bài.'));
      } else {
        emit(
          state.copyWith(
            busy: false,
            message: post.status == 'DRAFT' ? 'Đã lưu bản nháp.' : 'Đã lưu thay đổi.',
          ),
        );
      }
      return true;
    } catch (error) {
      final failure = asFailure(error);
      if (saved &&
          event.publish &&
          (failure.category == FailureCategory.network ||
              failure.category == FailureCategory.server)) {
        return _confirmPublication(failure, emit);
      }
      emit(
        state.copyWith(
          busy: false,
          failure: failure,
          message: saved && event.publish
              ? state.result?.status == 'DRAFT'
                    ? 'Đã lưu bản nháp, chưa đăng được.'
                    : 'Đã lưu thay đổi, chưa công bố được.'
              : null,
        ),
      );
      return false;
    }
  }

  Future<bool> _confirmPublication(AppFailure failure, Emitter<PostEditorState> emit) async {
    try {
      final latest = await repository.ownPost(company, state.result!.businessNeedId);
      final active = latest.status == 'ACTIVE';
      emit(
        state.copyWith(
          result: latest,
          busy: false,
          failure: active ? null : failure,
          message: active ? 'Đã đăng bài.' : 'Đã lưu bài, chưa đăng được.',
        ),
      );
      return active;
    } catch (_) {
      emit(
        state.copyWith(
          busy: false,
          failure: failure,
          requiresReload: true,
          message: 'Đã lưu bài, chưa xác nhận kết quả đăng.',
        ),
      );
      return false;
    }
  }

  Future<bool> _transition(
    PostEditorTransitionRequested event,
    Emitter<PostEditorState> emit,
  ) async {
    if (state.busy || state.loading || state.requiresReload) return false;
    emit(state.copyWith(busy: true));
    try {
      final current = state.result ?? event.post;
      final post = event.action == 'renew-display'
          ? await repository.changePostExpiry(company, current)
          : await repository.transitionPost(company, current, event.action);
      emit(state.copyWith(result: post, busy: false, message: 'Đã cập nhật trạng thái bài đăng.'));
      return true;
    } catch (error) {
      emit(state.copyWith(busy: false, failure: asFailure(error)));
      return false;
    }
  }

  Future<bool> _delete(PostEditorDeleteRequested event, Emitter<PostEditorState> emit) async {
    if (state.busy || state.loading || state.requiresReload) return false;
    emit(state.copyWith(busy: true));
    try {
      await repository.deletePost(company, state.result ?? event.post);
      emit(state.copyWith(busy: false));
      return true;
    } catch (error) {
      emit(state.copyWith(busy: false, failure: asFailure(error)));
      return false;
    }
  }
}
