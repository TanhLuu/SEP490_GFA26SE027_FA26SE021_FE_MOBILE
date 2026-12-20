import 'dart:async';
import 'dart:typed_data';
import '../../../core/error/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json_readers.dart';
import '../../company/data/company_repository.dart';
import '../../membership/data/membership_repository.dart' show associationDirectoryApi;
import '../domain/community_models.dart';
import '../domain/community_repository.dart';
import 'article_cover_cache.dart';

export '../domain/community_repository.dart';

/// Tenant-scoped Community & Event route through the API Gateway.
String communityPath(String tenantId, String path) =>
    '/community-event/api/tenants/${Uri.encodeComponent(tenantId)}$path';

const _statusRank = {'ACTIVE': 0, 'PENDING_FEE': 1, 'SUSPENDED': 2, 'EXPIRED': 3, 'CANCELLED': 4};

/// BUSINESS_OWNER participant reads/commands. The Company comes from IAM company-access; the
/// tenant is only a selector among the Company's own memberships and the Backend re-verifies it.
class ApiCommunityRepository implements CommunityRepository, ArticleCoverRepository {
  ApiCommunityRepository(this.api, {String? Function()? sessionKey})
    : _sessionKey = sessionKey ?? (() => null);
  final ApiClient api;
  final String? Function() _sessionKey;
  final _covers = ArticleCoverCache();

  /// Reads that could not reach the server (no network, timeout, server error), per signed-in session.
  final _pendingReads = <({String session, String tenant, String article})>{};
  bool _sendingPendingReads = false;

  void clearCoverCache() => _covers.clear();

  /// Forgets reads still waiting to be sent; the session they belonged to has ended.
  void forgetPendingReads() => _pendingReads.clear();

  @override
  Future<Uint8List> cover(String company, String tenant, String article, String file) {
    final session = _sessionKey();
    if (session == null || session.isEmpty) return articleFile(tenant, article, file);
    return _covers.read(
      session,
      company,
      tenant,
      article,
      file,
      () => articleFile(tenant, article, file),
    );
  }

  Future<CommunityPage<T>> _page<T>(
    String tenantId,
    String path,
    int page,
    T Function(Map<String, dynamic>) item, {
    int pageSize = 20,
    String? view,
  }) async {
    try {
      return CommunityPage.fromJson(
        await api.get(
          communityPath(tenantId, path),
          query: {'page': page, 'pageSize': pageSize, 'view': ?view},
          authenticated: true,
        ),
        item,
      );
    } on AppFailure catch (failure) {
      if (failure.category == FailureCategory.unauthorized ||
          failure.category == FailureCategory.forbidden) {
        _covers.clear();
      }
      rethrow;
    }
  }

