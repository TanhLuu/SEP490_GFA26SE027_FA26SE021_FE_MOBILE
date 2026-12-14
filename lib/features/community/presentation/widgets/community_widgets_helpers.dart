import '../../../../core/utils/date_format.dart';

String when(DateTime? value) => formatDateTime(value) ?? '—';

String votingClosingTime(DateTime closesAt, DateTime? closedAt) {
  final planned = formatTimeFirst(closesAt);
  if (closedAt == null) return 'Đóng lúc $planned (dự kiến)';
  final actual = formatTimeFirst(closedAt);
  return ['Đã đóng lúc $actual', if (actual != planned) 'Dự kiến đóng lúc $planned'].join('\n');
}
