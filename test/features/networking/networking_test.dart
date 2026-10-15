import 'package:bizconnect_mobile/app/router/app_router.dart';
import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:bizconnect_mobile/core/auth/session_gateway.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:bizconnect_mobile/features/community/data/community_repository.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/community_cubits.dart';
import 'package:bizconnect_mobile/features/networking/data/networking_repository.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/networking/presentation/bloc/networking_cubits.dart';
import 'package:bizconnect_mobile/features/networking/presentation/networking_paths.dart';
import 'package:bizconnect_mobile/features/networking/presentation/pages/card_pages.dart';
import 'package:bizconnect_mobile/features/networking/presentation/pages/connection_pages.dart';
import 'package:bizconnect_mobile/features/networking/presentation/pages/discovery_pages.dart';
import 'package:bizconnect_mobile/features/networking/presentation/pages/meeting_pages.dart';
import 'package:bizconnect_mobile/features/networking/presentation/pages/post_pages.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_http_adapter.dart';
import '../../helpers/fakes.dart';

const company = '11111111-1111-4111-8111-111111111111';
const tenant = '22222222-2222-4222-8222-222222222222';
const id = '33333333-3333-4333-8333-333333333333';
const partner = '55555555-5555-4555-8555-555555555555';
const connectionId = '66666666-6666-4666-8666-666666666666';
const conversationId = '77777777-7777-4777-8777-777777777777';
const partnerAccount = '88888888-8888-4888-8888-888888888888';
const me = '99999999-9999-4999-8999-999999999999';

String b2bCompany(String path) => '/b2b-networking/api/companies/$company/b2b$path';
String b2bTenant(String path) => '/b2b-networking/api/tenants/$tenant/b2b$path';
String hours(int value) => DateTime.now().toUtc().add(Duration(hours: value)).toIso8601String();

class TestTokens implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'test-only';
  @override
  Future<String?> refreshAccessToken() async => 'rotated';
  @override
  Future<void> onAuthenticationLost() async {}
}

Map<String, Object?> page(List<Map<String, Object?>> items) => {
  'items': items,
  'totalCount': items.length,
  'page': 1,
  'pageSize': 20,
};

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
  'GET ${b2bTenant('/companies/$partner')}': (_) => (
    200,
    {
      'companyId': partner,
      'displayName': 'Công ty Đối Tác',
      'description': 'Nhà cung cấp linh kiện',
      'logoObjectKey': null,
      'industries': [
        {'industryId': id, 'industryName': 'Cơ khí', 'isPrimary': true},
      ],
      'capabilities': [],
    },
  ),
};

Map<String, Object?> connectionJson({
  String status = 'PENDING',
  String requestedBy = partner,
  int version = 4,
}) => {
  'connectionId': connectionId,
  'companyAId': company,
  'companyBId': partner,
  'requestedByCompanyId': requestedBy,
  'status': status,
  'requestedAt': hours(-48),
  'connectedAt': status == 'CONNECTED' ? hours(-24) : null,
  'closedAt': null,
  'version': version,
};

Map<String, Object?> messageJson(String messageId, String senderCompany, String content) => {
  'messageId': messageId,
  'conversationId': conversationId,
  'senderAccountId': senderCompany == company ? me : partnerAccount,
  'senderCompanyId': senderCompany,
  'messageType': 'TEXT',
  'content': content,
  'replyToMessageId': null,
  'sentAt': hours(-1),
  'editedAt': null,
  'deletedAt': null,
  'attachments': [],
  'ownReceipt': null,
};

late NetworkingRepository repository;

