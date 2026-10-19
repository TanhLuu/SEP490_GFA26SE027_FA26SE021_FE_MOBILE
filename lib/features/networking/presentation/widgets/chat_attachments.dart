import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/error/app_failure.dart';
import '../../data/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';
import '../networking_paths.dart';

String chatFileSize(int size) => size >= 1024 * 1024
    ? '${(size / 1024 / 1024).toStringAsFixed(1)} MB'
    : '${(size / 1024).ceil()} KB';

class ChatDraftFiles extends StatelessWidget {
  const ChatDraftFiles({
    super.key,
    required this.files,
    required this.busy,
    required this.onRemove,
  });
  final List<ChatDraftFile> files;
  final bool busy;
  final ValueChanged<ChatDraftFile> onRemove;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 84,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.all(AppSpacing.s2),
      itemCount: files.length,
      separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.s2),
      itemBuilder: (context, index) {
        final file = files[index];
        return Container(
          width: 180,
          padding: const EdgeInsets.only(left: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              if (file.image)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    file.bytes,
                    width: 36,
                    height: 36,
                    fit: BoxFit.cover,
                    cacheWidth: 100,
                    errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
                  ),
                )
              else
                const Icon(Icons.description_outlined),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption,
                    ),
                    Text(
                      chatFileSize(file.bytes.length),
                      style: AppTypography.caption.copyWith(fontSize: 10),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Bỏ tệp ${file.name}',
                onPressed: busy ? null : () => onRemove(file),
                icon: const Icon(Icons.close, size: 16),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class ChatReceivedFile extends StatefulWidget {
  const ChatReceivedFile({
    super.key,
    required this.file,
    required this.foreground,
    required this.onImageLoaded,
  });
  final ChatAttachment file;
  final Color foreground;
  final VoidCallback onImageLoaded;

  @override
  State<ChatReceivedFile> createState() => _ChatReceivedFileState();
}

class _ChatReceivedFileState extends State<ChatReceivedFile> {
  Future<Uint8List>? _future;
  bool _busy = false;
  bool _notified = false;
  String? _error;

  Future<Uint8List> _load() =>
      context.read<NetworkingRepository>().attachment(ownCompanyId(context), widget.file.id);

  @override
  void initState() {
    super.initState();
    if (widget.file.image) _future = _load();
  }

  Future<void> _download() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final bytes = await (_future ??= _load());
      if (!mounted) return;
      await FilePicker.saveFile(
        fileName: widget.file.fileName,
        bytes: bytes,
        mimeType: widget.file.contentType,
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _future = null;
          _error = error is AppFailure
              ? networkingMessage(error)
              : 'Không lưu được tệp. Vui lòng thử lại.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _preview(Uint8List bytes) => showDialog<void>(
    context: context,
    builder: (context) => Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.file.fileName),
          leading: IconButton(
            tooltip: 'Đóng',
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Center(
          child: InteractiveViewer(
            minScale: .5,
            maxScale: 5,
            child: Image.memory(
              bytes,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Text('Không mở được ảnh.'),
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.s2),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.file.image)
          FutureBuilder<Uint8List>(
            future: _future,
            builder: (context, snapshot) {
              final bytes = snapshot.data;
              if (bytes != null) {
                return Semantics(
                  button: true,
                  label: 'Xem ảnh ${widget.file.fileName}',
                  child: InkWell(
                    onTap: () => _preview(bytes),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(
                        bytes,
                        height: 200,
                        fit: BoxFit.contain,
                        cacheWidth: 600,
                        errorBuilder: (_, _, _) => const Text('Ảnh không hợp lệ.'),
                        frameBuilder: (context, child, frame, synchronous) {
                          if (frame != null && !_notified) {
                            _notified = true;
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted) widget.onImageLoaded();
                            });
                          }
                          return child;
                        },
                      ),
                    ),
                  ),
                );
              }
              if (snapshot.hasError || _future == null) {
                return TextButton(
                  onPressed: () => setState(() => _future = _load()),
                  child: const Text('Thử mở lại ảnh'),
                );
              }
              return const SizedBox(
                height: 100,
                child: Center(
                  child: SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              );
            },
          )
        else
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.description_outlined, color: widget.foreground),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  widget.file.fileName,
                  style: AppTypography.bodyMedium.copyWith(color: widget.foreground),
                ),
              ),
            ],
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              chatFileSize(widget.file.size),
              style: AppTypography.caption.copyWith(
                color: widget.foreground.withValues(alpha: .75),
              ),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: widget.foreground),
              onPressed: _busy ? null : _download,
              icon: const Icon(Icons.download, size: 16),
              label: Text(_busy ? 'Đang tải…' : 'Tải xuống'),
            ),
          ],
        ),
        if (_error != null)
          Text(_error!, style: AppTypography.caption.copyWith(color: widget.foreground)),
      ],
    ),
  );
}
