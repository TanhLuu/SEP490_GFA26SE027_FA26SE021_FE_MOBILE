import 'package:bizconnect_mobile/features/networking/domain/meeting.dart';
import 'package:bizconnect_mobile/features/networking/domain/connection.dart';
import 'package:bizconnect_mobile/features/networking/data/networking_activity_mapping.dart';
import 'package:bizconnect_mobile/features/networking/presentation/widgets/meeting_history.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime.utc(2026, 12, 15, 2);
  final end = start.add(const Duration(hours: 1));
  Meeting meeting(String status, {bool waiting = false}) => Meeting.fromJson({
    'meetingId': 'm',
    'connectionId': 'c',
    'title': 'Họp',
    'meetingType': 'ONLINE',
    'createdByAccountId': 'a',
    'version': 2,
    'status': status,
    'startsAt': start.toIso8601String(),
    'endsAt': end.toIso8601String(),
    'partnerName': 'Minh An',
    'needsResponse': waiting,
  });
  test('Chỉ đổi giờ trước khi bắt đầu, chỉ hoàn thành khi đã kết thúc', () {
    final item = meeting('CONFIRMED');
    expect(item.editableAt(start), isFalse);
    expect(item.completableAt(start), isFalse);
    expect(item.completableAt(end), isTrue);
    expect(meeting('CANCELLED').completableAt(end), isFalse);
    expect(item.labelAt(start.add(const Duration(minutes: 30)), ''), 'Đang diễn ra');
    expect(item.labelAt(end, ''), 'Đã qua giờ hẹn');
  });
  test('Danh sách phân biệt bên chờ xác nhận và lịch quá giờ', () {
    final earlier = start.subtract(const Duration(hours: 1));
    final item = meeting('PROPOSED', waiting: true);
    expect(item.partnerName, 'Minh An');
    expect(item.labelAt(earlier, ''), 'Chờ bạn xác nhận');
    expect(meeting('PROPOSED').labelAt(earlier, ''), 'Chờ đối tác xác nhận');
    expect(item.labelAt(start, ''), 'Hết hạn xác nhận');
  });
  test('Lịch sử đổi giờ hiển thị mốc cũ và mới ở Việt Nam', () {
    final entry = meetingHistoryEntryFromJson({
      'eventType': 'RESCHEDULED',
      'details':
          'Schedule changed from 2026-12-15T02:00:00Z/2026-12-15T03:00:00Z to 2026-12-15T04:00:00Z/2026-12-15T05:00:00Z',
    });
    expect(meetingHistoryLabel(entry, null), allOf(contains('09:00'), contains('11:00')));
  });
  test('Kết nối cũ vẫn đọc được và có thể hiển thị hạn chờ từ máy chủ', () {
    final data = {
      'connectionId': 'c',
      'companyAId': 'a',
      'companyBId': 'b',
      'requestedByCompanyId': 'a',
      'status': 'CLOSED',
      'version': 2,
    };
    expect(Connection.fromJson(data).cancellationWarning, isEmpty);
    expect(
      Connection.fromJson({
        ...data,
        'retryAt': DateTime.now().toUtc().add(const Duration(hours: 2)).toIso8601String(),
      }).coolingDown,
      isTrue,
    );
  });
}
