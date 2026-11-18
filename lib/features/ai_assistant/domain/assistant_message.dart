import 'assistant_citation.dart';
import 'assistant_reading.dart';

enum AssistantRole { user, assistant }

enum AssistantDelivery { sending, sent, failed }

class AssistantMessage {
  const AssistantMessage(
    this.role,
    this.text, {
    required this.id,
    this.delivery = AssistantDelivery.sent,
    this.disclaimer,
    this.citations = const [],
    this.noEvidence = false,
    this.duplicate = false,
    this.executionId,
    this.readCoverage,
  });
  final AssistantRole role;
  final String id, text;
  final String? disclaimer, executionId;
  final List<AssistantCitation> citations;
  final AssistantReadCoverage? readCoverage;
  final AssistantDelivery delivery;
  final bool noEvidence, duplicate;
  bool get isUser => role == AssistantRole.user;
  String get label => isUser ? 'Bạn' : 'Trợ lý AI';
  AssistantMessage withDelivery(AssistantDelivery value) => AssistantMessage(
    role,
    text,
    id: id,
    delivery: value,
    disclaimer: disclaimer,
    citations: citations,
    noEvidence: noEvidence,
    duplicate: duplicate,
    executionId: executionId,
    readCoverage: readCoverage,
  );
}
