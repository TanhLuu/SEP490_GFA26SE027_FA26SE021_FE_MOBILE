import 'package:flutter/material.dart';

import 'confirm_sheet.dart';

/// Asks before a form with unsaved edits is left: Back is held here, and whoever moves away
/// another way (the bottom tabs) asks [mayLeave] first.
class UnsavedChanges extends StatefulWidget {
  const UnsavedChanges({
    super.key,
    required this.dirty,
    required this.child,
    this.title = 'Bỏ thay đổi chưa lưu?',
    this.message = 'Nội dung vừa nhập sẽ mất nếu bạn rời trang này.',
    this.confirmLabel = 'Bỏ thay đổi',
  });
  final bool dirty;
  final String title, message, confirmLabel;
  final Widget child;

  static final _open = <_UnsavedChangesState>{};

  /// True when nothing would be lost or the user chose to drop it.
  static Future<bool> mayLeave() async {
    for (final form in _open.toList()) {
      if (form.widget.dirty && !await form._drop()) return false;
    }
    return true;
  }

  @override
  State<UnsavedChanges> createState() => _UnsavedChangesState();
}

class _UnsavedChangesState extends State<UnsavedChanges> {
  @override
  void initState() {
    super.initState();
    UnsavedChanges._open.add(this);
  }

  @override
  void dispose() {
    UnsavedChanges._open.remove(this);
    super.dispose();
  }

  Future<bool> _drop() => showConfirmSheet(
    context,
    title: widget.title,
    message: widget.message,
    confirmLabel: widget.confirmLabel,
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !widget.dirty,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop || !widget.dirty) return;
      if (await _drop() && context.mounted) Navigator.of(context).pop();
    },
    child: widget.child,
  );
}
