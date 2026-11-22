class CompanyDocument {
  const CompanyDocument({
    this.documentId = '',
    this.documentType = '',
    this.documentTypeName = '',
    this.fileName = '',
    this.contentType = '',
    this.submitted = false,
  });
  final String documentId;
  final String documentType;
  final String documentTypeName;
  final String fileName;
  final String contentType;
  final bool submitted;
}
