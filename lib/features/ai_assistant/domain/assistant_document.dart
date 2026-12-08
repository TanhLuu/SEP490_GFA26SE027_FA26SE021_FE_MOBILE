class AssistantDocument {
  const AssistantDocument(this.id, this.title, this.sourceVersion);
  final String id, title;
  final int sourceVersion;
}

class AssistantDocumentContent {
  const AssistantDocumentContent(this.title, this.sourceVersion, this.text);
  final String title, text;
  final int sourceVersion;
}
