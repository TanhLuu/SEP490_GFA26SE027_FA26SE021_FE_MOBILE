// Community & Event service DTOs (community-event-service, camelCase JSON) as read by the
// BUSINESS_OWNER participant surface. Timestamps are UTC ISO-8601; parsing fails closed.
import '../../../core/error/app_failure.dart';

Map<String, dynamic> _map(Object? value) {
  if (value is! Map) throw const AppFailure(FailureCategory.unexpected);
  return Map<String, dynamic>.from(value);
}

List<Map<String, dynamic>> _list(Object? value) {
  if (value is! List) throw const AppFailure(FailureCategory.unexpected);
  return value.map(_map).toList();
}

String _string(Map<String, dynamic> row, String key) {
  final value = row[key];
  if (value is! String) throw const AppFailure(FailureCategory.unexpected);
  return value;
}

String? _optional(Map<String, dynamic> row, String key) {
  final value = row[key];
  return value is String && value.isNotEmpty ? value : null;
}

DateTime? _date(Map<String, dynamic> row, String key) {
  final value = row[key];
  return value is String ? DateTime.tryParse(value) : null;
}

DateTime _requiredDate(Map<String, dynamic> row, String key) =>
    _date(row, key) ?? (throw const AppFailure(FailureCategory.unexpected));

int _int(Map<String, dynamic> row, String key) {
  final value = row[key];
  if (value is! num) throw const AppFailure(FailureCategory.unexpected);
  return value.toInt();
}

bool _bool(Map<String, dynamic> row, String key) => row[key] == true;

/// `PageResult<T>` of every Community list endpoint.
final class CommunityPage<T> {
  const CommunityPage(this.items, this.totalCount, this.page, this.pageSize);

  factory CommunityPage.fromJson(Object? value, T Function(Map<String, dynamic>) item) {
    final row = _map(value);
    return CommunityPage(
      _list(row['items']).map(item).toList(),
      _int(row, 'totalCount'),
      _int(row, 'page'),
      _int(row, 'pageSize'),
    );
  }

  final List<T> items;
  final int totalCount;
  final int page;
  final int pageSize;
}

/// An association the authenticated Company holds a Membership in (Company & Membership data).
final class CommunityAssociation {
  const CommunityAssociation({
    required this.tenantId,
    required this.name,
    required this.membershipStatus,
  });

  final String tenantId;
  final String name;
  final String membershipStatus;
}

// ── Content ─────────────────────────────────────────────────────────────────────────────

final class ArticleSummary {
  const ArticleSummary({
    required this.articleId,
    required this.title,
    this.summary,
    this.publishedAt,
    this.coverObjectKey,
  });

  factory ArticleSummary.fromJson(Map<String, dynamic> row) => ArticleSummary(
    articleId: _string(row, 'articleId'),
    title: _string(row, 'title'),
    summary: _optional(row, 'summary'),
    publishedAt: _date(row, 'publishedAt'),
    coverObjectKey: _optional(row, 'coverObjectKey'),
  );

  final String articleId;
  final String title;
  final String? summary;
  final DateTime? publishedAt;

  /// Stored image chosen as the cover; the feed shows it as the card's thumbnail.
  final String? coverObjectKey;
}

final class ArticleMedia {
  const ArticleMedia({required this.mediaType, this.fileName, this.externalUrl, this.objectKey});

  factory ArticleMedia.fromJson(Map<String, dynamic> row) => ArticleMedia(
    mediaType: _string(row, 'mediaType'),
    fileName: _optional(row, 'fileName'),
    externalUrl: _optional(row, 'externalUrl'),
    objectKey: _optional(row, 'objectKey'),
  );

  final String mediaType;
  final String? fileName;
  final String? externalUrl;
  final String? objectKey;

  /// Open HTTPS video links externally; stored files use the authenticated reader endpoint.
  bool get isSafeLink =>
      mediaType == 'VIDEO_LINK' && (externalUrl?.startsWith('https://') ?? false);
}

