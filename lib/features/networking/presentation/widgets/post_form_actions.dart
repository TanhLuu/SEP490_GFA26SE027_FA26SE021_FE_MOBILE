part of 'post_form.dart';

extension _PostFormActions on _PostFormState {
  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_unavailable.isNotEmpty) {
      _update(() => _error = 'Gỡ các hiệp hội không khả dụng trước khi lưu.');
      return;
    }
    if (_scopes.isEmpty) {
      _update(() => _error = 'Chọn ít nhất một hiệp hội.');
      return;
    }
    final trade = _trade.currentState?.readInput();
    final expiry = _expiry.currentState?.readInput();
    if (trade == null || expiry == null) return;
    _update(() => _error = null);
    final input = <String, Object?>{
      'trade': trade,
      ...expiry,
      'title': _title.text.trim(),
      'description': _description.text.trim(),
      'needType': _type,
      'productCategoryId': _categoryId,
      'associationScopeTenantIds': _scopes.toList(),
      if (widget.post != null) 'expectedVersion': widget.post!.version,
    };
    final editor = context.read<PostEditorBloc>();
    final ok = await editor.ask(PostEditorSaveRequested(widget.post?.businessNeedId, input));
    if (!ok || !mounted) return;
    // A repost answers with its new draft, which the caller opens instead of the closed post.
    context.pop(widget.copy == null ? true : editor.state.result?.businessNeedId);
  }

  Future<void> _delete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Xóa bản nháp?'),
        content: const Text('Bản nháp bị xóa hẳn và không khôi phục được.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa bản nháp'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final ok = await context.read<PostEditorBloc>().ask(PostEditorDeleteRequested(widget.post!));
    if (ok && mounted) context.pop(true);
  }

  Future<void> _transition(String action, String label) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text('$label bài đăng?'),
        content: Text(
          action == 'renew-display'
              ? 'Hạn mới dự kiến: ${when(DateTime.now().add(const Duration(days: defaultPostLifetimeDays)))}. Tính từ lúc xác nhận, không cộng vào hạn cũ. Thay đổi chưa lưu sẽ không được gửi.'
              : 'Thao tác áp dụng cho bài đã lưu. Nội dung đang sửa chưa được lưu sẽ không được gửi.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(label)),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final ok = await context.read<PostEditorBloc>().ask(
      PostEditorTransitionRequested(widget.post!, action),
    );
    if (ok && mounted) await context.read<LoadBloc<BusinessNeed?>>().ask(LoadRequested());
  }
}
