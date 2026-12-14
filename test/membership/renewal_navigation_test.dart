import 'package:bizconnect_mobile/features/membership/data/package_mapping.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:bizconnect_mobile/core/network/json_readers.dart';
import 'package:bizconnect_mobile/features/membership/data/membership_repository.dart';
import 'package:bizconnect_mobile/features/membership/presentation/widgets/membership_package_panel.dart';

class _Memberships implements MembershipRepository {
  final completion = Completer<Json>();
  bool purchased = false;
  static const term = {
    'subscription': {
      'status': 'PENDING',
      'subscriptionId': '11111111-1111-4111-8111-111111111111',
      'billingInvoiceId': '22222222-2222-4222-8222-222222222222',
    },
    'packageVersion': {'name': 'Gói mẫu'},
  };
  @override
  Future<MembershipOptions> packageOptions(String companyId, String tenantId) async =>
      membershipOptionsFromJson({'packages': []});
  @override
  Future<List<PackageSubscriptionView>> subscriptions(String companyId, String id) async =>
      purchased ? [packageSubscriptionViewFromJson(term)] : [];
  @override
  Future<List<AllowanceField>> allowanceDefinitions() async => [];
  @override
  Future<List<AllowanceUsage>> membershipUsage(String companyId, String tenantId) async => [];
  @override
  Future<PackageRenewalQuote> previewRenewal(String companyId, String id) async =>
      packageRenewalQuoteFromJson({
        'subscriptionId': 'previous',
        'currentConfiguration': {'price': 100000},
        'renewalConfiguration': {'name': 'Gói mẫu', 'price': 100000, 'packageVersionId': 'version'},
      });
  @override
  Future<PackagePurchaseResult> buyPackage(
    String companyId,
    String id,
    PackagePurchaseRequest request,
  ) async {
    expect(request.operation, 'renew');
    final result = await completion.future;
    purchased = true;
    return packagePurchaseResultFromJson(result);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'Renewal still opens checkout after the renewal button is replaced by a pending term',
    (tester) async {
      final repository = _Memberships();
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => RepositoryProvider<MembershipRepository>.value(
              value: repository,
              child: const Scaffold(
                body: SingleChildScrollView(
                  child: MembershipPackagePanel(
                    companyId: 'company',
                    member: MembershipRecord(
                      membershipId: 'membership',
                      tenantId: 'tenant',
                      packageId: 'package',
                      status: 'EXPIRED',
                    ),
                  ),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/payments/membership/:id',
            builder: (_, _) => const Scaffold(body: Text('Checkout destination')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gói hội viên'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gia hạn gói hiện tại'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xác nhận và thanh toán'));
      await tester.pump();
      repository.completion.complete({
        'purchase': _Memberships.term,
        'invoiceProvisioningStatus': 'PROVISIONED',
      });
      await tester.pumpAndSettle();
      expect(find.text('Checkout destination'), findsOneWidget);
    },
  );

  testWidgets('A membership awaiting payment after its invoice was cancelled offers no renewal', (
    tester,
  ) async {
    final repository = _Memberships();
    await tester.pumpWidget(
      MaterialApp(
        home: RepositoryProvider<MembershipRepository>.value(
          value: repository,
          child: const Scaffold(
            body: SingleChildScrollView(
              child: MembershipPackagePanel(
                companyId: 'company',
                member: MembershipRecord(
                  membershipId: 'membership',
                  tenantId: 'tenant',
                  packageId: 'package',
                  status: 'PENDING_FEE',
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gói hội viên'));
    await tester.pumpAndSettle();
    // The server refuses to renew here; the company chooses a package instead.
    expect(find.text('Gia hạn gói hiện tại'), findsNothing);
  });
}
