import 'package:flutter/material.dart';

import 'bloc/assistant_bloc.dart';
import 'assistant_source_sheet.dart';

class AssistantSourcesTile extends StatelessWidget {
  const AssistantSourcesTile({super.key, required this.message});
  final AssistantMessage message;
  @override
  Widget build(BuildContext context) {
    final groups = AssistantSourceGroup.from(message.citations);
    if (groups.isEmpty) return const SizedBox.shrink();
    return TextButton.icon(
      onPressed: () {
        FocusManager.instance.primaryFocus?.unfocus();
        showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          showDragHandle: true,
          builder: (_) => AssistantSourceSheet(groups: groups),
        );
      },
      icon: const Icon(Icons.source_outlined),
      label: Text('Tham khảo (${groups.length} tài liệu)'),
    );
  }
}
