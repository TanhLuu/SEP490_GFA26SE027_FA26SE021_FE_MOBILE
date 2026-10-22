export '../../../core/network/request_id.dart' show newClientRequestId;
import '../../../core/network/api_client.dart';
import '../../../core/network/json_readers.dart';

class AssistantCitation {
  const AssistantCitation({
    this.title,
    this.excerpt = '',
    this.sourceType = '',
    this.externalDocumentId = '',
    this.score,
    this.sourceVersion = '',
  });

  final String? title;
  final String excerpt;
  final String sourceType;
  final String externalDocumentId;
  final double? score;
  final String sourceVersion;

  factory AssistantCitation.fromJson(Map<String, dynamic> json) => AssistantCitation(
    title: json['title'] as String?,
    excerpt: (json['excerpt'] as String?) ?? '',
    sourceType: (json['sourceType'] as String?) ?? '',
    externalDocumentId: (json['externalDocumentId'] as String?) ?? '',
    score: (json['score'] as num?)?.toDouble(),
    sourceVersion: (json['sourceVersion'] as String?) ?? '',
  );

  static List<AssistantCitation> listFromJson(dynamic list) {
    if (list is! List) return const [];
    return list
        .whereType<Map>()
        .map((e) => AssistantCitation.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false);
  }
}

class AssistantRepository {
  const AssistantRepository(this.api);
  final ApiClient api;
  String _base(String company, String tenant) =>
      '/company-membership/api/companies/${Uri.encodeComponent(company)}/tenants/${Uri.encodeComponent(tenant)}/ai/conversations';
  Future<Json> _post(String path, [Object? body]) async => jsonObject(
    await api.post(
      path,
      body: body ?? const {},
      authenticated: true,
      replayOnUnauthorized: false,
      receiveTimeout: const Duration(seconds: 90),
    ),
  );
  Future<Json> policy(String company, String tenant) async => jsonObject(
    await api.get(
      '/company-membership/api/companies/${Uri.encodeComponent(company)}/tenants/${Uri.encodeComponent(tenant)}/ai/policy',
      authenticated: true,
    ),
  );
  Future<String> create(String company, String tenant) async =>
      textOf(await _post(_base(company, tenant)), 'conversationId');

  /// The answer streams through [onDelta] while it is written; the returned answer is the validated one.
  Future<Json> answer(
    String company,
    String tenant,
    String conversation,
    String message,
    String id, {
    void Function(String text)? onDelta,
  }) async => jsonObject(
    await api.postEvents(
      '${_base(company, tenant)}/${Uri.encodeComponent(conversation)}/messages/stream',
      body: {'message': message, 'clientRequestId': id},
      onDelta: onDelta ?? (_) {},
      receiveTimeout: const Duration(seconds: 90),
    ),
  );
  Future<void> deactivate(String company, String tenant, String conversation) async {
    await _post('${_base(company, tenant)}/${Uri.encodeComponent(conversation)}/deactivate');
  }
}
