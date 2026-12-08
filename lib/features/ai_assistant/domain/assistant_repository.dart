import 'assistant_models.dart';
import '../../../core/network/request_cancellation.dart';

abstract interface class AssistantRepository {
  Future<AssistantDocumentContent> documentContent(String company, String tenant, String document);
  Future<List<AssistantDocument>> documents(
    String company,
    String tenant, {
    RequestCancellation? cancellation,
  });
  Future<AssistantPolicy> policy(
    String company,
    String tenant, {
    RequestCancellation? cancellation,
  });
  Future<AssistantAllowance> allowance(
    String company,
    String tenant, {
    RequestCancellation? cancellation,
  });
  Future<String> create(String company, String tenant, {RequestCancellation? cancellation});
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
  });
  Future<void> deactivate(
    String company,
    String tenant,
    String conversation, {
    RequestCancellation? cancellation,
  });
}
