import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/error/failure_messages.dart';
import '../../../core/widgets/inline_alert.dart';
import '../data/support_repository.dart';

class SupportReceivedImage extends StatefulWidget {
  const SupportReceivedImage({
    super.key,
    required this.companyId,
    required this.requestId,
    required this.attachmentId,
    required this.fileName,
  });
  final String companyId;
  final String requestId;
  final String attachmentId;
  final String fileName;
  @override
  State<SupportReceivedImage> createState() => _SupportReceivedImageState();
}

class _SupportReceivedImageState extends State<SupportReceivedImage> {
  late Future<Uint8List> _image;
  Future<Uint8List> _load() => context.read<SupportRepository>().imageBytes(
    widget.companyId,
    widget.requestId,
    widget.attachmentId,
  );
  @override
  void initState() {
    super.initState();
    _image = _load();
  }

  @override
  void didUpdateWidget(covariant SupportReceivedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.companyId != widget.companyId ||
        oldWidget.requestId != widget.requestId ||
        oldWidget.attachmentId != widget.attachmentId) {
      _image = _load();
    }
  }

  void _preview(Uint8List bytes) => showDialog<void>(
    context: context,
    builder: (context) => Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.fileName),
          leading: IconButton(
            tooltip: 'Đóng ảnh',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
        ),
        body: Center(
          child: InteractiveViewer(
            minScale: .5,
            maxScale: 5,
            child: Image.memory(
              bytes,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Text('Không hiển thị được ảnh.'),
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.s3),
    child: FutureBuilder<Uint8List>(
      future: _image,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          final error = snapshot.error;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InlineAlert(
                tone: AlertTone.danger,
                message: error is AppFailure ? failureMessage(error) : 'Không tải được ảnh.',
              ),
              TextButton(
                onPressed: () {
                  final image = _load();
                  setState(() {
                    _image = image;
                  });
                },
                child: Text('Thử tải lại ảnh ${widget.fileName}'),
              ),
            ],
          );
        }
        final bytes = snapshot.data;
        if (bytes == null) return Text('Đang tải ảnh ${widget.fileName}…');
        return Semantics(
          button: true,
          label: 'Xem ảnh ${widget.fileName}',
          child: InkWell(
            borderRadius: AppRadius.md,
            onTap: () => _preview(bytes),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: AppRadius.md,
                    child: Image.memory(
                      bytes,
                      height: 160,
                      fit: BoxFit.contain,
                      cacheWidth: 600,
                      errorBuilder: (_, _, _) => const Text('Không hiển thị được ảnh.'),
                    ),
                  ),
                  Text('Xem ảnh: ${widget.fileName}'),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
