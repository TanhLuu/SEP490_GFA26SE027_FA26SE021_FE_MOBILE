import 'assistant_models.dart';

abstract interface class AssistantRepository {
  Future<AssistantPolicy> policy(String company, String tenant);
  Future<AssistantAllowance> allowance(String company, String tenant);
  Future<String> create(String company, String tenant);
  Future<AssistantAnswer> answer(
    String company,
    String tenant,
    String conversation,
    String message,
    String id, {
    void Function(String text)? onDelta,
  });
  Future<void> deactivate(String company, String tenant, String conversation);
}
