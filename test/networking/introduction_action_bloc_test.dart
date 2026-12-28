import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_repository.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/networking/presentation/bloc/introduction_action_bloc.dart';

class _Repository implements NetworkingRepository {
  bool fail = false;
  final calls = <String>[];
  void check() {
    if (fail) throw const AppFailure(FailureCategory.network);
  }

  @override
  Future<void> sendIntroduction(
    String company, {
    required String tenantId,
    required String fromCompanyId,
    required String toCompanyId,
    String? message,
  }) async {
    calls.add('$company:$tenantId:$fromCompanyId:$toCompanyId:$message');
    check();
  }

  @override
  Future<void> respondIntroduction(String company, String id, bool accept) async {
    calls.add('$id:$accept');
    check();
  }

  @override
  Future<Connection> requestConnection(
    String companyId, {
    required String tenantId,
    required String targetCompanyId,
    required String sourceType,
    String? sourceRefId,
    String? reason,
  }) async {
    calls.add('$sourceType:$sourceRefId');
    check();
    return const Connection(
      connectionId: 'connection',
      companyAId: 'own',
      companyBId: 'other',
      requestedByCompanyId: 'own',
      status: 'PENDING',
      version: 1,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('validates both companies before sending', () async {
    final r = _Repository(), c = IntroductionActionBloc(r, 'own');
    addTearDown(c.close);
    expect(await c.ask(IntroductionActionSendRequested('tenant', null, 'other', '')), isFalse);
    expect(c.state.error, 'Vui lòng chọn đủ hai doanh nghiệp.');
    expect(await c.ask(IntroductionActionSendRequested('tenant', 'own', 'OWN', '')), isFalse);
    expect(c.state.error, 'Hai doanh nghiệp phải khác nhau.');
    expect(r.calls, isEmpty);
  });
  test('sends the trimmed message and refreshes after accepting', () async {
    final r = _Repository(), c = IntroductionActionBloc(r, 'own');
    addTearDown(c.close);
    expect(await c.ask(IntroductionActionSendRequested('tenant', 'from', 'to', ' Hello ')), isTrue);
    expect(r.calls.single, 'own:tenant:from:to:Hello');
    var refreshed = false;
    await c.ask(
      IntroductionActionRespondRequested(
        'intro',
        true,
        onChanged: () async {
          refreshed = true;
        },
      ),
    );
    expect(refreshed, isTrue);
    expect(c.state.busy, isFalse);
  });
  test('keeps introduction provenance and waits for the opened connection', () async {
    final r = _Repository(), c = IntroductionActionBloc(r, 'own');
    addTearDown(c.close);
    await c.ask(
      IntroductionActionConnectRequested(
        'tenant',
        'other',
        'intro',
        onConnected: (connection) async {
          expect(c.state.busy, isTrue);
          expect(connection.connectionId, 'connection');
        },
      ),
    );
    expect(r.calls, ['INTRODUCTION:intro']);
    expect(c.state.busy, isFalse);
  });
  test('network failures allow retry without invoking refresh/navigation', () async {
    final r = _Repository()..fail = true, c = IntroductionActionBloc(r, 'own');
    addTearDown(c.close);
    expect(await c.ask(IntroductionActionSendRequested('tenant', 'from', 'to', '')), isFalse);
    expect(c.state.error, isNotNull);
    await c.ask(
      IntroductionActionRespondRequested(
        'intro',
        false,
        onChanged: () async {
          fail('must not refresh');
        },
      ),
    );
    await c.ask(
      IntroductionActionConnectRequested(
        'tenant',
        'other',
        'intro',
        onConnected: (_) async {
          fail('must not navigate');
        },
      ),
    );
    r.fail = false;
    expect(await c.ask(IntroductionActionSendRequested('tenant', 'from', 'to', '')), isTrue);
    expect(c.state.error, isNull);
  });
}
