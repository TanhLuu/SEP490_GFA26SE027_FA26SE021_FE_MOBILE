part of 'networking_repository.dart';

mixin NetworkingDiscoveryApi on NetworkingTransport {
  Future<CommunityPage<BusinessNeed>> companyPosts(String tenantId, String companyId, int page) =>
      _page(
        '${networkingRepositoryTenant(tenantId)}/needs',
        page,
        BusinessNeed.fromJson,
        query: {'companyId': companyId, 'needType': 'SELL'},
      );

  Future<List<ProductCategoryNode>>? _productCategoryTree;

  void clearProductCategoryCache() => _productCategoryTree = null;

  // Share concurrent requests only. The administrator can change the tree between visits.
  Future<List<ProductCategoryNode>> productCategories() {
    final pending = _productCategoryTree;
    if (pending != null) return pending;
    late final Future<List<ProductCategoryNode>> request;
    request = _loadProductCategories().whenComplete(() {
      if (identical(_productCategoryTree, request)) _productCategoryTree = null;
    });
    return _productCategoryTree = request;
  }

  Future<List<ProductCategoryNode>> _loadProductCategories() async {
    final value = await api.get('$networkingRepositoryB2b/product-categories', authenticated: true);
    if (value is! List) throw const AppFailure(FailureCategory.unexpected);
    return value
        .map((item) => ProductCategoryNode.fromJson(jsonObject(item)))
        .where((root) => root.children.isNotEmpty)
        .toList();
  }

  Future<CommunityPage<MeasurementUnit>> measurementUnits(
    int page, {
    String search = '',
    int pageSize = 20,
  }) => _page(
    '$networkingRepositoryB2b/measurement-units',
    page,
    MeasurementUnit.fromJson,
    query: {'search': search},
    pageSize: pageSize,
  );

  Future<CommunityPage<CompanyProfile>> companies(
    String tenantId,
    int page,
    String keyword, {
    String? industryId,
  }) => _page(
    '${networkingRepositoryTenant(tenantId)}/companies',
    page,
    CompanyProfile.fromJson,
    query: {'keyword': _keyword(keyword), 'industryId': ?industryId},
  );

  Future<CompanyProfile> company(
    String tenantId,
    String companyId,
  ) async => CompanyProfile.fromJson(
    jsonObject(
      await api.get(
        '${networkingRepositoryTenant(tenantId)}/companies/${networkingRepositoryId(companyId)}',
        authenticated: true,
      ),
    ),
  );

  Future<CommunityPage<BusinessNeed>> needs(
    String tenantId,
    int page,
    String keyword, {
    String? needType,
    String? productCategoryId,
  }) => _page(
    '${networkingRepositoryTenant(tenantId)}/needs',
    page,
    BusinessNeed.fromJson,
    query: {
      'keyword': _keyword(keyword),
      'needType': ?needType,
      'productCategoryId': ?productCategoryId,
    },
  );

  Future<BusinessNeed> need(String tenantId, String needId) async => BusinessNeed.fromJson(
    jsonObject(
      await api.get(
        '${networkingRepositoryTenant(tenantId)}/needs/${networkingRepositoryId(needId)}',
        authenticated: true,
      ),
    ),
  );

  Future<BusinessNeed> changePostExpiry(
    String company,
    BusinessNeed post,
  ) async => BusinessNeed.fromJson(
    jsonObject(
      await api.put(
        '${networkingRepositoryCompany(company)}/needs/${networkingRepositoryId(post.businessNeedId)}/display-expiry',
        body: {'expectedVersion': post.version, 'expiresAt': null},
        authenticated: true,
      ),
    ),
  );

  Future<CommunityPage<BusinessNeed>> myPosts(
    String companyId,
    int page, {
    String? status,
    String? productCategoryId,
  }) => _page(
    '${networkingRepositoryCompany(companyId)}/needs',
    page,
    BusinessNeed.fromJson,
    query: {'status': ?status, 'productCategoryId': ?productCategoryId},
  );

  Future<BusinessNeed> ownPost(String companyId, String id) async => BusinessNeed.fromJson(
    jsonObject(
      await api.get(
        '${networkingRepositoryCompany(companyId)}/needs/${networkingRepositoryId(id)}',
        authenticated: true,
      ),
    ),
  );

  Future<BusinessNeed> savePost(String companyId, String? id, Map<String, Object?> input) async {
    final path =
        '${networkingRepositoryCompany(companyId)}/needs${id == null ? '' : '/${networkingRepositoryId(id)}'}';
    final value = id == null
        ? await _post(path, input)
        : await api.put(path, body: input, authenticated: true, replayOnUnauthorized: false);
    return BusinessNeed.fromJson(jsonObject(value));
  }

  Future<BusinessNeed> transitionPost(
    String companyId,
    BusinessNeed post,
    String action,
  ) async => BusinessNeed.fromJson(
    jsonObject(
      await _post(
        '${networkingRepositoryCompany(companyId)}/needs/${networkingRepositoryId(post.businessNeedId)}/$action',
        {'expectedVersion': post.version},
      ),
    ),
  );

  Future<void> deletePost(String companyId, BusinessNeed post) => api.delete(
    '${networkingRepositoryCompany(companyId)}/needs/${networkingRepositoryId(post.businessNeedId)}'
    '?expectedVersion=${post.version}',
    authenticated: true,
    replayOnUnauthorized: false,
  );

  Future<PersonalBusinessCardData> personalCard(String companyId) async =>
      PersonalBusinessCardData.fromJson(
        await api.get(
          '${networkingRepositoryCompany(companyId)}/business-cards/personal',
          authenticated: true,
        ),
      );

  /// The token travels in the body, never in the URL.
  Future<CardPreview> resolveCard(String qrData) async => CardPreview.fromJson(
    await _post('$networkingRepositoryB2b/b2b/business-cards/resolve', {'qrData': qrData}),
  );

  Future<Connection> connectFromCard(
    String companyId,
    String qrData,
    String tenantId,
    String? reason,
  ) async => Connection.fromJson(
    jsonObject(
      await _post('${networkingRepositoryCompany(companyId)}/business-cards/connection-requests', {
        'qrData': qrData,
        'tenantId': tenantId,
        'reason': reason,
      }),
    ),
  );
}
