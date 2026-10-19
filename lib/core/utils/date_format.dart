/// `dd/MM/yyyy HH:mm` in local time; null for missing values.
String? formatDateTime(DateTime? value) {
  if (value == null) return null;
  final local = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year} ${two(local.hour)}:${two(local.minute)}';
}

final _isoDateTime = RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}');
final _isoDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// A record value as people read it: ISO instants in local `dd/MM/yyyy HH:mm`, calendar dates as
/// `dd/MM/yyyy`; anything else unchanged.
String displayValue(String value) {
  final date = _isoDate.firstMatch(value);
  if (date != null) return '${date[3]}/${date[2]}/${date[1]}';
  if (_isoDateTime.hasMatch(value)) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return formatDateTime(parsed)!;
  }
  return value;
}

/// Whole VND with dot thousands separators, e.g. `100.000 ₫`.
String formatMoney(num value) {
  final digits = value.round().abs().toString();
  final grouped = digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');
  return '${value < 0 ? '-' : ''}$grouped ₫';
}
