import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../network/request_id.dart';

/// Content is mounted only after Android has protected the activity window.
class ProtectedDocumentView extends StatefulWidget {
  const ProtectedDocumentView({super.key, required this.child});
  final Widget child;
  @override
  State<ProtectedDocumentView> createState() => _ProtectedDocumentViewState();
}

class _ProtectedDocumentViewState extends State<ProtectedDocumentView> {
  static const _channel = MethodChannel('vn.bizconnect/document-protection');
  final _token = newClientRequestId();
  bool _ready = false, _failed = false;
  @override
  void initState() {
    super.initState();
    unawaited(_acquire());
  }

  Future<void> _acquire() async {
    try {
      final protected = await _channel.invokeMethod<bool>('acquire', {'token': _token});
      if (!mounted) {
        await _release();
        return;
      }
      setState(() {
        _ready = protected == true;
        _failed = !_ready;
      });
    } on PlatformException {
      if (mounted) setState(() => _failed = true);
    } on MissingPluginException {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _release() async {
    try {
      await _channel.invokeMethod<void>('release', {'token': _token});
    } on PlatformException {
      /* The native window dies with its activity. */
    } on MissingPluginException {
      /* Not an Android host. */
    }
  }

  @override
  void dispose() {
    if (_ready) unawaited(_release());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _ready
      ? widget.child
      : Center(
          child: _failed
              ? const Text('Chưa thể bật chế độ xem tài liệu được bảo vệ trên thiết bị này.')
              : const CircularProgressIndicator(),
        );
}
