import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../domain/support_draft_image.dart';
import '../bloc/support_detail_bloc.dart';
import '../support_image_picker.dart';

class SupportComposer extends StatefulWidget {
  const SupportComposer({super.key, required this.body});
  final TextEditingController body;
  @override
  State<SupportComposer> createState() => _SupportComposerState();
}

class _SupportComposerState extends State<SupportComposer> {
  bool _picking = false;
  SupportDetailBloc get _bloc => context.read<SupportDetailBloc>();
  List<SupportDraftImage> get _images => _bloc.state.images;
  String? get _error => _bloc.state.error;
  bool get _busy => _bloc.state.busy;
  bool get _uncertain => _bloc.state.uncertain;

  /// Adds one image to the reply (at most 3), read and checked like the request form's picker.
  Future<void> _attach() async {
    if (_busy || _picking || _uncertain || _images.length >= 3) return;
    setState(() {
      _picking = true;
      _bloc.add(const SupportDetailClearErrorRequested());
    });
    try {
      final image = await pickSupportImage();
      if (image != null && mounted) _bloc.add(SupportDetailAddImageRequested(image));
    } on StateError catch (error) {
      if (mounted) _bloc.add(SupportDetailImageErrorRequested(error.message.toString()));
    } catch (_) {
      if (mounted) {
        _bloc.add(const SupportDetailImageErrorRequested('Không đọc được ảnh. Vui lòng chọn lại.'));
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<SupportDetailBloc>();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.scaffold,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null) InlineAlert(tone: AlertTone.danger, message: _error!),
              if (_uncertain)
                const InlineAlert(
                  tone: AlertTone.warning,
                  message:
                      'Chưa xác nhận được phản hồi đã gửi. Kiểm tra trao đổi hoặc gửi lại với cùng mã để tránh trùng.',
                ),
              if (_images.isNotEmpty)
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final image in _images)
                      InputChip(
                        label: Text(image.name, overflow: TextOverflow.ellipsis),
                        avatar: const Icon(Icons.image_outlined, size: 18),
                        onDeleted: _busy || _uncertain
                            ? null
                            : () => _bloc.add(SupportDetailRemoveImageRequested(image)),
                        deleteButtonTooltipMessage: 'Bỏ ảnh ${image.name}',
                      ),
                  ],
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Thêm ảnh (tối đa 3 ảnh, mỗi ảnh không quá 2 MB)',
                    onPressed: _busy || _picking || _uncertain || _images.length >= 3
                        ? null
                        : _attach,
                    icon: _picking
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(Icons.add_photo_alternate_outlined, color: AppColors.primary),
                  ),
                  _SupportReplyField(controller: widget.body, enabled: !_busy && !_uncertain),
                  const SizedBox(width: 8),
                  _SupportSendButton(body: widget.body, picking: _picking),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SupportReplyField extends StatelessWidget {
  const _SupportReplyField({required this.controller, required this.enabled});
  final TextEditingController controller;
  final bool enabled;
  @override
  Widget build(BuildContext context) => Expanded(
    child: TextField(
      controller: controller,
      enabled: enabled,
      maxLength: 8000,
      minLines: 1,
      maxLines: 5,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        hintText: 'Nội dung phản hồi',
        counterText: '',
        filled: true,
        fillColor: AppColors.subtle,
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(22)),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      ),
    ),
  );
}

class _SupportSendButton extends StatelessWidget {
  const _SupportSendButton({required this.body, required this.picking});
  final TextEditingController body;
  final bool picking;
  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<SupportDetailBloc>();
    final state = bloc.state;
    return IconButton.filled(
      tooltip: state.uncertain ? 'Gửi lại phản hồi' : 'Gửi phản hồi',
      onPressed: state.busy || state.loading || picking
          ? null
          : () => bloc.add(SupportDetailSendRequested(body.text)),
      icon: state.busy
          ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.arrow_upward_rounded),
    );
  }
}
