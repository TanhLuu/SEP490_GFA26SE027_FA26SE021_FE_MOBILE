import 'community_models_helpers.dart';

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
    noticeId: communityString(row, 'noticeId'),
    tenantId: communityString(row, 'tenantId'),
    title: communityString(row, 'title'),
    body: communityString(row, 'body'),
    important: row['priority'] == 'IMPORTANT',
    deliveredAt: communityRequiredDate(row, 'deliveredAt'),
    readAt: communityDate(row, 'readAt'),
  );

  final String noticeId;
  final String tenantId;
  final String title;
  final String body;
  final bool important;
  final DateTime deliveredAt;
  final DateTime? readAt;
}
