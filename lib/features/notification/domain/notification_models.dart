import '../../../core/error/app_failure.dart';
import '../../../core/network/json_readers.dart';

/// One recipient's in-app notification (Notification service `InAppNotificationView`).
final class InAppNotification {
  const InAppNotification({
    required this.id,
    required this.topicCode,
    required this.title,
    required this.body,
    required this.createdAt,
    this.tenantId,
    this.objectType,
    this.objectId,
    this.readAt,
  });

  factory InAppNotification.fromJson(Json row) {
    final createdAt = DateTime.tryParse(textOf(row, 'createdAt'));
    final id = textOf(row, 'notificationId');
    if (id.isEmpty || createdAt == null) throw const AppFailure(FailureCategory.unexpected);
    final objectId = row['objectId']?.toString();
    return InAppNotification(
      id: id,
      topicCode: textOf(row, 'topicCode'),
      title: textOf(row, 'title'),
      body: textOf(row, 'body'),
      createdAt: createdAt,
      tenantId: row['tenantId']?.toString(),
      objectType: row['objectType']?.toString(),
      objectId: objectId == null || objectId.isEmpty ? null : objectId,
      readAt: DateTime.tryParse(row['readAt']?.toString() ?? ''),
    );
  }

  /// Per-recipient row id: what "mark read" targets.
  final String id;
  final String topicCode;
  final String title;
  final String body;
  final String? tenantId;
  final String? objectType;
  final String? objectId;
  final DateTime createdAt;
  final DateTime? readAt;

  bool get unread => readAt == null;

  InAppNotification read(DateTime at) => InAppNotification(
    id: id,
    topicCode: topicCode,
    title: title,
    body: body,
    createdAt: createdAt,
    tenantId: tenantId,
    objectType: objectType,
    objectId: objectId,
    readAt: readAt ?? at,
  );
}

final class InAppNotificationPage {
  const InAppNotificationPage({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.total,
    required this.unreadCount,
    this.asOf,
  });

  factory InAppNotificationPage.fromJson(Object? value) {
    final row = jsonObject(value);
    final page = row['page'], pageSize = row['pageSize'], total = row['total'];
    final unread = row['unreadCount'];
    if (page is! int || pageSize is! int || total is! int || unread is! int) {
      throw const AppFailure(FailureCategory.unexpected);
    }
    return InAppNotificationPage(
      items: jsonRows(row['items']).map(InAppNotification.fromJson).toList(),
      page: page,
      pageSize: pageSize,
      total: total,
      unreadCount: unread,
      asOf: DateTime.tryParse(row['asOf']?.toString() ?? '')?.toUtc(),
    );
  }

  final List<InAppNotification> items;
  final int page;
  final int pageSize;
  final int total;
  final int unreadCount;
  final DateTime? asOf;
  bool get hasMore => page * pageSize < total;
}