final class Article {
  const Article({
    required this.articleId,
    required this.title,
    required this.body,
    this.bodyFormat = "TEXT",
    this.coverObjectKey,
    this.summary,
    this.publishedAt,
    this.media = const [],
  });

  factory Article.fromJson(Object? value) {
    final row = _map(value);
    return Article(
      articleId: _string(row, 'articleId'),
      title: _string(row, 'title'),
      body: _string(row, 'body'),
      bodyFormat: _optional(row, 'bodyFormat') ?? 'TEXT',
      coverObjectKey: _optional(row, 'coverObjectKey'),
      summary: _optional(row, 'summary'),
      publishedAt: _date(row, 'publishedAt'),
      media: _list(row['media'] ?? const []).map(ArticleMedia.fromJson).toList(),
    );
  }

  final String articleId;
  final String title;
  final String body;
  final String bodyFormat;
  final String? coverObjectKey;
  final String? summary;
  final DateTime? publishedAt;
  final List<ArticleMedia> media;
}

// ── Surveys ─────────────────────────────────────────────────────────────────────────────

enum SurveyQuestionType {
  singleChoice('SINGLE_CHOICE'),
  multipleChoice('MULTIPLE_CHOICE'),
  text('TEXT'),
  rating('RATING'),
  number('NUMBER');

  const SurveyQuestionType(this.code);
  final String code;

  static SurveyQuestionType parse(String code) => values.firstWhere(
    (type) => type.code == code,
    orElse: () => throw const AppFailure(FailureCategory.unexpected),
  );
}

final class SurveySummary {
  const SurveySummary({
    required this.surveyId,
    required this.title,
    required this.anonymousResponse,
    this.alreadySubmitted = false,
    this.closesAt,
  });

  factory SurveySummary.fromJson(Map<String, dynamic> row) => SurveySummary(
    surveyId: _string(row, 'surveyId'),
    title: _string(row, 'title'),
    anonymousResponse: _bool(row, 'anonymousResponse'),
    alreadySubmitted: row['alreadySubmitted'] == true,
    closesAt: _date(row, 'closesAt'),
  );

  final String surveyId;
  final String title;
  final bool anonymousResponse;
  final bool alreadySubmitted;
  final DateTime? closesAt;
}

final class SurveyOption {
  const SurveyOption(this.optionId, this.optionText);
  final String optionId;
  final String optionText;
}

final class SurveyQuestion {
  const SurveyQuestion({
    required this.questionId,
    required this.questionText,
    required this.type,
    required this.isRequired,
    this.options = const [],
  });

  factory SurveyQuestion.fromJson(Map<String, dynamic> row) {
    final options = _list(row['options'] ?? const [])
      ..sort((a, b) => _int(a, 'sortOrder').compareTo(_int(b, 'sortOrder')));
    return SurveyQuestion(
      questionId: _string(row, 'questionId'),
      questionText: _string(row, 'questionText'),
      type: SurveyQuestionType.parse(_string(row, 'questionType')),
      isRequired: _bool(row, 'isRequired'),
      options: [
        for (final option in options)
          SurveyOption(_string(option, 'optionId'), _string(option, 'optionText')),
      ],
    );
  }

  final String questionId;
  final String questionText;
  final SurveyQuestionType type;
  final bool isRequired;
  final List<SurveyOption> options;
}

/// Participant view of an OPEN survey (`GET surveys/{id}/participation`).
final class SurveyParticipation {
  const SurveyParticipation({
    required this.surveyId,
    required this.title,
    required this.anonymousResponse,
    this.alreadySubmitted = false,
    required this.questions,
    this.description,
    this.closesAt,
  });

