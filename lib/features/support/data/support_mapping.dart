import '../../../core/network/json_readers.dart';
import '../domain/support_models.dart';

SupportRequest supportRequest(Object? value) {
  final row = jsonObject(value);
  final code = textOf(row, 'status');
  return SupportRequest(
    id: textOf(row, 'supportRequestId'),
    subject: textOf(row, 'subject'),
    status:
        SupportStatus.values.where((status) => status.code == code).firstOrNull ??
        SupportStatus.unknown,
    statusCode: code,
    description: textOf(row, 'description'),
    recipientTenantId: textOf(row, 'recipientTenantId'),
    recipientName: textOf(row, 'recipientName'),
    createdAt: textOf(row, 'createdAt'),
    resolutionText: textOf(row, 'resolutionText'),
    version: row['version'] as int?,
  );
}

SupportMessage supportMessage(Json row) => SupportMessage(
  authorRole: textOf(row, 'authorRole'),
  kind: textOf(row, 'kind'),
  body: textOf(row, 'body'),
  createdAt: textOf(row, 'createdAt'),
  attachments: [
    for (final image in jsonRows(row['attachments'] ?? const []))
      SupportAttachment(textOf(image, 'attachmentId'), textOf(image, 'fileName')),
  ],
);

SupportPage<T> supportPage<T>(Object? value, T Function(Json) parse) {
  final row = jsonObject(value);
  return SupportPage(
    jsonRows(row['items']).map(parse).toList(),
    row['page'] as int,
    row['pageSize'] as int,
    (row['total'] ?? row['totalCount']) as int,
  );
}
