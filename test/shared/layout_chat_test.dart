import 'package:bizconnect_mobile/core/network/request_cancellation.dart';
import 'package:bizconnect_mobile/features/ai_assistant/data/assistant_mapping.dart';
import 'dart:async';

import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/app/router/business_shell.dart';
import 'package:bizconnect_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:bizconnect_mobile/features/community/domain/community_repository.dart';
import 'package:bizconnect_mobile/features/company/domain/verification_case_view.dart';
import 'package:bizconnect_mobile/features/company/domain/verification_repository.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/community_blocs.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/json_readers.dart';
import 'package:bizconnect_mobile/features/ai_assistant/data/assistant_repository.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/bloc/assistant_bloc.dart';
import 'package:bizconnect_mobile/features/ai_assistant/presentation/assistant_page.dart';
import 'package:bizconnect_mobile/features/membership/presentation/widgets/membership_sections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/fakes.dart';

/// No open verification request, so the shell shows no required-documents dialog.
class NoVerificationRequests implements VerificationRepository {
  @override
  Future<List<VerificationCaseView>> caseViews(String companyId) async => const [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class HeaderCommunity implements CommunityRepository {
  HeaderCommunity([this.joined = const []]);
  final List<CommunityAssociation> joined;
  @override
  Future<List<CommunityAssociation>> associations(String companyId) async => joined;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class ChatRepository implements AssistantRepository {
  void Function(AssistantReadingProgress)? reading;
  Completer<Json>? response;
  AssistantAllowance quota = const AssistantAllowance(2000, 100, 100, true);
  final questions = <String>[];
  List<AssistantDocument> availableDocuments = const [
    AssistantDocument('a', 'Quy chế A', 1),
    AssistantDocument('b', 'Quy chế B', 1),
  ];
  @override
  Future<List<AssistantDocument>> documents(
    String company,
    String tenant, {
    RequestCancellation? cancellation,
  }) async => availableDocuments;
  @override
  Future<AssistantPolicy> policy(
    String company,
    String tenant, {
    RequestCancellation? cancellation,
  }) async => assistantPolicyFromJson({'disclaimer': 'Đối chiếu tài liệu chính thức.'});
  @override
  Future<AssistantAllowance> allowance(
    String company,
    String tenant, {
    RequestCancellation? cancellation,
  }) async => quota;
  @override
  Future<String> create(String company, String tenant, {RequestCancellation? cancellation}) async =>
      'conversation';
  @override
  Future<AssistantAnswer> answer(
    String company,
    String tenant,
    String conversation,
    String message,
    String id, {
    List<String>? documentIds,
    void Function(String text)? onDelta,
    void Function(AssistantReadingProgress progress)? onProgress,
    RequestCancellation? cancellation,
  }) {
    reading = onProgress;
    questions.add(message);
    return (response?.future ??
            Future.value({
              'status': 'SUCCEEDED',
              'content': 'Bạn có quyền lợi theo gói hội viên.',
              'disclaimer': 'Đối chiếu tài liệu chính thức.',
              'citations': [
                {'title': 'Điều lệ hội viên', 'excerpt': 'Quyền lợi có hiệu lực trong kỳ.'},
              ],
            }))
        .then(assistantAnswerFromJson);
  }

  @override
  Future<void> deactivate(
    String company,
    String tenant,
    String conversation, {
    RequestCancellation? cancellation,
  }) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  void viewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget app(Widget child, {double scale = 1, Brightness brightness = Brightness.light}) =>
      MaterialApp(
        theme: AppTheme.forBrightness(brightness),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: child,
      );
  Future<AssistantBloc> chat(
    WidgetTester tester,
    ChatRepository repository, {
    double scale = 1,
  }) async {
    final bloc = AssistantBloc(repository, 'company', 'tenant');
    addTearDown(() => bloc.close().ignore());
    bloc.add(AssistantLoadPolicyRequested());
    await tester.pump();
    await tester.pumpWidget(
      app(
        BlocProvider.value(
          value: bloc,
          child: const AssistantChatView(associationName: 'Hiệp hội Doanh nghiệp Việt Nam'),
        ),
        scale: scale,
      ),
    );
    await tester.pumpAndSettle();
    return bloc;
  }

  testWidgets('AI composer stays at bottom and quota/policy open only on demand', (tester) async {
    viewport(tester, const Size(411, 900));
    await chat(tester, ChatRepository());
    expect(find.text('Tôi có thể giúp gì?'), findsOneWidget);
    expect(find.text('Đối chiếu tài liệu chính thức.'), findsNothing);
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('assistant-composer'))).dy,
      greaterThan(650),
    );
    await tester.tap(find.text('AI có thể sai · Thông tin & hạn mức'));
    await tester.pumpAndSettle();
    expect(find.text('Đối chiếu tài liệu chính thức.'), findsOneWidget);
    expect(find.text('Còn 100/100 lượt hỏi tháng này'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AI composer remains visible above keyboard at 320 and 2x', (tester) async {
    viewport(tester, const Size(320, 640));
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    addTearDown(tester.view.resetViewInsets);
    await chat(tester, ChatRepository(), scale: 2);
    expect(
      tester.getBottomLeft(find.byKey(const ValueKey('assistant-send'))).dy,
      lessThanOrEqualTo(400),
    );
    await tester.enterText(find.byType(TextField), 'Quyền lợi của tôi?');
    await tester.pump();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('AI send prevents duplicate request and preserves message, source, disclaimer', (
    tester,
  ) async {
    viewport(tester, const Size(411, 900));
    final repository = ChatRepository()..response = Completer<Json>();
    await chat(tester, repository);
    await tester.enterText(find.byType(TextField), 'Quyền lợi của tôi?');
    await tester.tap(find.byKey(const ValueKey('assistant-send')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('assistant-send')));
    expect(repository.questions, ['Quyền lợi của tôi?']);
    repository.response!.complete({
      'status': 'SUCCEEDED',
      'content': 'Quyền lợi đã được kích hoạt.',
      'disclaimer': 'Đối chiếu tài liệu chính thức.',
      'citations': [
        {'title': 'Điều lệ hội viên', 'excerpt': 'Quyền lợi trong kỳ.'},
      ],
    });
    await tester.pumpAndSettle();
    expect(find.text('Quyền lợi của tôi?'), findsOneWidget);
    expect(find.text('Quyền lợi đã được kích hoạt.'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    expect(find.text('Điều lệ hội viên'), findsNothing);
    await tester.tap(find.text('Tài liệu tham khảo (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Điều lệ hội viên'), findsOneWidget);
    expect(find.text('Quyền lợi trong kỳ.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('AI có thể sai · Thông tin & hạn mức'));
    await tester.tap(find.text('AI có thể sai · Thông tin & hạn mức'));
    await tester.pumpAndSettle();
    expect(find.text('Đối chiếu tài liệu chính thức.'), findsOneWidget);
    await tester.tap(find.text('Cuộc trò chuyện mới'));
    await tester.pumpAndSettle();
    expect(find.text('Tôi có thể giúp gì?'), findsOneWidget);
    expect(find.text('Quyền lợi của tôi?'), findsNothing);
  });

  testWidgets('AI shell keeps bottom navigation, composer and a clean header', (tester) async {
    viewport(tester, const Size(411, 900));
    final session = FakeSession();
    final auth = AuthBloc(session: session);
    addTearDown(() => auth.close().ignore());
    addTearDown(session.lost.close);
    final authenticated = auth.stream.firstWhere(
      (state) => state.status == AuthStatus.authenticated,
    );
    auth.add(const AuthSessionEstablished(businessSession));
    await authenticated;
    final assistant = AssistantBloc(ChatRepository(), 'company-a', 'tenant-a');
    addTearDown(() => assistant.close().ignore());
    assistant.add(AssistantLoadPolicyRequested());
    await tester.pump();
    final router = GoRouter(
      initialLocation: BusinessRoutePaths.assistant,
      routes: [
        ShellRoute(
          builder: (_, state, child) => BusinessShell(location: state.uri.path, child: child),
          routes: [
            GoRoute(
              path: BusinessRoutePaths.assistant,
              builder: (_, _) => const AssistantChatView(associationName: 'Hiệp hội doanh nghiệp'),
            ),
            GoRoute(
              path: '/home',
              builder: (_, _) => const Scaffold(body: Text('Trang chủ doanh nghiệp')),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<CommunityRepository>.value(value: HeaderCommunity()),
          RepositoryProvider<VerificationRepository>.value(value: NoVerificationRequests()),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: auth),
            BlocProvider.value(value: assistant),
          ],
          child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final navigation = find.byKey(const ValueKey('business-bottom-navigation'));
    expect(navigation, findsOneWidget);
    expect(
      tester.getBottomLeft(find.byKey(const ValueKey('assistant-composer'))).dy,
      lessThanOrEqualTo(tester.getTopLeft(navigation).dy),
    );
    expect(find.byIcon(Icons.edit_square), findsNothing);
    expect(tester.takeException(), isNull);
    // Typing still gives the keyboard space; dismissing it restores navigation.
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    await tester.pumpAndSettle();
    expect(navigation, findsNothing);
    tester.view.viewInsets = const FakeViewPadding();
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(navigation, findsOneWidget);
    await tester.tap(find.text('Hôm nay'));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/home');
    expect(find.text('Trang chủ doanh nghiệp'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AI uncertain retry keeps the failed turn; exhausted quota blocks a new question', (
    tester,
  ) async {
    viewport(tester, const Size(411, 900));
    final repository = ChatRepository()..response = Completer<Json>();
    await chat(tester, repository);
    await tester.enterText(find.byType(TextField), 'Hỏi về hội viên');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('assistant-send')));
    await tester.pump();
    repository.response!.completeError(const AppFailure(FailureCategory.network));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    expect(find.text('Hỏi về hội viên'), findsOneWidget);
    repository.quota = const AssistantAllowance(2000, 100, 0, true);
    // Refresh the existing policy/allowance without making another answer request.
    final context = tester.element(find.byType(AssistantChatView));
    context.read<AssistantBloc>().add(AssistantLoadPolicyRequested());
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextButton>(find.widgetWithText(TextButton, 'Kiểm tra lại câu hỏi')).onPressed,
      isNotNull,
    );
    await tester.enterText(find.byType(TextField), 'Một câu hỏi mới');
    await tester.pump();
    expect(
      tester.widget<IconButton>(find.byKey(const ValueKey('assistant-send'))).onPressed,
      isNull,
    );
    expect(repository.questions, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  for (final brightness in Brightness.values) {
    testWidgets('Membership sections show one area and keep actions at 2x $brightness', (
      tester,
    ) async {
      viewport(tester, const Size(320, 640));
      var purchases = 0;
      await tester.pumpWidget(
        app(
          Scaffold(
            body: ListView(
              children: [
                MembershipSections(
                  overview: const [Text('Quyền lợi hiện tại')],
                  packages: [
                    TextButton(onPressed: () => purchases++, child: const Text('Xem gói mới')),
                  ],
                  history: const [Text('Các kỳ đã mua')],
                ),
              ],
            ),
          ),
          scale: 2,
          brightness: brightness,
        ),
      );
      expect(find.text('Quyền lợi hiện tại'), findsOneWidget);
      expect(find.text('Xem gói mới'), findsNothing);
      await tester.tap(find.text('Gói hội viên'));
      await tester.pump();
      await tester.tap(find.text('Xem gói mới'));
      expect(purchases, 1);
      await tester.tap(find.text('Lịch sử'));
      await tester.pump();
      expect(find.text('Các kỳ đã mua'), findsOneWidget);
      expect(find.text('Quyền lợi hiện tại'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Association space segments navigate between community pages', (tester) async {
    viewport(tester, const Size(411, 900));
    final session = FakeSession();
    final auth = AuthBloc(session: session);
    addTearDown(() => auth.close().ignore());
    addTearDown(session.lost.close);
    final router = GoRouter(
      initialLocation: '/community/news',
      routes: [
        for (final (path, label) in [
          ('/community/news', 'Tin tức'),
          ('/community/surveys', 'Khảo sát'),
        ])
          GoRoute(
            path: path,
            builder: (_, _) => ShellScope(
              location: path,
              child: Builder(
                builder: (context) => Scaffold(
                  appBar: businessAppBar(context, AppBar(title: Text(label))),
                  body: Text('Nội dung $label'),
                ),
              ),
            ),
          ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => CommunityScopeBloc(
          HeaderCommunity(const [
            CommunityAssociation(
              tenantId: 'tenant-a',
              name: 'Hiệp hội Doanh nghiệp Hòa Bình',
              membershipStatus: 'ACTIVE',
            ),
          ]),
          'company-a',
        )..add(CommunityScopeLoadRequested()),
        child: BlocProvider.value(
          value: auth,
          child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Design D: the association's colored header, news under "Bản tin" of the segmented control.
    expect(find.text('Hiệp hội Doanh nghiệp Hòa Bình'), findsOneWidget);
    expect(find.text('Bản tin'), findsOneWidget);
    expect(find.text('Khảo sát'), findsOneWidget);
    expect(find.byKey(const ValueKey('business-header')), findsOneWidget);
    await tester.tap(find.text('Khảo sát'));
    await tester.pumpAndSettle();
    expect(find.text('Nội dung Khảo sát'), findsOneWidget);
    expect(router.routeInformationProvider.value.uri.path, '/community/surveys');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pending payment becomes visible when terms arrive after loading', (tester) async {
    viewport(tester, const Size(411, 900));
    Widget surface(bool pending) => app(
      Scaffold(
        body: MembershipSections(
          key: const ValueKey('membership-sections'),
          needsPayment: pending,
          overview: const [Text('Quyền lợi hiện tại')],
          packages: const [Text('Khoản chờ thanh toán')],
          history: const [Text('Các kỳ đã mua')],
        ),
      ),
    );
    await tester.pumpWidget(surface(false));
    expect(find.text('Quyền lợi hiện tại'), findsOneWidget);
    await tester.pumpWidget(surface(true));
    expect(find.text('Khoản chờ thanh toán'), findsOneWidget);
    expect(find.text('Quyền lợi hiện tại'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
