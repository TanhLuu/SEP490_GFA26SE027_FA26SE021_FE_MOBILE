import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/core/network/realtime_hub.dart';
import 'package:bizconnect_mobile/features/notification/data/notification_repository.dart';
import 'package:bizconnect_mobile/features/notification/presentation/notification_pages.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http_adapter.dart';

const _me = '/notification/api/notifications/me';
const _n1 = '11111111-1111-4111-8111-111111111111';
const _n2 = '22222222-2222-4222-8222-222222222222';
const _membership = '33333333-3333-4333-8333-333333333333';

class _Tokens implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'test-only';
  @override
  Future<String?> refreshAccessToken() async => 'rotated';
  @override
  Future<void> onAuthenticationLost() async {}
}

Map<String, Object?> _row(String id, {String? readAt, String objectType = 'MEMBERSHIP'}) => {
  'notificationId': id,
  'topicCode': 'MEMBERSHIP_ACTIVATED',
  'tenantId': null,
  'title': 'Title $id',
  'body': 'Body $id',
  'objectType': objectType,
  'objectId': _membership,
  'createdAt': '2026-10-01T03:00:00Z',
  'readAt': readAt,
};

FakeHttpAdapter _adapter({int unread = 1}) => FakeHttpAdapter({
  'GET $_me': (_) => (
    200,
    {
      'items': [_row(_n1), _row(_n2, readAt: '2026-10-02T00:00:00Z')],
      'page': 1,
      'pageSize': 20,
      'total': 2,
      'unreadCount': 1,
    },
  ),
  'GET $_me/unread-count': (_) => (200, {'unreadCount': unread}),
  'POST $_me/$_n1/read': (_) => (204, null),
  'POST $_me/read-all': (_) => (200, {'updated': 1}),
});

NotificationRepository _repository(FakeHttpAdapter http, RealtimeHub? hub) =>
    NotificationRepository(
      ApiClient(baseUrl: 'https://gateway.invalid', dio: Dio()..httpClientAdapter = http)
        ..tokens = _Tokens(),
      hub: hub,
    );

void main() {
  testWidgets('the inbox lists notifications and marks all read', (tester) async {
    final http = _adapter();
    await tester.pumpWidget(
      RepositoryProvider.value(
        value: _repository(http, null),
        child: const MaterialApp(home: NotificationsPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Title $_n1'), findsOneWidget);
    expect(find.text('Title $_n2'), findsOneWidget);
    await tester.tap(find.text('Đọc tất cả'));
    await tester.pumpAndSettle();
    expect(http.callsTo('POST $_me/read-all'), hasLength(1));
    final button = tester.widget<TextButton>(find.widgetWithText(TextButton, 'Đọc tất cả'));
    expect(button.onPressed, isNull);
    // Closing the page stops its polling timer.
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
