import 'dart:math' as math;

import 'package:bizconnect_mobile/app/router/business_shell.dart';
import 'package:bizconnect_mobile/app/theme/app_colors.dart';
import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/app/theme/appearance.dart';

import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:bizconnect_mobile/features/membership/data/membership_repository.dart';
import 'package:bizconnect_mobile/features/membership/presentation/membership_routes.dart';
import 'package:bizconnect_mobile/features/membership/presentation/pages/membership_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/fakes.dart';

class _Memberships extends Fake implements MembershipRepository {
  final reads = <String>[];

  Future<MembershipResultPage<MembershipRecord>> _read(
    String companyId,
    int page,
    String section,
  ) async {
    expect(companyId, 'company-a');
    expect(page, 1);
    reads.add(section);
    return const MembershipResultPage([], 1, 0);
  }

  @override
  Future<MembershipResultPage<MembershipRecord>> entries(
    String companyId,
    int page, {
    bool applications = false,
    bool invitations = false,
  }) => _read(
    companyId,
    page,
    applications
        ? 'requests'
        : invitations
        ? 'invites'
        : 'joined',
  );
}

double _contrast(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  return (math.max(first, second) + .05) / (math.min(first, second) + .05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AppColors.use(Brightness.light));

  test('Fresh palettes retain readable text and primary actions in both appearances', () {
    for (final brightness in Brightness.values) {
      AppColors.use(brightness);
      for (final pair in [
        (AppColors.textPrimary, AppColors.scaffold),
        (AppColors.textSecondary, AppColors.surface),
        (AppColors.textMuted, AppColors.scaffold),
        (AppColors.textPlaceholder, AppColors.inputFill),
        (AppColors.onPrimary, AppColors.primary),
        (AppColors.textInverse, AppColors.inverse),
        (AppColors.secondaryText, AppColors.secondary),
        (AppColors.successText, AppColors.successSurface),
        (AppColors.warningText, AppColors.warningSurface),
      ]) {
        expect(_contrast(pair.$1, pair.$2), greaterThanOrEqualTo(4.5), reason: '$brightness $pair');
      }
      for (final background in AppColors.membershipGradient) {
        expect(_contrast(AppColors.membershipInk, background), greaterThanOrEqualTo(4.5));
      }
    }
  });

  test('Appearance starts light without replacing saved dark or system choices', () async {
    const storage = FlutterSecureStorage();
    FlutterSecureStorage.setMockInitialValues({});
    final fresh = AppearanceController(storage: storage);
    addTearDown(fresh.dispose);
    expect(fresh.value, ThemeMode.light);
    await fresh.load();
    expect(fresh.value, ThemeMode.light);
    for (final saved in [ThemeMode.dark, ThemeMode.system]) {
      FlutterSecureStorage.setMockInitialValues({'bizconnect.appearance': saved.name});
      final restored = AppearanceController(storage: storage);
      addTearDown(restored.dispose);
      await restored.load();
      expect(restored.value, saved);
    }
  });

  for (final width in [320.0, 430.0]) {
    for (final brightness in Brightness.values) {
      testWidgets(
        'Association list opens the requests and invitations as sub-pages at $width $brightness',
        (tester) async {
          tester.view.physicalSize = Size(width, 880);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final session = FakeSession();
          final auth = AuthBloc(session: session);
          auth.add(const AuthSessionEstablished(businessSession));
          await auth.stream.firstWhere((state) => state.account != null);
          addTearDown(() => auth.close().ignore());
          addTearDown(session.lost.close);
          final repository = _Memberships();
          final router = GoRouter(
            initialLocation: membershipsPath,
            routes: [
              for (final route in [membershipsPath, applicationsPath, invitationsPath])
                GoRoute(
                  path: route,
                  builder: (_, _) => ShellScope(
                    location: route,
                    child: MembershipPage(
                      applications: route == applicationsPath,
                      invitations: route == invitationsPath,
                    ),
                  ),
                ),
            ],
          );
          addTearDown(router.dispose);
          await tester.pumpWidget(
            RepositoryProvider<MembershipRepository>.value(
              value: repository,
              child: BlocProvider.value(
                value: auth,
                child: MaterialApp.router(
                  theme: AppTheme.forBrightness(brightness),
                  routerConfig: router,
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)),
                    child: child!,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          // Design D: one large title, no segmented control; '+ Tham gia' opens the other lists.
          expect(find.text('Hiệp hội'), findsOneWidget);
          expect(find.text('Đã tham gia'), findsNothing);
          expect(find.text('Chưa tham gia hiệp hội nào'), findsOneWidget);
          expect(repository.reads.toSet(), {'joined', 'invites'});
          await tester.tap(find.text('Tham gia'));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Yêu cầu đã gửi'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Yêu cầu đã gửi'));
          await tester.pumpAndSettle();
          expect(find.text('Chưa có hồ sơ gia nhập'), findsOneWidget);
          expect(find.byType(BackButton), findsOneWidget);
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Tham gia'));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Lời mời đã nhận'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Lời mời đã nhận'));
          await tester.pumpAndSettle();
          expect(find.text('Chưa có lời mời'), findsOneWidget);
          expect(repository.reads, containsAll(['requests', 'invites']));
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
