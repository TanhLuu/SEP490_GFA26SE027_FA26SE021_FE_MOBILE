import 'assistant_citation.dart';
import 'assistant_reading.dart';

/// Shown in the assistant information sheet; answers carry the same note from the server.
const assistantDisclaimer =
    'Thông tin do trợ lý AI cung cấp chỉ để tham khảo, không phải tư vấn pháp lý. Vui lòng đối chiếu tài liệu chính thức và liên hệ hiệp hội khi cần xác nhận.';

class AssistantAnswer {
  const AssistantAnswer({
    required this.status,
    this.content,
    this.disclaimer = '',
    this.citations = const [],
    this.duplicate = false,
    this.noEvidence = false,
    this.executionId,
    this.readCoverage,
    this.retrievedChunkCount,
  });
  final String status;
  final String? content;
  final String? disclaimer;
  final List<AssistantCitation> citations;
  final AssistantReadCoverage? readCoverage;
  final bool duplicate, noEvidence;
  final String? executionId;
  final int? retrievedChunkCount;
}
