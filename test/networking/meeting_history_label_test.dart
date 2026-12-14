import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/networking/presentation/widgets/meeting_history.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const me = 'aaaaaaaa-0000-0000-0000-000000000001';
  const partner = 'bbbbbbbb-0000-0000-0000-000000000002';

  test(
    'A cancellation reads from the reader side: "Bạn" for oneself, "Đối tác" for the other company',
    () {
      const mine = MeetingHistoryEntry(eventType: 'CANCELLED', changedByAccountId: me);
      const theirs = MeetingHistoryEntry(eventType: 'CANCELLED', changedByAccountId: partner);
      expect(meetingHistoryLabel(mine, me), 'Bạn đã hủy lịch hẹn');
      expect(meetingHistoryLabel(theirs, me), 'Đối tác đã hủy lịch hẹn');
      expect(meetingHistoryLabel(mine, partner), 'Đối tác đã hủy lịch hẹn');
    },
  );

  test('A decline reads as a decline, not a cancellation', () {
    const declined = MeetingHistoryEntry(eventType: 'DECLINED', changedByAccountId: partner);
    expect(meetingHistoryLabel(declined, partner), 'Bạn đã từ chối lịch hẹn');
    expect(meetingHistoryLabel(declined, me), 'Đối tác đã từ chối lịch hẹn');
  });
}
