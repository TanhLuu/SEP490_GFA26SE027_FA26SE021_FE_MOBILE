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

/// A period in Vietnam time, naming the day once when it starts and ends on it.
String formatPeriod(DateTime? start, DateTime? end) {
  if (start == null || end == null) return formatDateTime(start ?? end) ?? '—';
  if (!sameVietnamDay(start, end)) return '${formatDateTime(start)} – ${formatDateTime(end)}';
  return '${formatDateTime(start)!.replaceFirst(' ', ', ')} – ${formatClock(end)}';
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

/// The Vietnam calendar day of an ISO instant as `dd/MM/yyyy`; the value unchanged when it is not one.
String displayDay(String value) {
  final parsed = DateTime.tryParse(value);
  if (parsed == null) return value;
  final local = vietnamWallTime(parsed);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year}';
}

/// Whole VND with dot thousands separators, e.g. `100.000 ₫`.
String formatMoney(num value, {String currency = '₫'}) {
  final digits = value.round().abs().toString();
  final grouped = digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');
  return '${value < 0 ? '-' : ''}$grouped $currency';
}

String _two(int n) => n.toString().padLeft(2, '0');
bool sameVietnamDay(DateTime? a, DateTime? b) {
  if (a == null || b == null) return a == b;
  final left = vietnamWallTime(a), right = vietnamWallTime(b);
  return left.year == right.year && left.month == right.month && left.day == right.day;
}

String formatClock(DateTime? instant) {
  if (instant == null) return '';
  final at = vietnamWallTime(instant);
  return '${_two(at.hour)}:${_two(at.minute)}';
}

/// Compact conversation timestamp, retaining the date for older messages.
String formatConversationTime(DateTime? instant, {DateTime? now}) {
  if (instant == null) return '';
  final at = vietnamWallTime(instant), time = formatClock(instant);
  return sameVietnamDay(instant, now ?? DateTime.now())
      ? time
      : '${_two(at.day)}/${_two(at.month)} $time';
}

String formatTimeFirst(DateTime? instant, {String missing = '—'}) {
  if (instant == null) return missing;
  final at = vietnamWallTime(instant);
  return '${formatClock(instant)} ${_two(at.day)}/${_two(at.month)}/${at.year}';
}

String formatVietnamDay(DateTime? instant) {
  if (instant == null) return '';
  final at = vietnamWallTime(instant);
  return '${at.day} tháng ${at.month}, ${at.year}';
}
