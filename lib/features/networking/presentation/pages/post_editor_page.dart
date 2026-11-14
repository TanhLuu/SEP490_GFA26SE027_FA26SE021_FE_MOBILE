import '../../../../core/bloc/load_bloc.dart';
import '../bloc/post_editor_bloc.dart';
import 'package:flutter/material.dart';

import '../../../../core/widgets/d_list.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_messages.dart';

import '../../domain/networking_models.dart';

import '../networking_identity.dart';

import '../widgets/post_form.dart';

class PostEditorPage extends StatelessWidget {
  const PostEditorPage({super.key, this.postId, this.copyFrom});
  final String? postId, copyFrom;
  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Bài đăng của tôi',
    child: (context, association) => BlocProvider(
      create: (_) => LoadBloc<BusinessNeed?>(
        () async => postId == null && copyFrom == null
            ? null
            : await context.read<NetworkingRepository>().ownPost(
                ownCompanyId(context),
                postId ?? copyFrom!,
              ),
      )..add(LoadRequested()),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: dLargeTitleBar(postId == null ? 'Đăng bài B2B' : 'Quản lý bài đăng'),
          body: BlocBuilder<LoadBloc<BusinessNeed?>, LoadState<BusinessNeed?>>(
            builder: (context, state) {
              if (state.loading) {
                return const Center(child: CircularProgressIndicator());
              }
              if (state.failure != null) {
                return Padding(
                  padding: const EdgeInsets.all(AppSpacing.screen),
                  child: FailureNotice(
                    failure: state.failure!,
                    message: networkingMessage(state.failure!),
                    onRetry: () => context.read<LoadBloc<BusinessNeed?>>().add(LoadRequested()),
                  ),
                );
              }
              return BlocProvider<PostEditorBloc>(
                create: (_) =>
                    PostEditorBloc(context.read<NetworkingRepository>(), ownCompanyId(context)),
                child: PostForm(
                  key: ValueKey(state.data?.version),
                  post: postId == null ? null : state.data,
                  copy: postId == null ? state.data : null,
                  association: association,
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
}
