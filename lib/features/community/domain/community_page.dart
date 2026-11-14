import '../../../core/models/page_slice.dart';
import 'community_models_helpers.dart';

/// `PageResult<T>` of every Community list endpoint.
final class CommunityPage<T> implements PageSlice<T> {
  const CommunityPage(this.items, this.totalCount, this.page, this.pageSize);

  factory CommunityPage.fromJson(Object? value, T Function(Map<String, dynamic>) item) {
    final row = communityMap(value);
    return CommunityPage(
      communityList(row['items']).map(item).toList(),
      communityInt(row, 'totalCount'),
      communityInt(row, 'page'),
      communityInt(row, 'pageSize'),
    );
  }

  @override
  final List<T> items;
  @override
  final int totalCount;
  @override
  final int page;
  final int pageSize;
}
