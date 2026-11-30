import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/json_readers.dart';
import 'package:bizconnect_mobile/core/network/request_cancellation.dart';
import 'package:bizconnect_mobile/features/ai_assistant/data/assistant_mapping.dart';
import 'package:bizconnect_mobile/features/ai_assistant/domain/assistant_models.dart';
import 'assistant_test.dart' show FakeAssistant;

Json allowanceResponse({Object? maximum = 100, Object? limit = 10, Object? remaining = 10}) => {
  'maxQuestionChars': maximum,
  'allowances': [
    {'fieldName': 'aiQuestionsPerMonth', 'limit': limit, 'remaining': remaining},
  ],
};

class AccessAssistant extends FakeAssistant {
  Json response = allowanceResponse();
  AppFailure? accessError;
  int created = 0;

  @override
  Future<AssistantAllowance> allowance(
    String company,
    String tenant, {
    RequestCancellation? cancellation,
  }) async {
    if (accessError case final error?) throw error;
    return assistantAllowanceFromJson(response);
  }

  @override
  Future<String> create(String company, String tenant, {RequestCancellation? cancellation}) async {
    created++;
    return super.create(company, tenant, cancellation: cancellation);
  }
}
