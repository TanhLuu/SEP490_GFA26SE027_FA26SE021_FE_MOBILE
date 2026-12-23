/// One file of the approved version of a document type; it comes from the registration or from a verification case.
class CompanyDocumentFile {
  const CompanyDocumentFile({
    this.registrationId = '',
    this.caseId = '',
    this.documentId = '',
    this.fileName = '',
    this.contentType = '',
  });
  final String registrationId, caseId, documentId, fileName, contentType;
}

/// One document type shown to companies with what the company has sent for it, as the service computed it.
class CompanyDocumentItem {
  const CompanyDocumentItem({
    this.code = '',
    this.name = '',
    this.description = '',
    this.required = false,
    this.approvedAt,
    this.approvedFiles = const [],
    this.progress = '',
    this.canAdd = false,
  });
  final String code, name, description;
  final bool required;

  /// When the current version was approved; it stays valid while a newer one is prepared or reviewed.
  final String? approvedAt;
  final List<CompanyDocumentFile> approvedFiles;

  /// REQUESTED, DRAFT, NEEDS_MORE or IN_REVIEW: what the open case does with the type; empty when it does not hold it.
  final String progress;

  /// The owner can upload a file of this type on their own now.
  final bool canAdd;
  bool get approved => approvedAt != null;
}

class CompanyDocuments {
  const CompanyDocuments({this.blockedReason = '', this.items = const []});

  /// Why optional documents cannot be added on the owner's own now; empty when they can.
  final String blockedReason;
  final List<CompanyDocumentItem> items;
}
