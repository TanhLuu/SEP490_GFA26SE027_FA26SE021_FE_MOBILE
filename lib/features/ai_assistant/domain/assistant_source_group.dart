import 'assistant_citation.dart';

class AssistantSourceGroup {
  const AssistantSourceGroup(this.citations);
  final List<AssistantCitation> citations;
  String get title => citations
      .map((c) => c.title?.trim() ?? '')
      .firstWhere((t) => t.isNotEmpty, orElse: () => 'Tài liệu tham khảo');
  String get version => citations.first.sourceVersion;
  List<String> get excerpts =>
      citations.map((c) => c.excerpt.trim()).where((t) => t.isNotEmpty).toSet().toList();

  static List<AssistantSourceGroup> from(List<AssistantCitation> citations) {
    final groups = <(String, String, String, String), List<AssistantCitation>>{};
    for (final (index, citation) in citations.indexed) {
      final key = (
        citation.sourceType,
        citation.externalSourceId,
        citation.externalDocumentId.isEmpty ? 'unknown:$index' : citation.externalDocumentId,
        citation.sourceVersion,
      );
      (groups[key] ??= []).add(citation);
    }
    return groups.values.map((items) => AssistantSourceGroup(List.unmodifiable(items))).toList();
  }
}
