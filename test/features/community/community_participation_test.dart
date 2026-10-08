import 'package:bizconnect_mobile/app/router/app_router.dart';
import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:bizconnect_mobile/core/auth/session_gateway.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:bizconnect_mobile/features/community/data/community_repository.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/community_cubits.dart';
import 'package:bizconnect_mobile/features/community/presentation/pages/community_pages.dart';
import 'package:bizconnect_mobile/features/event/data/event_repository.dart';
import 'package:bizconnect_mobile/features/event/domain/event_models.dart';
import 'package:bizconnect_mobile/features/event/presentation/pages/event_pages.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http_adapter.dart';
import '../../helpers/fakes.dart';

const company = '11111111-1111-4111-8111-111111111111';
const tenant = '22222222-2222-4222-8222-222222222222';
const id = '33333333-3333-4333-8333-333333333333';
const option1 = '66666666-6666-4666-8666-666666666661';
const option2 = '66666666-6666-4666-8666-666666666662';
String ce(String path) => '/community-event/api/tenants/$tenant$path';
String future(int days) => DateTime.now().toUtc().add(Duration(days: days)).toIso8601String();

class CountingTokens implements AccessTokenSource {
  int refreshes = 0;
  String current = 'test-only';
  @override
  Future<String?> validAccessToken() async => current;
  @override
  Future<String?> refreshAccessToken() async {
    refreshes++;
    return current = 'rotated';
  }

  @override
  Future<void> onAuthenticationLost() async {}
}

Map<String, FakeHandler> scopeRoutes() => {
  'GET /company-membership/api/companies/$company/memberships': (_) => (
    200,
    {
      'items': [
        {
          'membershipId': id,
          'tenantId': tenant,
          'companyId': company,
          'tierId': id,
          'status': 'ACTIVE',
        },
      ],
      'page': 1,
      'pageSize': 100,
      'total': 1,
    },
  ),
  'GET /platform-tenant/api/associations': (_) => (
    200,
    {
      'items': [
        {'tenantId': tenant, 'displayName': 'Hiệp hội Doanh nghiệp A', 'shortName': 'HHA'},
      ],
      'page': 1,
      'pageSize': 100,
      'totalCount': 1,
      'totalPages': 1,
    },
  ),
};

Map<String, Object?> page(List<Map<String, Object?>> items) => {
  'items': items,
  'totalCount': items.length,
  'page': 1,
  'pageSize': 20,
};

Map<String, Object?> eventJson({String status = 'OPEN', bool paid = false}) => {
  'eventId': id,
  'tenantId': tenant,
  'title': 'Gặp mặt hội viên',
  'description': null,
  'visibility': 'MEMBERS_ONLY',
  'status': status,
  'venueName': 'Hội trường A',
  'addressText': null,
  'onlineUrl': null,
  'capacity': 50,
  'registrationOpensAt': null,
  'registrationClosesAt': null,
  'startsAt': future(3),
  'endsAt': future(4),
  'paymentRequired': paid,
  'version': 2,
  'schedule': [],
};

Map<String, Object?> registrationJson(String status, {int version = 1}) => {
  'registrationId': option1,
  'eventId': id,
  'accountId': id,
  'companyId': company,
  'membershipId': id,
  'status': status,
  'registeredAt': future(-1),
  'cancelledAt': status == 'CANCELLED' ? future(0) : null,
  'billingInvoiceId': null,
  'version': version,
};

Future<FakeHttpAdapter> pumpCommunity(
  WidgetTester tester,
  Widget page,
  Map<String, FakeHandler> routes, {
  AccessTokenSource? tokens,
}) async {
  tester.view.physicalSize = const Size(1200, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final adapter = FakeHttpAdapter({...scopeRoutes(), ...routes});
  final api = ApiClient(baseUrl: 'https://gateway.invalid', dio: Dio()..httpClientAdapter = adapter)
    ..tokens = tokens ?? CountingTokens();
  final repository = CommunityRepository(api);
  // A fresh tree per pump, so looped cases never reuse providers bound to an earlier fake.
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: repository),
        RepositoryProvider.value(value: EventRepository(api)),
      ],
      child: BlocProvider(
        create: (_) => CommunityScopeCubit(repository, company)..load(),
        child: MaterialApp(home: page),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return adapter;
}