  factory SurveyParticipation.fromJson(Object? value) {
    final row = _map(value);
    final questions = _list(row['questions'])
      ..sort((a, b) => _int(a, 'sortOrder').compareTo(_int(b, 'sortOrder')));
    return SurveyParticipation(
      surveyId: _string(row, 'surveyId'),
      title: _string(row, 'title'),
      description: _optional(row, 'description'),
      anonymousResponse: _bool(row, 'anonymousResponse'),
      alreadySubmitted: row['alreadySubmitted'] == true,
      closesAt: _date(row, 'closesAt'),
      questions: questions.map(SurveyQuestion.fromJson).toList(),
    );
  }

  final String surveyId;
  final String title;
  final String? description;
  final bool anonymousResponse;
  final bool alreadySubmitted;
  final DateTime? closesAt;
  final List<SurveyQuestion> questions;
}

/// One answer as sent to `POST surveys/{id}/responses`; exactly one value kind per question type.
final class SurveyAnswer {
  const SurveyAnswer.text(this.questionId, String value)
    : textValue = value,
      numberValue = null,
      optionIds = null;
  const SurveyAnswer.number(this.questionId, num value)
    : textValue = null,
      numberValue = value,
      optionIds = null;
  const SurveyAnswer.options(this.questionId, List<String> ids)
    : textValue = null,
      numberValue = null,
      optionIds = ids;

  final String questionId;
  final String? textValue;
  final num? numberValue;
  final List<String>? optionIds;

  Map<String, Object> toJson() => {
    'questionId': questionId,
    'textValue': ?textValue,
    'numberValue': ?numberValue,
    'optionIds': ?optionIds,
  };
}

// ── Voting ──────────────────────────────────────────────────────────────────────────────

final class VotingSummary {
  const VotingSummary({
    required this.votingSessionId,
    required this.title,
    required this.status,
    required this.closesAt,
  });

  factory VotingSummary.fromJson(Map<String, dynamic> row) => VotingSummary(
    votingSessionId: _string(row, 'votingSessionId'),
    title: _string(row, 'title'),
    status: _string(row, 'status'),
    closesAt: _requiredDate(row, 'closesAt'),
  );

  final String votingSessionId;
  final String title;
  final String status;
  final DateTime closesAt;
}

final class VotingOption {
  const VotingOption(this.votingOptionId, this.optionText);
  final String votingOptionId;
  final String optionText;
}

/// The Company's own view of a session. The Backend resolves the representing Membership; the
/// client never sends or sees a Membership ID.
final class VotingParticipation {
  const VotingParticipation({
    required this.votingSessionId,
    required this.title,
    required this.status,
    required this.hasVoted,
    required this.opensAt,
    required this.closesAt,
    required this.options,
    this.description,
    this.decisionRule,
    this.thresholdPercent,
    this.minimumTurnoutPercent,
  });

  factory VotingParticipation.fromJson(Object? value) {
    final row = _map(value);
    final options = _list(row['options'])
      ..sort((a, b) => _int(a, 'sortOrder').compareTo(_int(b, 'sortOrder')));
    return VotingParticipation(
      votingSessionId: _string(row, 'votingSessionId'),
      title: _string(row, 'title'),
      status: _string(row, 'status'),
      hasVoted: _bool(row, 'hasVoted'),
      description: row['description'] as String?,
      decisionRule: row['decisionRule'] as String?,
      thresholdPercent: (row['thresholdPercent'] as num?)?.toDouble(),
      minimumTurnoutPercent: (row['minimumTurnoutPercent'] as num?)?.toDouble(),
      opensAt: _requiredDate(row, 'opensAt'),
      closesAt: _requiredDate(row, 'closesAt'),
      options: [
        for (final option in options)
          VotingOption(_string(option, 'votingOptionId'), _string(option, 'optionText')),
      ],
    );
  }

  final String votingSessionId;
  final String title;
  final String status;
  final bool hasVoted;
  final String? description, decisionRule;
  final double? thresholdPercent, minimumTurnoutPercent;
  final DateTime opensAt;
  final DateTime closesAt;
  final List<VotingOption> options;

  bool acceptsVotesAt(DateTime now) =>
      status == 'OPEN' && !now.isBefore(opensAt) && now.isBefore(closesAt);

