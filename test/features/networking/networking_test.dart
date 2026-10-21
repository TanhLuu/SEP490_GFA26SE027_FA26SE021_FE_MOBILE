import 'dart:convert';
import 'package:bizconnect_mobile/features/networking/domain/trade_details.dart';
import 'package:file_picker/file_picker.dart';
import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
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
  'GET /b2b-networking/api/b2b/post-display-policy': (_) =>
      (200, {'defaultLifetimeDays': 30, 'version': 0}),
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
        {'industryId': id, 'industryName': 'Cơ khí'},
      ],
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
  'tenantIds': [tenant],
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
  Map<String, FakeHandler> routes, {
  Size size = const Size(1200, 3200),
}) async {
  if (Platform.environment['BIZCONNECT_SCREENSHOT_DIR'] != null) {
    await tester.runAsync(() async {
      await (FontLoader(
        'Be Vietnam Pro',
      )..addFont(rootBundle.load('assets/fonts/bevietnampro/BeVietnamPro-Regular.ttf'))).load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    });
  }
  tester.view.physicalSize = size;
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
        child: RepaintBoundary(
          key: const ValueKey('networking-preview'),
          child: MaterialApp.router(
            theme: AppTheme.light(),
            debugShowCheckedModeBanner: false,
            routerConfig: router,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return adapter;
}

Map<String, FakeHandler> connectionRoutes(Map<String, Object?> connection) => {
  'GET ${b2bCompany('/connections/$connectionId')}': (_) =>
      (200, {'connection': connection, 'contexts': page([])}),
  'GET ${b2bCompany('/connections/$connectionId/conversation')}': (_) =>
      (404, {'code': 'CONVERSATION_NOT_FOUND'}),
};

Future<void> captureNetworking(WidgetTester tester, String name) async {
  final directory = Platform.environment['BIZCONNECT_SCREENSHOT_DIR'];
  if (directory == null) return;
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('networking-preview')),
    );
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await Directory(directory).create(recursive: true);
    await File('$directory/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

final class PickedChatFile extends PlatformFile {
  PickedChatFile(this.name, this.bytes, {this.reportedLength});
  @override
  final String name;
  final Uint8List bytes;
  final int? reportedLength;
  @override
  Uri get uri => Uri.parse('memory:$name');
  @override
  Never get xFile => throw UnimplementedError();
  @override
  int? lengthSync() => reportedLength ?? bytes.length;
  @override
  Future<int?> length() async => lengthSync();
  @override
  Future<Uint8List> readAsBytes() async => bytes;
  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(bytes);
}

class ChatTestPicker extends FilePickerPlatform {
  ChatTestPicker(this.files);
  final List<PlatformFile> files;
  List<String>? allowed;
  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    allowed = allowedExtensions;
    return files.isEmpty ? null : files.removeAt(0);
  }
}

void main() {
  test('trade input rejects missing units and never sends display-name authority', () {
    expect(const TradeDetails(quantity: 10).validate(), isNotNull);
    expect(const TradeDetails(price: -1).validate(), isNotNull);
    expect(const TradeDetails(price: 1.001).validate(), isNotNull);
    final trade = TradeDetails(
      quantity: 10,
      unitId: id,
      requiredFrom: DateTime.parse('2026-10-20T10:00:00+07:00'),
    );
    expect(trade.validate(), isNull);
    expect(trade.toInput().containsKey('industryName'), false);
    expect(trade.toInput()['requiredFrom'], '2026-10-20T03:00:00.000Z');
  });
  testWidgets('trade details select server units, validate and retain the failed draft', (
    tester,
  ) async {
    const units = '/b2b-networking/api/measurement-units';
    final adapter = await pumpNetworking(tester, const PostEditorPage(), {
      'GET $units': (_) => (
        200,
        page([
          {'measurementUnitId': id, 'name': 'Thùng', 'code': 'THUNG'},
        ]),
      ),
      'POST ${b2bCompany('/needs')}': (_) => (409, {'code': 'MEASUREMENT_UNIT_INACTIVE'}),
    }, size: const Size(390, 844));
    await tester.enterText(find.widgetWithText(TextFormField, 'Tiêu đề'), 'Cần mua nước đóng lon');
    await tester.enterText(find.widgetWithText(TextFormField, 'Mô tả'), 'Giao tại Hà Nội');
    await tester.pumpAndSettle();
    await captureNetworking(tester, 'simplified-post-form');
    await tester.ensureVisible(find.text('Thêm thông tin giao dịch (tùy chọn)'));
    await tester.tap(find.text('Thêm thông tin giao dịch (tùy chọn)'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(TextFormField, 'Số lượng cần mua'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Số lượng cần mua'), '10');
    await tester.ensureVisible(find.text('Đơn vị tính'));
    await tester.tap(find.text('Đơn vị tính'));
    await tester.pumpAndSettle();
    expect(find.text('Thùng'), findsOneWidget);
    await captureNetworking(tester, 'trade-unit-picker');
    await tester.tap(find.text('Thùng'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Lưu bản nháp'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Lưu bản nháp'));
    await tester.tap(find.text('Lưu bản nháp'));
    await tester.pumpAndSettle();
    final body = adapter.callsTo('POST ${b2bCompany('/needs')}').single.body as Map;
    expect(body['trade'], containsPair('unitId', id));
    expect(body['trade'], containsPair('quantity', 10));
    await tester.scrollUntilVisible(
      find.textContaining('Đơn vị tính đã ngừng sử dụng'),
      -100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Đơn vị tính đã ngừng sử dụng'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.widgetWithText(TextFormField, 'Tiêu đề'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Cần mua nước đóng lon'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile inbox opens conversations directly and fits a narrow screen', (tester) async {
    if (Platform.environment['BIZCONNECT_SCREENSHOT_DIR'] != null) {
      await tester.runAsync(() async {
        final loader = FontLoader('Be Vietnam Pro')
          ..addFont(rootBundle.load('assets/fonts/bevietnampro/BeVietnamPro-Regular.ttf'));
        await loader.load();
        final icons = FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
        await icons.load();
      });
    }
    final adapter = await pumpNetworking(tester, const ConnectionListPage(), {
      'GET ${b2bCompany('/connections')}': (r) => (
        200,
        page(
          r.query['messaging'] == true
              ? [
                  {
                    ...connectionJson(status: 'CONNECTED'),
                    'companyBName': 'Công ty Đối Tác',
                    'partnerIndustries': [
                      {'industryId': id, 'industryName': 'Cơ khí'},
                    ],
                    'tenantIds': [tenant],
                  },
                ]
              : [],
        ),
      ),
    }, size: const Size(390, 844));
    expect(find.text('Công ty Đối Tác'), findsOneWidget);
    expect(find.text('Rút lời mời'), findsNothing);
    expect(find.text('Danh bạ'), findsOneWidget);
    expect(adapter.callsTo('GET ${b2bCompany('/connections')}').first.query['messaging'], true);
    expect(tester.takeException(), isNull);
    await captureNetworking(tester, 'mobile-contacts-390');
    await tester.tap(find.text('Công ty Đối Tác'));
    await tester.pumpAndSettle();
    expect(find.text('opened ${networkingConnectionPath(connectionId)}'), findsOneWidget);
  });

  testWidgets(
    'accepting an invitation moves the partner to contacts and clears the pending badge',
    (tester) async {
      var accepted = false;
      final adapter = await pumpNetworking(tester, const ConnectionListPage(), {
        'GET ${b2bCompany('/connections')}': (r) => (
          200,
          page(
            r.query['status'] == 'CONNECTED'
                ? accepted
                      ? [
                          {
                            ...connectionJson(status: 'CONNECTED'),
                            'companyBName': 'Công ty Đối Tác',
                          },
                        ]
                      : []
                : r.query['direction'] == 'INCOMING' && !accepted
                ? [
                    {
                      ...connectionJson(),
                      'companyBName': 'Công ty Đối Tác',
                      'requestMessage': 'Mong được hợp tác cùng doanh nghiệp.',
                    },
                  ]
                : [],
          ),
        ),
        'POST ${b2bCompany('/connections/$connectionId/accept')}': (_) {
          accepted = true;
          return (200, connectionJson(status: 'CONNECTED', version: 5));
        },
      }, size: const Size(390, 844));
      await tester.tap(find.text('Lời mời · 1'));
      await tester.pumpAndSettle();
      expect(find.text('Mong được hợp tác cùng doanh nghiệp.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await captureNetworking(tester, 'mobile-invitations-390');
      await tester.ensureVisible(find.text('Chấp nhận'));
      await tester.tap(find.text('Chấp nhận'));
      await tester.pumpAndSettle();
      expect(
        adapter.callsTo('POST ${b2bCompany('/connections/$connectionId/accept')}').single.body,
        {'expectedVersion': 4},
      );
      expect(find.text('Lời mời · 1'), findsNothing);
      expect(find.text('Nhắn tin ngay'), findsOneWidget);
      await tester.tap(find.text('Danh bạ'));
      await tester.pumpAndSettle();
      expect(find.text('Nhắn tin'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('saved contacts remain readable after leaving all associations', (tester) async {
    final adapter = await pumpNetworking(tester, const ConnectionListPage(), {
      'GET /company-membership/api/companies/$company/memberships': (_) =>
          (200, {'items': [], 'page': 1, 'pageSize': 100, 'total': 0}),
      'GET ${b2bCompany('/connections')}': (r) => (
        200,
        page(
          r.query['status'] == 'CONNECTED'
              ? [
                  {...connectionJson(status: 'CONNECTED'), 'companyBName': 'Đối tác trước đây'},
                ]
              : [],
        ),
      ),
    });
    await tester.tap(find.text('Danh bạ'));
    await tester.pumpAndSettle();
    expect(find.text('Đối tác trước đây'), findsOneWidget);
    expect(find.text('Xem thông tin'), findsOneWidget);
    expect(find.text('Nhắn tin'), findsNothing);
    expect(adapter.requests.where((r) => r.path.contains('/b2b/tenants/')), isEmpty);
  });

  testWidgets('an unavailable company profile gives a neutral message and no new invitation', (
    tester,
  ) async {
    final adapter = await pumpNetworking(tester, const CompanyProfilePage(companyId: partner), {
      'GET ${b2bTenant('/companies/$partner')}': (_) => (
        200,
        {
          'companyId': partner,
          'displayName': 'Đối tác',
          'industries': [],
          'connection': {
            'connectionId': connectionId,
            'status': 'UNAVAILABLE',
            'isIncoming': false,
          },
        },
      ),
    }, size: const Size(390, 844));
    expect(find.text('Hiện không thể tiếp tục trao đổi với doanh nghiệp này.'), findsOneWidget);
    expect(find.text('Gửi lời mời kết nối'), findsNothing);
    expect(find.text('Bỏ chặn'), findsNothing);
    expect(find.text('Bạn đã chặn'), findsNothing);
    expect(adapter.callsTo('POST ${b2bCompany('/connections')}'), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('contact keyword search is sent to the server and resets pagination', (tester) async {
    final adapter = await pumpNetworking(tester, const ConnectionListPage(), {
      'GET ${b2bCompany('/connections')}': (_) => (200, page([])),
    });
    await tester.enterText(find.widgetWithText(TextField, 'Tìm đối tác'), ' Bao bì ');
    await tester.tap(find.byTooltip('Tìm đối tác'));
    await tester.pumpAndSettle();
    final query = adapter.callsTo('GET ${b2bCompany('/connections')}').last.query;
    expect(query['keyword'], 'Bao bì');
    expect(query['page'], 1);
    expect(query['status'], 'CONNECTED');
  });

  testWidgets('inbox uses its own server filter without a connection history page', (tester) async {
    final adapter = await pumpNetworking(tester, const ConnectionListPage(), {
      'GET ${b2bCompany('/connections')}': (_) => (200, page([])),
    });
    final query = adapter.callsTo('GET ${b2bCompany('/connections')}').first.query;
    expect(query['messaging'], true);
    expect(find.text('Lịch sử kết nối'), findsNothing);
    expect(query.containsKey('status'), isFalse);
    expect(find.text('Tìm doanh nghiệp'), findsNothing);
  });

  testWidgets('discovery shows existing connection actions without sending another invitation', (
    tester,
  ) async {
    final adapter = await pumpNetworking(tester, const CompanyDirectoryPage(), {
      'GET ${b2bTenant('/companies')}': (_) => (
        200,
        page([
          {
            'companyId': partner,
            'displayName': 'Đối tác đã kết nối',
            'industries': [],
            'connection': {
              'connectionId': connectionId,
              'status': 'CONNECTED',
              'isIncoming': false,
            },
          },
        ]),
      ),
    }, size: const Size(390, 844));
    expect(find.text('Nhắn tin'), findsOneWidget);
    expect(find.text('Kết nối'), findsNothing);
    expect(find.text('Tìm trong: Hiệp hội Doanh nghiệp A (HHA)'), findsOneWidget);
    expect(adapter.callsTo('POST ${b2bCompany('/connections')}'), isEmpty);
    expect(tester.takeException(), isNull);
    await captureNetworking(tester, 'mobile-discovery-390');
  });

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
    await tester.ensureVisible(find.text('Gửi lời mời kết nối'));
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
    expect(find.text('Kết quả'), findsNothing);
    expect(find.byType(Tab), findsNothing);
    expect(find.byTooltip('Thông tin kết nối'), findsOneWidget);
    expect(find.text('Kết thúc kết nối'), findsNothing);
    await tester.tap(find.text('Chấp nhận kết nối'));
    await tester.pumpAndSettle();
    expect(adapter.callsTo('POST ${b2bCompany('/connections/$connectionId/accept')}').single.body, {
      'expectedVersion': 4,
    });
  });

  testWidgets('the requester sees no accept/decline for its own pending request', (tester) async {
    await pumpNetworking(
      tester,
      const ConnectionDetailPage(connectionId: connectionId),
      connectionRoutes(connectionJson(requestedBy: company)),
    );
    await tester.tap(find.byTooltip('Thông tin kết nối'));
    await tester.pumpAndSettle();
    expect(find.text('Chặn'), findsOneWidget);
    expect(find.text('Chấp nhận kết nối'), findsNothing);
  });

  testWidgets('outgoing invitation can be withdrawn with its current version', (tester) async {
    final adapter =
        await pumpNetworking(tester, const ConnectionDetailPage(connectionId: connectionId), {
          ...connectionRoutes(connectionJson(requestedBy: company)),
          'POST ${b2bCompany('/connections/$connectionId/withdraw')}': (_) =>
              (200, connectionJson(status: 'CANCELLED', version: 5)),
        });
    await tester.tap(find.text('Rút lời mời'));
    await tester.pumpAndSettle();
    expect(
      adapter.callsTo('POST ${b2bCompany('/connections/$connectionId/withdraw')}').single.body,
      containsPair('expectedVersion', 4),
    );
    expect(find.text('Chấp nhận kết nối'), findsNothing);
  });

  for (final blocker in [company, partner]) {
    testWidgets('only blocking company $blocker sees unblock', (tester) async {
      await pumpNetworking(
        tester,
        const ConnectionDetailPage(connectionId: connectionId),
        connectionRoutes({
          ...connectionJson(status: blocker == company ? 'BLOCKED' : 'UNAVAILABLE'),
          if (blocker == company) 'blockedByCompanyId': blocker,
          'companyAName': 'Doanh nghiệp của bạn',
          'companyBName': 'Đối tác ngoài hiệp hội đang chọn',
        }),
      );
      expect(find.text('Đối tác ngoài hiệp hội đang chọn'), findsOneWidget);
      expect(find.text('Bỏ chặn'), blocker == company ? findsOneWidget : findsNothing);
      expect(find.text('Bạn đã chặn'), blocker == company ? findsOneWidget : findsNothing);
      if (blocker != company) {
        expect(find.text('Hiện không thể gửi tin nhắn cho doanh nghiệp này.'), findsOneWidget);
      }
      expect(find.text('Gửi lại lời mời'), findsNothing);
    });
  }

  for (final mine in [true, false]) {
    testWidgets('blocked chat remains readable and unblock ends connection ($mine)', (
      tester,
    ) async {
      var restored = false;
      var invited = false;
      Map<String, Object?> current() => {
        ...connectionJson(
          status: invited
              ? 'PENDING'
              : restored
              ? 'CLOSED'
              : mine
              ? 'BLOCKED'
              : 'UNAVAILABLE',
          version: invited
              ? 7
              : restored
              ? 6
              : 5,
          requestedBy: company,
        ),
        if (!restored && mine) 'blockedByCompanyId': company,
      };
      final adapter = await pumpNetworking(
        tester,
        const ConnectionDetailPage(connectionId: connectionId),
        {
          ...connectionRoutes(current()),
          'GET ${b2bCompany('/connections/$connectionId')}': (_) =>
              (200, {'connection': current(), 'contexts': page([])}),
          'GET ${b2bCompany('/connections/$connectionId/conversation')}': (_) => (
            200,
            {'conversationId': conversationId, 'connectionId': connectionId, 'status': 'CLOSED'},
          ),
          'GET ${b2bCompany('/conversations/$conversationId/messages')}': (_) =>
              (200, page([messageJson(id, company, 'Nội dung cuộc trò chuyện cũ')])),
          'POST ${b2bCompany('/connections/$connectionId/unblock')}': (_) {
            restored = true;
            return (200, current());
          },
          'POST ${b2bCompany('/connections')}': (_) {
            invited = true;
            return (200, current());
          },
          'POST ${b2bCompany('/conversations/$conversationId/messages')}': (_) =>
              (201, messageJson(id, company, 'Nhắn tiếp')),
        },
        size: const Size(390, 844),
      );
      expect(find.text('Nội dung cuộc trò chuyện cũ'), findsOneWidget);
      expect(find.byTooltip('Gửi'), findsNothing);
      expect(find.text('Lịch sử trạng thái'), findsNothing);
      expect(tester.takeException(), isNull);
      await captureNetworking(
        tester,
        mine ? 'mobile-chat-blocker-390' : 'mobile-chat-unavailable-390',
      );
      if (mine) {
        await tester.tap(find.text('Bỏ chặn'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Gửi'), findsNothing);
        expect(find.text('Bỏ chặn'), findsNothing);
        expect(find.text('Nội dung cuộc trò chuyện cũ'), findsOneWidget);
        expect(find.text('Gửi lại lời mời'), findsOneWidget);
        await captureNetworking(tester, 'mobile-chat-reinvite-390');
        await tester.tap(find.text('Gửi lại lời mời'));
        await tester.pumpAndSettle();
        expect(find.text('Rút lời mời'), findsOneWidget);
        expect(
          find.text('Đã gửi lời mời. Bạn có thể nhắn tiếp sau khi đối tác chấp nhận.'),
          findsOneWidget,
        );
        expect(find.byTooltip('Gửi'), findsNothing);
        expect(
          adapter.callsTo('POST ${b2bCompany('/connections')}').single.body,
          containsPair('targetCompanyId', partner),
        );

        expect(
          adapter.callsTo('POST ${b2bCompany('/connections/$connectionId/unblock')}').single.body,
          {'expectedVersion': 5},
        );
        expect(
          adapter.callsTo('POST ${b2bCompany('/conversations/$conversationId/messages')}'),
          isEmpty,
        );
      } else {
        expect(find.text('Bỏ chặn'), findsNothing);
        expect(find.text('Hiện không thể gửi tin nhắn cho doanh nghiệp này.'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('accepts a new invitation directly inside chat before enabling send', (tester) async {
    var accepted = false;
    Map<String, Object?> current() => connectionJson(
      status: accepted ? 'CONNECTED' : 'PENDING',
      version: accepted ? 5 : 4,
      requestedBy: partner,
    );
    final adapter = await pumpNetworking(
      tester,
      const ConnectionDetailPage(connectionId: connectionId),
      {
        'GET ${b2bCompany('/connections/$connectionId')}': (_) =>
            (200, {'connection': current(), 'contexts': page([])}),
        'GET ${b2bCompany('/connections/$connectionId/conversation')}': (_) => (
          200,
          {
            'conversationId': conversationId,
            'connectionId': connectionId,
            'status': accepted ? 'ACTIVE' : 'CLOSED',
          },
        ),
        'GET ${b2bCompany('/conversations/$conversationId/messages')}': (_) => (200, page([])),
        'POST ${b2bCompany('/connections/$connectionId/accept')}': (_) {
          accepted = true;
          return (200, current());
        },
      },
      size: const Size(390, 844),
    );
    expect(find.byTooltip('Gửi'), findsNothing);
    await tester.tap(find.text('Chấp nhận kết nối'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Gửi'), findsOneWidget);
    expect(find.text('Chấp nhận kết nối'), findsNothing);
    expect(adapter.callsTo('POST ${b2bCompany('/connections/$connectionId/accept')}').single.body, {
      'expectedVersion': 4,
    });
    expect(tester.takeException(), isNull);
  });

  testWidgets('incoming tab filters on the backend before pagination', (tester) async {
    final adapter = await pumpNetworking(tester, const ConnectionListPage(), {
      'GET ${b2bCompany('/connections')}': (_) => (200, page([])),
    });
    await tester.tap(find.text('Lời mời'));
    await tester.pumpAndSettle();
    expect(
      adapter
          .callsTo('GET ${b2bCompany('/connections')}')
          .firstWhere((call) => call.query['direction'] == 'INCOMING')
          .query,
      containsPair('direction', 'INCOMING'),
    );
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
    expect(find.byType(Tab), findsNothing);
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
    await tester.pump();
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

  testWidgets(
    'chat composer sends from keyboard, ignores blank text, and fits above the keyboard',
    (tester) async {
      final adapter = await pumpNetworking(
        tester,
        const ConnectionDetailPage(connectionId: connectionId),
        {
          ...connectionRoutes(connectionJson(status: 'CONNECTED')),
          'GET ${b2bCompany('/connections/$connectionId/conversation')}': (_) => (
            200,
            {'conversationId': conversationId, 'connectionId': connectionId, 'status': 'ACTIVE'},
          ),
          'GET ${b2bCompany('/conversations/$conversationId/messages')}': (_) => (
            200,
            page([
              messageJson(
                'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1',
                company,
                'Xin chào, tôi muốn trao đổi về sản phẩm của công ty.',
              ),
              messageJson(
                'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa2',
                partner,
                'Chào anh, tôi có thể hỗ trợ. Anh cần số lượng bao nhiêu?',
              ),
            ]),
          ),
          'POST ${b2bCompany('/conversations/$conversationId/messages')}': (_) =>
              (201, messageJson(id, company, 'Cảm ơn')),
        },
        size: const Size(390, 844),
      );
      await captureNetworking(tester, 'mobile-chat-connected-390');
      final input = find.widgetWithText(TextField, 'Tin nhắn');
      await tester.tap(input);
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      expect(
        adapter.callsTo('POST ${b2bCompany('/conversations/$conversationId/messages')}'),
        isEmpty,
      );
      await tester.enterText(input, 'Cảm ơn');
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.getBottomLeft(find.byTooltip('Gửi')).dy, lessThanOrEqualTo(544));
      expect(tester.takeException(), isNull);
      await captureNetworking(tester, 'mobile-chat-keyboard-390');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(
        adapter
            .callsTo('POST ${b2bCompany('/conversations/$conversationId/messages')}')
            .single
            .body,
        {'messageType': 'TEXT', 'content': 'Cảm ơn'},
      );
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('chat keeps a failed draft and Shift+Enter or composition never sends', (
    tester,
  ) async {
    final adapter = await pumpNetworking(
      tester,
      const ConnectionDetailPage(connectionId: connectionId),
      {
        ...connectionRoutes(connectionJson(status: 'CONNECTED')),
        'GET ${b2bCompany('/connections/$connectionId/conversation')}': (_) => (
          200,
          {'conversationId': conversationId, 'connectionId': connectionId, 'status': 'ACTIVE'},
        ),
        'GET ${b2bCompany('/conversations/$conversationId/messages')}': (_) => (200, page([])),
        'POST ${b2bCompany('/conversations/$conversationId/messages')}': (_) =>
            (503, {'code': 'SERVICE_UNAVAILABLE'}),
      },
      size: const Size(390, 844),
    );
    final input = find.widgetWithText(TextField, 'Tin nhắn');
    await tester.enterText(input, 'Giữ bản nháp');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    expect(
      adapter.callsTo('POST ${b2bCompany('/conversations/$conversationId/messages')}'),
      isEmpty,
    );
    // Shift+Enter inserts a line break rather than invoking send.
    final controller = tester.widget<TextField>(input).controller!;
    expect(controller.text, contains('\n'));
    // IME composing ranges must not trigger an accidental message.
    controller.value = const TextEditingValue(
      text: 'Giữ bản nháp',
      selection: TextSelection.collapsed(offset: 12),
      composing: TextRange(start: 0, end: 3),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(
      adapter.callsTo('POST ${b2bCompany('/conversations/$conversationId/messages')}'),
      isEmpty,
    );
    controller.value = const TextEditingValue(
      text: 'Giữ bản nháp',
      selection: TextSelection.collapsed(offset: 12),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(
      adapter.callsTo('POST ${b2bCompany('/conversations/$conversationId/messages')}'),
      hasLength(1),
    );
    expect(controller.text, 'Giữ bản nháp');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Word/PDF upload keeps the selected file on failure and retries as multipart', (
    tester,
  ) async {
    final previousPicker = FilePickerPlatform.instance;
    final picker = ChatTestPicker([
      PickedChatFile('Báo giá.pdf', Uint8List.fromList(utf8.encode('%PDF-1.4\n%%EOF'))),
    ]);
    FilePickerPlatform.instance = picker;
    addTearDown(() => FilePickerPlatform.instance = previousPicker);
    var failed = true;
    final adapter = await pumpNetworking(
      tester,
      const ConnectionDetailPage(connectionId: connectionId),
      {
        ...connectionRoutes(connectionJson(status: 'CONNECTED')),
        'GET ${b2bCompany('/connections/$connectionId/conversation')}': (_) => (
          200,
          {'conversationId': conversationId, 'connectionId': connectionId, 'status': 'ACTIVE'},
        ),
        'GET ${b2bCompany('/conversations/$conversationId/messages')}': (_) => (200, page([])),
        'POST ${b2bCompany('/conversations/$conversationId/messages/files')}': (_) => failed
            ? (503, {'code': 'MESSAGE_ATTACHMENT_STORAGE_UNAVAILABLE'})
            : (201, messageJson(id, company, 'Báo giá')),
      },
      size: const Size(390, 844),
    );
    await tester.tap(find.byTooltip('Đính kèm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Word hoặc PDF'));
    await tester.pumpAndSettle();
    expect(picker.allowed, ['doc', 'docx', 'pdf']);
    expect(find.text('Báo giá.pdf'), findsOneWidget);
    final input = find.widgetWithText(TextField, 'Tin nhắn');
    await tester.enterText(input, 'Gửi anh báo giá');
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    await captureNetworking(tester, 'mobile-chat-file-draft-keyboard-390');
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Gửi'));
    await tester.pumpAndSettle();
    expect(find.text('Báo giá.pdf'), findsOneWidget);
    expect(tester.widget<TextField>(input).controller!.text, 'Gửi anh báo giá');
    expect(find.text('Chưa thể truy cập tệp. Vui lòng thử lại sau.'), findsOneWidget);
    final form =
        adapter
                .callsTo('POST ${b2bCompany('/conversations/$conversationId/messages/files')}')
                .single
                .body
            as FormData;
    expect(Map<String, String>.fromEntries(form.fields)['content'], 'Gửi anh báo giá');
    expect(form.files.single.key, 'files');
    expect(form.files.single.value.filename, 'Báo giá.pdf');
    failed = false;
    await tester.tap(find.byTooltip('Gửi'));
    await tester.pumpAndSettle();
    expect(find.text('Báo giá.pdf'), findsNothing);
    expect(tester.widget<TextField>(input).controller!.text, isEmpty);
    expect(
      adapter.callsTo('POST ${b2bCompany('/conversations/$conversationId/messages/files')}'),
      hasLength(2),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('file picker refuses Excel and lets an allowed selected file be removed', (
    tester,
  ) async {
    final previousPicker = FilePickerPlatform.instance;
    final picker = ChatTestPicker([
      PickedChatFile('sheet.xlsx', Uint8List.fromList([1])),
      PickedChatFile('quote.docx', Uint8List.fromList([1])),
    ]);
    FilePickerPlatform.instance = picker;
    addTearDown(() => FilePickerPlatform.instance = previousPicker);
    await pumpNetworking(tester, const ConnectionDetailPage(connectionId: connectionId), {
      ...connectionRoutes(connectionJson(status: 'CONNECTED')),
      'GET ${b2bCompany('/connections/$connectionId/conversation')}': (_) => (
        200,
        {'conversationId': conversationId, 'connectionId': connectionId, 'status': 'ACTIVE'},
      ),
      'GET ${b2bCompany('/conversations/$conversationId/messages')}': (_) => (200, page([])),
    }, size: const Size(390, 844));
    await tester.tap(find.byTooltip('Đính kèm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Word hoặc PDF'));
    await tester.pumpAndSettle();
    expect(find.text('Chỉ gửi ảnh PNG/JPEG/WebP, Word (.doc/.docx) hoặc PDF.'), findsOneWidget);
    expect(find.text('sheet.xlsx'), findsNothing);
    await tester.tap(find.byTooltip('Đính kèm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Word hoặc PDF'));
    await tester.pumpAndSettle();
    expect(find.text('quote.docx'), findsOneWidget);
    await tester.tap(find.byTooltip('Bỏ tệp quote.docx'));
    await tester.pumpAndSettle();
    expect(find.text('quote.docx'), findsNothing);
    final send = tester.widget<IconButton>(
      find.byWidgetPredicate((widget) => widget is IconButton && widget.tooltip == 'Gửi'),
    );
    expect(send.onPressed, isNull);
  });

  testWidgets('received photos load through the private Company endpoint and open for zoom', (
    tester,
  ) async {
    const fileId = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
    final png = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNwO7IQAAL/AazP9T/tAAAAAElFTkSuQmCC',
    );
    final adapter = await pumpNetworking(
      tester,
      const ConnectionDetailPage(connectionId: connectionId),
      {
        ...connectionRoutes(connectionJson(status: 'CONNECTED')),
        'GET ${b2bCompany('/connections/$connectionId/conversation')}': (_) => (
          200,
          {'conversationId': conversationId, 'connectionId': connectionId, 'status': 'ACTIVE'},
        ),
        'GET ${b2bCompany('/conversations/$conversationId/messages')}': (_) => (
          200,
          page([
            {
              ...messageJson(id, company, 'Ảnh sản phẩm'),
              'attachments': [
                {
                  'messageAttachmentId': fileId,
                  'fileName': 'sản phẩm.png',
                  'contentType': 'image/png',
                  'fileSizeBytes': png.length,
                },
              ],
            },
          ]),
        ),
        'GET ${b2bCompany('/attachments/$fileId/content')}': (_) =>
            (200, BinaryBody(png, 'image/png')),
      },
      size: const Size(390, 844),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(
      adapter.callsTo('GET ${b2bCompany('/attachments/$fileId/content')}').single.authorization,
      'Bearer test-only',
    );
    await captureNetworking(tester, 'mobile-chat-received-image-390');
    final semantics = tester.ensureSemantics();
    try {
      await tester.pump();
      await tester.tap(find.bySemanticsLabel(RegExp('Xem ảnh sản phẩm.png')));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('meeting proposal is blocked until a partner representative is known', (
    tester,
  ) async {
    await pumpNetworking(tester, const ConnectionDetailPage(connectionId: connectionId), {
      ...connectionRoutes(connectionJson(status: 'CONNECTED', requestedBy: company)),
      'GET ${b2bCompany('/connections/$connectionId/conversation')}': (_) =>
          (404, {'code': 'CONVERSATION_NOT_FOUND'}),
      'GET ${b2bCompany('/connections/$connectionId/participants')}': (_) => (200, []),
    });
    await tester.tap(find.byTooltip('Đặt lịch hẹn'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Đối tác chưa có người đại diện đủ điều kiện. Hãy thử tải lại sau.'),
      findsOneWidget,
    );
    final button = tester.widget<FilledButton>(
      find.ancestor(of: find.text('Gửi đề xuất lịch hẹn'), matching: find.byType(FilledButton)),
    );
    expect(button.onPressed, isNull);
  });

  test('meeting proposal invites only disclosed partner representatives', () async {
    final adapter = FakeHttpAdapter({
      'GET ${b2bCompany('/connections/$connectionId/conversation')}': (_) =>
          (404, {'code': 'CONVERSATION_NOT_FOUND'}),
      'GET ${b2bCompany('/connections/$connectionId/participants')}': (_) => (
        200,
        [
          {'companyId': partner, 'accountId': partnerAccount, 'displayName': 'Trần Văn Bình'},
        ],
      ),
      'POST ${b2bCompany('/connections/$connectionId/meetings')}': (_) => (201, {'meetingId': id}),
    });
    final api = ApiClient(
      baseUrl: 'https://gateway.invalid',
      dio: Dio()..httpClientAdapter = adapter,
    )..tokens = TestTokens();
    final detail = ConnectionDetail(
      Connection.fromJson(connectionJson(status: 'CONNECTED', requestedBy: company)),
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

  testWidgets('the personal card opens automatically without a name form and can rotate its QR', (
    tester,
  ) async {
    const token = 'protected-personal-card';
    final card = {
      'businessCardId': id,
      'companyId': company,
      'displayName': 'Nguyễn Văn An',
      'positionTitle': null,
      'status': 'ACTIVE',
      'issuedAt': hours(0),
      'expiresAt': null,
    };
    final adapter = await pumpNetworking(tester, const BusinessCardsPage(), {
      'POST ${b2bCompany('/business-cards/personal')}': (_) =>
          (200, {'card': card, 'companyDisplayName': 'Công ty của An', 'qrToken': token}),
      'POST ${b2bCompany('/business-cards/personal/rotate')}': (_) =>
          (200, {'card': card, 'companyDisplayName': 'Công ty của An', 'qrToken': 'rotated-code'}),
    });
    expect(find.byKey(const ValueKey('business-card-qr')), findsOneWidget);
    expect(find.textContaining(token), findsNothing);
    expect(find.text('Công ty của An'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Tên hiển thị *'), findsNothing);
    await tester.ensureVisible(find.text('Đổi mã QR'));
    await tester.tap(find.text('Đổi mã QR'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đổi mã QR').last);
    await tester.pumpAndSettle();
    expect(adapter.callsTo('POST ${b2bCompany('/business-cards/personal/rotate')}'), hasLength(1));
    expect(adapter.requests.any((r) => r.path.contains(token)), isFalse);
    expect(
      IssuedCard.fromJson({'card': card, 'qrToken': token}).toString(),
      isNot(contains(token)),
    );
  });

  testWidgets('a received card code resolves in the request body and connects', (tester) async {
    const token = 'partner-card-token';
    final adapter = await pumpNetworking(tester, const BusinessCardsPage(), {
      'POST ${b2bCompany('/business-cards/personal')}': (_) =>
          (403, {'code': 'B2B_PACKAGE_DISABLED'}),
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
    await tester.ensureVisible(find.widgetWithText(TextField, 'Mã danh thiếp'));
    await tester.enterText(find.widgetWithText(TextField, 'Mã danh thiếp'), token);
    await tester.tap(find.text('Xem danh thiếp'));
    await tester.pumpAndSettle();
    expect(find.text('Trần Thị B'), findsOneWidget);
    expect(adapter.callsTo('POST /b2b-networking/api/b2b/business-cards/resolve').single.body, {
      'qrToken': token,
    });
    await tester.ensureVisible(find.text('Gửi lời mời kết nối'));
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
    'associationScopeTenantIds': [tenant],
    'status': 'ACTIVE',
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
      {'industryId': id, 'industryName': 'Phần mềm'},
    ],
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
    expect(find.text('Thứ hạng 1'), findsOneWidget);
    expect(find.text('Thứ hạng 2'), findsOneWidget);
    await tester.tap(find.text('Xem tất cả gợi ý'));
    await tester.pumpAndSettle();
    expect(find.text('opened ${networkingNeedPath(id)}'), findsOneWidget);
  });

  testWidgets(
    'visible recommendations load Vietnamese comments automatically and show related posts',
    (tester) async {
      final explanation = recommendations('/$partner/explanation');
      final adapter = await pumpNetworking(
        tester,
        const Scaffold(
          body: SingleChildScrollView(
            child: NeedRecommendationsCard(tenantId: tenant, needId: id),
          ),
        ),
        {
          'GET ${recommendations()}': (_) => (
            200,
            stored(
              items: [
                {
                  ...suggestion(partner, 'Bao Bì Xanh', 0.8),
                  'scoreKind': 'EMBEDDING_COSINE',
                  'relatedPost': {
                    'businessNeedId': conversationId,
                    'title': 'Bán hộp giấy',
                    'direction': 'SELL',
                  },
                },
              ],
            ),
          ),
          'POST $explanation': (_) => (
            200,
            {
              'explanationText':
                  'Bài bán hộp giấy có sản phẩm liên quan đến nhu cầu mua. Hai bên cần xác nhận thời gian giao hàng.',
              'duplicate': false,
            },
          ),
        },
        size: const Size(390, 844),
      );
      expect(adapter.callsTo('POST $explanation'), hasLength(1));
      expect(find.text('Nhận xét AI'), findsOneWidget);
      expect(find.textContaining('Bài liên quan: Bán hộp giấy'), findsOneWidget);
      expect(find.textContaining('Độ liên quan nội dung: 0,800 / 1'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await captureNetworking(tester, 'trade-recommendations');
    },
  );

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
        'Không kết nối được dịch vụ AI. Vui lòng thử lại sau. Đang hiển thị gợi ý gần nhất còn hợp lệ.',
      ),
      findsOneWidget,
    );
    expect(find.text('1. Công ty Đối Tác'), findsOneWidget);
    // Leave no polling timer behind.
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('an incomplete matching index is not displayed as a completed empty search', (
    tester,
  ) async {
    await pumpNetworking(tester, const NeedDetailPage(needId: id), {
      'GET ${b2bTenant('/needs/$id')}': (_) => (200, needJson()),
      'GET ${recommendations()}': (_) => (
        200,
        stored(refreshing: true, lastErrorCode: 'AI_MATCHING_INDEXING_IN_PROGRESS', items: []),
      ),
    });
    expect(find.textContaining('Đang chuẩn bị dữ liệu bài đăng để ghép đối tác'), findsOneWidget);
    expect(find.textContaining('Chưa tìm thấy bài đăng mua/bán đối ứng'), findsNothing);
    expect(find.textContaining('Đang hiển thị gợi ý gần nhất'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('new SELL post retains user input when saving fails', (tester) async {
    final adapter = await pumpNetworking(tester, const PostEditorPage(), {
      'POST ${b2bCompany('/needs')}': (_) => (400, {'code': 'INVALID_BUSINESS_NEED'}),
    });
    await tester.enterText(find.widgetWithText(TextFormField, 'Tiêu đề'), 'Cung cấp ERP');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mô tả'),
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

  testWidgets('custom expiry needs a chosen date and repost resets a closed deadline', (
    tester,
  ) async {
    final adapter = await pumpNetworking(tester, const PostEditorPage(copyFrom: id), {
      'GET ${b2bCompany('/needs/$id')}': (_) =>
          (200, {...needJson(), 'status': 'CLOSED', 'expiresAt': hours(-2)}),
      'POST ${b2bCompany('/needs')}': (_) => (400, {'code': 'INVALID_BUSINESS_NEED'}),
    }, size: const Size(390, 844));
    await tester.ensureVisible(find.text('Bài đăng kết thúc khi nào?'));
    await tester.tap(find.text('Theo mặc định (30 ngày)').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chọn ngày kết thúc').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lưu bản nháp'));
    await tester.tap(find.text('Lưu bản nháp'));
    await tester.pumpAndSettle();
    expect(find.text('Chọn ngày và giờ kết thúc trong tương lai.'), findsOneWidget);
    await captureNetworking(tester, 'mobile-expiry-custom-390');
    expect(adapter.callsTo('POST ${b2bCompany('/needs')}'), isEmpty);
    await tester.ensureVisible(find.text('Bài đăng kết thúc khi nào?'));
    await tester.tap(find.text('Chọn ngày kết thúc').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Theo mặc định (30 ngày)').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lưu bản nháp'));
    await tester.tap(find.text('Lưu bản nháp'));
    await tester.pumpAndSettle();
    expect(
      adapter.callsTo('POST ${b2bCompany('/needs')}').single.body,
      containsPair('expiresAt', null),
    );
    expect(adapter.callsTo('PUT ${b2bCompany('/needs/$id')}'), isEmpty);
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
