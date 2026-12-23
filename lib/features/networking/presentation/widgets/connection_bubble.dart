import '../../../../core/widgets/d/chat_bubble_frame.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_models.dart';

import 'chat_attachments.dart';
import 'chat_message_text.dart';
import '../pages/connection_pages_helpers.dart';

class ConnectionBubble extends StatelessWidget {
  const ConnectionBubble({
    super.key,
    required this.message,
    required this.mine,
    required this.onImageLoaded,
  });
  final ChatMessage message;
  final bool mine;
  final VoidCallback onImageLoaded;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = mine ? colors.onPrimary : colors.onSurface;
    return ChatBubbleFrame(
      mine: mine,
      color: mine ? colors.primary : AppColors.subtle,
      child: message.attachments.isEmpty && message.content.characters.length <= 26
          ? Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: ChatMessageText(
                    message.content,
                    style: AppTypography.bodyLarge.copyWith(color: foreground),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  connectionChatTime(message.sentAt),
                  style: AppTypography.caption.copyWith(
                    fontSize: 12,
                    color: foreground.withValues(alpha: .75),
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (message.content.isNotEmpty)
                  ChatMessageText(
                    message.content,
                    style: AppTypography.bodyLarge.copyWith(color: foreground),
                  ),
                for (final file in message.attachments)
                  ChatReceivedFile(
                    key: ValueKey(file.id),
                    file: file,
                    foreground: foreground,
                    onImageLoaded: onImageLoaded,
                  ),
                const SizedBox(height: 3),
                Text(
                  connectionChatTime(message.sentAt),
                  style: AppTypography.caption.copyWith(
                    fontSize: 12,
                    color: foreground.withValues(alpha: .75),
                  ),
                ),
              ],
            ),
    );
  }
}
