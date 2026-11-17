import 'package:bizconnect_mobile/core/bloc/paged_bloc.dart';
import 'package:bizconnect_mobile/app/router/business_shell.dart';
import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/core/widgets/form_screen.dart';
import 'package:bizconnect_mobile/core/widgets/record_widgets.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:bizconnect_mobile/features/community/domain/community_messages.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/presentation/widgets/community_widgets.dart';
import 'package:bizconnect_mobile/features/membership/presentation/widgets/membership_pass.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  void viewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget app(Widget child, {double scale = 2, Brightness brightness = Brightness.light}) =>
      MaterialApp(
        theme: AppTheme.forBrightness(brightness),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
          child: child!,
        ),
        home: child,
      );

  for (final size in [const Size(320, 640), const Size(600, 960)]) {
    for (final brightness in Brightness.values) {
      testWidgets('MOB-UI-REDESIGN cards and controls fit $size at 2x in $brightness', (
        tester,
      ) async {
        viewport(tester, size);
        var taps = 0;
        final scroll = ScrollController();
        addTearDown(scroll.dispose);
        await tester.pumpWidget(
          app(
            Scaffold(
              body: ListView(
                controller: scroll,
                padding: const EdgeInsets.all(16),
                children: [
                  const RecordCard(
                    title: 'Doanh nghiệp phát triển thương mại và công nghệ Việt Nam',
                    status: 'AWAITING_OWNER',
                    children: [
                      RecordFacts(
                        row: {'name': 'Công ty ABC'},
                        fields: {'name': 'Tên doanh nghiệp đã được xác minh'},
                      ),
                    ],
                  ),
                  MembershipPass(
                    associationName: 'Hiệp hội doanh nghiệp thành phố Hồ Chí Minh',
                    statusLabel: 'Chờ phí hội viên',
                    active: false,
                    band: const [
                      PassFacts([('Gói hội viên', 'Gói doanh nghiệp'), ('Thời hạn', '01/11/2027')]),
                    ],
                    stub: TextButton(onPressed: () => taps++, child: const Text('Xem gói')),
                  ),
                  ParticipationViewFilter(
                    label: 'Lọc trạng thái',
                    value: '',
                    options: const {'': 'Tất cả', 'A': 'Đang hiển thị'},
                    onChanged: (_) => taps++,
                  ),
                ],
              ),
            ),
            brightness: brightness,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        scroll.jumpTo(scroll.position.maxScrollExtent);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Xem gói'));
        await tester.pump();
        expect(taps, 1);
        // The filter is one drop-down pill: it shows the current choice and opens the choices.
        final pill = find.ancestor(of: find.text('Tất cả'), matching: find.byType(InkWell));
        expect(tester.getSize(pill).height, greaterThanOrEqualTo(44));
        await tester.tap(find.text('Tất cả'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Đang hiển thị'));
        await tester.pumpAndSettle();
        expect(taps, 2);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('MOB-UI-REDESIGN form retains input and submit above keyboard at 2x', (tester) async {
    viewport(tester, const Size(320, 640));
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetViewInsets);
    final input = TextEditingController();
    addTearDown(input.dispose);
    var submitted = '';
    await tester.pumpWidget(
      app(
        FormScreen(
          title: 'Thông tin doanh nghiệp',
          subtitle: 'Kiểm tra thông tin trước khi lưu.',
          child: Column(
            children: [
              TextField(
                controller: input,
                decoration: const InputDecoration(labelText: 'Tên'),
              ),
              FilledButton(onPressed: () => submitted = input.text, child: const Text('Lưu')),
            ],
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Công ty thử nghiệm');
    await tester.ensureVisible(find.text('Lưu'));
    await tester.tap(find.text('Lưu'));
    expect(submitted, 'Công ty thử nghiệm');
    expect(tester.takeException(), isNull);
  });

  testWidgets('MOB-UI-REDESIGN paged list lazily builds and keeps load-more behavior', (
    tester,
  ) async {
    viewport(tester, const Size(360, 640));
    final requested = <int>[];
    var builds = 0;
    final bloc = PagedBloc<int>((page) async {
      requested.add(page);
      return CommunityPage(List.generate(40, (i) => (page - 1) * 40 + i), 80, page, 40);
    });
    addTearDown(() => bloc.close().ignore());
    bloc.add(PageRefreshRequested());
    await tester.pump();
    await tester.pumpWidget(
      app(
        BlocProvider.value(
          value: bloc,
          child: Scaffold(
            body: PagedListView<int>(
              copy: const CommunityCopy(),
              emptyTitle: 'Trống',
              emptyMessage: 'Không có dữ liệu',
              header: const Text('Danh sách'),
              itemBuilder: (_, item) {
                builds++;
                return SizedBox(height: 80, child: Text('Mục $item'));
              },
            ),
          ),
        ),
        scale: 1,
      ),
    );
    await tester.pumpAndSettle();
    expect(builds, lessThan(40));
    expect(requested, [1]);
    await tester.scrollUntilVisible(find.text('Tải thêm'), 500, maxScrolls: 15);
    await tester.tap(find.text('Tải thêm'));
    await tester.pumpAndSettle();
    expect(requested, [1, 2]);
    expect(bloc.state.items, List.generate(80, (i) => i));
    await tester.scrollUntilVisible(find.text('Mục 79'), 500, maxScrolls: 15);
    expect(find.text('Mục 79'), findsOneWidget);
    expect(find.text('Tải thêm'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Business header moves long actions into a compact overflow menu', (tester) async {
    viewport(tester, const Size(411, 900));
    // Use the shipped typeface for this line-width regression, rather than test Ahem glyphs.
    await tester.runAsync(() async {
      final fonts = FontLoader('Be Vietnam Pro');
      for (final weight in ['Regular', 'Medium', 'SemiBold']) {
        fonts.addFont(rootBundle.load('assets/fonts/bevietnampro/BeVietnamPro-$weight.ttf'));
      }
      await fonts.load();
    });
    final session = FakeSession();
    final auth = AuthBloc(session: session);
    addTearDown(() => auth.close().ignore());
    addTearDown(session.lost.close);
    var calls = 0;
    await tester.pumpWidget(
      app(
        BlocProvider.value(
          value: auth,
          child: ShellScope(
            location: '/memberships',
            child: Builder(
              builder: (context) => Scaffold(
                appBar: businessAppBar(
                  context,
                  AppBar(
                    title: const Text('Hiệp hội & gói'),
                    leading: BackButton(onPressed: () => calls++),
                    actions: [
                      TextButton(onPressed: () => calls++, child: const Text('Bài đăng phù hợp')),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        scale: 1,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.text('Hiệp hội & gói')).height, lessThan(40));
    expect(find.text('Bài đăng phù hợp'), findsNothing);
    expect(find.byKey(const ValueKey('business-header')), findsOneWidget);
    await tester.tap(find.byTooltip('Thao tác trang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bài đăng phù hợp'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    expect(calls, 2);
  });

  testWidgets('MOB-UI-REDESIGN shell header keeps all actions readable at 320 and 2x', (
    tester,
  ) async {
    viewport(tester, const Size(320, 640));
    final session = FakeSession();
    final auth = AuthBloc(session: session);
    addTearDown(() => auth.close().ignore());
    addTearDown(session.lost.close);
    var actions = 0;
    await tester.pumpWidget(
      app(
        BlocProvider.value(
          value: auth,
          child: ShellScope(
            location: '/memberships',
            child: Builder(
              builder: (context) => Scaffold(
                appBar: businessAppBar(
                  context,
                  AppBar(
                    title: const Text('Hiệp hội & gói'),
                    leading: BackButton(onPressed: () => actions++),
                    bottom: PreferredSize(
                      preferredSize: const Size.fromHeight(48),
                      child: OutlinedButton(
                        onPressed: () => actions++,
                        child: const Text('Danh bạ'),
                      ),
                    ),
                    actions: [
                      IconButton(
                        tooltip: 'Tải lại',
                        onPressed: () => actions++,
                        icon: const Icon(Icons.refresh),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Tải lại'));
    expect(actions, 1);
    await tester.tap(find.text('Danh bạ'));
    expect(actions, 2);
    expect(
      tester.getTopLeft(find.byType(BackButton)).dx,
      lessThan(tester.getTopLeft(find.text('Hiệp hội & gói')).dx),
    );
    await tester.tap(find.byType(BackButton));
    expect(actions, 3);
    expect(find.text('Hiệp hội & gói'), findsOneWidget);
    expect(tester.getSize(find.byType(BackButton)), const Size(48, 48));
  });
}
