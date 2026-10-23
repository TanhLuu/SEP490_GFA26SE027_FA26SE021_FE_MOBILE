/// Business calendars use Vietnam time independently of the device timezone.
const vietnamOffset = Duration(hours: 7);

DateTime vietnamWallTime(DateTime instant) => instant.toUtc().add(vietnamOffset);

/// Interprets picked calendar fields as Vietnam wall time and returns the UTC instant.
DateTime vietnamInstant(
  int year,
  int month,
  int day, [
  int hour = 0,
  int minute = 0,
  int second = 0,
  int millisecond = 0,
]) => DateTime.utc(year, month, day, hour, minute, second, millisecond).subtract(vietnamOffset);

/// `dd/MM/yyyy HH:mm` in Vietnam time; null for missing values.
String? formatDateTime(DateTime? value) {
  if (value == null) return null;
  final local = vietnamWallTime(value);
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
