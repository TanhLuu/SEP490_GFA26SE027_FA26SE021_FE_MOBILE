import 'package:bizconnect_mobile/features/membership/domain/package_subscription.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Only a live prepaid term blocks another purchase after rejoining', () {
    final now = DateTime.utc(2026, 12, 14);
    const start = '2027-01-01T00:00:00Z';
    const prepaid = PackageSubscription(status: 'PAID', startsAt: start);
    const ended = PackageSubscription(status: 'PAID', startsAt: start, replacedAt: start);

    expect(prepaid.isScheduledAt(now), isTrue);
    expect(ended.isScheduledAt(now), isFalse);
    expect(prepaid.isScheduledAt(DateTime.parse(start)), isFalse);
  });
}
