import 'package:bizconnect_mobile/app/router/app_router.dart';
import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:bizconnect_mobile/core/auth/session_gateway.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/core/widgets/qr_scanner.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:bizconnect_mobile/features/community/data/community_repository.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/community_cubits.dart';
import 'package:bizconnect_mobile/features/community/presentation/pages/community_pages.dart';
import 'package:bizconnect_mobile/features/event/data/event_repository.dart';
import 'package:bizconnect_mobile/features/event/domain/event_models.dart';
import 'package:bizconnect_mobile/features/event/presentation/pages/event_pages.dart';
import 'package:bizconnect_mobile/features/payment/data/payment_repository.dart';
import 'package:bizconnect_mobile/core/network/json_readers.dart';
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

class MemoryFeeAttempts implements PaymentAttemptStore {
  @override
  Future<void> remove(String accountId, String invoiceId) async {
    values.remove('$accountId/$invoiceId');
  }

  final values = <String, Json>{};
  @override
  Future<Json?> read(String accountId, String invoiceId) async => values['$accountId/$invoiceId'];
  @override
  Future<void> write(String accountId, String invoiceId, Json attempt) async =>
      values['$accountId/$invoiceId'] = attempt;
}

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
          'packageId': id,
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
  bool withPayments = false,
}) async {
  tester.view.physicalSize = const Size(1200, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final adapter = FakeHttpAdapter({...scopeRoutes(), ...routes});
  final api = ApiClient(baseUrl: 'https://gateway.invalid', dio: Dio()..httpClientAdapter = adapter)
    ..tokens = tokens ?? CountingTokens();
  final repository = CommunityRepository(api);
  final auth = AuthBloc(session: FakeSessionGateway());
  auth.add(
    const AuthSessionEstablished(
      SessionContext(
        account: testAccount,
        access: ResolvedAccess(
          role: SystemRole.businessOwner,
          scopeType: 'COMPANY',
          scopeId: company,
        ),
      ),
    ),
  );
  addTearDown(auth.close);
  // A fresh tree per pump, so looped cases never reuse providers bound to an earlier fake.
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: repository),
        RepositoryProvider.value(value: EventRepository(api)),
        if (withPayments)
          RepositoryProvider.value(value: PaymentRepository(api, MemoryFeeAttempts())),
      ],
      child: BlocProvider(
        create: (_) => CommunityScopeCubit(repository, company)..load(),
        child: BlocProvider.value(
          value: auth,
          child: MaterialApp(home: page),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return adapter;
}

void main() {
  testWidgets('stored survey participation does not offer a second submission', (tester) async {
    final adapter = await pumpCommunity(tester, const SurveyResponsePage(surveyId: id), {
      'GET ${ce('/surveys/$id/participation')}': (_) => (
        200,
        {
          'surveyId': id,
          'title': 'Khảo sát đã tham gia',
          'description': null,
          'anonymousResponse': true,
          'alreadySubmitted': true,
          'questions': [],
        },
      ),
    });
    expect(find.text('Đã gửi câu trả lời'), findsOneWidget);
    expect(find.textContaining('Doanh nghiệp đã tham gia khảo sát này.'), findsOneWidget);
    expect(find.text('Gửi câu trả lời'), findsNothing);
    expect(adapter.callsTo('POST ${ce('/surveys/$id/responses')}'), isEmpty);
  });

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

  testWidgets('paid event shows invoice payment and checks the server before confirming', (
    tester,
  ) async {
    const invoice = '44444444-4444-4444-8444-444444444444';
    const intent = '55555555-5555-4555-8555-555555555555';
    final adapter = await pumpCommunity(tester, const EventDetailPage(eventId: id), {
      'GET ${ce('/events/$id')}': (_) => (200, eventJson(paid: true)),
      'GET ${ce('/events/$id/registrations/me')}': (_) =>
          (200, {...registrationJson('PENDING_PAYMENT'), 'billingInvoiceId': invoice}),
      'GET ${ce('/events/$id/check-in/me')}': (_) => (204, null),
      'POST /billing-payment/api/billing/invoices/$invoice/payment-intents': (_) => (
        200,
        {
          'intent': {'paymentIntentId': intent, 'status': 'PENDING'},
          'payUrl': 'https://pay.payos.vn/web/example',
        },
      ),
      'POST /billing-payment/api/billing/payment-intents/$intent/refresh': (_) => (200, {}),
      'GET /billing-payment/api/billing/payment-intents/$intent': (_) => (
        200,
        {
          'intent': {'paymentIntentId': intent, 'status': 'SUCCEEDED'},
        },
      ),
    }, withPayments: true);
    expect(find.text('Thanh toán phí tham dự'), findsOneWidget);
    await tester.tap(find.text('Thanh toán phí tham dự'));
    await tester.pumpAndSettle();
    expect(find.text('Mở trang thanh toán'), findsOneWidget);
    expect(find.textContaining('Đã thanh toán. Đăng ký'), findsNothing);
    expect(
      adapter
          .callsTo('POST /billing-payment/api/billing/invoices/$invoice/payment-intents')
          .single
          .body,
      containsPair('clientRequestId', isA<String>()),
    );
    await tester.tap(find.text('Tôi đã thanh toán — kiểm tra lại'));
    await tester.pumpAndSettle();
    expect(
      adapter.callsTo('POST /billing-payment/api/billing/payment-intents/$intent/refresh'),
      hasLength(1),
    );
    expect(find.textContaining('Đã thanh toán. Đăng ký'), findsOneWidget);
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

  testWidgets(
    'closed voting history displays published tallies without recognizing missing quorum',
    (tester) async {
      await pumpCommunity(tester, const BallotPage(sessionId: id), {
        'GET ${ce('/voting-sessions/$id/participation')}': (_) => (
          200,
          {
            'votingSessionId': id,
            'title': 'Phiên đã kết thúc',
            'status': 'CLOSED',
            'hasVoted': true,
            'opensAt': future(-2),
            'closesAt': future(-1),
            'options': [],
          },
        ),
        'GET ${ce('/voting-sessions/$id/published-results')}': (_) => (
          200,
          {
            'votingSessionId': id,
            'totalEligible': 3,
            'totalVotesCast': 1,
            'minimumTurnoutPercent': 50,
            'requiredVotes': 2,
            'quorumReached': false,
            'recognized': false,
            'options': [],
            'decision': null,
          },
        ),
      });
      expect(find.text('Kết quả đã công bố'), findsOneWidget);
      expect(find.textContaining('kết quả không được công nhận'), findsOneWidget);
      expect(find.text('Bỏ phiếu'), findsNothing);
    },
  );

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
    expect(find.text('Đăng ký tham gia'), findsOneWidget);
  });

  testWidgets('a paid confirmed registration uses support instead of ordinary cancellation', (
    tester,
  ) async {
    final adapter = await pumpCommunity(tester, const EventDetailPage(eventId: id), {
      'GET ${ce('/events/$id')}': (_) => (200, eventJson(paid: true)),
      'GET ${ce('/events/$id/registrations/me')}': (_) => (200, registrationJson('CONFIRMED')),
      'GET ${ce('/events/$id/registrations/me/attendance')}': (_) => (204, null),
    });
    expect(find.text('Hủy đăng ký'), findsNothing);
    expect(find.textContaining('Nếu cần hủy, vui lòng liên hệ hiệp hội'), findsOneWidget);
    expect(adapter.callsTo('POST ${ce('/events/$id/registrations/me/cancel')}'), isEmpty);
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

  group('venue QR self check-in', () {
    String hex(String id) => id.replaceAll('-', '');
    final venueCode = 'cevq1.${hex(tenant)}.${hex(id)}.59000000.${'ab' * 32}';
    String venuePath() => 'POST ${ce('/events/$id/check-in/venue')}';
    tearDown(() => QrScanner.scan = QrScanner.camera);

    void scanReturns(String? value) =>
        QrScanner.scan = (context, {required title, required hint}) async => value;

    Map<String, FakeHandler> routes({(int, Object?) Function(RecordedRequest)? venue}) {
      var checkedIn = false;
      return {
        'GET ${ce('/events/$id')}': (_) => (200, eventJson()),
        'GET ${ce('/events/$id/registrations/me')}': (_) => (200, registrationJson('CONFIRMED')),
        'GET ${ce('/events/$id/registrations/me/attendance')}': (_) =>
            checkedIn ? (200, {'checkedInAt': future(0), 'method': 'QR'}) : (204, null),
        'POST ${ce('/events/$id/check-in/venue')}':
            venue ??
            (_) {
              checkedIn = true;
              return (200, {'accepted': true, 'checkedInAt': future(0), 'duplicate': false});
            },
      };
    }

    testWidgets('scanning this event\'s venue QR checks in and shows the attendance', (
      tester,
    ) async {
      scanReturns(venueCode);
      final adapter = await pumpCommunity(tester, const EventDetailPage(eventId: id), routes());
      await tester.tap(find.text('Quét QR tại sự kiện'));
      await tester.pumpAndSettle();
      expect(adapter.callsTo(venuePath()).single.body, {'code': venueCode});
      expect(find.textContaining('đã điểm danh lúc'), findsOneWidget);
      expect(find.text('Quét QR tại sự kiện'), findsNothing);
      expect(find.textContaining('cevq1.'), findsNothing);
    });

    testWidgets('a foreign or unrelated QR is rejected locally', (tester) async {
      final other = 'cevq1.${hex(tenant)}.${hex(option1)}.59000000.${'ab' * 32}';
      for (final (scanned, message) in [
        (other, 'thuộc sự kiện khác'),
        ('https://example.com', 'không phải mã QR điểm danh'),
      ]) {
        scanReturns(scanned);
        final adapter = await pumpCommunity(tester, const EventDetailPage(eventId: id), routes());
        await tester.tap(find.text('Quét QR tại sự kiện'));
        await tester.pumpAndSettle();
        expect(find.textContaining(message), findsOneWidget);
        expect(adapter.callsTo(venuePath()), isEmpty);
      }
    });

    testWidgets('an expired code explains how to retry; backing out sends nothing', (tester) async {
      scanReturns(null);
      final adapter = await pumpCommunity(
        tester,
        const EventDetailPage(eventId: id),
        routes(venue: (_) => (403, {'status': 403})),
      );
      await tester.tap(find.text('Quét QR tại sự kiện'));
      await tester.pumpAndSettle();
      expect(adapter.callsTo(venuePath()), isEmpty);
      scanReturns(venueCode);
      await tester.tap(find.text('Quét QR tại sự kiện'));
      await tester.pumpAndSettle();
      expect(find.textContaining('đã hết hạn (mã đổi sau mỗi 30 giây)'), findsOneWidget);
    });

    test('venue codes are parsed strictly and redacted', () {
      expect(VenueCode.parse(venueCode)!.names(tenant, id), isTrue);
      expect(VenueCode.parse('cevq1.x.y.1.z'), isNull);
      expect(VenueCode.parse(venueCode).toString(), isNot(contains('cevq1.')));
    });
  });
}
