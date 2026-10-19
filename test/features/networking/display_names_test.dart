import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/networking/data/networking_repository.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/networking/presentation/pages/company_name.dart';
import '../../helpers/fake_http_adapter.dart';

class _Tokens implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'synthetic';
  @override
  Future<String?> refreshAccessToken() async => 'synthetic';
  @override
  Future<void> onAuthenticationLost() async {}
}

void main() {
  test('private message names supplement IDs without replacing the sender identity', () {
    final message = ChatMessage.fromJson({
      'messageId': 'message',
      'senderAccountId': 'account',
      'senderCompanyId': 'company',
      'senderName': 'Nguyễn Văn An',
      'content': 'Hello',
    });
    expect(message.senderName, 'Nguyễn Văn An');
    expect(message.senderAccountId, 'account');
    final old = ChatMessage.fromJson({
      'messageId': 'message',
      'senderAccountId': 'account',
      'senderCompanyId': 'company',
    });
    expect(old.senderName, isNull);
  });
  test('inbox reads its last activity time without private message content', () {
    final connection = Connection.fromJson({
      'connectionId': 'connection',
      'companyAId': 'a',
      'companyBId': 'b',
      'requestedByCompanyId': 'a',
      'status': 'CONNECTED',
      'version': 1,
      'lastMessageAt': '2026-10-18T10:00:00Z',
    });
    expect(connection.lastMessageAt, DateTime.utc(2026, 10, 18, 10));
  });
  test('meeting participants read the existing authorized company and person display names', () {
    final meeting = Meeting.detailFromJson({
      'meeting': {
        'meetingId': 'meeting',
        'connectionId': 'connection',
        'title': 'Planning',
        'meetingType': 'ONLINE',
        'status': 'PROPOSED',
        'version': 1,
        'createdByAccountId': 'own',
      },
      'participants': [
        {
          'companyId': 'company',
          'accountId': 'account',
          'responseStatus': 'PENDING',
          'accountName': 'Nguyễn Văn An',
          'companyName': 'Minh Phát',
        },
      ],
    });
    expect(meeting.participants.single.accountName, 'Nguyễn Văn An');
    expect(meeting.participants.single.companyName, 'Minh Phát');
    expect(meeting.participants.single.accountId, 'account');
  });
  testWidgets(
    'changing to an inaccessible company drops the old name and never displays a reference ID',
    (tester) async {
      const first = '11111111-1111-4111-8111-111111111111';
      const missing = '22222222-2222-4222-8222-222222222222';
      final adapter = FakeHttpAdapter({
        'GET /b2b-networking/api/tenants/tenant/b2b/companies/$first': (_) =>
            (200, {'companyId': first, 'displayName': 'Minh Phát'}),
      });
      final api = ApiClient(
        baseUrl: 'https://gateway.invalid',
        dio: Dio()..httpClientAdapter = adapter,
      )..tokens = _Tokens();
      final repository = NetworkingRepository(api);
      Widget page(String id) => RepositoryProvider.value(
        value: repository,
        child: MaterialApp(
          home: CompanyName(tenantId: 'tenant', companyId: id),
        ),
      );
      await tester.pumpWidget(page(first));
      await tester.pumpAndSettle();
      expect(find.text('Minh Phát'), findsOneWidget);
      await tester.pumpWidget(page(missing));
      await tester.pumpAndSettle();
      expect(find.text('Minh Phát'), findsNothing);
      expect(find.text('Chưa có tên doanh nghiệp'), findsOneWidget);
      expect(find.textContaining(missing), findsNothing);
    },
  );
}
