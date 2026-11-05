import 'dart:math' as math;

import 'package:bizconnect_mobile/app/router/business_shell.dart';
import 'package:bizconnect_mobile/app/theme/app_colors.dart';
import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/app/theme/appearance.dart';
import 'package:bizconnect_mobile/core/network/json_readers.dart';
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

  Future<ResultPage> _read(String companyId, int page, String section) async {
    expect(companyId, 'company-a');
    expect(page, 1);
    reads.add(section);
    return const ResultPage([], 1, 0);
  }

  @override
  Future<ResultPage> memberships(String companyId, int page) => _read(companyId, page, 'joined');
  @override
  Future<ResultPage> applications(String companyId, int page) => _read(companyId, page, 'requests');
  @override
  Future<ResultPage> invitations(String companyId, int page) => _read(companyId, page, 'invites');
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
        'Membership has one navigation and retains all three routes at $width $brightness',
        (tester) async {
          tester.view.physicalSize = Size(width, 880);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final session = FakeSession();
          final auth = AuthBloc(session: session);
          auth.add(const AuthSessionEstablished(businessSession));
          await auth.stream.firstWhere((state) => state.account != null);
          addTearDown(auth.close);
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
          expect(find.text('Đã tham gia'), findsOneWidget);
          expect(find.text('Yêu cầu đã gửi'), findsOneWidget);
          for (final label in ['Đã tham gia', 'Yêu cầu đã gửi', 'Lời mời']) {
            final finder = find.text(label);
            final text = tester.widget<Text>(finder);
            final button = find
                .ancestor(of: finder, matching: find.byType(AnimatedContainer))
                .first;
            final size = tester.getSize(button);
            final paint = TextPainter(
              text: TextSpan(text: label, style: text.style),
              textDirection: TextDirection.ltr,
              textScaler: const TextScaler.linear(1.5),
            )..layout(maxWidth: size.width - 12);
            expect(size.height, greaterThanOrEqualTo(paint.height + 16), reason: label);
            paint.dispose();
          }
          await tester.drag(find.byType(ListView).first, const Offset(0, 320));
          await tester.pumpAndSettle();
          expect(repository.reads, ['joined', 'joined']);
          expect(find.text('Yêu cầu'), findsNothing);
          expect(find.text('Lời mời'), findsOneWidget);
          expect(find.text('Chưa tham gia hiệp hội nào'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.tap(find.text('Yêu cầu đã gửi'));
          await tester.pumpAndSettle();
          expect(router.routeInformationProvider.value.uri.path, applicationsPath);
          expect(find.text('Chưa có hồ sơ gia nhập'), findsOneWidget);
          await tester.tap(find.text('Lời mời'));
          await tester.pumpAndSettle();
          expect(router.routeInformationProvider.value.uri.path, invitationsPath);
          expect(find.text('Chưa có lời mời'), findsOneWidget);
          await tester.tap(find.text('Đã tham gia'));
          await tester.pumpAndSettle();
          expect(router.routeInformationProvider.value.uri.path, membershipsPath);
          expect(repository.reads, ['joined', 'joined', 'requests', 'invites', 'joined']);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
