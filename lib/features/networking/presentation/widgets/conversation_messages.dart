import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/loading_button.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_messages.dart';
import '../bloc/networking_blocs.dart';
import '../pages/connection_pages_helpers.dart';
import 'connection_bubble.dart';

class ConversationMessages extends StatelessWidget {
  const ConversationMessages({
    super.key,
    required this.state,
    required this.live,
    required this.ownCompanyId,
    required this.scroll,
    required this.onLoadOlder,
    required this.onImageLoaded,
  });
  final ConversationState state;
  final bool live;
  final String ownCompanyId;
  final ScrollController scroll;
  final Future<void> Function() onLoadOlder;
  final VoidCallback onImageLoaded;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerLowest,
      child: ListView(
        controller: scroll,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3, vertical: AppSpacing.screen),
        children: [
          if (state.loading) const LinearProgressIndicator(),
          if (state.hasMore)
            TextButton(
              onPressed: state.loadingOlder || state.loading || state.sending ? null : onLoadOlder,
              child: Text(state.loadingOlder ? 'Đang tải…' : 'Xem tin nhắn cũ hơn'),
            ),
          _ConversationLoadState(state: state, live: live),
          for (var index = 0; index < state.messages.length; index++) ...[
            if (index == 0 ||
                !connectionSameDay(state.messages[index - 1].sentAt, state.messages[index].sentAt))
              _ConversationDateDivider(at: state.messages[index].sentAt),
            ConnectionBubble(
              key: ValueKey(state.messages[index].messageId),
              message: state.messages[index],
              mine: state.messages[index].sentBy(ownCompanyId),
              onImageLoaded: onImageLoaded,
            ),
          ],
          const SizedBox(height: AppSpacing.s2),
        ],
      ),
    );
  }
}

class _ConversationDateDivider extends StatelessWidget {
  const _ConversationDateDivider({required this.at});
  final DateTime? at;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.s3),
    child: Center(
      child: DecoratedBox(
        decoration: ShapeDecoration(color: AppColors.subtle, shape: const StadiumBorder()),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Text(connectionChatDate(at), style: AppTypography.caption.copyWith(fontSize: 12)),
        ),
      ),
    ),
  );
}

class _ConversationLoadState extends StatelessWidget {
  const _ConversationLoadState({required this.state, required this.live});
  final ConversationState state;
  final bool live;
  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ConversationBloc>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.failure != null)
          FailureNotice(
            failure: state.failure!,
            message: networkingMessage(state.failure!, networkingCopy),
            onRetry: () => bloc.add(const ConversationLoadRequested()),
          ),
        if (!state.loading && state.conversation == null && state.failure == null)
          live
              ? Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s4),
                  child: LoadingButton(
                    label: 'Bắt đầu trao đổi',
                    loading: state.sending,
                    onPressed: () => bloc.add(const ConversationOpenRequested()),
                  ),
                )
              : const SizedBox.shrink(),
        if (state.conversation != null &&
            state.messages.isEmpty &&
            !state.loading &&
            state.failure == null)
          const EmptyNotice(title: 'Chưa có tin nhắn', message: 'Gửi lời chào để bắt đầu.'),
      ],
    );
  }
}
