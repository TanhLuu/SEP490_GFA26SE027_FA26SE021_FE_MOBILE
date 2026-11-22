import 'package:flutter/material.dart';

/// A date chosen from the calendar, never typed. The [controller] keeps the API value
/// (`YYYY-MM-DD`); the field shows it as dd/MM/yyyy.
class DateFormField extends StatelessWidget {
  const DateFormField({
    super.key,
    required this.controller,
    required this.label,
    this.validator,
    this.enabled = true,
    this.firstDate,
    this.lastDate,
  });
  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final bool enabled;

  /// Defaults: 01/01/1900 to today.
  final DateTime? firstDate;
  final DateTime? lastDate;

  static String display(String iso) {
    final date = DateTime.tryParse(iso);
    if (date == null) return iso;
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year}';
  }

  static String iso(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => FormField<String>(
    initialValue: controller.text,
    validator: (_) => validator?.call(controller.text),
    enabled: enabled,
    builder: (state) {
      Future<void> pick() async {
        final now = DateTime.now();
        final last = lastDate ?? DateTime(now.year, now.month, now.day);
        final first = firstDate ?? DateTime(1900);
        var initial = DateTime.tryParse(controller.text) ?? DateTime(last.year - 5, 1, 1);
        if (initial.isAfter(last)) initial = last;
        if (initial.isBefore(first)) initial = first;
        final picked = await showDatePicker(
          context: context,
          initialDate: initial,
          firstDate: first,
          lastDate: last,
          helpText: label,
          initialEntryMode: DatePickerEntryMode.calendarOnly,
        );
        if (picked == null) return;
        controller.text = iso(picked);
        state.didChange(controller.text);
      }

      final value = controller.text;
      return InkWell(
        onTap: enabled ? pick : null,
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        child: InputDecorator(
          isEmpty: value.isEmpty,
          decoration: InputDecoration(
            labelText: label,
            hintText: 'Chọn ngày',
            enabled: enabled,
            errorText: state.errorText,
            suffixIcon: const Icon(Icons.calendar_month_outlined),
          ),
          child: Text(value.isEmpty ? '' : display(value)),
        ),
      );
    },
  );
}