Future<FakeHttpAdapter> pumpNetworking(
  WidgetTester tester,
  Widget page,
  Map<String, FakeHandler> routes,
) async {
  tester.view.physicalSize = const Size(1200, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final adapter = FakeHttpAdapter({...scopeRoutes(), ...routes});
  final api = ApiClient(baseUrl: 'https://gateway.invalid', dio: Dio()..httpClientAdapter = adapter)
    ..tokens = TestTokens();
  repository = NetworkingRepository(api);
  final communityRepository = CommunityRepository(api);
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => page),
      GoRoute(
        path: '/networking/:section/:id',
        builder: (_, state) => Scaffold(body: Text('opened ${state.uri.path}')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: repository),
        RepositoryProvider.value(value: communityRepository),
        RepositoryProvider.value(
          value: const NetworkingIdentity(companyId: company, accountId: me),
        ),
      ],
      child: BlocProvider(
        create: (_) => CommunityScopeCubit(communityRepository, company)..load(),
        child: MaterialApp.router(routerConfig: router),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return adapter;
}

Map<String, FakeHandler> connectionRoutes(
  Map<String, Object?> connection, {
  List<Object?> history = const [],
}) => {
  'GET ${b2bCompany('/connections/$connectionId')}': (_) =>
      (200, {'connection': connection, 'contexts': page([])}),
  'GET ${b2bCompany('/connections/$connectionId/history')}': (_) =>
      (200, {'items': history, 'totalCount': history.length, 'page': 1, 'pageSize': 50}),
};

void main() {
  test('B2B routes are Business Owner only; admin roles stay on the Web-only notice', () {
    AuthState signedIn(AccessContext access) =>
        AuthState.authenticated(SessionContext(account: testAccount, access: access));
    final owner = signedIn(resolvedAccess(SystemRole.businessOwner));
    expect(resolveRedirect(owner, networkingPath), isNull);
    expect(resolveRedirect(owner, networkingConnectionPath(connectionId)), isNull);
    expect(resolveRedirect(owner, networkingCardsPath), isNull);
    for (final role in [SystemRole.superAdmin, SystemRole.associationAdmin]) {
      expect(
        resolveRedirect(signedIn(resolvedAccess(role)), networkingConnectionsPath),
        '/web-only',
      );
    }
    expect(
      resolveRedirect(signedIn(const UnresolvedAccess()), networkingPath),
      '/access-unavailable',
    );
  });

  testWidgets('requests a DIRECT connection in the association from the Company memberships', (
    tester,
  ) async {
    final adapter = await pumpNetworking(tester, const CompanyProfilePage(companyId: partner), {
      'POST ${b2bCompany('/connections')}': (_) => (201, connectionJson(requestedBy: company)),
    });
    expect(find.text('Công ty Đối Tác'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Lời nhắn (không bắt buộc)'), 'Xin chào');
    await tester.tap(find.text('Gửi lời mời kết nối'));
    await tester.pumpAndSettle();
    expect(find.text('Đã gửi lời mời kết nối.'), findsOneWidget);
    expect(adapter.callsTo('POST ${b2bCompany('/connections')}').single.body, {
      'targetCompanyId': partner,
      'tenantId': tenant,
      'sourceType': 'DIRECT',
      'sourceRefId': null,
      'reason': 'Xin chào',
    });
  });

  testWidgets('only the recipient accepts a pending connection, with the current version', (
    tester,
  ) async {
    final adapter =
        await pumpNetworking(tester, const ConnectionDetailPage(connectionId: connectionId), {
          ...connectionRoutes(connectionJson()),
          'POST ${b2bCompany('/connections/$connectionId/accept')}': (_) =>
              (200, connectionJson(status: 'CONNECTED', version: 5)),
        });
    expect(find.text('Công ty Đối Tác'), findsOneWidget);
    expect(find.text('Kết thúc kết nối'), findsNothing);
    await tester.tap(find.text('Chấp nhận kết nối'));
    await tester.pumpAndSettle();
    expect(adapter.callsTo('POST ${b2bCompany('/connections/$connectionId/accept')}').single.body, {
      'expectedVersion': 4,
      'reason': null,
    });
  });

  testWidgets('the requester sees no accept/decline for its own pending request', (tester) async {
    await pumpNetworking(
      tester,
      const ConnectionDetailPage(connectionId: connectionId),
      connectionRoutes(connectionJson(requestedBy: company)),
    );
    expect(find.text('Chặn'), findsOneWidget);
    expect(find.text('Chấp nhận kết nối'), findsNothing);
  });

  testWidgets('private chat shows participant messages and marks only the partner’s as read', (
    tester,
  ) async {
    const theirs = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1';
    const mine = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa2';
    final adapter = await pumpNetworking(
      tester,
      const ConnectionDetailPage(connectionId: connectionId),
      {
        ...connectionRoutes(connectionJson(status: 'CONNECTED', version: 5)),
        'GET ${b2bCompany('/connections/$connectionId/conversation')}': (_) => (
          200,
          {'conversationId': conversationId, 'connectionId': connectionId, 'status': 'ACTIVE'},
        ),
        'GET ${b2bCompany('/conversations/$conversationId/messages')}': (_) => (
          200,
          page([
            messageJson(theirs, partner, 'Báo giá đính kèm'),
            messageJson(mine, company, 'Chào anh'),
          ]),
        ),
        'POST ${b2bCompany('/conversations/$conversationId/messages/$theirs/read')}': (_) =>
            (200, {'deliveredAt': hours(0), 'readAt': hours(0)}),
        'POST ${b2bCompany('/conversations/$conversationId/messages')}': (_) =>
            (201, messageJson(id, company, 'Cảm ơn')),
      },
    );
    await tester.tap(find.text('Trao đổi riêng'));
    await tester.pumpAndSettle();
    expect(find.text('Báo giá đính kèm'), findsOneWidget);
    expect(find.text('Chào anh'), findsOneWidget);
    expect(
      adapter.callsTo('POST ${b2bCompany('/conversations/$conversationId/messages/$theirs/read')}'),
      hasLength(1),
    );
    expect(
      adapter.callsTo('POST ${b2bCompany('/conversations/$conversationId/messages/$mine/read')}'),
      isEmpty,
    );

    await tester.enterText(find.widgetWithText(TextField, 'Tin nhắn'), 'Cảm ơn');
    await tester.tap(find.byTooltip('Gửi'));
    await tester.pumpAndSettle();
    expect(
      adapter.callsTo('POST ${b2bCompany('/conversations/$conversationId/messages')}').single.body,
      {'messageType': 'TEXT', 'content': 'Cảm ơn'},
    );
    // Every private-message call stays under the participant Company path.
    expect(
      adapter.requests
          .where((r) => r.path.contains('/conversation') || r.path.contains('/messages'))
          .every((r) => r.path.startsWith(b2bCompany(''))),
      isTrue,
    );
  });

  testWidgets('meeting proposal is blocked until a partner representative is known', (
    tester,
  ) async {
    await pumpNetworking(tester, const ConnectionDetailPage(connectionId: connectionId), {
      ...connectionRoutes(connectionJson(status: 'CONNECTED', requestedBy: company)),
      'GET ${b2bCompany('/connections/$connectionId/conversation')}': (_) =>
          (404, {'code': 'CONVERSATION_NOT_FOUND'}),
    });
    await tester.tap(find.text('Lịch hẹn'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Chưa xác định được người đại diện của đối tác'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.ancestor(of: find.text('Gửi đề xuất lịch hẹn'), matching: find.byType(FilledButton)),
    );
    expect(button.onPressed, isNull);
  });

  test('meeting proposal invites only disclosed partner representatives', () async {
    final adapter = FakeHttpAdapter({
      'GET ${b2bCompany('/connections/$connectionId/conversation')}': (_) =>
          (404, {'code': 'CONVERSATION_NOT_FOUND'}),
      'POST ${b2bCompany('/connections/$connectionId/meetings')}': (_) => (201, {'meetingId': id}),
    });
    final api = ApiClient(
      baseUrl: 'https://gateway.invalid',
      dio: Dio()..httpClientAdapter = adapter,
    )..tokens = TestTokens();
    final detail = ConnectionDetail(
      Connection.fromJson(connectionJson(status: 'CONNECTED', requestedBy: company)),
      [
        ConnectionHistoryEntry.fromJson({
          'connectionHistoryId': id,
          'fromStatus': 'PENDING',
          'toStatus': 'CONNECTED',
          'changedByAccountId': partnerAccount,
          'occurredAt': hours(-2),
        }),
      ],
    );
    final cubit = MeetingProposalCubit(NetworkingRepository(api), company, detail);
    await cubit.load();
    expect(cubit.state.candidates, [partnerAccount]);
    final start = DateTime.now().add(const Duration(days: 2));
    await cubit.submit(
      title: 'Gặp trao đổi',
      meetingType: 'ONLINE',
      startsAt: start,
      endsAt: start.add(const Duration(hours: 1)),
      invited: cubit.state.candidates,
      meetingUrl: 'https://meet.example.com/abc',
    );
    expect(cubit.state.createdMeetingId, id);
    final body =
        adapter.callsTo('POST ${b2bCompany('/connections/$connectionId/meetings')}').single.body
            as Map;
    expect(body['invitedParticipants'], [
      {'companyId': partner, 'accountId': partnerAccount},
    ]);
    expect(body['locationText'], isNull);
    await cubit.close();
  });

  testWidgets('a meeting response is offered only to the invited account itself', (tester) async {
    Map<String, Object?> detail(String responseStatus) => {
      'meeting': {
        'meetingId': id,
        'connectionId': connectionId,
        'title': 'Gặp trao đổi',
        'description': null,
        'meetingType': 'OFFLINE',
        'locationText': 'Văn phòng A',
        'meetingUrl': null,
        'startsAt': hours(24),
        'endsAt': hours(25),
        'status': 'PROPOSED',
        'createdByAccountId': partnerAccount,
        'createdAt': hours(-1),
        'version': 2,
      },
      'participants': [
        {
          'meetingParticipantId': id,
          'meetingId': id,
          'companyId': partner,
          'accountId': partnerAccount,
          'responseStatus': 'ACCEPTED',
          'respondedAt': hours(-1),
        },
        {
          'meetingParticipantId': partner,
          'meetingId': id,
          'companyId': company,
          'accountId': me,
          'responseStatus': responseStatus,
          'respondedAt': null,
        },
      ],
    };
    var accepted = false;
    final adapter = await pumpNetworking(tester, const MeetingDetailPage(meetingId: id), {
      'GET ${b2bCompany('/meetings/$id')}': (_) => (200, detail(accepted ? 'ACCEPTED' : 'PENDING')),
      'POST ${b2bCompany('/meetings/$id/accept')}': (_) {
        accepted = true;
        return (200, (detail('ACCEPTED')['meeting'] as Map<String, Object?>));
      },
    });
    expect(find.text('Đánh dấu đã diễn ra'), findsNothing);
    await tester.tap(find.text('Đồng ý tham gia'));
    await tester.pumpAndSettle();
    expect(adapter.callsTo('POST ${b2bCompany('/meetings/$id/accept')}'), hasLength(1));
    expect(find.text('Đồng ý tham gia'), findsNothing);
  });

  test('disputing an outcome requires a comment before any request', () async {
    final adapter = FakeHttpAdapter({});
    final api = ApiClient(
      baseUrl: 'https://gateway.invalid',
      dio: Dio()..httpClientAdapter = adapter,
    )..tokens = TestTokens();
    final cubit = OutcomesCubit(NetworkingRepository(api), company, connectionId);
    expect(await cubit.respond(id, 'DISPUTED', '  '), isFalse);
    expect(cubit.state.actionFailure?.code, 'OUTCOME_DISPUTE_COMMENT_REQUIRED');
    expect(adapter.requests, isEmpty);
    await cubit.close();
  });

  testWidgets('a business card QR is shown once at issuance and the token never appears as text', (
    tester,
  ) async {
    const token = 'card-token-secret-value';
    final card = {
      'businessCardId': id,
      'companyId': company,
      'displayName': 'Nguyễn Văn An',
      'positionTitle': 'Giám đốc',
      'status': 'ACTIVE',
      'issuedAt': hours(0),
      'expiresAt': null,
    };
    var listed = <Map<String, Object?>>[];
    final adapter = await pumpNetworking(tester, const BusinessCardsPage(), {
      'GET ${b2bCompany('/business-cards')}': (_) => (200, page(listed)),
      'POST ${b2bCompany('/business-cards')}': (_) {
        listed = [card];
        return (201, {'card': card, 'qrToken': token});
      },
    });
    await tester.enterText(find.widgetWithText(TextField, 'Tên hiển thị *'), 'Nguyễn Văn An');
    await tester.tap(find.text('Phát hành danh thiếp').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('business-card-qr')), findsOneWidget);
    expect(find.textContaining(token), findsNothing);
    expect(find.textContaining('Mã QR chỉ hiển thị một lần'), findsOneWidget);
    await tester.tap(find.text('Đã chia sẻ, đóng'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('business-card-qr')), findsNothing);
    expect(find.textContaining('Đang hiệu lực'), findsOneWidget);
    expect(adapter.requests.any((r) => r.path.contains(token)), isFalse);
    expect(
      IssuedCard.fromJson({'card': card, 'qrToken': token}).toString(),
      isNot(contains(token)),
    );
  });

  testWidgets('a received card code resolves in the request body and connects', (tester) async {
    const token = 'partner-card-token';
    final adapter = await pumpNetworking(tester, const BusinessCardsPage(), {
      'GET ${b2bCompany('/business-cards')}': (_) => (200, page([])),
      'POST /b2b-networking/api/b2b/business-cards/resolve': (_) => (
        200,
        {
          'businessCardId': id,
          'companyId': partner,
          'displayName': 'Trần Thị B',
          'positionTitle': 'Trưởng phòng',
          'companyDisplayName': 'Công ty Đối Tác',
        },
      ),
      'POST ${b2bCompany('/business-cards/connection-requests')}': (_) =>
          (200, connectionJson(requestedBy: company)),
    });
    await tester.enterText(find.widgetWithText(TextField, 'Mã danh thiếp'), token);
    await tester.tap(find.text('Xem danh thiếp'));
    await tester.pumpAndSettle();
    expect(find.text('Trần Thị B'), findsOneWidget);
    expect(adapter.callsTo('POST /b2b-networking/api/b2b/business-cards/resolve').single.body, {
      'qrToken': token,
      'tenantId': tenant,
    });
    await tester.tap(find.text('Gửi lời mời kết nối'));
    await tester.pumpAndSettle();
    expect(find.text('opened ${networkingConnectionPath(connectionId)}'), findsOneWidget);
    expect(adapter.requests.any((r) => r.path.contains(token)), isFalse);
  });

  testWidgets('a membership rejection from B2B is explained, not swallowed', (tester) async {
    await pumpNetworking(tester, const NeedListPage(), {
      'GET ${b2bTenant('/needs')}': (_) => (403, {'code': 'ELIGIBLE_TENANT_MEMBERSHIP_REQUIRED'}),
    });
    expect(
      find.textContaining('Doanh nghiệp cần là hội viên đang hoạt động của hiệp hội này'),
      findsOneWidget,
    );
  });

  Map<String, Object?> needJson() => {
    'businessNeedId': id,
    'companyId': company,
    'title': 'Cần đối tác phần mềm ERP',
    'description': 'Triển khai phần mềm kế toán',
    'needType': 'BUY',
    'visibility': 'ASSOCIATION_SCOPED',
    'associationScopeTenantIds': [tenant],
    'status': 'ACTIVE',
    'validUntil': null,
  };

  Map<String, Object?> suggestion(
    String companyId,
    String name,
    double score, {
    bool isNew = false,
  }) => {
    'companyId': companyId,
    'displayName': name,
    'description': 'Triển khai ERP',
    'industries': [
      {'industryId': id, 'industryName': 'Phần mềm', 'isPrimary': true},
    ],
    'capabilities': [],
    'rank': 1,
    'lexicalScore': score,
    'firstRecommendedAt': hours(-1),
    'isNew': isNew,
  };

  Map<String, Object?> stored({
    String status = 'READY',
    bool refreshing = false,
    String? lastErrorCode,
    List<Map<String, Object?>>? items,
  }) => {
    'tenantId': tenant,
    'subjectType': 'NEED',
    'subjectId': id,
    'rankingMethod': 'DETERMINISTIC_LEXICAL',
    'explanationStatus': 'DEFERRED',
    'status': status,
    'generatedAt': status == 'READY' ? hours(-1) : null,
    'refreshing': refreshing,
    'lastErrorCode': lastErrorCode,
    'items':
        items ??
        [
          suggestion(partner, 'Công ty Đối Tác', 0.4, isNew: true),
          {...suggestion(conversationId, 'Công ty Vận Tải', 0.2), 'rank': 2},
        ],
  };

  String recommendations([String suffix = '']) => b2bCompany('/needs/$id/recommendations$suffix');

  testWidgets('the hub shows a badge for unseen suggestions', (tester) async {
    await pumpNetworking(tester, const NetworkingHomePage(), {
      'GET ${b2bCompany('/recommendations/new-count')}': (_) =>
          (200, {'tenantId': tenant, 'newCount': 2, 'needCount': 1}),
    });
    expect(find.text('Gợi ý đối tác (AI)'), findsOneWidget);
    expect(find.text('2 mới'), findsOneWidget);
  });

  testWidgets('the overview lists each active need with its top suggestions', (tester) async {
    await pumpNetworking(tester, const RecommendationsOverviewPage(), {
      'GET ${b2bCompany('/recommendations')}': (_) => (
        200,
        page([
          {
            'businessNeedId': id,
            'title': 'Cần đối tác phần mềm ERP',
            'needType': 'BUY',
            'newCount': 1,
            'recommendations': stored(),
          },
        ]),
      ),
    });
    expect(find.text('Cần đối tác phần mềm ERP'), findsOneWidget);
    expect(find.text('1 đối tác mới'), findsOneWidget);
    expect(find.text('1. Công ty Đối Tác'), findsOneWidget);
    expect(find.text('Phù hợp 100%'), findsOneWidget);
    expect(find.text('Phù hợp 50%'), findsOneWidget);
    await tester.tap(find.text('Xem tất cả gợi ý'));
    await tester.pumpAndSettle();
    expect(find.text('opened ${networkingNeedPath(id)}'), findsOneWidget);
  });

  testWidgets('an own need shows stored suggestions, marks new ones seen and refreshes on demand', (
    tester,
  ) async {
    var view = stored();
    final adapter = await pumpNetworking(tester, const NeedDetailPage(needId: id), {
      'GET ${b2bTenant('/needs/$id')}': (_) => (200, needJson()),
      'GET ${recommendations()}': (_) => (200, view),
      'POST ${recommendations('/seen')}': (_) => (204, null),
      'POST ${recommendations()}': (_) => (200, view),
    });
    expect(find.text('Gợi ý đối tác bằng AI'), findsOneWidget);
    expect(find.text('1. Công ty Đối Tác'), findsOneWidget);
    expect(find.textContaining('Mới ·'), findsOneWidget);
    expect(adapter.callsTo('POST ${recommendations('/seen')}'), hasLength(1));
    expect(adapter.callsTo('POST ${recommendations('/seen')}').single.body, {
      'tenantId': tenant,
      'companyIds': [partner],
    });
    expect(adapter.callsTo('POST ${recommendations()}'), isEmpty);

    view = stored(items: [suggestion(partner, 'Công ty Đối Tác', 0.4)]);
    await tester.tap(find.text('Làm mới gợi ý'));
    await tester.pumpAndSettle();
    expect(adapter.callsTo('POST ${recommendations()}').single.body, {'tenantId': tenant});
    expect(find.text('2. Công ty Vận Tải'), findsNothing);
    await tester.tap(find.text('1. Công ty Đối Tác'));
    await tester.pumpAndSettle();
    expect(find.text('opened ${networkingCompanyPath(partner)}'), findsOneWidget);
  });

  testWidgets('a suggested partner can be hidden and the hide undone', (tester) async {
    final dismissal = recommendations('/$conversationId/dismissal');
    var hidden = false;
    final adapter = await pumpNetworking(tester, const NeedDetailPage(needId: id), {
      'GET ${b2bTenant('/needs/$id')}': (_) => (200, needJson()),
      'GET ${recommendations()}': (_) =>
          (200, hidden ? stored(items: [suggestion(partner, 'Công ty Đối Tác', 0.4)]) : stored()),
      'POST ${recommendations('/seen')}': (_) => (204, null),
      'PUT $dismissal': (_) {
        hidden = true;
        return (204, null);
      },
      'DELETE $dismissal': (_) {
        hidden = false;
        return (204, null);
      },
    });
    await tester.tap(find.byTooltip('Ẩn Công ty Vận Tải'));
    await tester.pumpAndSettle();
    expect(find.text('2. Công ty Vận Tải'), findsNothing);
    expect(find.text('Đã ẩn Công ty Vận Tải khỏi gợi ý.'), findsOneWidget);
    expect(adapter.callsTo('PUT $dismissal'), hasLength(1));
    await tester.tap(find.text('Hoàn tác'));
    await tester.pumpAndSettle();
    expect(adapter.callsTo('DELETE $dismissal'), hasLength(1));
    expect(find.text('2. Công ty Vận Tải'), findsOneWidget);
  });

  testWidgets('hiding a partner polls and displays its replacement without manual refresh', (
    tester,
  ) async {
    var hidden = false;
    var ready = false;
    final adapter = await pumpNetworking(tester, const NeedDetailPage(needId: id), {
      'GET ${b2bTenant('/needs/$id')}': (_) => (200, needJson()),
      'GET ${recommendations()}': (_) => (
        200,
        !hidden
            ? stored()
            : stored(
                refreshing: !ready,
                items: [
                  suggestion(partner, 'Công ty Đối Tác', 0.4),
                  if (ready) {...suggestion(id, 'Đối tác thay thế', 0.3, isNew: true), 'rank': 2},
                ],
              ),
      ),
      'POST ${recommendations('/seen')}': (_) => (204, null),
      'PUT ${recommendations('/$conversationId/dismissal')}': (_) {
        hidden = true;
        return (204, null);
      },
    });
    await tester.tap(find.byTooltip('Ẩn Công ty Vận Tải'));
    await tester.pumpAndSettle();
    expect(adapter.callsTo('GET ${recommendations()}'), hasLength(2));
    expect(find.text('2. Công ty Vận Tải'), findsNothing);
    ready = true;
    await tester.pump(const Duration(seconds: 15));
    await tester.pumpAndSettle();
    expect(find.text('2. Đối tác thay thế'), findsOneWidget);
    expect(adapter.callsTo('POST ${recommendations('/seen')}').last.body, {
      'tenantId': tenant,
      'companyIds': [id],
    });
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a failed refresh keeps the previous list and says why', (tester) async {
    await pumpNetworking(tester, const NeedDetailPage(needId: id), {
      'GET ${b2bTenant('/needs/$id')}': (_) => (200, needJson()),
      'GET ${recommendations()}': (_) =>
          (200, stored(refreshing: true, lastErrorCode: 'AI_MATCHING_UNAVAILABLE')),
      'POST ${recommendations('/seen')}': (_) => (204, null),
    });
    expect(
      find.text(
        'Không kết nối được dịch vụ AI. Vui lòng thử lại sau. Đang hiển thị gợi ý gần nhất.',
      ),
      findsOneWidget,
    );
    expect(find.text('1. Công ty Đối Tác'), findsOneWidget);
    // Leave no polling timer behind.
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('new SELL post retains user input when saving fails', (tester) async {
    final adapter = await pumpNetworking(tester, const PostEditorPage(), {
      'POST ${b2bCompany('/needs')}': (_) => (422, {'code': 'INVALID_NEED_VALIDITY_WINDOW'}),
    });
    await tester.enterText(find.widgetWithText(TextFormField, 'Tiêu đề'), 'Cung cấp ERP');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nội dung'),
      'Giải pháp ERP cho nhà máy',
    );
    await tester.tap(find.text('Muốn mua'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Muốn bán').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lưu bản nháp'));
    await tester.tap(find.text('Lưu bản nháp'));
    await tester.pumpAndSettle();
    expect(
      adapter.callsTo('POST ${b2bCompany('/needs')}').single.body,
      containsPair('needType', 'SELL'),
    );
    expect(find.text('Cung cấp ERP'), findsOneWidget);
    expect(find.text('Muốn bán'), findsOneWidget);
  });

  testWidgets('editing sends the loaded version and preserves text on conflict', (tester) async {
    final adapter = await pumpNetworking(tester, const PostEditorPage(postId: id), {
      'GET ${b2bCompany('/needs/$id')}': (_) =>
          (200, {...needJson(), 'status': 'DRAFT', 'version': 7}),
      'PUT ${b2bCompany('/needs/$id')}': (_) => (409, {'code': 'NEED_VERSION_CONFLICT'}),
    });
    await tester.enterText(find.widgetWithText(TextFormField, 'Tiêu đề'), 'Nội dung đang sửa');
    await tester.ensureVisible(find.text('Lưu thay đổi'));
    await tester.tap(find.text('Lưu thay đổi'));
    await tester.pumpAndSettle();
    expect(
      adapter.callsTo('PUT ${b2bCompany('/needs/$id')}').single.body,
      containsPair('expectedVersion', 7),
    );
    expect(find.text('Nội dung đang sửa'), findsOneWidget);
    expect(find.text('Tải phiên bản mới nhất'), findsOneWidget);
  });

  test('saved post repository uses only the business-post endpoint', () async {
    final adapter = FakeHttpAdapter({
      'POST ${b2bCompany('/saved-posts')}': (request) => (
        201,
        {
          'savedPostId': connectionId,
          'businessNeedId': id,
          'title': 'Cung cấp ERP',
          'savedAt': hours(0),
        },
      ),
    });
    final api = ApiClient(
      baseUrl: 'https://gateway.invalid',
      dio: Dio()..httpClientAdapter = adapter,
    )..tokens = TestTokens();
    await NetworkingRepository(api).save(company, id);
    expect(adapter.callsTo('POST ${b2bCompany('/saved-posts')}').single.body, {
      'businessNeedId': id,
    });
  });

  testWidgets('suggested business sees the matched post without an automatic connection', (
    tester,
  ) async {
    final adapter = await pumpNetworking(tester, const RecommendedPostsPage(), {
      'GET ${b2bCompany('/recommended-posts')}': (_) => (
        200,
        page([
          {
            'businessNeedId': id,
            'companyName': 'Công ty Đối Tác',
            'title': 'Cung cấp ERP',
            'description': 'Quản lý nhà máy',
            'needType': 'SELL',
          },
        ]),
      ),
    });
    expect(find.text('Cung cấp ERP'), findsOneWidget);
    expect(find.textContaining('Công ty Đối Tác · Muốn bán'), findsOneWidget);
    expect(adapter.callsTo('POST ${b2bCompany('/connections')}'), isEmpty);
    await tester.tap(find.text('Cung cấp ERP'));
    await tester.pumpAndSettle();
    expect(find.text('opened /networking/needs/$id'), findsOneWidget);
  });
}
