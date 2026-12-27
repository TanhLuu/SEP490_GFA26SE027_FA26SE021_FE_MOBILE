import 'package:bizconnect_mobile/core/utils/date_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Conversation time changes date at Vietnam midnight independently of UTC', () {
    final previous = DateTime.utc(2026, 11, 13, 16, 59);
    final now = DateTime.utc(2026, 11, 13, 17, 1);
    expect(formatConversationTime(previous, now: now), '13/11 23:59');
    expect(formatConversationTime(now, now: now), '00:01');
    expect(sameVietnamDay(previous, now), isFalse);
  });
  test('Money preserves the existing currency variants and rounding for negative values', () {
    expect(formatMoney(-1234567.6), '-1.234.568 ₫');
    expect(formatMoney(1234567, currency: 'đ'), '1.234.567 đ');
  });
  test('Instants read as day then time everywhere', () {
    final instant = DateTime.utc(2026, 11, 13, 18, 2, 3);
    expect(formatDateTime(instant), '14/11/2026 01:02');
    expect(formatVietnamDay(instant), '14/11/2026');
  });
}
