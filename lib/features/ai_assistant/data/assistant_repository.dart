export '../../../core/network/request_id.dart' show newClientRequestId;
export '../domain/assistant_repository.dart';
export '../domain/assistant_models.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json_readers.dart';
import '../domain/assistant_repository.dart';
import '../domain/assistant_models.dart';
import 'assistant_mapping.dart';

class ApiAssistantRepository implements AssistantRepository {
  const ApiAssistantRepository(this.api);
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
  @override
  Future<AssistantPolicy> policy(String company, String tenant) async => assistantPolicyFromJson(
    jsonObject(
      await api.get(
        '/company-membership/api/companies/${Uri.encodeComponent(company)}/tenants/${Uri.encodeComponent(tenant)}/ai/policy',
        authenticated: true,
      ),
    ),
  );
  @override
  Future<AssistantAllowance> allowance(
    String company,
    String tenant,
  ) async => assistantAllowanceFromJson(
    jsonObject(
      await api.get(
        '/company-membership/api/companies/${Uri.encodeComponent(company)}/tenants/${Uri.encodeComponent(tenant)}/membership-allowances',
        authenticated: true,
      ),
    ),
  );
  @override
  Future<String> create(String company, String tenant) async =>
      textOf(await _post(_base(company, tenant)), 'conversationId');

  @override
  /// The answer streams through [onDelta] while it is written; the returned answer is the validated one.
  @override
  Future<AssistantAnswer> answer(
    String company,
    String tenant,
    String conversation,
    String message,
    String id, {
    void Function(String text)? onDelta,
  }) async => assistantAnswerFromJson(
    jsonObject(
      await api.postEvents(
        '${_base(company, tenant)}/${Uri.encodeComponent(conversation)}/messages/stream',
        body: {'message': message, 'clientRequestId': id},
        onDelta: onDelta ?? (_) {},
        receiveTimeout: const Duration(seconds: 90),
      ),
    ),
  );
  @override
  Future<void> deactivate(String company, String tenant, String conversation) async {
    await _post('${_base(company, tenant)}/${Uri.encodeComponent(conversation)}/deactivate');
  }
}
