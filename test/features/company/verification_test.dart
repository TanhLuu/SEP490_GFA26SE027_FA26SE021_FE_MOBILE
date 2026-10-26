import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/company/data/verification_repository.dart';
import 'package:bizconnect_mobile/features/company/presentation/bloc/verification_cubit.dart';
import 'package:bizconnect_mobile/features/company/presentation/pages/verification_page.dart';
import '../../helpers/fake_http_adapter.dart';

class Tokens implements AccessTokenSource {
  @override
  Future<String?> validAccessToken() async => 'test-only';
  @override
  Future<String?> refreshAccessToken() async => 'test-refreshed';
  @override
  Future<void> onAuthenticationLost() async {}
}

const company = 'company-1';
const base = '/company-membership/api/companies/$company';

Map<String, dynamic> caseView(Map<String, dynamic> item, {Map<String, dynamic> extra = const {}}) =>
    {
      'case': {
        'caseId': 'case-1',
        'companyId': company,
        'reason': 'Đổi tên hiển thị theo thương hiệu mới',
        'version': 3,
        'updatedAt': '2026-10-26T01:00:00Z',
        ...item,
      },
      'overdue': false,
      'documents': <Object>[],
      'history': <Object>[],
      'requestedDocuments': <Object>[],
      'uploadableDocuments': <Object>[],
      ...extra,
    };

void main() {
  late FakeHttpAdapter adapter;
  late VerificationRepository repository;
  setUp(() {
    adapter = FakeHttpAdapter({
      'GET $base/verification-cases': (_) => (200, <Object>[]),
      'GET $base/profile-changes': (_) => (200, <Object>[]),
    });
    final api = ApiClient(baseUrl: 'https://gateway.test', dio: Dio()..httpClientAdapter = adapter)
      ..tokens = Tokens();
    repository = VerificationRepository(api);
  });

  test('a change request sends only the changed values and the reason', () async {
    final values = {'reason': 'Đổi tên hiển thị theo thương hiệu mới', 'displayName': 'Tên Mới'};
    adapter.routes['POST $base/change-requests'] = (request) {
      expect(request.body, values);
      return (201, caseView({'kind': 'CHANGE_REQUEST', 'status': 'AWAITING_OWNER'}));
    };
    final cubit = VerificationCubit(repository, company);
    addTearDown(cubit.close);
    await cubit.load();
    expect(await cubit.createChangeRequest(values), isTrue);
    expect(adapter.callsTo('POST $base/change-requests'), hasLength(1));
  });

  test('submitting uses the case version and failures stay on the case', () async {
    adapter.routes['GET $base/verification-cases'] = (_) => (
      200,
      [
        caseView({
          'kind': 'REVERIFICATION',
          'status': 'AWAITING_OWNER',
          'dueAt': '2026-11-09T03:00:00Z',
        }),
        caseView({'caseId': 'old', 'kind': 'CHANGE_REQUEST', 'status': 'APPROVED'}),
      ],
    );
    adapter.routes['POST $base/verification-cases/case-1/submit'] = (request) {
      expect(request.body, {'version': 3});
      return (400, {'code': 'REQUESTED_DOCUMENTS_MISSING'});
    };
    final cubit = VerificationCubit(repository, company);
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.open, hasLength(1));
    expect(cubit.state.closed, hasLength(1));
    expect(cubit.state.openReverification, isNotNull);
    expect(cubit.state.hasOpenChangeRequest, isFalse);
    expect(await cubit.submit(cubit.state.open.single), isFalse);
    expect(cubit.state.failure?.code, 'REQUESTED_DOCUMENTS_MISSING');
    expect(verificationFailure(cubit.state.failure!), 'Chưa nộp đủ các loại giấy tờ được yêu cầu.');
  });

  testWidgets('the company page banner announces a reverification and its due date', (
    tester,
  ) async {
    var opened = false;
    final state = VerificationState(
      loaded: true,
      cases: [
        caseView({
          'kind': 'REVERIFICATION',
          'status': 'AWAITING_OWNER',
          'dueAt': '2026-11-09T03:00:00Z',
        }),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VerificationBanner(state: state, onOpen: () => opened = true),
        ),
      ),
    );
    expect(find.text('Yêu cầu xác minh lại'), findsOneWidget);
    expect(find.textContaining('10:00 09/11/2026'), findsOneWidget); // Vietnam time.
    await tester.tap(find.text('Mở hồ sơ xác minh'));
    expect(opened, isTrue);
  });

  testWidgets('no banner when every case is closed', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VerificationBanner(
            state: VerificationState(
              loaded: true,
              cases: [
                caseView({'kind': 'REVERIFICATION', 'status': 'APPROVED'}),
              ],
            ),
            onOpen: () {},
          ),
        ),
      ),
    );
    expect(find.text('Yêu cầu xác minh lại'), findsNothing);
  });
}
