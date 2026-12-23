import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../network/json_readers.dart';
import 'date_form_field.dart';
import 'inline_alert.dart';
import 'unsaved_changes.dart';

enum FieldKind { text, multiline, date, instant, reference, checksum, email, phone, url, toggle }

final class RecordField {
  const RecordField(
    this.key,
    this.label, {
    this.required = false,
    this.maxLength,
    this.kind = FieldKind.text,
    this.options,
    this.validator,
    this.checkUnchanged = true,
  });
  final String? Function(String?)? validator;

  /// False when stored values may predate the current rule: an unchanged prefilled value is
  /// accepted as is, like the server does.
  final bool checkUnchanged;

  /// Validates [supplied] against this field's rule, skipping an unchanged [initial] value when allowed.
  String? check(String? supplied, String initial) {
    final value = supplied?.trim() ?? '';
    if (!checkUnchanged && value.isNotEmpty && value == initial.trim()) return null;
    return validator?.call(supplied);
  }

  final String key;
  final String label;
  final bool required;
  final int? maxLength;
  final FieldKind kind;
  final Map<String, String>? options;

  /// Spaces and dashes typed inside a number (0262 123 456) are dropped before the length limit counts.
  List<TextInputFormatter>? get inputFormatters => kind == FieldKind.phone
      ? [FilteringTextInputFormatter.digitsOnly]
      : key == 'taxId'
      ? [FilteringTextInputFormatter.deny(RegExp(r'\s'))]
      : null;
}

/// Collects only named editable fields. Server-managed fields are never copied into the payload.
/// With [onSubmit] the form stays open while it sends: a returned message is shown in place and
/// what was typed is kept; null closes the form.
Future<Json?> showRecordForm(
  BuildContext context, {
  required String title,
  required List<RecordField> fields,
  Json initial = const {},
  String? note,
  Widget? footer,
  String submitLabel = 'Lưu thông tin',
  Future<String?> Function(Json values)? onSubmit,
}) => showModalBottomSheet<Json>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  // Dragging the sheet down would skip the question about unsaved input.
  enableDrag: false,
  builder: (_) => _RecordForm(
    title: title,
    fields: fields,
    initial: initial,
    note: note,
    footer: footer,
    submitLabel: submitLabel,
    onSubmit: onSubmit,
  ),
);

class _RecordForm extends StatefulWidget {
  const _RecordForm({
    required this.title,
    required this.fields,
    required this.initial,
    this.note,
    this.footer,
    required this.submitLabel,
    this.onSubmit,
  });
  final Future<String?> Function(Json values)? onSubmit;
  final String title;
  final List<RecordField> fields;
  final Json initial;
  final String? note;
  final Widget? footer;
  final String submitLabel;
  @override
  State<_RecordForm> createState() => _RecordFormState();
}

