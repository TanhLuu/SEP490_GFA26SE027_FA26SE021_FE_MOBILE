import 'dart:async';
import 'package:bizconnect_mobile/features/payment/data/payment_mapping.dart';
import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:bizconnect_mobile/core/auth/auth_models.dart';
import 'package:bizconnect_mobile/core/auth/session_gateway.dart';
import 'package:bizconnect_mobile/core/network/json_readers.dart';
import 'package:bizconnect_mobile/features/auth/domain/auth_repository.dart';
import 'package:bizconnect_mobile/features/payment/data/payment_repository.dart';

/// Unimplemented fake calls fail immediately; only external boundaries are replaced.
class FakeAuthRepository implements AuthRepository {
  Future<LoginResult> Function(String, String)? onLogin;
  int loginCalls = 0;
  String? email, password;
  @override
  Future<LoginResult> login({required String email, required String password}) {
    loginCalls++;
    this.email = email;
    this.password = password;
    return onLogin!(email, password);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeSession implements SessionGateway {
  final lost = StreamController<void>.broadcast();
  int establishCalls = 0;
  @override
  Stream<void> get authenticationLost => lost.stream;
  @override
  Future<SessionContext?> restore() async => null;
  @override
  Future<SessionContext> establish(TokenPair pair) async {
    establishCalls++;
    return businessSession;
  }

  @override
  Future<void> logout({bool allDevices = false}) async {}
  @override
  Future<void> discardLocalSession() async {}
}

const businessSession = SessionContext(
  account: AuthAccount(
    id: 'account-a',
    email: 'owner@example.com',
    displayName: 'Chủ doanh nghiệp',
    phone: null,
    status: AccountStatus.active,
    emailVerifiedAt: null,
    createdAt: null,
  ),
  access: ResolvedAccess(
    role: SystemRole.businessOwner,
    scopeType: 'COMPANY',
    scopeId: 'company-a',
  ),
);
final tokenPair = TokenPair(
  accessToken: 'fixture-access',
  refreshToken: 'fixture-refresh',
  accessTokenExpiresAt: DateTime.utc(2030),
  refreshTokenExpiresAt: DateTime.utc(2031),
  sessionId: 'session-a',
);

class MemoryAttempts implements PaymentAttemptStore {
  final values = <String, SavedPaymentAttempt>{};
  @override
  Future<SavedPaymentAttempt?> read(String accountId, String invoiceId) async =>
      values['$accountId/$invoiceId'];
  @override
  Future<void> write(String accountId, String invoiceId, SavedPaymentAttempt attempt) async {
    values['$accountId/$invoiceId'] = attempt;
  }

  @override
  Future<void> remove(String accountId, String invoiceId) async {
    values.remove('$accountId/$invoiceId');
  }
}

class FakePayments implements PaymentRepository {
  @override
  final MemoryAttempts attempts = MemoryAttempts();
  Json summary = {'status': 'ISSUED', 'remainingAmount': 10000, 'paidAmount': 0};
  Json launched = {
    'intent': {'paymentIntentId': 'intent-a', 'status': 'PENDING', 'providerAmountPaid': 0},
    'payUrl': 'https://pay.payos.vn/checkout/fixture',
  };
  Future<Json> Function()? onLaunch;
  final requestIds = <String>[];
  int refreshCalls = 0;
  @override
  Future<InvoiceRecord> checkoutSummary(String companyId, String invoiceId) async =>
      invoiceFromJson(summary);
  @override
  Future<PaymentLaunch> launch(String companyId, String invoiceId, String requestId) async {
    requestIds.add(requestId);
    return paymentLaunchFromJson(onLaunch == null ? launched : await onLaunch!());
  }

  @override
  Future<void> refresh(String companyId, String id) async {
    refreshCalls++;
  }

  @override
  Future<PaymentStatus> status(String companyId, String id) async =>
      paymentStatusFromJson(launched);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
