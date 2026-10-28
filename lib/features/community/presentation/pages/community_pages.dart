import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/widgets/app_ui.dart';
import '../../../../core/widgets/feature_showcase.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../../core/widgets/status_message_view.dart';
import '../../../membership/presentation/membership_routes.dart';
import '../../data/community_repository.dart';
import '../../domain/community_messages.dart';
import '../../domain/community_models.dart';
import '../bloc/community_cubits.dart';
import '../community_routes.dart';
import '../widgets/community_widgets.dart';
import '../widgets/article_content.dart';
import 'news_browser.dart';
import '../../../../app/router/business_shell.dart';

// ── Home ────────────────────────────────────────────────────────────────────────────────

class CommunityHomePage extends StatelessWidget {
  const CommunityHomePage({super.key});

  static const _sections = [
    (
      path: communityNewsPath,
      title: 'Tin tức',
      subtitle: 'Bài viết hiệp hội chia sẻ với doanh nghiệp',
      icon: Icons.article_outlined,
    ),
    (
      path: communitySurveysPath,
      title: 'Khảo sát',
      subtitle: 'Khảo sát đang mở dành cho doanh nghiệp',
      icon: Icons.fact_check_outlined,
    ),
    (
      path: communityVotingPath,
      title: 'Biểu quyết',
      subtitle: 'Phiên biểu quyết doanh nghiệp được tham gia',
      icon: Icons.how_to_vote_outlined,
    ),
    (
      path: communityEventsPath,
      title: 'Sự kiện',
      subtitle: 'Sự kiện, đăng ký và trạng thái tham dự',
      icon: Icons.event_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) => BlocBuilder<CommunityScopeCubit, CommunityScopeState>(
    builder: (context, scope) {
      final cubit = context.read<CommunityScopeCubit>();
      final current = scope.current;
      return Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Cộng đồng'))),
        body: RefreshIndicator(
          onRefresh: cubit.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              const FeatureShowcase(
                title: 'Cùng kết nối. Cùng phát triển.',
                description:
                    'Cập nhật câu chuyện mới, chia sẻ tiếng nói và gặp gỡ cộng đồng doanh nghiệp.',
                icon: Icons.diversity_3_outlined,
                eyebrow: 'Không gian cộng đồng',
              ),
              if (scope.loading) const LinearProgressIndicator(),
              if (scope.failure != null)
                FailureNotice(
                  failure: scope.failure!,
                  message: communityMessage(scope.failure!),
                  onRetry: cubit.load,
                ),
              if (!scope.loading && scope.failure == null && current == null) ...[
                const EmptyNotice(
                  title: 'Doanh nghiệp chưa tham gia hiệp hội nào',
                  message:
                      'Tin tức, khảo sát, biểu quyết và sự kiện hiển thị theo hiệp hội mà doanh nghiệp là hội viên.',
                ),
                FilledButton(
                  onPressed: () => context.go(intakePath),
                  child: const Text('Đăng ký hội viên'),
                ),
              ],
              if (current != null) ...[
                const SectionTitle('Khám phá cộng đồng'),
                for (final (index, section) in _sections.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.s4),
                    child: FeatureLinkCard(
                      icon: section.icon,
                      title: section.title,
                      description: section.subtitle,
                      gold: index.isOdd,
                      delay: Duration(milliseconds: 70 * index),
                      onTap: () => context.push(section.path),
                    ),
                  ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

// ── News ────────────────────────────────────────────────────────────────────────────────

class NewsListPage extends StatelessWidget {
  const NewsListPage({super.key});
  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Tin tức',
    child: (context, association) =>
        NewsBrowser(key: ValueKey(association.tenantId), tenantId: association.tenantId),
  );
}

class NewsDetailPage extends StatelessWidget {
  const NewsDetailPage({super.key, required this.articleId, this.tenantId});
  final String articleId;
  final String? tenantId;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Tin tức',
    child: (context, association) => BlocProvider(
      key: ValueKey('${tenantId ?? association.tenantId}:$articleId'),
      create: (_) => LoadCubit<Article>(() async {
        final repository = context.read<CommunityRepository>();
        final article = await repository.article(tenantId ?? association.tenantId, articleId);
        unawaited(
          repository
              .readArticle(tenantId ?? association.tenantId, articleId)
              .catchError((Object _) {}),
        );
        return article;
      })..load(),
      child: BlocBuilder<LoadCubit<Article>, LoadState<Article>>(
        builder: (context, state) {
          final article = state.data;
          return Scaffold(
            appBar: AppBar(title: const Text('Tin tức')),
            body: ListView(
              padding: const EdgeInsets.all(AppSpacing.screen),
              children: [
                if (state.loading) const LinearProgressIndicator(),
                if (state.failure != null)
                  FailureNotice(
                    failure: state.failure!,
                    message: communityMessage(state.failure!, readerCopy),
                    onRetry: context.read<LoadCubit<Article>>().load,
                  ),
                if (article != null)
                  FadeSlideIn(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Cover first, magazine style: it frames the story before the headline.
                        if (ArticleCoverImage.canShow(article.coverObjectKey)) ...[
                          ArticleCoverImage(
                            tenantId: tenantId ?? association.tenantId,
                            articleId: article.articleId,
                            objectKey: article.coverObjectKey!,
                          ),
                          const SizedBox(height: 20),
                        ],
                        Semantics(
                          header: true,
                          child: Text(
                            article.title,
                            style: AppTypography.brandTitle.copyWith(fontSize: 27, height: 1.25),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(Icons.schedule_rounded, size: 15, color: AppColors.textMuted),
                            const SizedBox(width: 6),
                            Text(when(article.publishedAt), style: AppTypography.caption),
                          ],
                        ),
                        if (article.summary != null && article.summary!.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
                            decoration: BoxDecoration(
                              border: Border(left: BorderSide(color: AppColors.accent, width: 3)),
                            ),
                            child: Text(
                              article.summary!,
                              style: AppTypography.bodyLarge.copyWith(
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        const Divider(height: 1),
                        const SizedBox(height: 14),
                        ArticleContent(
                          article: article,
                          tenantId: tenantId ?? association.tenantId,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

// ── Surveys ─────────────────────────────────────────────────────────────────────────────

class SurveyListPage extends StatefulWidget {
  const SurveyListPage({super.key});
  @override
  State<SurveyListPage> createState() => _SurveyListPageState();
}

class _SurveyListPageState extends State<SurveyListPage> {
  String _view = 'pending';

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Khảo sát',
    child: (context, association) => BlocProvider(
      key: ValueKey('${association.tenantId}:$_view'),
      create: (_) => PagedCubit<SurveySummary>(
        (page) =>
            context.read<CommunityRepository>().surveys(association.tenantId, page, view: _view),
      )..refresh(),
      child: Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Khảo sát'))),
        body: PagedListView<SurveySummary>(
          copy: surveyCopy,
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FeatureShowcase(
                eyebrow: 'Tiếng nói hội viên',
                title: 'Ý kiến của bạn có giá trị.',
                description: 'Chia sẻ góc nhìn để cùng xây dựng cộng đồng doanh nghiệp tốt hơn.',
                icon: Icons.fact_check_outlined,
              ),
              ParticipationViewFilter(
                label: 'Lọc khảo sát',
                value: _view,
                options: const {'pending': 'Cần trả lời', 'submitted': 'Đã trả lời'},
                onChanged: (value) => setState(() => _view = value),
              ),
            ],
          ),
          emptyTitle: _view == 'submitted'
              ? 'Chưa có khảo sát đã trả lời'
              : 'Không có khảo sát cần trả lời',
          emptyMessage: 'Khảo sát hiệp hội dành cho doanh nghiệp sẽ xuất hiện tại đây.',
          itemBuilder: (context, survey) => Card(
            child: ListTile(
              title: Text(survey.title),
              subtitle: Text(
                '${survey.alreadySubmitted ? 'Đã tham gia · ' : ''}${survey.anonymousResponse ? 'Ẩn danh · ' : ''}Hạn trả lời: ${when(survey.closesAt)}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(communitySurveyPath(survey.surveyId)),
            ),
          ),
        ),
      ),
    ),
  );
}

class SurveyResponsePage extends StatelessWidget {
  const SurveyResponsePage({super.key, required this.surveyId, this.tenantId});
  final String surveyId;
  final String? tenantId;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Khảo sát',
    child: (context, association) => BlocProvider(
      key: ValueKey('${tenantId ?? association.tenantId}:$surveyId'),
      create: (_) => SurveyFormCubit(
        context.read<CommunityRepository>(),
        tenantId ?? association.tenantId,
        surveyId,
      )..load(),
      child: const _SurveyForm(),
    ),
  );
}

class _SurveyForm extends StatelessWidget {
  const _SurveyForm();

  @override
  Widget build(BuildContext context) => BlocBuilder<SurveyFormCubit, SurveyFormState>(
    builder: (context, state) {
      final cubit = context.read<SurveyFormCubit>();
      final survey = state.survey;
      if (state.submitted && survey != null) {
        return Scaffold(
          appBar: AppBar(title: const Text('Khảo sát')),
          body: StatusMessageView(
            icon: Icons.check_circle_outline,
            title: 'Đã gửi câu trả lời',
            message:
                '${state.submittedAt == null ? 'Doanh nghiệp đã tham gia khảo sát này.' : 'Hệ thống đã ghi nhận lúc ${when(state.submittedAt)}.'} ${survey.anonymousResponse ? 'Khảo sát ẩn danh: câu trả lời không được lưu kèm tài khoản hay doanh nghiệp.' : 'Câu trả lời được ghi nhận theo doanh nghiệp của bạn.'}',
            actions: [
              FilledButton(
                onPressed: () => context.pop(),
                child: const Text('Về danh sách khảo sát'),
              ),
            ],
          ),
        );
      }
      return Scaffold(
        appBar: AppBar(title: const Text('Khảo sát')),
        body: SafeArea(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              if (state.loading) const LinearProgressIndicator(),
              if (survey == null && state.failure != null)
                FailureNotice(
                  failure: state.failure!,
                  message: communityMessage(state.failure!, surveyCopy),
                  onRetry: cubit.load,
                ),
              if (survey != null) ...[
                Text(survey.title, style: AppTypography.titleLarge),
                const SizedBox(height: AppSpacing.s3),
                if (survey.description != null)
                  Text(survey.description!, style: AppTypography.bodyMedium),
                const SizedBox(height: AppSpacing.s2),
                InlineAlert(
                  message:
                      '${survey.anonymousResponse ? 'Khảo sát ẩn danh: hệ thống không lưu tài khoản hay doanh nghiệp cùng câu trả lời.' : 'Câu trả lời được ghi nhận theo doanh nghiệp của bạn.'} Hạn trả lời: ${when(survey.closesAt)}.',
                ),
                const SizedBox(height: AppSpacing.s4),
                for (final (index, question) in survey.questions.indexed)
                  _QuestionCard(index: index, question: question, state: state),
                if (state.errors.isNotEmpty)
                  const InlineAlert(
                    tone: AlertTone.danger,
                    message: 'Vui lòng hoàn thành các câu được đánh dấu trước khi gửi.',
                  ),
                if (state.failure != null)
                  InlineAlert(
                    tone: AlertTone.danger,
                    message: communityMessage(state.failure!, surveyCopy),
                  ),
                const SizedBox(height: AppSpacing.s3),
                LoadingButton(
                  label: 'Gửi câu trả lời',
                  loading: state.submitting,
                  onPressed: cubit.submit,
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({required this.index, required this.question, required this.state});
  final int index;
  final SurveyQuestion question;
  final SurveyFormState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SurveyFormCubit>();
    final draft = state.answers[question.questionId] ?? const AnswerDraft();
    final error = state.errors[question.questionId];
    final label = '${index + 1}. ${question.questionText}${question.isRequired ? ' *' : ''}';
    final Widget input = switch (question.type) {
      SurveyQuestionType.text => TextFormField(
        initialValue: draft.text,
        minLines: 3,
        maxLines: 6,
        maxLength: 10000,
        decoration: InputDecoration(labelText: 'Câu trả lời', errorText: error),
        onChanged: (value) => cubit.setText(question.questionId, value),
      ),
      SurveyQuestionType.number => TextFormField(
        initialValue: draft.number,
        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
        decoration: InputDecoration(labelText: 'Nhập số', errorText: error),
        onChanged: (value) => cubit.setNumber(question.questionId, value),
      ),
      SurveyQuestionType.rating => Wrap(
        spacing: AppSpacing.s2,
        children: [
          for (final score in ratingScale)
            ChoiceChip(
              label: Text('$score'),
              selected: draft.number == '$score',
              onSelected: (_) => cubit.setNumber(question.questionId, '$score'),
            ),
        ],
      ),
      SurveyQuestionType.singleChoice => RadioGroup<String>(
        groupValue: draft.optionIds.isEmpty ? null : draft.optionIds.first,
        onChanged: (value) => value == null ? null : cubit.selectSingle(question.questionId, value),
        child: Column(
          children: [
            for (final option in question.options)
              RadioListTile<String>(value: option.optionId, title: Text(option.optionText)),
          ],
        ),
      ),
      SurveyQuestionType.multipleChoice => Column(
        children: [
          for (final option in question.options)
            CheckboxListTile(
              value: draft.optionIds.contains(option.optionId),
              title: Text(option.optionText),
              controlAffinity: ListTileControlAffinity.leading,
              onChanged: (checked) =>
                  cubit.toggleMultiple(question.questionId, option.optionId, checked ?? false),
            ),
        ],
      ),
    };
    final hint = switch (question.type) {
      SurveyQuestionType.multipleChoice => 'Có thể chọn nhiều phương án.',
      SurveyQuestionType.rating => 'Thang điểm 1 (thấp) – 5 (cao).',
      _ => null,
    };
    final showsOwnError =
        question.type == SurveyQuestionType.text || question.type == SurveyQuestionType.number;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(label, style: AppTypography.bodySemiBold),
            if (hint != null) Text(hint, style: AppTypography.caption),
            const SizedBox(height: AppSpacing.s2),
            input,
            if (error != null && !showsOwnError)
              Text(
                error,
                style: AppTypography.caption.copyWith(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Voting ──────────────────────────────────────────────────────────────────────────────

class VotingListPage extends StatefulWidget {
  const VotingListPage({super.key});
  @override
  State<VotingListPage> createState() => _VotingListPageState();
}

class _VotingListPageState extends State<VotingListPage> {
  String _view = 'pending';

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Biểu quyết',
    child: (context, association) => BlocProvider(
      key: ValueKey('${association.tenantId}:$_view'),
      create: (_) => PagedCubit<VotingSummary>(
        (page) => context.read<CommunityRepository>().votingSessions(
          association.tenantId,
          page,
          view: _view,
        ),
      )..refresh(),
      child: Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Biểu quyết'))),
        body: PagedListView<VotingSummary>(
          copy: votingCopy,
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FeatureShowcase(
                eyebrow: 'Cùng định hướng',
                title: 'Góp tiếng nói. Tạo thay đổi.',
                description: 'Theo dõi và tham gia các phiên biểu quyết dành cho doanh nghiệp.',
                icon: Icons.how_to_vote_outlined,
              ),
              ParticipationViewFilter(
                label: 'Lọc biểu quyết',
                value: _view,
                options: const {
                  'pending': 'Cần bỏ phiếu',
                  'voted': 'Đã tham gia',
                  'closed': 'Đã kết thúc',
                },
                onChanged: (value) => setState(() => _view = value),
              ),
            ],
          ),
          emptyTitle: 'Chưa có phiên biểu quyết',
          emptyMessage:
              'Danh sách gồm phiên đang mở và lịch sử mà doanh nghiệp đủ điều kiện tham gia.',
          forbiddenView: const EmptyNotice(
            title: 'Biểu quyết chưa khả dụng',
            message:
                'Hiệp hội chưa bật tính năng biểu quyết, hoặc doanh nghiệp chưa có tư cách hội viên phù hợp.',
          ),
          itemBuilder: (context, session) => Card(
            child: ListTile(
              title: Text(session.title),
              subtitle: Text(
                '${session.status == 'OPEN'
                    ? 'Đang mở'
                    : session.status == 'CLOSED'
                    ? 'Đã đóng'
                    : 'Đã hủy'} · Đóng ${when(session.closesAt)}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(communityBallotPath(session.votingSessionId)),
            ),
          ),
        ),
      ),
    ),
  );
}

class BallotPage extends StatelessWidget {
  const BallotPage({super.key, required this.sessionId});
  final String sessionId;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Biểu quyết',
    child: (context, association) => BlocProvider(
      create: (_) =>
          BallotCubit(context.read<CommunityRepository>(), association.tenantId, sessionId)..load(),
      child: const _Ballot(),
    ),
  );
}

class _Ballot extends StatelessWidget {
  const _Ballot();

  Future<void> _confirm(BuildContext context, BallotState state) async {
    final option = state.ballot!.options.firstWhere(
      (o) => o.votingOptionId == state.selectedOptionId,
    );
    final confirmed = await showConfirmSheet(
      context,
      title: 'Xác nhận bỏ phiếu',
      message: 'Bạn chọn: ${option.optionText}. Sau khi bỏ phiếu không thể thay đổi.',
      confirmLabel: 'Bỏ phiếu',
    );
    if (confirmed && context.mounted) await context.read<BallotCubit>().cast();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<BallotCubit, BallotState>(
    builder: (context, state) {
      final cubit = context.read<BallotCubit>();
      final ballot = state.ballot;
      final open = ballot != null && !ballot.hasVoted && ballot.acceptsVotesAt(DateTime.now());
      return Scaffold(
        appBar: AppBar(title: const Text('Biểu quyết')),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            if (state.loading) const LinearProgressIndicator(),
            if (ballot == null && state.failure != null)
              FailureNotice(
                failure: state.failure!,
                message: communityMessage(state.failure!, votingCopy),
                onRetry: cubit.load,
              ),
            if (ballot != null) ...[
              Text(ballot.title, style: AppTypography.titleLarge),
              const SizedBox(height: AppSpacing.s3),
              Text(
                'Mở ${when(ballot.opensAt)} · Đóng ${when(ballot.closesAt)}',
                style: AppTypography.caption,
              ),
              const SizedBox(height: AppSpacing.s3),
              if (ballot.hasVoted)
                const InlineAlert(
                  tone: AlertTone.success,
                  message:
                      'Doanh nghiệp đã bỏ phiếu. Mỗi doanh nghiệp chỉ bỏ một phiếu kín: hệ thống không lưu liên kết giữa doanh nghiệp và phương án đã chọn.',
                ),
              if (state.failure != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s2),
                  child: InlineAlert(
                    tone: state.failure!.category == FailureCategory.conflict
                        ? AlertTone.info
                        : AlertTone.danger,
                    message: communityMessage(state.failure!, votingCopy),
                  ),
                ),
              if (!ballot.hasVoted && !open)
                const InlineAlert(message: 'Phiên không nhận phiếu vào thời điểm này.'),
              const SizedBox(height: AppSpacing.s3),
              Text('Thể lệ biểu quyết', style: AppTypography.titleSmall),
              if (ballot.description?.isNotEmpty == true) Text(ballot.description!),
              const Text('Mỗi doanh nghiệp một phiếu kín. Sau khi gửi không thể đổi lựa chọn.'),
              if (ballot.decisionRule != null)
                Text(
                  'Quy tắc thông qua: ${votingDecisionLabel(ballot.decisionRule!)}${ballot.thresholdPercent == null ? '' : ' (${ballot.thresholdPercent}%)'}.',
                ),
              if (ballot.minimumTurnoutPercent != null)
                Text(
                  'Tỷ lệ tham gia tối thiểu: ${ballot.minimumTurnoutPercent}% doanh nghiệp đủ điều kiện.',
                ),
              const SizedBox(height: AppSpacing.s3),
              RadioGroup<String>(
                groupValue: state.selectedOptionId,
                onChanged: (value) => value == null || !open ? null : cubit.choose(value),
                child: Column(
                  children: [
                    for (final option in ballot.options)
                      RadioListTile<String>(
                        value: option.votingOptionId,
                        title: Text(option.optionText),
                        enabled: open && !state.casting,
                      ),
                  ],
                ),
              ),
              if (open)
                LoadingButton(
                  label: 'Bỏ phiếu',
                  loading: state.casting,
                  onPressed: state.selectedOptionId == null ? null : () => _confirm(context, state),
                ),
              if (state.results != null) _Results(results: state.results!),
              if (state.resultsUnpublished)
                const Padding(
                  padding: EdgeInsets.only(top: AppSpacing.s4),
                  child: Text('Kết quả chưa được hiệp hội công bố.'),
                ),
            ],
          ],
        ),
      );
    },
  );
}

class _Results extends StatelessWidget {
  const _Results({required this.results});
  final VotingResults results;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(top: AppSpacing.s4),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Kết quả đã công bố', style: AppTypography.titleSmall),
          if (results.minimumTurnoutPercent != null)
            Text(
              'Tối thiểu ${results.requiredVotes} / ${results.totalEligible} phiếu (${results.minimumTurnoutPercent}%). '
              '${!results.quorumReached
                  ? 'Chưa đủ tỷ lệ tham gia; kết quả không được công nhận.'
                  : results.recognized
                  ? 'Đã đủ tỷ lệ tham gia.'
                  : 'Kết quả tạm thời; chờ đóng phiên.'}',
            ),
          Text(
            'Đã bỏ phiếu ${results.totalVotesCast} / ${results.totalEligible} đủ điều kiện',
            style: AppTypography.caption,
          ),
          Text('Tỷ lệ tham gia: ${results.turnoutPercentage.toStringAsFixed(1)}%'),
          for (final option in results.options) ...[
            const SizedBox(height: AppSpacing.s2),
            Text(
              '${option.optionText}: ${option.count} phiếu (${option.percentage.toStringAsFixed(1)}%)${results.recognized && results.qualifyingOptionIds.contains(option.id) ? ' · Đạt' : ''}',
            ),
            LinearProgressIndicator(value: (option.percentage / 100).clamp(0, 1)),
          ],
          if (results.decisionRule != null)
            Text(
              'Quy tắc: ${votingDecisionLabel(results.decisionRule!)}. ${results.isTie
                  ? 'Kết quả hòa giữa các phương án nhiều phiếu nhất.'
                  : !results.recognized || results.qualifyingOptionIds.isEmpty
                  ? 'Chưa có phương án đạt.'
                  : '${results.qualifyingOptionIds.length} phương án đạt.'}',
            ),
        ],
      ),
    ),
  );
}