class _RecordFormState extends State<_RecordForm> {
  final _form = GlobalKey<FormState>();
  final _errorKey = GlobalKey();
  bool _dirty = false, _sending = false;
  String? _error;
  late final _controllers = {
    for (final field in widget.fields)
      if (field.options == null && field.kind != FieldKind.toggle)
        field.key: TextEditingController(text: textOf(widget.initial, field.key)),
  };
  late final Json _choices = {
    for (final field in widget.fields)
      if (field.options != null)
        field.key: field.options!.containsKey(widget.initial[field.key])
            ? widget.initial[field.key]
            : null
      else if (field.kind == FieldKind.toggle)
        field.key: widget.initial[field.key] == true,
  };

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _validate(RecordField field, String? supplied) {
    if (field.validator != null) return field.check(supplied, textOf(widget.initial, field.key));
    final value = supplied?.trim() ?? '';
    if (value.isEmpty) return field.required ? 'Vui lòng nhập ${field.label.toLowerCase()}.' : null;
    if (field.maxLength != null && value.length > field.maxLength!) {
      return 'Tối đa ${field.maxLength} ký tự.';
    }
    if (field.kind == FieldKind.reference && !isReference(value)) {
      return 'Mã tham chiếu chưa hợp lệ.';
    }
    if (field.kind == FieldKind.checksum && !RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(value)) {
      return 'SHA-256 cần đúng 64 ký tự hexadecimal.';
    }
    if (field.kind == FieldKind.date &&
        (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value) ||
            DateTime.tryParse(value)?.toIso8601String().substring(0, 10) != value)) {
      return 'Chọn ngày hợp lệ.';
    }
    if (field.kind == FieldKind.instant &&
        (DateTime.tryParse(value) == null || !RegExp(r'(Z|[+-]\d\d:\d\d)$').hasMatch(value))) {
      return 'Nhập ngày giờ ISO 8601 có múi giờ.';
    }
    if (field.kind == FieldKind.url &&
        !(Uri.tryParse(value)?.hasAbsolutePath == true &&
            const ['https', 'http'].contains(Uri.tryParse(value)?.scheme))) {
      return 'Nhập URL http hoặc https.';
    }
    if (field.kind == FieldKind.email && !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value)) {
      return 'Email chưa hợp lệ.';
    }
    return null;
  }

  Widget _field(RecordField field) {
    if (field.kind == FieldKind.toggle) {
      return SwitchListTile(
        title: Text(field.label),
        value: _choices[field.key] == true,
        onChanged: (value) => setState(() {
          _choices[field.key] = value;
          _dirty = true;
        }),
      );
    }
    if (field.options != null) {
      return DropdownButtonFormField<String>(
        itemHeight: null,
        isDense: MediaQuery.textScalerOf(context).scale(14) <= 18,
        initialValue: _choices[field.key] as String?,
        isExpanded: true,
        decoration: InputDecoration(labelText: field.label),
        items: [
          if (!field.required) const DropdownMenuItem(value: '', child: Text('Không chọn')),
          for (final entry in field.options!.entries)
            DropdownMenuItem(value: entry.key, child: Text(entry.value)),
        ],
        onChanged: (value) => _choices[field.key] = value,
        validator: (value) => field.required && (value == null || value.isEmpty)
            ? 'Vui lòng chọn ${field.label.toLowerCase()}.'
            : null,
      );
    }
    if (field.kind == FieldKind.date) {
      return DateFormField(
        controller: _controllers[field.key]!,
        label: field.label,
        validator: (value) => _validate(field, value),
      );
    }
    return TextFormField(
      controller: _controllers[field.key],
      decoration: InputDecoration(labelText: field.label),
      inputFormatters: field.inputFormatters,
      maxLength: field.maxLength,
      maxLines: field.kind == FieldKind.multiline ? 4 : 1,
      keyboardType: switch (field.kind) {
        FieldKind.email => TextInputType.emailAddress,
        FieldKind.phone => TextInputType.phone,
        FieldKind.url => TextInputType.url,
        FieldKind.multiline => TextInputType.multiline,
        _ => TextInputType.text,
      },
      validator: (value) => _validate(field, value),
    );
  }

  Future<void> _save() async {
    if (_sending || !_form.currentState!.validate()) return;
    final Json result = {};
    for (final field in widget.fields) {
      if (field.kind == FieldKind.toggle) {
        result[field.key] = _choices[field.key] == true;
        continue;
      }
      var value = field.options == null
          ? _controllers[field.key]!.text.trim()
          : _choices[field.key] as String?;
      if (value?.isEmpty == true) value = null;
      if (field.kind == FieldKind.instant && value != null) {
        value = DateTime.parse(value).toUtc().toIso8601String();
      }
      result[field.key] = value;
    }
    if (widget.onSubmit case final submit?) {
      FocusScope.of(context).unfocus();
      setState(() {
        _sending = true;
        _error = null;
      });
      final error = await submit(result);
      if (!mounted) return;
      if (error != null) {
        setState(() {
          _sending = false;
          _error = error;
          _dirty = true;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final alert = _errorKey.currentContext;
          if (alert != null) Scrollable.ensureVisible(alert, alignment: .5);
        });
        return;
      }
    }
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) => UnsavedChanges(
    dirty: _dirty || _sending,
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: Form(
          key: _form,
          onChanged: () {
            if (!_dirty) setState(() => _dirty = true);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.title, style: AppTypography.titleLarge),
              if (widget.note != null) ...[
                const SizedBox(height: AppSpacing.s3),
                Text(widget.note!, style: AppTypography.bodyMedium),
              ],
              for (final field in widget.fields)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s5),
                  child: _field(field),
                ),
              const SizedBox(height: AppSpacing.s4),
              if (widget.footer != null) widget.footer!,
              if (_error != null) ...[
                InlineAlert(key: _errorKey, tone: AlertTone.danger, message: _error!),
                const SizedBox(height: AppSpacing.s3),
              ],
              FilledButton(
                onPressed: _sending ? null : _save,
                child: Text(_sending ? 'Đang gửi…' : widget.submitLabel),
              ),
              TextButton(
                onPressed: _sending ? null : () => Navigator.maybePop(context),
                child: const Text('Đóng'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
