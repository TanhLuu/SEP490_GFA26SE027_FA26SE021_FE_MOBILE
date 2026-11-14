import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';

class ConversationComposer extends StatelessWidget {
  const ConversationComposer({
    super.key,
    required this.draft,
    required this.inputFocus,
    required this.onInputKey,
    required this.onSend,
    required this.onPick,
    required this.picking,
    required this.sending,
    required this.hasFiles,
  });
  final TextEditingController draft;
  final FocusNode inputFocus;
  final KeyEventResult Function(FocusNode, KeyEvent) onInputKey;
  final VoidCallback onSend;
  final ValueChanged<String> onPick;
  final bool picking, sending, hasFiles;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border(top: BorderSide(color: AppColors.border)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3, vertical: AppSpacing.s2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            PopupMenuButton<String>(
              clipBehavior: Clip.antiAlias,
              tooltip: 'Đính kèm',
              enabled: !sending && !picking,
              icon: picking
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(Icons.add_rounded, color: AppColors.primary),
              onSelected: onPick,
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'image', child: Text('Ảnh PNG/JPEG/WebP')),
                PopupMenuItem(value: 'document', child: Text('Word hoặc PDF')),
              ],
            ),
            Expanded(
              child: _ConversationInput(
                draft: draft,
                focus: inputFocus,
                onKey: onInputKey,
                onSend: onSend,
              ),
            ),
            const SizedBox(width: AppSpacing.s2),
            _ConversationSendButton(
              draft: draft,
              sending: sending,
              hasFiles: hasFiles,
              onSend: onSend,
            ),
          ],
        ),
      ),
    ),
  );
}

class _ConversationInput extends StatelessWidget {
  const _ConversationInput({
    required this.draft,
    required this.focus,
    required this.onKey,
    required this.onSend,
  });
  final TextEditingController draft;
  final FocusNode focus;
  final KeyEventResult Function(FocusNode, KeyEvent) onKey;
  final VoidCallback onSend;
  @override
  Widget build(BuildContext context) => Focus(
    onKeyEvent: onKey,
    child: TextField(
      controller: draft,
      focusNode: focus,
      minLines: 1,
      maxLines: 4,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.send,
      onSubmitted: (_) {
        onSend();
        focus.requestFocus();
      },
      decoration: const InputDecoration(
        hintText: 'Tin nhắn',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(22)),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(22)),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(22)),
          borderSide: BorderSide.none,
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      ),
    ),
  );
}

class _ConversationSendButton extends StatelessWidget {
  const _ConversationSendButton({
    required this.draft,
    required this.sending,
    required this.hasFiles,
    required this.onSend,
  });
  final TextEditingController draft;
  final bool sending, hasFiles;
  final VoidCallback onSend;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<TextEditingValue>(
    valueListenable: draft,
    builder: (context, value, _) => IconButton.filled(
      tooltip: 'Gửi',
      icon: sending
          ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.arrow_upward_rounded),
      onPressed: sending || (value.text.trim().isEmpty && !hasFiles) ? null : onSend,
    ),
  );
}
