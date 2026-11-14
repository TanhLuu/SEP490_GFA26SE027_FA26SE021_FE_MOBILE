import 'community_models_helpers.dart';

final class ArticleMedia {
  const ArticleMedia({required this.mediaType, this.fileName, this.externalUrl, this.objectKey});

  factory ArticleMedia.fromJson(Map<String, dynamic> row) => ArticleMedia(
    mediaType: communityString(row, 'mediaType'),
    fileName: communityOptional(row, 'fileName'),
    externalUrl: communityOptional(row, 'externalUrl'),
    objectKey: communityOptional(row, 'objectKey'),
  );

  final String mediaType;
  final String? fileName;
  final String? externalUrl;
  final String? objectKey;

  /// Open HTTPS video links externally; stored files use the authenticated reader endpoint.
  bool get isSafeLink =>
      mediaType == 'VIDEO_LINK' && (externalUrl?.startsWith('https://') ?? false);
}
