import '../../../../core/bloc/load_bloc.dart';
import '../bloc/chat_file_bloc.dart';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/error/app_failure.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';
import '../networking_identity.dart';

part 'chat_received_file_actions.dart';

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
  late final ChatFileBloc _bloc;
  bool _busy = false;
  bool _notified = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Created here, not on first use: a file never opened would look its context up while leaving.
    _bloc = ChatFileBloc(
      context.read<NetworkingRepository>(),
      ownCompanyId(context),
      widget.file.id,
    );
    if (widget.file.image) _bloc.add(const ChatFileLoadRequested());
  }

  Future<void> _download() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final bytes = await _bloc.ask(ChatFileBytesRequested());
      if (!mounted) return;
      await FilePicker.saveFile(
        fileName: widget.file.fileName,
        bytes: bytes,
        mimeType: widget.file.contentType,
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _bloc.add(const ChatFileForgetRequested());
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
    _bloc.close();
    super.dispose();
  }

  void _preview(Uint8List bytes) => showDialog<void>(
    context: context,
    builder: (context) => Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          // The viewer fills the screen, so a zoomed picture pans across the whole screen.
          Positioned.fill(
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 6,
              child: SizedBox.expand(
                child: Image.memory(
                  bytes,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Center(
                    child: Text('Không mở được ảnh.', style: TextStyle(color: Colors.white)),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: IconButton(
                tooltip: 'Đóng',
                color: Colors.white,
                style: IconButton.styleFrom(backgroundColor: Colors.black45),
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
        ],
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
          BlocBuilder<ChatFileBloc, LoadState<Uint8List>>(
            bloc: _bloc,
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
                return TextButton(
                  onPressed: () => _bloc.add(const ChatFileLoadRequested()),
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
          _ReceivedFileName(name: widget.file.fileName, color: widget.foreground),
        _ChatReceivedFileActions(
          file: widget.file,
          foreground: widget.foreground,
          busy: _busy,
          download: _download,
        ),
        if (_error != null)
          Text(_error!, style: AppTypography.caption.copyWith(color: widget.foreground)),
      ],
    ),
  );
}
