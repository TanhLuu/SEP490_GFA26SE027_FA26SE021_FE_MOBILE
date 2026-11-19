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
      child: ListView.builder(
        controller: scroll,
        reverse: state.messages.isNotEmpty,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3, vertical: AppSpacing.screen),
        itemCount: state.messages.length + 4,
        findChildIndexCallback: (key) {
          if (key is! ValueKey<String>) return null;
          final index = state.messages.indexWhere((message) => message.messageId == key.value);
          return index < 0 ? null : state.messages.length - index;
        },
        itemBuilder: (context, position) {
          if (state.messages.isEmpty) {
            if (position == 0) {
              return state.loading ? const LinearProgressIndicator() : const SizedBox.shrink();
            }
            if (position == 1 && state.hasMore) {
              return TextButton(
                onPressed: state.loadingOlder || state.loading ? null : onLoadOlder,
                child: Text(state.loadingOlder ? 'Đang tải…' : 'Xem tin nhắn cũ hơn'),
              );
            }
            if (position == 2) return _ConversationLoadState(state: state, live: live);
            return const SizedBox.shrink();
          }
          if (position == 0) return const SizedBox(height: AppSpacing.s2);
          if (position <= state.messages.length) {
            final index = state.messages.length - position;
            final message = state.messages[index];
            return Column(
              key: ValueKey(message.messageId),
              children: [
                if (index == 0 ||
                    !connectionSameDay(state.messages[index - 1].sentAt, message.sentAt))
                  _ConversationDateDivider(at: message.sentAt),
                ConnectionBubble(
                  message: message,
                  mine: message.sentBy(ownCompanyId),
                  onImageLoaded: onImageLoaded,
                ),
              ],
            );
          }
          if (position == state.messages.length + 1) {
            return _ConversationLoadState(state: state, live: live);
          }
          if (position == state.messages.length + 2 && state.hasMore) {
            return TextButton(
              onPressed: state.loadingOlder || state.loading || state.sending ? null : onLoadOlder,
              child: Text(state.loadingOlder ? 'Đang tải…' : 'Xem tin nhắn cũ hơn'),
            );
          }
          return state.loading ? const LinearProgressIndicator() : const SizedBox.shrink();
        },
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