  /// Associations from the Company's own memberships, named from the Platform directory.
  @override
  Future<List<CommunityAssociation>> associations(String companyId) async {
    final statuses = <String, String>{};
    for (var page = 1; page <= 5; page++) {
      final result = ResultPage.fromJson(
        await api.get(
          '$companyApi/companies/${Uri.encodeComponent(companyId)}/memberships',
          query: {'page': page, 'pageSize': 100},
          authenticated: true,
        ),
      );
      for (final row in result.items) {
        final tenant = textOf(row, 'tenantId').toLowerCase();
        final status = textOf(row, 'status');
        final current = statuses[tenant];
        if (current == null || (_statusRank[status] ?? 9) < (_statusRank[current] ?? 9)) {
          statuses[tenant] = status;
        }
      }
      if (page * 100 >= result.total || result.items.isEmpty) break;
    }
    // An association the Company has left (or was removed from) is no longer one of its communities; its
    // history stays on the membership pages. Joining again yields a newer membership, which ranks first.
    statuses.removeWhere((_, status) => status == 'CANCELLED');
    final names = <String, String>{};
    if (statuses.isNotEmpty) {
      try {
        for (var page = 1; page <= 10; page++) {
          final row = jsonObject(
            await api.get(
              associationDirectoryApi,
              query: {'page': page, 'pageSize': 100},
              authenticated: true,
            ),
          );
          for (final item in jsonRows(row['items'])) {
            final short = textOf(item, 'shortName');
            names[textOf(item, 'tenantId').toLowerCase()] = short.isEmpty
                ? textOf(item, 'displayName')
                : '${textOf(item, 'displayName')} ($short)';
          }
          final totalPages = row['totalPages'] is int ? row['totalPages'] as int : 1;
          if (statuses.keys.every(names.containsKey) || page >= totalPages) break;
        }
      } on AppFailure catch (failure) {
        // Names are presentation only; sign-in problems still propagate.
        if (failure.category == FailureCategory.unauthorized) rethrow;
      }
    }
    final list = await Future.wait([
      for (final entry in statuses.entries)
        _association(
          tenantId: entry.key,
          name: names[entry.key] ?? 'Hiệp hội (chưa có trong danh bạ)',
          membershipStatus: entry.value,
        ),
    ]);
    list.sort((a, b) {
      final rank = (_statusRank[a.membershipStatus] ?? 9) - (_statusRank[b.membershipStatus] ?? 9);
      return rank != 0 ? rank : a.name.compareTo(b.name);
    });
    return list;
  }

  Future<CommunityAssociation> _association({
    required String tenantId,
    required String name,
    required String membershipStatus,
  }) async {
    var status = '';
    try {
      status = textOf(
        jsonObject(
          await api.get('$associationDirectoryApi/$tenantId/availability', authenticated: true),
        ),
        'status',
      );
    } on AppFailure catch (failure) {
      if (failure.category == FailureCategory.unauthorized) rethrow;
    }
    return CommunityAssociation(
      tenantId: tenantId,
      name: name,
      membershipStatus: membershipStatus,
      associationStatus: status,
    );
  }

  // ── Content (reader surface: only PUBLISHED articles this Company may read)
  @override
  Future<CommunityPage<ArticleSummary>> feed(String tenantId, int page) =>
      _page(tenantId, '/content/feed', page, ArticleSummary.fromJson, pageSize: 10);
  @override
  Future<CommunityPage<ArticleSummary>> filteredFeed(
    String tenant,
    int page,
    Map<String, String> filters,
  ) async => CommunityPage.fromJson(
    await api.get(
      communityPath(tenant, '/content/feed'),
      authenticated: true,
      query: {...filters, 'page': page, 'pageSize': 10},
    ),
    ArticleSummary.fromJson,
  );
  @override
  Future<Article> article(String tenantId, String articleId) async => Article.fromJson(
    await api.get(communityPath(tenantId, '/content/feed/$articleId'), authenticated: true),
  );

  @override
  Future<Uint8List> articleFile(String tenant, String article, String file) => api.download(
    communityPath(
      tenant,
      '/content/feed/${Uri.encodeComponent(article)}/files/${Uri.encodeComponent(file)}',
    ),
  );

  /// Records that this account opened the article. A read the server could not receive is kept and sent
  /// again with the next one that gets through and whenever the app comes back to the foreground; the
  /// Backend counts each account once, so sending it again is harmless. Reading is never interrupted.
  @override
  Future<void> readArticle(String tenant, String article) async {
    final read = (session: _sessionKey() ?? '', tenant: tenant, article: article);
    try {
      await _sendRead(tenant, article);
      _pendingReads.remove(read);
    } on AppFailure catch (failure) {
      if (_unreachable(failure)) _pendingReads.add(read);
      rethrow;
    }
    unawaited(sendPendingReads());
  }

