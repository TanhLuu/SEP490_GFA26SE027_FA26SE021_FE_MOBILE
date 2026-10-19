import 'package:bizconnect_mobile/app/app.dart';
import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:bizconnect_mobile/core/auth/session_gateway.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/community_cubits.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/fakes.dart';
import '../../helpers/shell_navigation.dart';

const first = CommunityAssociation(
  tenantId: '11111111-1111-4111-8111-111111111111',
  name: 'Hiệp hội A',
  membershipStatus: 'ACTIVE',
);
const second = CommunityAssociation(
  tenantId: '22222222-2222-4222-8222-222222222222',
  name: 'Hiệp hội B',
  membershipStatus: 'ACTIVE',
);

void main() {
  test(
    'selection survives refresh and never accepts an association outside own memberships',
    () async {
      final repository = FakeCommunityRepository(values: [first, second]);
      final cubit = CommunityScopeCubit(repository, 'own-company');
      await cubit.load();
      cubit.select(second.tenantId);
      await cubit.load();
      expect(cubit.state.current?.tenantId, second.tenantId);
      cubit.select('another-company-association');
      expect(cubit.state.current?.tenantId, second.tenantId);
      repository.values = [first];
      await cubit.load();
      expect(cubit.state.current?.tenantId, first.tenantId);
      await cubit.close();
    },
  );

  testWidgets('Business header keeps the association when moving to account and back', (
    tester,
  ) async {
    final session = FakeSessionGateway()
      ..restored = SessionContext(
        account: testAccount,
        access: resolvedAccess(SystemRole.businessOwner),
      );
    await tester.pumpWidget(
      BizConnectApp(
        authRepository: FakeAuthRepository(),
        accountRepository: FakeAccountRepository(),
        session: session,
        communityRepository: FakeCommunityRepository(values: [first, second]),
      ),
    );
    await tester.pumpAndSettle();
    final selector = find.byType(DropdownButtonFormField<String>);
    expect(selector, findsOneWidget);
    await tester.tap(selector);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hiệp hội B · Đang hoạt động').last);
    await tester.pumpAndSettle();
    expect(tester.widget<DropdownButtonFormField<String>>(selector).initialValue, second.tenantId);
    await openAccountFromMenu(tester);
    await tester.pumpAndSettle();
    // The association selector heads the home, community and B2B pages, not the account page.
    expect(find.text('Tài khoản của tôi'), findsOneWidget);
    await tester.tap(find.text('Trang chủ').last);
    await tester.pumpAndSettle();
    expect(tester.widget<DropdownButtonFormField<String>>(selector).initialValue, second.tenantId);
    expect(session.restored?.account.id, testAccount.id);
  });
  testWidgets('the single association shortcut opens a menu without navigating away', (
    tester,
  ) async {
    final session = FakeSessionGateway()
      ..restored = SessionContext(
        account: testAccount,
        access: resolvedAccess(SystemRole.businessOwner),
      );
    await tester.pumpWidget(
      BizConnectApp(
        authRepository: FakeAuthRepository(),
        accountRepository: FakeAccountRepository(),
        session: session,
        communityRepository: FakeCommunityRepository(values: [first]),
      ),
    );
    await tester.pumpAndSettle();
    final home = find.text('Xin chào, ${testAccount.displayName}');
    expect(home, findsOneWidget);
    await tester.tap(find.byTooltip('Các hiệp hội của tôi'));
    await tester.pumpAndSettle();
    expect(find.byType(CheckedPopupMenuItem<String>), findsOneWidget);
    await tester.tap(find.byType(CheckedPopupMenuItem<String>));
    await tester.pumpAndSettle();
    expect(home, findsOneWidget);
    expect(find.byType(CheckedPopupMenuItem<String>), findsNothing);
  });
}
