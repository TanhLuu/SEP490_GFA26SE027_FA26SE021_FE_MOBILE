import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'bloc/assistant_cubit.dart';

class AssistantChatActions extends StatelessWidget {
  const AssistantChatActions({super.key, required this.controller, required this.state});

  final TextEditingController controller;

  final AssistantState state;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    final state = this.state;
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
              enabled: !state.busy,
              maxLength: state.allowance?.maximumChars,
              maxLengthEnforcement: MaxLengthEnforcement.none,
              minLines: 1,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(
                hintText: 'Nhắn tin cho trợ lý…',
                counterText: '',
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
            onPressed:
                state.busy ||
                    state.allowance == null ||
                    state.policyFailure != null ||
                    !state.allowance!.included ||
                    state.allowance!.remaining == 0 ||
                    controller.text.trim().isEmpty ||
                    controller.text.length > state.allowance!.maximumChars
                ? null
                : () => context.read<AssistantCubit>().send(controller.text),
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
