import '../../../../core/utils/date_format.dart';

String when(DateTime? value) => formatDateTime(value) ?? '—';

String votingClosingTime(DateTime closesAt, DateTime? closedAt) {
  final planned = when(closesAt);
  if (closedAt == null) return 'Đóng lúc $planned (dự kiến)';
  final actual = when(closedAt);
  return ['Đã đóng lúc $actual', if (actual != planned) 'Dự kiến đóng lúc $planned'].join('\n');
}
