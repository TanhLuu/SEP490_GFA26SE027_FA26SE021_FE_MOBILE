import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/error/failure_messages.dart';
import '../../../core/widgets/inline_alert.dart';
import '../domain/support_repository.dart';
import 'bloc/support_image_bloc.dart';

class SupportReceivedImage extends StatelessWidget {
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
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey('$companyId/$requestId/$attachmentId'),
    create: (_) =>
        SupportImageBloc(context.read<SupportRepository>(), companyId, requestId, attachmentId)
          ..add(const SupportImageLoadRequested()),
    child: _SupportImageContent(fileName: fileName),
  );
}

class _SupportImageContent extends StatelessWidget {
  const _SupportImageContent({required this.fileName});
  final String fileName;

  void _preview(BuildContext context, Uint8List bytes) => showDialog<void>(
    context: context,
    builder: (context) => Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          title: Text(fileName),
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
    child: BlocBuilder<SupportImageBloc, SupportImageState>(
      builder: (context, state) {
        if (state.error != null) {
          final error = state.error;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InlineAlert(
                tone: AlertTone.danger,
                message: error is AppFailure ? failureMessage(error) : 'Không tải được ảnh.',
              ),
              TextButton(
                onPressed: () =>
                    context.read<SupportImageBloc>().add(const SupportImageLoadRequested()),
                child: Text('Thử tải lại ảnh $fileName'),
              ),
            ],
          );
        }
        final bytes = state.bytes;
        if (bytes == null) return Text('Đang tải ảnh $fileName…');
        return Semantics(
          button: true,
          label: 'Xem ảnh $fileName',
          child: InkWell(
            borderRadius: AppRadius.md,
            onTap: () => _preview(context, bytes),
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
                  Text('Xem ảnh: $fileName'),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
