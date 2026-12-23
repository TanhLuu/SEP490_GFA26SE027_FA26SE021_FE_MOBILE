import '../../domain/company_record.dart';

import 'package:flutter/material.dart';
import '../../../../core/widgets/date_form_field.dart';

import '../../../../app/theme/app_spacing.dart';

import '../../../../core/network/json_readers.dart';

import '../../../../core/widgets/record_form.dart';
import '../../../../core/widgets/unsaved_changes.dart';

import '../pages/business_registration_pages_helpers.dart';

/// Controllers belong to this form, so refetches and failed saves retain the user's corrections.
class BusinessRegistrationForm extends StatefulWidget {
  const BusinessRegistrationForm({
    super.key,
    this.initial = const CompanyRecord(),
    required this.busy,
    required this.onSave,
  });
  final CompanyRecord initial;
  final bool busy;
  final Future<bool> Function(Json) onSave;
  @override
  State<BusinessRegistrationForm> createState() => _BusinessRegistrationFormState();
}

class _BusinessRegistrationFormState extends State<BusinessRegistrationForm>
    with AutomaticKeepAliveClientMixin {
  bool _dirty = false;

  /// Scrolling to the documents must not drop what was typed.
  @override
  bool get wantKeepAlive => _dirty;
  final form = GlobalKey<FormState>();
  late final controllers = {
    for (final field in registrationFields)
      field.key: TextEditingController(text: widget.initial.text(field.key))..addListener(_compare),
  };

  void _compare() {
    final dirty = registrationFields.any(
      (field) => controllers[field.key]!.text.trim() != widget.initial.text(field.key).trim(),
    );
    if (dirty == _dirty) return;
    setState(() => _dirty = dirty);
    updateKeepAlive();
  }

  @override
  void dispose() {
    for (final controller in controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return UnsavedChanges(dirty: _dirty, child: _form());
  }

  Widget _form() => Form(
    key: form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: AppSpacing.s3),
          child: Text(
            'Điền đầy đủ tất cả thông tin bên dưới. Giấy tờ theo yêu cầu được tải lên sau khi lưu.',
          ),
        ),
        for (final field in registrationFields)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.s3),
            child: field.kind == FieldKind.date
                ? DateFormField(
                    controller: controllers[field.key]!,
                    label: field.label,
                    validator: field.validator,
                    enabled: !widget.busy,
                  )
                : TextFormField(
                    controller: controllers[field.key],
                    enabled: !widget.busy,
                    decoration: InputDecoration(labelText: field.label),
                    inputFormatters: field.inputFormatters,
                    maxLength: field.maxLength,
                    keyboardType: field.key == 'taxId' || field.key == 'phone'
                        ? TextInputType.number
                        : field.kind == FieldKind.email
                        ? TextInputType.emailAddress
                        : null,
                    maxLines: field.kind == FieldKind.multiline ? 3 : 1,
                    validator: (value) => field.check(value, widget.initial.text(field.key)),
                  ),
          ),
        FilledButton(
          onPressed: widget.busy
              ? null
              : () async {
                  if (!form.currentState!.validate()) return;
                  final fields = <String, dynamic>{
                    'logoObjectKey': widget.initial.logoObjectKey.isEmpty
                        ? null
                        : widget.initial.logoObjectKey,
                    for (final field in registrationFields)
                      field.key: controllers[field.key]!.text.trim().isEmpty
                          ? null
                          : controllers[field.key]!.text.trim(),
                  };
                  await widget.onSave(fields);
                },
          child: const Text('Lưu hồ sơ'),
        ),
      ],
    ),
  );
}
