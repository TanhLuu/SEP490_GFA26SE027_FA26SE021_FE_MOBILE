import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

/// Shows a private document of the company: an image in a dialog, anything else saved where the owner chooses.
Future<void> openCompanyDocument(
  BuildContext context, {
  required Future<Uint8List> Function() load,
  required String fileName,
  required String contentType,
}) async {
  try {
    final bytes = await load();
    if (!context.mounted) return;
    if (contentType.startsWith('image/')) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => Dialog(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: InteractiveViewer(child: Image.memory(bytes))),
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Đóng')),
            ],
          ),
        ),
      );
    } else {
      await FilePicker.saveFile(fileName: fileName.split(RegExp(r'[/\\]')).last, bytes: bytes);
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Không mở được giấy tờ. Vui lòng thử lại.')));
    }
  }
}
