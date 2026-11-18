class AssistantCitation {
  const AssistantCitation({
    this.title,
    this.excerpt = '',
    this.sourceType = '',
    this.externalDocumentId = '',
    this.externalSourceId = '',
    this.score,
    this.sourceVersion = '',
    this.supports = const [],
  });

  final List<String> supports;
  final String? title;
  final String excerpt;
  final String sourceType;
  final String externalDocumentId;
  final String externalSourceId;
  final double? score;
  final String sourceVersion;
}
