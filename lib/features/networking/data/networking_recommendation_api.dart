part of 'networking_repository.dart';

mixin NetworkingRecommendationApi on NetworkingTransport {
  Future<CommunityPage<RecommendedPost>> recommendedPosts(
    String companyId,
    String tenantId,
    int page, {
    String? productCategoryId,
  }) => _page(
    '${networkingRepositoryCompany(companyId)}/recommended-posts',
    page,
    RecommendedPost.fromJson,
    query: {'tenantId': tenantId, 'productCategoryId': ?productCategoryId},
  );

  String _recommendations(String companyId, String needId) =>
      '${networkingRepositoryCompany(companyId)}/needs/${networkingRepositoryId(needId)}/recommendations';

  /// Stored suggestions for an own need in one of its association scopes (no AI call).
  Future<StoredRecommendations> needRecommendations(
    String companyId,
    String needId, {
    required String tenantId,
  }) async => StoredRecommendations.fromJson(
    await api.get(
      _recommendations(companyId, needId),
      query: {'tenantId': tenantId},
      authenticated: true,
    ),
  );

  /// The Company's active needs in the association with their top suggestions.
  Future<CommunityPage<NeedRecommendationsSummary>> recommendationOverview(
    String companyId,
    String tenantId,
    int page,
  ) => _page(
    '${networkingRepositoryCompany(companyId)}/recommendations',
    page,
    NeedRecommendationsSummary.fromJson,
    query: {'tenantId': tenantId, 'perNeed': 3},
    pageSize: 10,
  );

  /// In-app notification badge: suggested partners the owner has not seen yet.
  Future<int> newRecommendationCount(String companyId, String tenantId) async {
    final row = jsonObject(
      await api.get(
        '${networkingRepositoryCompany(companyId)}/recommendations/new-count',
        query: {'tenantId': tenantId},
        authenticated: true,
      ),
    );
    final count = row['newCount'];
    if (count is! num) throw const AppFailure(FailureCategory.unexpected);
    return count.toInt();
  }

  Future<String> explainRecommendation(
    String company,
    String need,
    String tenant,
    String partner,
    String requestId,
  ) async {
    final row = jsonObject(
      await api.post(
        '${_recommendations(company, need)}/${networkingRepositoryId(partner)}/explanation',
        body: {'tenantId': tenant, 'clientRequestId': requestId},
        authenticated: true,
        replayOnUnauthorized: false,
        receiveTimeout: const Duration(seconds: 90),
      ),
    );
    final text = row['explanationText'];
    if (text is! String || text.trim().isEmpty) throw const AppFailure(FailureCategory.unexpected);
    return text;
  }

  Future<void> markRecommendationsSeen(
    String companyId,
    String needId,
    String tenantId,
    List<String> companyIds,
  ) => _post('${_recommendations(companyId, needId)}/seen', {
    'tenantId': tenantId,
    'companyIds': companyIds,
  });

  Future<void> dismissRecommendation(String companyId, String needId, String partnerId) => api.put(
    '${_recommendations(companyId, needId)}/${networkingRepositoryId(partnerId)}/dismissal',
    body: const {},
    authenticated: true,
  );

  Future<void> restoreRecommendation(String companyId, String needId, String partnerId) =>
      api.delete(
        '${_recommendations(companyId, needId)}/${networkingRepositoryId(partnerId)}/dismissal',
        authenticated: true,
        replayOnUnauthorized: false,
      );

  /// Recomputes suggestions now through the AI Service (the Backend also stores them).
  Future<List<RecommendedCompany>> recommendForNeed(
    String companyId,
    String needId, {
    required String tenantId,
  }) async => recommendationsFromJson(
    await _post(
      '${networkingRepositoryCompany(companyId)}/needs/${networkingRepositoryId(needId)}/recommendations',
      {'tenantId': tenantId},
    ),
  );
}
