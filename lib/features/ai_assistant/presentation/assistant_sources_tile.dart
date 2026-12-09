import 'package:flutter/material.dart';

import 'bloc/assistant_bloc.dart';
import 'assistant_source_sheet.dart';

class AssistantSourcesTile extends StatelessWidget {
  const AssistantSourcesTile({super.key, required this.message, this.paragraph});
  final AssistantMessage message;
  final String? paragraph;
  @override
  Widget build(BuildContext context) {
    final groups = AssistantSourceGroup.from(
      message.citations.where((c) => paragraph == null || c.supports.contains(paragraph)).toList(),
    );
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
      label: Text(
        paragraph == null
            ? 'Tài liệu tham khảo (${groups.length})'
            : 'Nguồn đoạn này (${groups.length})',
      ),
    );
  }
}
