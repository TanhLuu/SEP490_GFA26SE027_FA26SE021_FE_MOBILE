import '../bloc/chat_file_cubit.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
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
  late final _cubit = ChatFileCubit(
    context.read<NetworkingRepository>(),
    ownCompanyId(context),
    widget.file.id,
  );
  bool _busy = false;
  bool _notified = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.file.image) _cubit.load();
  }

  Future<void> _download() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final bytes = await _cubit.bytes();
      if (!mounted) return;
      await FilePicker.saveFile(
        fileName: widget.file.fileName,
        bytes: bytes,
        mimeType: widget.file.contentType,
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _cubit.forget();
          _error = error is AppFailure
              ? networkingMessage(error)
              : 'Không lưu được tệp. Vui lòng thử lại.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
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
          BlocBuilder<ChatFileCubit, LoadState<Uint8List>>(
            bloc: _cubit,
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
                      // Sized by the picture itself (no fixed height), so no empty band around it.
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 260),
                        child: Image.memory(
                          bytes,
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
                  ),
                );
              }
              if (snapshot.failure != null || !snapshot.loading) {
                return TextButton(onPressed: _cubit.load, child: const Text('Thử mở lại ảnh'));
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
        _ChatReceivedFileActions(widget: widget, busy: _busy, download: _download),
        if (_error != null)
          Text(_error!, style: AppTypography.caption.copyWith(color: widget.foreground)),
      ],
    ),
  );
}

class _ChatReceivedFileActions extends StatelessWidget {
  const _ChatReceivedFileActions({
    required this.widget,
    required this.busy,
    required this.download,
  });

  final ChatReceivedFile widget;
  final bool busy;

  final Future<void> Function() download;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          chatFileSize(widget.file.size),
          style: AppTypography.caption.copyWith(color: widget.foreground.withValues(alpha: .75)),
        ),
        const SizedBox(width: 8),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: widget.foreground),
          onPressed: busy ? null : download,

          child: Text(busy ? 'Đang tải…' : 'Tải xuống'),
        ),
      ],
    );
  }
}
