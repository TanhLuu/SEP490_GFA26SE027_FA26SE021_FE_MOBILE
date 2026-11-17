import 'assistant_models.dart';
import '../../../core/network/request_cancellation.dart';

abstract interface class AssistantRepository {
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
    void Function(String text)? onDelta,
    RequestCancellation? cancellation,
  });
  Future<void> deactivate(
    String company,
    String tenant,
    String conversation, {
    RequestCancellation? cancellation,
  });
}