void main() {
  test('Community routes are Business Owner only; admin roles stay on the Web-only notice', () {
    AuthState signedIn(AccessContext access) =>
        AuthState.authenticated(SessionContext(account: testAccount, access: access));
    final owner = signedIn(resolvedAccess(SystemRole.businessOwner));
    expect(resolveRedirect(owner, '/community'), isNull);
    expect(resolveRedirect(owner, '/community/events/$id'), isNull);
    expect(resolveRedirect(owner, '/community/voting/$id'), isNull);
    for (final role in [SystemRole.superAdmin, SystemRole.associationAdmin]) {
      expect(resolveRedirect(signedIn(resolvedAccess(role)), '/community'), '/web-only');
    }
    expect(
      resolveRedirect(signedIn(const UnresolvedAccess()), '/community/news'),
      '/access-unavailable',
    );
  });

  testWidgets('home shows the Company’s own association by name with participation sections', (
    tester,
  ) async {
    await pumpCommunity(tester, const CommunityHomePage(), {});
    expect(find.text('Hiệp hội Doanh nghiệp A (HHA)'), findsOneWidget);
    expect(find.text('Hội viên đang hoạt động'), findsOneWidget);
    for (final section in ['Tin tức', 'Khảo sát', 'Biểu quyết', 'Sự kiện']) {
      expect(find.text(section), findsOneWidget);
    }
    expect(find.textContaining('Mã hiệp hội'), findsNothing);
    expect(find.textContaining('Tạo'), findsNothing);
  });

  testWidgets('news list renders only what the reader feed returns', (tester) async {
    final adapter = await pumpCommunity(tester, const NewsListPage(), {
      'GET ${ce('/content/feed')}': (_) => (
        200,
        page([
          {
            'articleId': id,
            'tenantId': tenant,
            'title': 'Bản tin tháng',
            'summary': 'Tóm tắt',
            'categoryName': null,
            'status': 'PUBLISHED',
            'visibility': 'MEMBERS_ONLY',
            'publishedAt': future(-1),
          },
        ]),
      ),
    });
    expect(find.text('Bản tin tháng'), findsOneWidget);
    expect(adapter.callsTo('GET ${ce('/content/feed')}'), hasLength(1));
  });

  testWidgets('survey validates required answers, keeps input and submits typed answers', (
    tester,
  ) async {
    final adapter = await pumpCommunity(tester, const SurveyResponsePage(surveyId: id), {
      'GET ${ce('/surveys/$id/participation')}': (_) => (
        200,
        {
          'surveyId': id,
          'title': 'Khảo sát nhu cầu',
          'description': null,
          'anonymousResponse': true,
          'opensAt': null,
          'closesAt': future(2),
          'questions': [
            {
              'questionId': option1,
              'questionText': 'Chủ đề quan tâm',
              'questionType': 'SINGLE_CHOICE',
              'isRequired': true,
              'sortOrder': 0,
              'options': [
                {'optionId': company, 'optionText': 'Xuất khẩu', 'sortOrder': 0},
                {'optionId': tenant, 'optionText': 'Chuyển đổi số', 'sortOrder': 1},
              ],
            },
            {
              'questionId': option2,
              'questionText': 'Mức hài lòng',
              'questionType': 'RATING',
              'isRequired': true,
              'sortOrder': 1,
              'options': [],
            },
          ],
        },
      ),
      'POST ${ce('/surveys/$id/responses')}': (_) =>
          (200, {'responseId': id, 'submittedAt': future(0)}),
    });
    expect(find.textContaining('hệ thống không lưu tài khoản hay doanh nghiệp'), findsOneWidget);
    await tester.tap(find.text('Gửi câu trả lời'));
    await tester.pumpAndSettle();
    expect(find.text('Câu hỏi này bắt buộc.'), findsNWidgets(2));
    expect(adapter.callsTo('POST ${ce('/surveys/$id/responses')}'), isEmpty);

    await tester.tap(find.text('Xuất khẩu'));
    await tester.tap(find.text('4'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gửi câu trả lời'));
    await tester.pumpAndSettle();
    expect(find.text('Đã gửi câu trả lời'), findsOneWidget);
    expect(adapter.callsTo('POST ${ce('/surveys/$id/responses')}').single.body, {
      'answers': [
        {
          'questionId': option1,
          'optionIds': [company],
        },
        {'questionId': option2, 'numberValue': 4},
      ],
    });
  });

  Map<String, FakeHandler> ballotRoutes((int, Object?) Function(RecordedRequest) vote) => {
    'GET ${ce('/voting-sessions/$id/participation')}': (_) => (
      200,
      {
        'votingSessionId': id,
        'title': 'Biểu quyết kế hoạch',
        'status': 'OPEN',
        'eligible': true,
        'hasVoted': false,
        'opensAt': future(-1),
        'closesAt': future(1),
        'options': [
          {'votingOptionId': option1, 'optionText': 'Đồng ý', 'sortOrder': 0},
          {'votingOptionId': option2, 'optionText': 'Không đồng ý', 'sortOrder': 1},
        ],
      },
    ),
    'POST ${ce('/voting-sessions/$id/votes')}': vote,
  };

  Future<void> castVote(WidgetTester tester) async {
    await tester.tap(find.text('Đồng ý'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bỏ phiếu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bỏ phiếu').last);
    await tester.pumpAndSettle();
  }

  testWidgets('casts one vote with the chosen option and shows the voted state', (tester) async {
    final adapter = await pumpCommunity(
      tester,
      const BallotPage(sessionId: id),
      ballotRoutes((_) => (200, {'accepted': true, 'votedAt': future(0)})),
    );
    await castVote(tester);
    expect(find.textContaining('Doanh nghiệp đã bỏ phiếu'), findsOneWidget);
    expect(adapter.callsTo('POST ${ce('/voting-sessions/$id/votes')}').single.body, {
      'votingOptionId': option1,
    });
    expect(find.text('Bỏ phiếu'), findsNothing);
  });

  testWidgets('a duplicate vote (409) is shown as already voted', (tester) async {
    await pumpCommunity(
      tester,
      const BallotPage(sessionId: id),
      ballotRoutes((_) => (409, {'status': 409})),
    );
    await castVote(tester);
    expect(find.textContaining('Doanh nghiệp đã bỏ phiếu trong phiên này'), findsOneWidget);
    expect(find.textContaining('Doanh nghiệp đã bỏ phiếu. Mỗi doanh nghiệp'), findsOneWidget);
  });

  testWidgets('voting unavailable (403) shows an eligibility/disabled state instead of an error', (
    tester,
  ) async {
    await pumpCommunity(tester, const VotingListPage(), {
      'GET ${ce('/voting-sessions/available')}': (_) => (403, {'status': 403}),
    });
    expect(find.text('Biểu quyết chưa khả dụng'), findsOneWidget);
    expect(find.text('Thử lại'), findsNothing);
  });

  testWidgets('registers for a paid event and shows the factual pending-payment state', (
    tester,
  ) async {
    final adapter = await pumpCommunity(tester, const EventDetailPage(eventId: id), {
      'GET ${ce('/events/$id')}': (_) => (200, eventJson(paid: true)),
      'GET ${ce('/events/$id/registrations/me')}': (_) => (404, {'status': 404}),
      'POST ${ce('/events/$id/registrations')}': (_) => (200, registrationJson('PENDING_PAYMENT')),
    });
    expect(find.text('Doanh nghiệp chưa đăng ký sự kiện này.'), findsOneWidget);
    await tester.tap(find.text('Đăng ký tham gia'));
    await tester.pumpAndSettle();
    expect(find.text('Chờ thanh toán'), findsOneWidget);
    expect(find.text('Đã xác nhận'), findsNothing);
    // Pending payment is not check-in eligible: no QR entry point.
    expect(find.text('Hiển thị mã QR điểm danh'), findsNothing);
    expect(adapter.callsTo('POST ${ce('/events/$id/registrations')}'), hasLength(1));
  });

  testWidgets('cancels a confirmed registration with its version after confirmation', (
    tester,
  ) async {
    final adapter = await pumpCommunity(tester, const EventDetailPage(eventId: id), {
      'GET ${ce('/events/$id')}': (_) => (200, eventJson()),
      'GET ${ce('/events/$id/registrations/me')}': (_) =>
          (200, registrationJson('CONFIRMED', version: 5)),
      'GET ${ce('/events/$id/registrations/me/attendance')}': (_) => (204, null),
      'POST ${ce('/events/$id/registrations/me/cancel')}': (_) =>
          (200, registrationJson('CANCELLED', version: 6)),
    });
    expect(find.text('Đã xác nhận'), findsOneWidget);
    expect(find.textContaining('chưa điểm danh'), findsOneWidget);
    await tester.tap(find.text('Hủy đăng ký'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hủy đăng ký').last);
    await tester.pumpAndSettle();
    expect(adapter.callsTo('POST ${ce('/events/$id/registrations/me/cancel')}').single.body, {
      'version': 5,
    });
    expect(find.textContaining('Đăng ký đã hủy'), findsOneWidget);
    expect(find.text('Đăng ký tham gia'), findsNothing);
  });

  testWidgets('a dependency outage (503) shows a temporary-availability message with retry', (
    tester,
  ) async {
    await pumpCommunity(tester, const EventListPage(), {
      'GET ${ce('/events/available')}': (_) => (503, {'status': 503}),
    });
    expect(find.textContaining('dịch vụ liên quan'), findsNothing);
    expect(find.textContaining('Không thể xác nhận tư cách hội viên lúc này'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
  });

  testWidgets('a Community 401 refreshes once and retries with the rotated token', (tester) async {
    var calls = 0;
    final tokens = CountingTokens();
    final adapter = await pumpCommunity(tester, const EventListPage(), {
      'GET ${ce('/events/available')}': (request) {
        calls++;
        return calls == 1 ? (401, null) : (200, page([]));
      },
    }, tokens: tokens);
    expect(find.text('Chưa có sự kiện'), findsOneWidget);
    expect(tokens.refreshes, 1);
    expect(adapter.callsTo('GET ${ce('/events/available')}').last.authorization, 'Bearer rotated');
  });

  group('event check-in QR', () {
    final validToken = 'ceci1.${'AB' * 32}';
    String tokenPath() => 'POST ${ce('/events/$id/registrations/me/checkin-token')}';

    Map<String, FakeHandler> confirmedRoutes({
      (int, Object?) attendance = (204, null),
      (int, Object?) Function(RecordedRequest)? issue,
    }) => {
      'GET ${ce('/events/$id')}': (_) => (200, eventJson()),
      'GET ${ce('/events/$id/registrations/me')}': (_) => (200, registrationJson('CONFIRMED')),
      'GET ${ce('/events/$id/registrations/me/attendance')}': (_) => attendance,
      'POST ${ce('/events/$id/registrations/me/checkin-token')}':
          issue ?? (_) => (200, {'token': validToken, 'expiresAt': future(4)}),
    };

    testWidgets('renders the QR for a valid token of a confirmed registration', (tester) async {
      final adapter = await pumpCommunity(
        tester,
        const EventDetailPage(eventId: id),
        confirmedRoutes(),
      );
      // Not issued automatically: issuing rotates (revokes) any previous code.
      expect(adapter.callsTo(tokenPath()), isEmpty);
      expect(find.byKey(const ValueKey('check-in-qr')), findsNothing);
      await tester.tap(find.text('Hiển thị mã QR điểm danh'));
      await tester.pumpAndSettle();
      expect(adapter.callsTo(tokenPath()), hasLength(1));
      expect(find.byKey(const ValueKey('check-in-qr')), findsOneWidget);
      expect(find.textContaining('Mã có hiệu lực đến'), findsOneWidget);
      // The secret is only encoded in the QR, never shown as text.
      expect(find.textContaining('ceci1.'), findsNothing);
      expect(find.text('Tạo mã mới'), findsOneWidget);
      expect(find.text('Đã xác nhận'), findsOneWidget);
    });

    testWidgets('hides the QR when the Backend returns no usable token', (tester) async {
      for (final body in [
        {'token': 'not-a-check-in-code', 'expiresAt': future(4)},
        {'token': validToken, 'expiresAt': future(-1)},
      ]) {
        await pumpCommunity(
          tester,
          const EventDetailPage(eventId: id),
          confirmedRoutes(issue: (_) => (200, body)),
        );
        await tester.tap(find.text('Hiển thị mã QR điểm danh'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('check-in-qr')), findsNothing);
        expect(find.textContaining('Chưa nhận được mã điểm danh hợp lệ'), findsOneWidget);
      }
    });

    testWidgets('shows the checked-in state without a QR', (tester) async {
      final adapter = await pumpCommunity(
        tester,
        const EventDetailPage(eventId: id),
        confirmedRoutes(attendance: (200, {'checkedInAt': future(0), 'method': 'QR'})),
      );
      expect(find.textContaining('đã điểm danh lúc'), findsOneWidget);
      expect(find.text('Hiển thị mã QR điểm danh'), findsNothing);
      expect(find.byKey(const ValueKey('check-in-qr')), findsNothing);
      expect(adapter.callsTo(tokenPath()), isEmpty);
    });

    testWidgets('no QR entry for a cancelled registration', (tester) async {
      await pumpCommunity(tester, const EventDetailPage(eventId: id), {
        'GET ${ce('/events/$id')}': (_) => (200, eventJson()),
        'GET ${ce('/events/$id/registrations/me')}': (_) => (200, registrationJson('CANCELLED')),
      });
      expect(find.textContaining('Đăng ký đã hủy'), findsOneWidget);
      expect(find.text('Hiển thị mã QR điểm danh'), findsNothing);
    });

    testWidgets('explains 403/404/409/503 and never shows a stale QR', (tester) async {
      final cases = {
        403: 'không có quyền nhận mã điểm danh',
        404: 'Không tìm thấy đăng ký của doanh nghiệp',
        409: 'chưa đủ điều kiện điểm danh',
        503: 'dịch vụ đang gián đoạn',
      };
      for (final MapEntry(key: status, value: message) in cases.entries) {
        var calls = 0;
        await pumpCommunity(
          tester,
          const EventDetailPage(eventId: id),
          confirmedRoutes(
            issue: (_) => ++calls == 1
                ? (200, {'token': validToken, 'expiresAt': future(4)})
                : (status, {'status': status}),
          ),
        );
        await tester.tap(find.text('Hiển thị mã QR điểm danh'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('check-in-qr')), findsOneWidget);
        await tester.tap(find.text('Tạo mã mới'));
        await tester.pumpAndSettle();
        expect(find.textContaining(message), findsOneWidget, reason: 'HTTP $status');
        expect(find.byKey(const ValueKey('check-in-qr')), findsNothing, reason: 'HTTP $status');
      }
    });

    testWidgets('a 401 on issuance refreshes the session once and retries', (tester) async {
      var calls = 0;
      final tokens = CountingTokens();
      await pumpCommunity(
        tester,
        const EventDetailPage(eventId: id),
        confirmedRoutes(
          issue: (_) =>
              ++calls == 1 ? (401, null) : (200, {'token': validToken, 'expiresAt': future(4)}),
        ),
        tokens: tokens,
      );
      await tester.tap(find.text('Hiển thị mã QR điểm danh'));
      await tester.pumpAndSettle();
      expect(tokens.refreshes, 1);
      expect(find.byKey(const ValueKey('check-in-qr')), findsOneWidget);
    });

    test('the check-in token is redacted from string output', () {
      expect(CheckInToken(validToken, null).toString(), isNot(contains('ceci1.')));
    });
  });
}
