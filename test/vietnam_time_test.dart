import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/utils/date_format.dart';

void main() {
  test('Vietnam day boundaries and calendar picker round-trip do not use device timezone', () {
    final instant = DateTime.parse('2026-10-31T17:30:00Z');
    final wall = vietnamWallTime(instant);
    expect([wall.year, wall.month, wall.day, wall.hour, wall.minute], [2026, 11, 1, 0, 30]);
    expect(vietnamInstant(wall.year, wall.month, wall.day, wall.hour, wall.minute), instant);
    expect(formatDateTime(instant), '01/11/2026 00:30');
    expect(vietnamInstant(2026, 11, 1).toIso8601String(), '2026-10-31T17:00:00.000Z');
  });
}