  /// Sends the reads kept for the signed-in session, oldest first, stopping while the server is still
  /// unreachable. A read the server refuses (article removed, access ended) is dropped.
  Future<void> sendPendingReads() async {
    if (_sendingPendingReads || _pendingReads.isEmpty) return;
    _sendingPendingReads = true;
    try {
      final session = _sessionKey() ?? '';
      for (final read in _pendingReads.where((x) => x.session == session).toList()) {
        try {
          await _sendRead(read.tenant, read.article);
          _pendingReads.remove(read);
        } on AppFailure catch (failure) {
          if (_unreachable(failure)) return;
          _pendingReads.remove(read);
        }
      }
    } finally {
      _sendingPendingReads = false;
    }
  }

  static bool _unreachable(AppFailure failure) =>
      failure.category == FailureCategory.network || failure.category == FailureCategory.server;

  Future<void> _sendRead(String tenant, String article) => api.post(
    communityPath(tenant, '/content/feed/${Uri.encodeComponent(article)}/read'),
    authenticated: true,
    replayOnUnauthorized: false,
  );

  // ── Association notices (only notices sent to this owner account)
  @override
  Future<CommunityPage<MemberNotice>> notices(String tenantId, int page) =>
      _page(tenantId, '/my-notices', page, MemberNotice.fromJson);
  @override
  Future<MemberNotice> notice(String tenantId, String noticeId) async => MemberNotice.fromJson(
    await api.get(
      communityPath(tenantId, '/my-notices/${Uri.encodeComponent(noticeId)}'),
      authenticated: true,
    ),
  );

  /// Records the first opening; later calls change nothing.
  @override
  Future<void> readNotice(String tenantId, String noticeId) async {
    await api.post(
      communityPath(tenantId, '/my-notices/${Uri.encodeComponent(noticeId)}/read'),
      authenticated: true,
      replayOnUnauthorized: false,
    );
  }

  // ── Surveys
  @override
  Future<CommunityPage<SurveySummary>> surveys(
    String tenantId,
    int page, {
    String view = 'pending',
  }) => _page(tenantId, '/surveys/available', page, SurveySummary.fromJson, view: view);
  @override
  Future<SurveyParticipation> survey(String tenantId, String surveyId) async =>
      SurveyParticipation.fromJson(
        await api.get(
          communityPath(tenantId, '/surveys/$surveyId/participation'),
          authenticated: true,
        ),
      );
  @override
  Future<DateTime?> submitSurvey(
    String tenantId,
    String surveyId,
    List<SurveyAnswer> answers,
  ) async {
    final receipt = jsonObject(
      await api.post(
        communityPath(tenantId, '/surveys/$surveyId/responses'),
        body: {'answers': answers.map((answer) => answer.toJson()).toList()},
        authenticated: true,
        replayOnUnauthorized: false,
      ),
    );
    if (receipt['alreadySubmitted'] == true) return null;
    final submittedAt = DateTime.tryParse(textOf(receipt, 'submittedAt'));
    if (submittedAt == null) throw const FormatException('Invalid survey receipt');
    return submittedAt;
  }

  // ── Voting (Platform VOTING capability gates every call with 403 when disabled)
  @override
  Future<CommunityPage<VotingSummary>> votingSessions(
    String tenantId,
    int page, {
    String view = 'pending',
  }) => _page(tenantId, '/voting-sessions/available', page, VotingSummary.fromJson, view: view);
  @override
  Future<VotingParticipation> ballot(String tenantId, String sessionId) async =>
      VotingParticipation.fromJson(
        await api.get(
          communityPath(tenantId, '/voting-sessions/$sessionId/participation'),
          authenticated: true,
        ),
      );
  @override
  Future<void> castVote(String tenantId, String sessionId, String votingOptionId) => api.post(
    communityPath(tenantId, '/voting-sessions/$sessionId/votes'),
    body: {'votingOptionId': votingOptionId},
    authenticated: true,
    replayOnUnauthorized: false,
  );
  @override
  Future<VotingResults> publishedResults(String tenantId, String sessionId) async =>
      VotingResults.fromJson(
        await api.get(
          communityPath(tenantId, '/voting-sessions/$sessionId/published-results'),
          authenticated: true,
        ),
      );
}
