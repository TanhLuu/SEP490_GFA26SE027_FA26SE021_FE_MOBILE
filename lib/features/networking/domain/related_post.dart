import 'networking_models_helpers.dart';

final class RelatedPost {
  const RelatedPost(this.id, this.title, {this.specification});
  factory RelatedPost.fromJson(Map<String, dynamic> row) => RelatedPost(
    networkingString(row, 'businessNeedId'),
    networkingString(row, 'title'),
    specification: networkingOptional(row, 'specification'),
  );
  final String id, title;

  /// The partner's own product specification; shown, never compared.
  final String? specification;
}
