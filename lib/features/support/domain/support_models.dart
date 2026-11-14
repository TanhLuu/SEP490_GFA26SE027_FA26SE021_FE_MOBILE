enum SupportStatus {
  open('OPEN', 'Chờ xử lý'),
  inProgress('IN_PROGRESS', 'Đang xử lý'),
  resolved('RESOLVED', 'Đã giải quyết'),
  unknown('', '');

  const SupportStatus(this.code, this.label);
  final String code, label;
}

final class SupportRequest {
  const SupportRequest({
    required this.id,
    required this.subject,
    required this.status,
    this.statusCode = '',
    this.description = '',
    this.recipientTenantId = '',
    this.recipientName = '',
    this.createdAt = '',
    this.resolutionText = '',
    this.version,
  });
  final String id, subject, statusCode, description;
  final String recipientTenantId, recipientName, createdAt, resolutionText;
  final SupportStatus status;
  final int? version;
  bool get open => status == SupportStatus.open || status == SupportStatus.inProgress;
  String get statusLabel => status == SupportStatus.unknown ? statusCode : status.label;
  String get recipientLabel => recipientTenantId.isEmpty
      ? 'BizConnect'
      : recipientName.isEmpty
      ? 'Hiệp hội'
      : recipientName;
}

final class SupportRecipient {
  const SupportRecipient(this.tenantId, this.displayName);
  final String tenantId, displayName;
}

final class SupportAttachment {
  const SupportAttachment(this.id, this.fileName);
  final String id, fileName;
}

final class SupportMessage {
  const SupportMessage({
    this.authorRole = '',
    this.kind = '',
    this.body = '',
    this.createdAt = '',
    this.attachments = const [],
  });
  final String authorRole, kind, body, createdAt;
  final List<SupportAttachment> attachments;
}

final class SupportPage<T> {
  const SupportPage(this.items, this.page, this.pageSize, this.total);
  final List<T> items;
  final int page, pageSize, total;
  bool get hasMore => page * pageSize < total;
}

final class CreateSupportRequest {
  const CreateSupportRequest(this.subject, this.description, this.recipientTenantId);
  final String subject, description, recipientTenantId;
}
