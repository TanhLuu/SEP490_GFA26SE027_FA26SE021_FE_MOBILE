import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/notification/domain/notification_models.dart';
import 'package:bizconnect_mobile/features/notification/presentation/notification_routes.dart';

void main() {
  test('MOB-COMMUNITY-003 [N] an important unread notice is read from the member view', () {
    final notice = MemberNotice.fromJson({
      'noticeId': 'n-1',
      'tenantId': 't-1',
      'title': 'Dời đại hội',
      'body': 'Đại hội dời sang 15/11.',
      'priority': 'IMPORTANT',
      'deliveredAt': '2026-11-07T03:00:00Z',
      'readAt': null,
    });
    expect((notice.important, notice.readAt), (true, null));
    expect(notice.deliveredAt, DateTime.utc(2026, 11, 7, 3));
  });

  test('MOB-COMMUNITY-004 [N] a notice push opens the notice in its association', () {
    final notification = InAppNotification(
      id: 'x',
      topicCode: 'ASSOCIATION_NOTICE',
      title: 'Thông báo quan trọng: Dời đại hội',
      body: 'Đại hội dời sang 15/11.',
      createdAt: DateTime.utc(2026, 11, 7),
      tenantId: 't/1',
      objectType: 'NOTICE',
      objectId: 'n/1',
    );
    expect(notificationTarget(notification), '/community/notices/n%2F1?tenantId=t%2F1');
  });
}
