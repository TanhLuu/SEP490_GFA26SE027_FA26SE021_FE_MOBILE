part of 'post_form.dart';

extension _PostFormActions on _PostFormState {
  Future<void> _save({bool publish = false}) async {
    final editor = context.read<PostEditorBloc>();
    if (editor.state.busy) return;
    // The fields mark themselves, but one scrolled away is not on screen (or not even built), so
    // what is missing is also said next to the button.
    final marked = _form.currentState!.validate();
    final missing = [
      if (_title.text.trim().isEmpty) 'tiêu đề',
      if (_description.text.trim().isEmpty) 'mô tả',
      if (_categoryId == null) 'danh mục sản phẩm',
    ];
    if (missing.isNotEmpty || !marked) {
      _update(
        () => _error = missing.isEmpty
            ? 'Kiểm tra lại các ô được đánh dấu đỏ.'
            : 'Chưa nhập ${missing.join(', ')}.',
      );
      return;
    }
    if (_unavailable.isNotEmpty) {
      _update(() => _error = 'Gỡ các hiệp hội không khả dụng trước khi lưu.');
      return;
    }
    if (_scopes.isEmpty) {
      _update(() => _error = 'Vui lòng chọn ít nhất một hiệp hội.');
      return;
    }
    final trade = _trade.currentState?.readInput();
    final expiry = _expiry.currentState?.readInput();
    if (trade == null || expiry == null) {
      _update(() => _error = _trade.currentState?.error ?? _expiry.currentState?.error);
      return;
    }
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
    await editor.ask(PostEditorSaveRequested(widget.post?.businessNeedId, input, publish: publish));
  }

  /// Opens the post as it is shown, with the partners found for it below.
  void _suggestions(BusinessNeed post) {
    final scopes = post.associationScopeTenantIds;
    final current = widget.association.tenantId;
    context.push<void>(
      networkingNeedPath(
        post.businessNeedId,
        tenantId: scopes.isEmpty || scopes.contains(current) ? current : scopes.first,
      ),
    );
  }

  Future<void> _delete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Xóa bản nháp?'),
        content: const Text('Bản nháp sẽ bị xóa. Không thể hoàn tác.'),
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
    if (action == 'activate') {
      await _save(publish: true);
      return;
    }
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
    await context.read<PostEditorBloc>().ask(PostEditorTransitionRequested(widget.post!, action));
  }
}
