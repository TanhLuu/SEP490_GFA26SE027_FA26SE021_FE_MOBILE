import 'dart:convert';
import 'dart:typed_data';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:bizconnect_mobile/core/auth/session_gateway.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:bizconnect_mobile/features/support/data/support_repository.dart';
import 'package:bizconnect_mobile/features/support/data/support_images.dart';
import 'package:bizconnect_mobile/features/support/presentation/support_image_picker.dart';
import 'package:bizconnect_mobile/features/support/presentation/support_pages.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/fakes.dart';

class _Tokens implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'synthetic-token';
  @override
  Future<String?> refreshAccessToken() async => 'synthetic-rotated';
  @override
  Future<void> onAuthenticationLost() async {}
}

const company = '11111111-1111-4111-8111-111111111111';
const ticket = '22222222-2222-4222-8222-222222222222';
const tenant = '33333333-3333-4333-8333-333333333333';
const base = '/platform-tenant/api/companies/$company/support-requests';
SupportRepository repository(FakeHttpAdapter fake) => SupportRepository(
  ApiClient(baseUrl: 'https://gateway.test', dio: Dio()..httpClientAdapter = fake)
    ..tokens = _Tokens(),
);

Future<void> pump(WidgetTester tester, FakeHttpAdapter fake, {bool detail = false}) async {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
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
  final router = GoRouter(
    initialLocation: detail ? '/support/$ticket' : '/support',
    routes: [
      GoRoute(
        path: '/support',
        builder: (_, _) => const SupportListPage(initialTenantId: tenant),
      ),
      GoRoute(
        path: '/support/:id',
        builder: (_, _) => const SupportDetailPage(requestId: ticket),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    RepositoryProvider.value(
      value: repository(fake),
      child: BlocProvider.value(
        value: auth,
        child: MaterialApp.router(routerConfig: router),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==',
  );
  Map<String, FakeHandler> imageRoutes(FakeHandler image) => {
    'GET $base/$ticket': (_) => (
      200,
      {
        'supportRequestId': ticket,
        'subject': 'Question',
        'description': 'Details',
        'status': 'OPEN',
        'version': 1,
      },
    ),
    'GET $base/$ticket/messages': (_) => (
      200,
      {
        'items': [
          {
            'authorRole': 'SA',
            'body': 'See image',
            'attachments': [
              {'attachmentId': 'image', 'fileName': 'evidence.png', 'contentType': 'image/png'},
            ],
          },
        ],
      },
    ),
    'GET $base/$ticket/attachments/image/download': image,
  };
  testWidgets('opens a support image in-app with pinch zoom and reuses the authenticated bytes', (
    tester,
  ) async {
    final fake = FakeHttpAdapter(imageRoutes((_) => (200, BinaryBody(png, 'image/png'))));
    await pump(tester, fake, detail: true);
    await tester.tap(find.text('Xem ảnh: evidence.png'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('evidence.png'), findsOneWidget);
    expect(find.text('Tải ảnh: evidence.png'), findsNothing);
    await tester.tap(find.byTooltip('Đóng ảnh'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
    await tester.tap(find.text('Xem ảnh: evidence.png'));
    await tester.pumpAndSettle();
    final request = fake.callsTo('GET $base/$ticket/attachments/image/download').single;
    expect(request.authorization, 'Bearer synthetic-token');
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.tap(find.byTooltip('Đóng ảnh'));
    await tester.pumpAndSettle();
  });
  testWidgets('retries an unavailable support image', (tester) async {
    var attempt = 0;
    final fake = FakeHttpAdapter(
      imageRoutes(
        (_) =>
            ++attempt == 1 ? (503, {'code': 'UNAVAILABLE'}) : (200, BinaryBody(png, 'image/png')),
      ),
    );
    await pump(tester, fake, detail: true);
    await tester.tap(find.text('Thử tải lại ảnh evidence.png'));
    await tester.pumpAndSettle();
    expect(find.text('Xem ảnh: evidence.png'), findsOneWidget);
    expect(attempt, 2);
  });
  test('images and recipient are sent together in one multipart creation request', () async {
    final fake = FakeHttpAdapter({
      'POST $base/with-files': (_) => (201, {'supportRequestId': ticket}),
    });
    await repository(fake).create(
      company,
      {'subject': 'Question', 'description': 'Details', 'recipientTenantId': tenant},
      images: [SupportDraftImage('evidence.png', Uint8List(12))],
    );
    final request = fake.callsTo('POST $base/with-files').single;
    final form = request.body! as FormData;
    expect(Map.fromEntries(form.fields)['recipientTenantId'], tenant);
    expect(form.files.single.key, 'files');
    expect(form.files.single.value.filename, 'evidence.png');
    expect(form.files.single.value.contentType.toString(), 'image/png');
    expect(fake.callsTo('POST $base'), isEmpty);
  });
  test('image policy rejects PDF and oversized images', () {
    expect(SupportDraftImage.validate('document.pdf', 100), isNotNull);
    expect(SupportDraftImage.validate('large.png', 2097153), isNotNull);
    expect(SupportDraftImage.validate('photo.jpg', 12), isNull);
  });
  testWidgets('image picker adds, limits to three images and removes a selected image', (
    tester,
  ) async {
    var selected = <SupportDraftImage>[];
    var index = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SupportImagePicker(
            onChanged: (value) => selected = value,
            pickImage: () async => SupportDraftImage('photo${index++}.png', Uint8List(12)),
          ),
        ),
      ),
    );
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Thêm ảnh'));
      await tester.pumpAndSettle();
    }
    expect(selected, hasLength(3));
    expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed, isNull);
    await tester.tap(find.byTooltip('Bỏ ảnh photo0.png'));
    await tester.pumpAndSettle();
    expect(selected, hasLength(2));
    expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed, isNotNull);
  });
  test('creation sends recipient and text only; old context is never copied', () async {
    final fake = FakeHttpAdapter({
      'POST $base': (_) => (201, {'supportRequestId': ticket}),
    });
    await repository(fake).create(company, {
      'subject': ' Question ',
      'description': ' Details ',
      'recipientTenantId': tenant,
      'category': 'OLD',
      'relatedObjectId': ticket,
      'sourceScreen': 'old',
    });
    expect(fake.callsTo('POST $base').single.body, {
      'subject': 'Question',
      'description': 'Details',
      'recipientTenantId': tenant,
    });
    await repository(fake).create(company, {
      'subject': 'Platform',
      'description': 'Details',
      'recipientTenantId': 'PLATFORM',
    });
    expect(fake.callsTo('POST $base').last.body, {'subject': 'Platform', 'description': 'Details'});
  });
  testWidgets('Business creates from one recipient-and-text form without categories or targets', (
    tester,
  ) async {
    final fake = FakeHttpAdapter({
      'GET $base': (_) => (200, {'items': <Object>[]}),
      'GET $base/recipients': (_) => (
        200,
        [
          {'tenantId': tenant, 'displayName': 'Hiệp hội A'},
        ],
      ),
      'POST $base': (_) => (201, {'supportRequestId': ticket}),
      'GET $base/$ticket': (_) => (
        200,
        {
          'supportRequestId': ticket,
          'subject': 'Question',
          'description': 'Details',
          'status': 'OPEN',
          'version': 1,
          'recipientTenantId': tenant,
        },
      ),
      'GET $base/$ticket/messages': (_) => (200, {'items': <Object>[]}),
    });
    await pump(tester, fake);
    await tester.tap(find.text('Gửi yêu cầu'));
    await tester.pumpAndSettle();
    expect(find.text('Loại vấn đề'), findsNothing);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Question');
    await tester.enterText(fields.at(1), 'Details');
    await tester.tap(find.text('Lưu thông tin'));
    await tester.pumpAndSettle();
    expect(fake.callsTo('POST $base').single.body, {
      'subject': 'Question',
      'description': 'Details',
      'recipientTenantId': tenant,
    });
    expect(
      fake.requests.where((r) => r.path.endsWith('/options') || r.path.endsWith('/targets')),
      isEmpty,
    );
  });
  testWidgets('resolved requests reopen with an explanation and no confirmation step', (
    tester,
  ) async {
    var status = 'RESOLVED';
    final fake = FakeHttpAdapter({
      'GET $base/$ticket': (_) => (
        200,
        {
          'supportRequestId': ticket,
          'subject': 'Question',
          'description': 'Details',
          'status': status,
          'version': 2,
          'resolutionText': 'Result',
        },
      ),
      'GET $base/$ticket/messages': (_) => (
        200,
        {
          'items': [
            {'authorRole': 'SA', 'body': 'Old reply'},
          ],
        },
      ),
      'POST $base/$ticket/reopen': (_) {
        status = 'IN_PROGRESS';
        return (200, {'supportRequestId': ticket});
      },
    });
    await pump(tester, fake, detail: true);
    expect(find.text('Đã giải quyết được'), findsNothing);
    expect(find.text('Old reply'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Still need help');
    await tester.tap(find.text('Vẫn cần hỗ trợ'));
    await tester.pumpAndSettle();
    expect(find.text('Gửi phản hồi'), findsOneWidget);
    final sent = fake.callsTo('POST $base/$ticket/reopen').single.body as Map;
    expect(sent['body'], 'Still need help');
    expect(sent['version'], 2);
    expect(sent['clientRequestId'], isNotEmpty);
  });
}
