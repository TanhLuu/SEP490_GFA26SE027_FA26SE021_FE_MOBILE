export '../../../core/network/request_id.dart' show newClientRequestId;
export '../domain/assistant_repository.dart';
export '../domain/assistant_models.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/request_cancellation.dart';
import '../../../core/network/json_readers.dart';
import '../domain/assistant_repository.dart';
import '../domain/assistant_models.dart';
import 'assistant_mapping.dart';

class ApiAssistantRepository implements AssistantRepository {
  const ApiAssistantRepository(this.api);
  final ApiClient api;
  @override
  Future<AssistantDocumentContent> documentContent(
    String company,
    String tenant,
    String document,
  ) async {
    final row = jsonObject(
      await api.get(
        '/company-membership/api/companies/${Uri.encodeComponent(company)}/tenants/${Uri.encodeComponent(tenant)}/ai/documents/${Uri.encodeComponent(document)}/content',
        authenticated: true,
      ),
    );
    final title = row['title'], version = row['sourceVersion'], text = row['text'];
    if (title is! String ||
        version is! int ||
        text is! String ||
        text.isEmpty ||
        text.length > 1000000) {
      throw const FormatException('Invalid document content');
    }
    return AssistantDocumentContent(title, version, text);
  }

  String _base(String company, String tenant) =>
      '/company-membership/api/companies/${Uri.encodeComponent(company)}/tenants/${Uri.encodeComponent(tenant)}/ai/conversations';
  Future<Json> _post(String path, {RequestCancellation? cancellation}) async => jsonObject(
    await api.post(
      path,
      body: const {},
      cancellation: cancellation,
      authenticated: true,
      replayOnUnauthorized: false,
      receiveTimeout: const Duration(seconds: 240),
    ),
  );
  @override
  Future<List<AssistantDocument>> documents(
    String company,
    String tenant, {
    RequestCancellation? cancellation,
  }) async {
    final value = await api.get(
      '/company-membership/api/companies/${Uri.encodeComponent(company)}/tenants/${Uri.encodeComponent(tenant)}/ai/documents',
      authenticated: true,
      cancellation: cancellation,
    );
    if (value is! List) throw const FormatException('Invalid document catalog');
    return value.map((row) => assistantDocumentFromJson(jsonObject(row))).toList(growable: false);
  }

  @override
  Future<AssistantPolicy> policy(
    String company,
    String tenant, {
    RequestCancellation? cancellation,
  }) async => assistantPolicyFromJson(
    jsonObject(
      await api.get(
        '/company-membership/api/companies/${Uri.encodeComponent(company)}/tenants/${Uri.encodeComponent(tenant)}/ai/policy',
        authenticated: true,
        cancellation: cancellation,
      ),
    ),
  );
  @override
  Future<AssistantAllowance> allowance(
    String company,
    String tenant, {
    RequestCancellation? cancellation,
  }) async => assistantAllowanceFromJson(
    jsonObject(
      await api.get(
        '/company-membership/api/companies/${Uri.encodeComponent(company)}/tenants/${Uri.encodeComponent(tenant)}/membership-allowances',
        authenticated: true,
        cancellation: cancellation,
      ),
    ),
  );
  @override
  Future<String> create(String company, String tenant, {RequestCancellation? cancellation}) async =>
      textOf(await _post(_base(company, tenant), cancellation: cancellation), 'conversationId');

  /// The answer streams through [onDelta] while it is written; the returned answer is the validated one.
  @override
  Future<AssistantAnswer> answer(
    String company,
    String tenant,
    String conversation,
    String message,
    String id, {
    List<String>? documentIds,
    void Function(String text)? onDelta,
    void Function(AssistantReadingProgress progress)? onProgress,
    RequestCancellation? cancellation,
  }) async => assistantAnswerFromJson(
    jsonObject(
      await api.postEvents(
        '${_base(company, tenant)}/${Uri.encodeComponent(conversation)}/messages/stream',
        body: {'message': message, 'clientRequestId': id, 'documentIds': ?documentIds},
        onDelta: onDelta ?? (_) {},
        onProgress: (value) {
          final progress = assistantReadingProgressFromJson(value);
          if (progress != null) onProgress?.call(progress);
        },
        receiveTimeout: const Duration(seconds: 240),
        cancellation: cancellation,
      ),
    ),
  );
  @override
  Future<void> deactivate(
    String company,
    String tenant,
    String conversation, {
    RequestCancellation? cancellation,
  }) async {
    await _post(
      '${_base(company, tenant)}/${Uri.encodeComponent(conversation)}/deactivate',
      cancellation: cancellation,
    );
  }
}
