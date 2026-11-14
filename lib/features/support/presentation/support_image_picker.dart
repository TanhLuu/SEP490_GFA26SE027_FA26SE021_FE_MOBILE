import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/widgets/inline_alert.dart';
import '../domain/support_draft_image.dart';

/// Lets the user choose one support image; null when cancelled. Throws [StateError] with a
/// readable message when the file is not an accepted image or is too large.
Future<SupportDraftImage?> pickSupportImage() async {
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: SupportDraftImage.types.keys.toList(),
  );
  if (file == null) return null;
  final invalid = SupportDraftImage.validate(file.name, await file.length() ?? 0);
  if (invalid != null) throw StateError(invalid);
  return SupportDraftImage(file.name, await file.readAsBytes());
}

class SupportImagePicker extends StatefulWidget {
  const SupportImagePicker({
    super.key,
    required this.onChanged,
    this.pickImage,
    this.enabled = true,
    this.onPickingChanged,
  });
  final bool enabled;
  final ValueChanged<bool>? onPickingChanged;
  final ValueChanged<List<SupportDraftImage>> onChanged;
  final Future<SupportDraftImage?> Function()? pickImage;
  @override
  State<SupportImagePicker> createState() => _SupportImagePickerState();
}

class _SupportImagePickerState extends State<SupportImagePicker> {
  final _images = <SupportDraftImage>[];
  bool _picking = false;
  String? _error;

  Future<void> _pick() async {
    if (!widget.enabled || _picking || _images.length >= 3) return;
    setState(() {
      _picking = true;
      _error = null;
    });
    widget.onPickingChanged?.call(true);
    try {
      final image = await (widget.pickImage ?? pickSupportImage)();
      if (image == null || !mounted) return;
      final invalid = SupportDraftImage.validate(image.name, image.bytes.length);
      if (invalid != null) throw StateError(invalid);
      setState(() => _images.add(image));
      widget.onChanged(List.of(_images));
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is StateError
              ? error.message.toString()
              : 'Không đọc được ảnh. Vui lòng chọn lại.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _picking = false);
        widget.onPickingChanged?.call(false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => FormField<void>(
    validator: (_) => _picking ? 'Đang đọc ảnh. Vui lòng đợi.' : null,
    builder: (field) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Hình ảnh đính kèm (không bắt buộc)'),
        const Text('Tối đa 3 ảnh PNG, JPG/JPEG hoặc WebP, mỗi ảnh không quá 2 MB.'),
        OutlinedButton(
          onPressed: !widget.enabled || _picking || _images.length >= 3 ? null : _pick,

          child: Text(_picking ? 'Đang đọc ảnh…' : 'Thêm ảnh'),
        ),
        if (_error != null) InlineAlert(tone: AlertTone.danger, message: _error!),
        if (field.errorText != null)
          InlineAlert(tone: AlertTone.warning, message: field.errorText!),
        for (var index = 0; index < _images.length; index++)
          Row(
            children: [
              Expanded(child: Text(_images[index].name)),
              IconButton(
                tooltip: 'Bỏ ảnh ${_images[index].name}',
                onPressed: !widget.enabled || _picking
                    ? null
                    : () {
                        setState(() => _images.removeAt(index));
                        widget.onChanged(List.of(_images));
                      },
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        const SizedBox(height: AppSpacing.s4),
      ],
    ),
  );
}
