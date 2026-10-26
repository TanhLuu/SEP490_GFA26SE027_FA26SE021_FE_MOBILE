import '../../../core/network/api_client.dart';
import '../../../core/network/json_readers.dart';
export '../../../core/network/request_id.dart' show newClientRequestId;

/// The business owner's support channel to the platform (`/platform-tenant/api/companies/{id}/support-requests`).
/// It stays available while the company is suspended, so the owner can ask for a review.
class SupportRepository {
  const SupportRepository(this.api);
  final ApiClient api;

  String _base(String company) =>
      '/platform-tenant/api/companies/${Uri.encodeComponent(company)}/support-requests';

  Future<List<Json>> list(String company, {int page = 1}) async => jsonRows(
    jsonObject(
      await api.get(_base(company), query: {'page': page, 'pageSize': 20}, authenticated: true),
    )['items'],
  );

  Future<List<Json>> recipients(String company) async =>
      jsonRows(await api.get('${_base(company)}/recipients', authenticated: true));

  Future<List<Json>> options(String company) async =>
      jsonRows(await api.get('${_base(company)}/options', authenticated: true));

  Future<Json> targets(String company, String category, String? recipient, {int page = 1}) async =>
      jsonObject(
        await api.get(
          '${_base(company)}/targets',
          authenticated: true,
          query: {
            'category': category,
            if (recipient != null && recipient.isNotEmpty) 'recipientTenantId': recipient,
            'page': page,
          },
        ),
      );

  Future<Json> create(String company, Json fields) async => jsonObject(
    await api.post(
      _base(company),
      body: {
        'category': textOf(fields, 'category').trim(),
        'subject': textOf(fields, 'subject').trim(),
        'description': textOf(fields, 'description').trim(),
        if (textOf(fields, 'relatedObjectId').isNotEmpty)
          'relatedObjectId': textOf(fields, 'relatedObjectId'),
        if (textOf(fields, 'sourceScreen').isNotEmpty)
          'sourceScreen': textOf(fields, 'sourceScreen'),
        if (textOf(fields, 'occurredAt').isNotEmpty) 'occurredAt': textOf(fields, 'occurredAt'),
        if (textOf(fields, 'recipientTenantId').isNotEmpty &&
            textOf(fields, 'recipientTenantId') != 'PLATFORM')
          'recipientTenantId': textOf(fields, 'recipientTenantId'),
      },
      authenticated: true,
      replayOnUnauthorized: false,
    ),
  );

  Future<Json> detail(String company, String id) async => jsonObject(
    await api.get('${_base(company)}/${Uri.encodeComponent(id)}', authenticated: true),
  );

  Future<List<Json>> messages(String company, String id) async => jsonRows(
    jsonObject(
      await api.get(
        '${_base(company)}/${Uri.encodeComponent(id)}/messages',
        query: {'page': 1, 'pageSize': 50},
        authenticated: true,
      ),
    )['items'],
  );

  /// `messages` (reply), `reopen` or `confirm`. The client request id makes a retried send idempotent.
  Future<Json> send(
    String company,
    String id,
    String action,
    String body,
    int version,
    String clientRequestId,
  ) async => jsonObject(
    await api.post(
      '${_base(company)}/${Uri.encodeComponent(id)}/$action',
      body: {
        'clientRequestId': clientRequestId,
        'version': version,
        if (action != 'confirm') 'body': body.trim(),
      },
      authenticated: true,
      replayOnUnauthorized: false,
    ),
  );

  Future<Json> cancel(String company, String id) async => jsonObject(
    await api.post(
      '${_base(company)}/${Uri.encodeComponent(id)}/cancel',
      authenticated: true,
      replayOnUnauthorized: false,
    ),
  );
}
