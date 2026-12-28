import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/survey_form_bloc.dart';
import 'package:bizconnect_mobile/features/community/presentation/widgets/community_survey_form.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'participation_fake.dart';

SurveyParticipation _survey({
  String status = 'OPEN',
  bool submitted = false,
  bool anonymous = false,
}) => SurveyParticipation.fromJson({
  'surveyId': 'survey-a',
  'title': 'Khảo sát nhu cầu đào tạo',
  'anonymousResponse': anonymous,
  'alreadySubmitted': submitted,
  'status': status,
  if (status == 'CANCELLED') 'cancellationReason': 'Nội dung cần điều chỉnh.',
  if (submitted) 'submittedAt': '2026-12-14T07:30:00Z',
  'questions': [
    if (status == 'OPEN' || submitted)
      for (final index in [1, 2])
        {
          'questionId': 'q$index',
          'questionText': 'Ý kiến $index',
          'questionType': 'TEXT',
          'sortOrder': index,
        },
  ],
  if (submitted)
    'myAnswers': [
      {'questionId': 'q1', 'textValue': 'Học trực tuyến'},
      {'questionId': 'q2', 'textValue': 'Buổi tối'},
    ],
});

void main() {
  late FakeCommunity repository;
  late SurveyFormBloc bloc;

  Future<void> fill(WidgetTester tester, {bool anonymous = false}) async {
    repository = FakeCommunity()..surveyData = _survey(anonymous: anonymous);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('Danh sách khảo sát')),
        ),
        GoRoute(
          path: '/form',
          builder: (_, _) => BlocProvider(
            create: (_) =>
                bloc = SurveyFormBloc(repository, 'tenant-a', 'survey-a')
                  ..add(const SurveyFormLoadRequested()),
            child: const CommunitySurveyForm(),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    router.push('/form');
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Câu trả lời thứ nhất');
    await tester.tap(find.text('Tiếp'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Bản nháp thứ hai');
    await tester.pump();
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.tap(find.text('Gửi câu trả lời'));
    await tester.pumpAndSettle();
    // Sending is final, so it is confirmed on a sheet whose button has the same label.
    await tester.tap(find.text('Gửi câu trả lời').last);
    await tester.pumpAndSettle();
  }

  for (final (status, failure, title) in [
    ('CANCELLED', FailureCategory.notFound, 'Khảo sát đã bị hủy'),
    ('CLOSED', FailureCategory.conflict, 'Khảo sát đã đóng'),
  ]) {
    testWidgets('a $status survey replaces the form, blocks further submission and allows back', (
      tester,
    ) async {
      await fill(tester);
      repository.failure = AppFailure(failure);
      repository.surveyData = _survey(status: status);
      await submit(tester);
      expect(find.text(title), findsOneWidget);
      expect(find.textContaining('Khảo sát không còn nhận phản hồi vì đã'), findsOneWidget);
      if (status == 'CANCELLED') {
        expect(find.textContaining('Nội dung cần điều chỉnh.'), findsOneWidget);
      }
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Gửi câu trả lời'), findsNothing);
      expect(bloc.state.failure, isNull);
      bloc.add(const SurveyFormSetTextRequested('q2', 'Không nhận nữa'));
      bloc.add(const SurveyFormSubmitted());
      await tester.pump();
      expect(bloc.state.answers, isEmpty);
      expect(repository.surveyReads, 2);
      expect(repository.surveyCalls, 1);
      await tester.tap(find.text('Quay lại danh sách'));
      await tester.pumpAndSettle();
      expect(find.text('Danh sách khảo sát'), findsOneWidget);
    });
  }

  for (final anonymous in [false, true]) {
    testWidgets('another device already submitted, anonymous=$anonymous', (tester) async {
      await fill(tester, anonymous: anonymous);
      repository.duplicateSurvey = true;
      repository.surveyData = _survey(submitted: true, anonymous: anonymous);
      await submit(tester);
      expect(find.text('Doanh nghiệp đã trả lời khảo sát này'), findsOneWidget);
      expect(find.text('Đã gửi câu trả lời'), findsNothing);
      expect(find.text('Gửi câu trả lời'), findsNothing);
      expect(find.text('Bản nháp thứ hai'), findsNothing);
      expect(bloc.state.answers, isEmpty);
      expect(bloc.state.survey!.myAnswers.isEmpty, anonymous);
      expect(find.textContaining('14/12/2026 14:30'), anonymous ? findsNothing : findsOneWidget);
      expect(find.text('Học trực tuyến'), anonymous ? findsNothing : findsOneWidget);
      expect(find.text('Buổi tối'), anonymous ? findsNothing : findsOneWidget);
      expect(repository.surveyReads, 2);
      expect(repository.surveyCalls, 1);
    });
  }

  testWidgets('lost connectivity preserves both drafts and the current step without a new GET', (
    tester,
  ) async {
    await fill(tester);
    repository.failure = const AppFailure(FailureCategory.network);
    await submit(tester);
    expect(find.text('Bản nháp thứ hai'), findsOneWidget);
    expect(repository.surveyReads, 1);
    await tester.tap(find.text('Trước'));
    await tester.pumpAndSettle();
    expect(find.text('Câu trả lời thứ nhất'), findsOneWidget);
    await tester.tap(find.text('Tiếp'));
    await tester.pumpAndSettle();
    repository.failure = null;
    await submit(tester);
    expect(find.text('Đã gửi câu trả lời'), findsOneWidget);
    expect(repository.surveyReads, 1);
    expect(repository.surveyCalls, 2);
    expect(repository.sent.map((answer) => answer.textValue), [
      'Câu trả lời thứ nhất',
      'Bản nháp thứ hai',
    ]);
  });

  testWidgets('duplicate receipt with a failed GET offers a read retry, never a second POST', (
    tester,
  ) async {
    await fill(tester);
    repository.duplicateSurvey = true;
    repository.readFailure = const AppFailure(FailureCategory.network);
    await submit(tester);
    expect(find.textContaining('Doanh nghiệp đã trả lời khảo sát.'), findsOneWidget);
    expect(find.text('Gửi câu trả lời'), findsNothing);
    repository.readFailure = null;
    repository.surveyData = _survey(submitted: true);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Học trực tuyến'), findsOneWidget);
    expect(repository.surveyReads, 3);
    expect(repository.surveyCalls, 1);
  });

  testWidgets('a new anonymous response only confirms participation', (tester) async {
    await fill(tester, anonymous: true);
    await submit(tester);
    expect(find.text('Doanh nghiệp đã tham gia khảo sát ẩn danh này.'), findsOneWidget);
    expect(find.textContaining('Hệ thống đã ghi nhận lúc'), findsNothing);
    expect(find.text('Bản nháp thứ hai'), findsNothing);
    expect(repository.surveyReads, 1);
    expect(repository.surveyCalls, 1);
  });

  testWidgets('loss of membership immediately removes the form', (tester) async {
    await fill(tester);
    repository.failure = const AppFailure(FailureCategory.forbidden);
    await submit(tester);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Gửi câu trả lời'), findsNothing);
    expect(find.textContaining('tư cách hội viên'), findsOneWidget);
    expect(bloc.state.answers, isEmpty);
    expect(repository.surveyReads, 1);
  });
}
