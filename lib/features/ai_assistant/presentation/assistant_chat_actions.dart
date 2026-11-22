import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'bloc/assistant_bloc.dart';

class AssistantChatActions extends StatelessWidget {
  const AssistantChatActions({
    super.key,
    required this.controller,
    required this.state,
    required this.onSend,
    this.focusNode,
  });

  final TextEditingController controller;
  final AssistantState state;
  final VoidCallback onSend;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight:
                  ((MediaQuery.sizeOf(context).height - MediaQuery.viewInsetsOf(context).bottom) *
                          .3)
                      .clamp(80, 160),
            ),
            child: TextField(
              key: const ValueKey('assistant-composer'),
              controller: controller,
              focusNode: focusNode,
              enabled: !state.busy,
              maxLength: state.allowance?.maximumChars,
              maxLengthEnforcement: MaxLengthEnforcement.none,
              minLines: 1,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                hintText: 'Nhắn tin cho trợ lý…',
                counterText: state.allowance == null
                    ? ''
                    : '${controller.text.length}/${state.allowance!.maximumChars}',
                errorText:
                    state.allowance != null &&
                        controller.text.length > state.allowance!.maximumChars
                    ? 'Tối đa ${state.allowance!.maximumChars} ký tự.'
                    : null,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: IconButton.filled(
            key: const ValueKey('assistant-send'),
            tooltip: 'Gửi câu hỏi',
            onPressed: state.canSend(controller.text) ? onSend : null,
            icon: state.busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.arrow_upward, size: 22),
          ),
        ),
      ],
    );
  }
}