  VotingParticipation voted() => VotingParticipation(
    votingSessionId: votingSessionId,
    title: title,
    status: status,
    hasVoted: true,
    description: description,
    decisionRule: decisionRule,
    thresholdPercent: thresholdPercent,
    minimumTurnoutPercent: minimumTurnoutPercent,
    opensAt: opensAt,
    closesAt: closesAt,
    options: options,
  );
}

final class VotingOptionResult {
  const VotingOptionResult(this.optionText, this.count, this.percentage, {this.id = ''});
  final String id;
  final String optionText;
  final int count;
  final double percentage;
}

/// Aggregate tallies only; the contract carries no voter identity.
final class VotingResults {
  const VotingResults({
    required this.totalEligible,
    required this.totalVotesCast,
    required this.options,
    this.minimumTurnoutPercent,
    this.requiredVotes = 0,
    this.quorumReached = true,
    this.recognized = false,
    this.turnoutPercentage = 0,
    this.decisionRule,
    this.qualifyingOptionIds = const [],
    this.isTie = false,
  });

  factory VotingResults.fromJson(Object? value) {
    final row = _map(value);
    final decision = row['decision'] is Map ? _map(row['decision']) : null;
    return VotingResults(
      totalEligible: _int(row, 'totalEligible'),
      totalVotesCast: _int(row, 'totalVotesCast'),
      minimumTurnoutPercent: (row['minimumTurnoutPercent'] as num?)?.toDouble(),
      requiredVotes: (row['requiredVotes'] as num?)?.toInt() ?? 0,
      quorumReached: row['quorumReached'] == true,
      recognized: row['recognized'] == true,
      turnoutPercentage: (row['turnoutPercentage'] as num?)?.toDouble() ?? 0,
      decisionRule: decision?['rule'] as String?,
      qualifyingOptionIds: (decision?['qualifyingOptionIds'] as List?)?.cast<String>() ?? const [],
      isTie: decision?['isTie'] == true,
      options: [
        for (final option in _list(row['options']))
          VotingOptionResult(
            _string(option, 'optionText'),
            _int(option, 'count'),
            (option['percentage'] as num?)?.toDouble() ?? 0,
            id: _string(option, 'votingOptionId'),
          ),
      ],
    );
  }

  final int totalEligible;
  final int totalVotesCast;
  final double? minimumTurnoutPercent;
  final int requiredVotes;
  final bool quorumReached;
  final bool recognized;
  final double turnoutPercentage;
  final String? decisionRule;
  final List<String> qualifyingOptionIds;
  final bool isTie;
  final List<VotingOptionResult> options;
}

String votingDecisionLabel(String rule) => switch (rule) {
  'NONE' => 'Chỉ thống kê kết quả',
  'HIGHEST_VOTES' => 'Phương án nhiều phiếu nhất',
  'SIMPLE_MAJORITY' => 'Quá bán (trên 50%)',
  'SUPERMAJORITY_PERCENT' => 'Đạt tỷ lệ quy định',
  _ => rule,
};

/// An association notice as its recipient sees it (`/my-notices`). Important notices are pinned
/// by the Backend order; [readAt] is the first opening.
final class MemberNotice {
  const MemberNotice({
    required this.noticeId,
    required this.tenantId,
    required this.title,
    required this.body,
    required this.important,
    required this.deliveredAt,
    this.readAt,
  });

  factory MemberNotice.fromJson(Map<String, dynamic> row) => MemberNotice(
    noticeId: _string(row, 'noticeId'),
    tenantId: _string(row, 'tenantId'),
    title: _string(row, 'title'),
    body: _string(row, 'body'),
    important: row['priority'] == 'IMPORTANT',
    deliveredAt: _requiredDate(row, 'deliveredAt'),
    readAt: _date(row, 'readAt'),
  );

  final String noticeId;
  final String tenantId;
  final String title;
  final String body;
  final bool important;
  final DateTime deliveredAt;
  final DateTime? readAt;
}
