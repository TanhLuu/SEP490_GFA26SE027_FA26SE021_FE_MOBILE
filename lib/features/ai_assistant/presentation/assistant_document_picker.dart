import 'package:flutter/material.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../domain/assistant_models.dart';

class AssistantDocumentPicker extends StatefulWidget {
  const AssistantDocumentPicker({
    super.key,
    required this.documents,
    this.selected,
    required this.apply,
    this.onView,
  });
  final List<AssistantDocument> documents;
  final List<String>? selected;
  final Future<bool> Function(List<String>?) apply;
  final ValueChanged<AssistantDocument>? onView;
  @override
  State<AssistantDocumentPicker> createState() => _PickerState();
}

class _PickerState extends State<AssistantDocumentPicker> {
  late final Set<String> chosen = (widget.selected ?? widget.documents.map((d) => d.id))
      .where((id) => widget.documents.any((d) => d.id == id))
      .toSet();
  String search = '';
  bool saving = false, failed = false;

  Future<void> _apply() async {
    setState(() {
      saving = true;
      failed = false;
    });
    var applied = false;
    try {
      applied = await widget.apply(
        chosen.length == widget.documents.length ? null : chosen.toList(),
      );
    } catch (_) {
      applied = false;
    }
    if (!mounted) return;
    if (applied) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      saving = false;
      failed = true;
    });
  }

  void _toggle(String id) => setState(() {
    if (!chosen.remove(id)) {
      chosen.add(id);
    }
  });
  void _all() => setState(() {
    chosen.clear();
    chosen.addAll(widget.documents.map((d) => d.id));
  });

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: (MediaQuery.sizeOf(context).height - MediaQuery.viewInsetsOf(context).bottom) * .75,
        child: ListView(
          key: const ValueKey('assistant-document-picker-list'),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
          children: [
            Text('Chọn tài liệu', style: AppTypography.titleMedium),
            const SizedBox(height: AppSpacing.s2),
            const Text(
              'Chọn ít nhất một tài liệu. Đổi bộ tài liệu sẽ bắt đầu cuộc trò chuyện mới; nội dung đang nhập được giữ lại.',
            ),
            const SizedBox(height: AppSpacing.s3),
            TextField(
              enabled: !saving,
              decoration: const InputDecoration(
                labelText: 'Tìm tài liệu',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) => setState(() => search = value),
            ),
            Wrap(
              spacing: AppSpacing.s2,
              children: [
                TextButton(onPressed: saving ? null : _all, child: const Text('Chọn tất cả')),
                TextButton(
                  onPressed: saving ? null : () => setState(() => chosen.clear()),
                  child: const Text('Bỏ chọn tất cả'),
                ),
              ],
            ),
            _DocumentChoices(
              documents: widget.documents
                  .where((d) => d.title.toLowerCase().contains(search.toLowerCase()))
                  .toList(),
              chosen: chosen,
              disabled: saving,
              toggle: _toggle,
              onView: widget.onView,
            ),
            _SelectionFooter(
              count: chosen.length,
              total: widget.documents.length,
              saving: saving,
              failed: failed,
              apply: _apply,
            ),
            const SizedBox(height: AppSpacing.s2),
          ],
        ),
      ),
    ),
  );
}

class _DocumentChoices extends StatelessWidget {
  const _DocumentChoices({
    required this.documents,
    required this.chosen,
    required this.disabled,
    required this.toggle,
    this.onView,
  });
  final List<AssistantDocument> documents;
  final Set<String> chosen;
  final bool disabled;
  final ValueChanged<String> toggle;
  final ValueChanged<AssistantDocument>? onView;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (documents.isEmpty)
        const Padding(
          padding: EdgeInsets.all(AppSpacing.s4),
          child: Text('Không tìm thấy tài liệu.'),
        ),
      for (final document in documents)
        CheckboxListTile(
          key: ValueKey('assistant-document-${document.id}'),
          contentPadding: EdgeInsets.zero,
          value: chosen.contains(document.id),
          title: Text(document.title),
          subtitle: Text('Phiên bản ${document.sourceVersion}'),
          secondary: onView == null
              ? null
              : IconButton(
                  tooltip: 'Xem tài liệu',
                  icon: const Icon(Icons.visibility_outlined),
                  onPressed: disabled ? null : () => onView!(document),
                ),
          controlAffinity: ListTileControlAffinity.leading,
          onChanged: disabled ? null : (_) => toggle(document.id),
        ),
    ],
  );
}

class _SelectionFooter extends StatelessWidget {
  const _SelectionFooter({
    required this.count,
    required this.total,
    required this.saving,
    required this.failed,
    required this.apply,
  });
  final int count, total;
  final bool saving, failed;
  final VoidCallback apply;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (failed)
        Text(
          'Chưa đổi được tài liệu. Vui lòng thử lại.',
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      if (count == 0) const Text('Vui lòng chọn ít nhất một tài liệu.'),
      if (count > 5 && count != total) const Text('Chỉ chọn tối đa 5 tài liệu.'),
      Text('Đã chọn $count/$total'),
      Align(
        alignment: Alignment.centerRight,
        child: Wrap(
          spacing: AppSpacing.s2,
          children: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
            FilledButton(
              key: const ValueKey('assistant-documents-apply'),
              onPressed: saving || count == 0 || (count > 5 && count != total) ? null : apply,
              child: Text(saving ? 'Đang áp dụng…' : 'Áp dụng'),
            ),
          ],
        ),
      ),
    ],
  );
}
