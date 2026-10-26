import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/core/widgets/qr_scanner.dart';
import 'package:bizconnect_mobile/features/community/data/community_repository.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/community_cubits.dart';
import 'package:bizconnect_mobile/features/networking/data/networking_repository.dart';
import 'package:bizconnect_mobile/features/networking/presentation/networking_paths.dart';
import 'package:bizconnect_mobile/features/networking/presentation/pages/connection_pages.dart';
import 'package:bizconnect_mobile/features/networking/presentation/pages/discovery_pages.dart';
import 'package:bizconnect_mobile/features/networking/presentation/pages/post_pages.dart';
import 'package:bizconnect_mobile/features/networking/presentation/pages/card_pages.dart';
import 'package:bizconnect_mobile/features/networking/presentation/pages/meeting_pages.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_http_adapter.dart';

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
  'sentAt': hours(-1),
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
  Map<String, Object?> meetingDetail({bool pending = false}) => {
    'meeting': {
      'meetingId': id,
      'connectionId': connectionId,
      'title': 'Meeting',
      'meetingType': 'ONLINE',
      'meetingUrl': 'https://meeting.test',
      'status': pending ? 'PROPOSED' : 'CONFIRMED',
      'version': 4,
      'createdByAccountId': partnerAccount,
      'startsAt': hours(2),
      'endsAt': hours(3),
    },
    'participants': [
      {'companyId': company, 'accountId': me, 'responseStatus': pending ? 'PENDING' : 'ACCEPTED'},
      {'companyId': partner, 'accountId': partnerAccount, 'responseStatus': 'ACCEPTED'},
    ],
  };
  testWidgets('invited partner can propose a new time and waits for the other company', (
    tester,
  ) async {
    var detail = meetingDetail();
    final fake = await pumpNetworking(tester, const MeetingDetailPage(meetingId: id), {
      'GET ${b2bCompany('/meetings/$id')}': (_) => (200, detail),
      'GET ${b2bCompany('/meetings/$id/history')}': (_) => (200, page([])),
      'POST ${b2bCompany('/meetings/$id/reschedule')}': (request) {
        expect((request.body as Map)['expectedVersion'], 4);
        detail = {
          'meeting': {
            ...(detail['meeting']! as Map<String, Object?>),
            'status': 'PROPOSED',
            'version': 5,
          },
          'participants': [
            {'companyId': company, 'accountId': me, 'responseStatus': 'ACCEPTED'},
            {'companyId': partner, 'accountId': partnerAccount, 'responseStatus': 'PENDING'},
          ],
        };
        return (200, detail['meeting']);
      },
    });
    final button = find.widgetWithText(FilledButton, 'Đổi thời gian');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(fake.callsTo('POST ${b2bCompany('/meetings/$id/reschedule')}'), hasLength(1));
    expect(find.text('Đề xuất'), findsOneWidget);
    expect(find.text('Đồng ý tham gia'), findsNothing);
  });
  testWidgets(
    'personal card loads only after tapping its button and opens closable details without rotation',
    (tester) async {
      final path = 'GET ${b2bCompany('/business-cards/personal')}';
      final adapter = await pumpNetworking(tester, const BusinessCardsPage(), {
        path: (_) => (
          200,
          {
            'details': {
              'companyId': company,
              'representativeName': 'Đại diện của tôi',
              'companyDisplayName': 'Doanh nghiệp của tôi',
              'email': 'contact@example.test',
              'phone': '0901234567',
              'address': 'Địa chỉ doanh nghiệp',
              'verified': true,
              'industries': [
                {'industryId': id, 'name': 'Cơ khí'},
              ],
            },
            'qrData': 'bizconnect:company:v1:$company',
          },
        ),
      });
      expect(adapter.callsTo(path), isEmpty);
      expect(find.widgetWithText(OutlinedButton, 'Danh thiếp của tôi'), findsOneWidget);
      expect(find.text('Mã danh thiếp'), findsNothing);
      expect(find.text('Xem danh thiếp'), findsNothing);
      await tester.tap(find.text('Danh thiếp của tôi'));
      await tester.pumpAndSettle();
      expect(find.text('Đại diện của tôi'), findsOneWidget);
      expect(find.text('Doanh nghiệp của tôi'), findsOneWidget);
      expect(find.text('contact@example.test'), findsOneWidget);
      expect(find.text('0901234567'), findsOneWidget);
      expect(find.text('Cơ khí'), findsOneWidget);
      expect(find.byKey(const ValueKey('business-card-qr')), findsOneWidget);
      expect(find.text('Đổi mã QR'), findsNothing);
      expect(find.text('bc1.synthetic-share'), findsNothing);
      await tester.tap(find.byTooltip('Đóng'));
      await tester.pumpAndSettle();
      expect(find.text('Đại diện của tôi'), findsNothing);
      await tester.tap(find.text('Danh thiếp của tôi'));
      await tester.pumpAndSettle();
      expect(adapter.callsTo(path), hasLength(2));
      expect(adapter.requests.where((request) => request.path.endsWith('/rotate')), isEmpty);
    },
  );

  testWidgets('scanning a partner QR still opens their card and sends the connection request', (
    tester,
  ) async {
    QrScanner.scan = (context, {required title, required hint}) async =>
        'bizconnect:company:v1:$partner';
    addTearDown(() => QrScanner.scan = QrScanner.camera);
    final connectPath = 'POST ${b2bCompany('/business-cards/connection-requests')}';
    final adapter = await pumpNetworking(tester, const BusinessCardsPage(), {
      'POST /b2b-networking/api/b2b/business-cards/resolve': (_) => (
        200,
        {
          'companyId': partner,
          'representativeName': 'Đại diện đối tác',
          'companyDisplayName': 'Doanh nghiệp đối tác',
        },
      ),
      connectPath: (_) => (200, connectionJson()),
    });
    await tester.tap(find.text('Quét QR danh thiếp'));
    await tester.pumpAndSettle();
    expect(find.text('Đại diện đối tác'), findsOneWidget);
    expect(find.text('Doanh nghiệp đối tác'), findsOneWidget);
    await tester.tap(find.text('Gửi lời mời kết nối'));
    await tester.pumpAndSettle();
    expect(
      (adapter.callsTo(connectPath).single.body as Map)['qrData'],
      'bizconnect:company:v1:$partner',
    );
    expect(find.text('opened /networking/connections/$connectionId'), findsOneWidget);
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

  testWidgets('clear history asks confirmation and clears only through the personal API', (
    tester,
  ) async {
    var cleared = false;
    final clearPath = 'POST ${b2bCompany('/conversations/$conversationId/clear-history')}';
    final adapter = await pumpNetworking(
      tester,
      const ConnectionDetailPage(connectionId: connectionId),
      {
        ...connectionRoutes(connectionJson(status: 'CONNECTED')),
        'GET ${b2bCompany('/connections/$connectionId/conversation')}': (_) => (
          200,
          {'conversationId': conversationId, 'connectionId': connectionId, 'status': 'ACTIVE'},
        ),
        'GET ${b2bCompany('/conversations/$conversationId/messages')}': (_) =>
            (200, page(cleared ? [] : [messageJson(id, company, 'Lịch sử riêng cần xóa')])),
        clearPath: (_) {
          cleared = true;
          return (200, {'conversationId': conversationId, 'clearedAt': hours(0)});
        },
      },
    );
    expect(find.text('Lịch sử riêng cần xóa'), findsOneWidget);
    await tester.tap(find.text('Xóa lịch sử trò chuyện'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Đối tác vẫn giữ lịch sử'), findsOneWidget);
    expect(adapter.callsTo(clearPath), isEmpty);
    await tester.tap(find.text('Xóa lịch sử'));
    await tester.pumpAndSettle();
    expect(find.text('Lịch sử riêng cần xóa'), findsNothing);
    expect((adapter.callsTo(clearPath).single.body as Map)['clientRequestId'], isA<String>());
    expect(find.widgetWithText(TextField, 'Tin nhắn'), findsOneWidget);
    expect(adapter.callsTo('POST ${b2bCompany('/connections/$connectionId/close')}'), isEmpty);
    expect(tester.takeException(), isNull);
  });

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
}
