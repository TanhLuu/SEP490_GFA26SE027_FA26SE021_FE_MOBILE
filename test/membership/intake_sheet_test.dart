import 'dart:async';

import 'package:bizconnect_mobile/app/theme/app_colors.dart';
import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/membership/domain/membership_repository.dart';
import 'package:bizconnect_mobile/features/membership/domain/package_offer.dart';
import 'package:bizconnect_mobile/features/membership/presentation/bloc/association_directory_bloc.dart';
import 'package:bizconnect_mobile/features/membership/presentation/bloc/intake_bloc.dart';
import 'package:bizconnect_mobile/features/membership/presentation/widgets/membership_intake_form.dart';
import 'package:bizconnect_mobile/features/membership/presentation/widgets/membership_intake_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _Repository implements MembershipRepository {
  final searches = <String>[];
  final delayed = <String, Completer<MembershipResultPage<AssociationSummary>>>{};
  final lookups = <String>[];
  final createdFor = <String>[];
  Completer<MembershipOptions>? optionsGate;
  Completer<MembershipApplicationView>? createGate;
  AppFailure? createFailure;
  bool profileFails = false;
  int optionsFailures = 0;
  String firstName = 'Hiệp hội 1';
  final options = MembershipOptions(
    packages: List.generate(
      20,
      (i) => PackageOffer(name: 'Gói ${i + 1}', price: 100000, billingCycle: 'MONTHLY'),
    ),
  );
  String tenant(int i) => '11111111-1111-4111-8111-${i.toString().padLeft(12, '0')}';

  @override
  Future<MembershipResultPage<AssociationSummary>> associationDirectory(
    String? company,
    String term,
    int page,
  ) async {
    searches.add(term);
    final gate = delayed[term];
    if (gate != null) return gate.future;
    return MembershipResultPage(
      List.generate(
        20,
        (i) => AssociationSummary(
          tenantId: tenant(i + 1),
          displayName: i == 0 ? firstName : 'Hiệp hội ${i + 1}',
          shortName: 'HH${i + 1}',
        ),
      ),
      1,
      20,
    );
  }

  @override
  Future<AssociationIdentity> associationIdentity(String tenant) async =>
      const AssociationIdentity();

  @override
  Future<AssociationProfile> readAssociationProfile(String tenant) async {
    if (profileFails) throw const AppFailure(FailureCategory.network);
    return const AssociationProfile(
      description: 'Kết nối và hỗ trợ doanh nghiệp.',
      contactEmail: 'office@example.com',
    );
  }

  @override
  Future<MembershipOptions> packageOptions(String company, String tenant) async {
    lookups.add(tenant);
    if (optionsFailures > 0) {
      optionsFailures--;
      throw const AppFailure(FailureCategory.network);
    }
    return optionsGate?.future ?? options;
  }

  @override
  Future<MembershipApplicationView> startApplication(String company, String tenant) async {
    createdFor.add(tenant);
    if (createFailure != null) throw createFailure!;
    return createGate?.future ??
        const MembershipApplicationView(
          application: MembershipRecord(
            applicationId: 'request-new',
            status: 'SUBMITTED',
            expiresAt: '2027-01-12T16:59:59Z',
          ),
        );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _mount(
  WidgetTester tester,
  _Repository repository, {
  Brightness brightness = Brightness.light,
  double scale = 1,
}) async {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => IntakeBloc(repository, 'company')),
            BlocProvider(
              create: (_) =>
                  AssociationDirectoryBloc(repository, companyId: 'company')
                    ..add(const AssociationDirectoryLoadRequested()),
            ),
          ],
          child: const MembershipIntakeForm(),
        ),
      ),
      GoRoute(
        path: '/memberships/applications/:id',
        builder: (_, _) => const Scaffold(body: Text('Sent request destination')),
      ),
      GoRoute(
        path: '/memberships/applications',
        builder: (_, _) => const Scaffold(body: Text('Sent applications destination')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    RepositoryProvider<MembershipRepository>.value(
      value: repository,
      child: MaterialApp.router(
        theme: AppTheme.forBrightness(brightness),
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester, {String name = 'Hiệp hội 1'}) async {
  await tester.scrollUntilVisible(find.text(name), 150, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => AppColors.use(Brightness.light));

  testWidgets('Typing waits 400 ms and only sends the last term; clearing reloads all', (
    tester,
  ) async {
    final repository = _Repository();
    await _mount(tester, repository);
    final field = find.byType(TextField);
    await tester.enterText(field, 'Hòa');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(field, 'Hòa Bình');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 399));
    expect(repository.searches, ['']);
    await tester.pump(const Duration(milliseconds: 1));
    expect(repository.searches, ['', 'Hòa Bình']);
    await tester.enterText(field, '');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(repository.searches, ['', 'Hòa Bình', '']);
  });

  testWidgets('A slow empty result cannot hide the newer match', (tester) async {
    final repository = _Repository();
    final slow = Completer<MembershipResultPage<AssociationSummary>>();
    repository.delayed['old'] = slow;
    await _mount(tester, repository);
    final field = find.byType(TextField);
    await tester.enterText(field, 'old');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    repository.firstName = 'Hiệp hội Doanh nghiệp Hòa Bình';
    await tester.enterText(field, 'hoa binh');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    slow.complete(const MembershipResultPage([], 1, 0));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(repository.searches, ['', 'old', 'hoa binh']);
    expect(find.text(repository.firstName), findsOneWidget);
  });

  testWidgets('selection opens a sheet and closing preserves search and directory scroll', (
    tester,
  ) async {
    final repository = _Repository();
    await _mount(tester, repository);
    await tester.enterText(find.byType(TextField), 'Hiệp hội');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    final search = tester.widget<TextField>(find.byType(TextField)).controller!;
    final list = tester.widget<ListView>(find.byType(ListView).first);
    list.controller!.jumpTo(280);
    await tester.pumpAndSettle();
    final offset = list.controller!.offset;
    final row = find.text('Hiệp hội 5');
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    final selectedOffset = list.controller!.offset;
    expect(selectedOffset, greaterThanOrEqualTo(offset));
    await _open(tester, name: 'Hiệp hội 5');
    expect(find.byType(MembershipIntakeSheet), findsOneWidget);
    expect(find.text('Kết nối và hỗ trợ doanh nghiệp.'), findsOneWidget);
    expect(repository.createdFor, isEmpty);
    expect(list.controller!.offset, selectedOffset);
    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();
    expect(find.byType(MembershipIntakeSheet), findsNothing);
    expect(search.text, 'Hiệp hội');
    expect(list.controller!.offset, selectedOffset);
    expect(repository.searches, ['', 'Hiệp hội']);
    await _open(tester, name: 'Hiệp hội 6');
    expect(repository.lookups, [repository.tenant(5), repository.tenant(6)]);
    expect(find.text('Gói 1'), findsOneWidget);
  });

  testWidgets('lookup failure is retried within the sheet without creating an application', (
    tester,
  ) async {
    final repository = _Repository()..optionsFailures = 1;
    await _mount(tester, repository);
    await _open(tester);
    expect(find.text('Thử tải lại gói hội viên'), findsOneWidget);
    expect(find.text('Gửi yêu cầu gia nhập'), findsNothing);
    await tester.tap(find.text('Thử tải lại gói hội viên'));
    await tester.pumpAndSettle();
    expect(find.text('Gửi yêu cầu gia nhập'), findsOneWidget);
    expect(repository.lookups, [repository.tenant(1), repository.tenant(1)]);
    expect(repository.createdFor, isEmpty);
  });

  testWidgets('profile failure does not block reviewing offers or sending a request', (
    tester,
  ) async {
    final repository = _Repository()..profileFails = true;
    await _mount(tester, repository);
    await _open(tester);
    expect(find.text('Chưa tải được thông tin hiệp hội.'), findsOneWidget);
    await tester.tap(find.text('Gửi yêu cầu gia nhập'));
    await tester.pumpAndSettle();
    expect(repository.createdFor, isEmpty);
    await tester.tap(find.text('Gửi yêu cầu'));
    await tester.pumpAndSettle();
    expect(repository.createdFor, [repository.tenant(1)]);
    // The request is already with the association: the directory stays, with its review deadline.
    expect(find.byType(MembershipIntakeSheet), findsNothing);
    expect(find.textContaining('trước hết ngày 12/01/2027'), findsOneWidget);
    await tester.tap(find.text('Xem yêu cầu'));
    await tester.pumpAndSettle();
    expect(find.text('Sent request destination'), findsOneWidget);
  });

  testWidgets(
    'loading offers shows progress and an empty offer list retains the original join flow',
    (tester) async {
      final repository = _Repository()..optionsGate = Completer<MembershipOptions>();
      await _mount(tester, repository);
      await tester.tap(find.text('Hiệp hội 1'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(MembershipIntakeSheet), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsWidgets);
      expect(find.text('Gửi yêu cầu gia nhập'), findsNothing);
      repository.optionsGate!.complete(const MembershipOptions());
      await tester.pumpAndSettle();
      expect(find.text('Hiệp hội chưa công bố gói hội viên.'), findsOneWidget);
      expect(find.text('Gửi yêu cầu gia nhập'), findsOneWidget);
      expect(repository.createdFor, isEmpty);
    },
  );

  testWidgets('pending creation blocks duplicate taps and dismissing the sheet', (tester) async {
    final repository = _Repository()..createGate = Completer<MembershipApplicationView>();
    await _mount(tester, repository);
    await _open(tester);
    await tester.tap(find.text('Gửi yêu cầu gia nhập'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gửi yêu cầu'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final close = find.byWidgetPredicate(
      (widget) => widget is IconButton && widget.tooltip == 'Đóng',
    );
    expect(tester.widget<IconButton>(close).onPressed, isNull);
    await tester.tap(find.text('Gửi yêu cầu gia nhập'));
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(repository.createdFor, [repository.tenant(1)]);
    expect(find.byType(MembershipIntakeSheet), findsOneWidget);
    repository.createGate!.complete(
      const MembershipApplicationView(application: MembershipRecord(applicationId: 'request-new')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MembershipIntakeSheet), findsNothing);
    expect(find.text('Xem yêu cầu'), findsOneWidget);
  });

  testWidgets('uncertain creation cannot be submitted again and links to sent applications', (
    tester,
  ) async {
    final repository = _Repository()..createFailure = const AppFailure(FailureCategory.network);
    await _mount(tester, repository);
    await _open(tester);
    await tester.tap(find.text('Gửi yêu cầu gia nhập'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gửi yêu cầu'));
    await tester.pumpAndSettle();
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Gửi yêu cầu gia nhập'),
    );
    expect(button.onPressed, isNull);
    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Xem yêu cầu đã gửi'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Xem yêu cầu đã gửi'));
    await tester.pumpAndSettle();
    expect(find.text('Sent applications destination'), findsOneWidget);
    expect(repository.createdFor, [repository.tenant(1)]);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'sheet keeps its action visible while scrolling at 320px, 2x text and $brightness',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final repository = _Repository()
          ..firstName = 'Hiệp hội kết nối và hỗ trợ doanh nghiệp Việt Nam';
        await _mount(tester, repository, brightness: brightness, scale: 2);
        await _open(tester, name: repository.firstName);
        final button = find.text('Gửi yêu cầu gia nhập');
        final before = tester.getRect(button);
        expect(before.bottom, lessThanOrEqualTo(568));
        final scrollable = find
            .descendant(of: find.byType(MembershipIntakeSheet), matching: find.byType(Scrollable))
            .first;
        await tester.scrollUntilVisible(find.text('Gói 15'), 200, scrollable: scrollable);
        await tester.pumpAndSettle();
        expect(tester.getRect(button), before);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip('Đóng'));
        await tester.pumpAndSettle();
      },
    );
  }
}
