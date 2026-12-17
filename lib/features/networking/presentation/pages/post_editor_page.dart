import '../bloc/post_editor_bloc.dart';
import 'package:flutter/material.dart';

import '../../../../core/widgets/d_list.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_messages.dart';

import '../networking_identity.dart';

import '../widgets/post_form.dart';

class PostEditorPage extends StatelessWidget {
  const PostEditorPage({super.key, this.postId, this.copyFrom});
  final String? postId, copyFrom;
  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Bài đăng của tôi',
    child: (context, association) => BlocProvider(
      create: (_) => PostEditorBloc(
        context.read<NetworkingRepository>(),
        ownCompanyId(context),
        postId: postId,
        copyFrom: copyFrom,
      )..add(PostEditorLoadRequested()),
      child: BlocBuilder<PostEditorBloc, PostEditorState>(
        builder: (context, state) => PopScope(
          canPop: !state.busy,
          child: Scaffold(
            appBar: dLargeTitleBar(
              state.result == null && postId == null ? 'Đăng bài B2B' : 'Quản lý bài đăng',
            ),
            body: Builder(
              builder: (context) {
                if (state.loading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state.loadFailure != null) {
                  return Padding(
                    padding: const EdgeInsets.all(AppSpacing.screen),
                    child: FailureNotice(
                      failure: state.loadFailure!,
                      message: networkingMessage(state.loadFailure!),
                      onRetry: () => context.read<PostEditorBloc>().add(PostEditorLoadRequested()),
                    ),
                  );
                }
                return PostForm(
                  key: ValueKey(state.revision),
                  post: state.result,
                  copy: state.copy,
                  savedRevision: state.savedRevision,
                  association: association,
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}
