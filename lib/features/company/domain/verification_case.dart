class VerificationCase {
  const VerificationCase({
    this.caseId = '',
    this.kind = '',
    this.status = '',
    this.reason = '',
    this.decisionReason = '',
    this.proposedLegalName = '',
    this.proposedTaxId = '',
    this.proposedDisplayName = '',
    this.proposedEmail = '',
    this.proposedPhone = '',
    this.proposedAddress = '',
    this.proposedFoundedDate = '',
    this.submittedAt,
    this.updatedAt,
    this.dueAt,
    this.decidedAt,
    this.version,
    this.severity = '',
    this.suspendedByCase = false,
  });

  /// The company is suspended because of this request: approving it restores the company.
  final bool suspendedByCase;

  /// Set by the service: SUSPEND for mandatory documents (the company is suspended when overdue or rejected), NOTICE
  /// for optional ones (the request just closes).
  final String severity;
  bool get enforced => severity == 'SUSPEND';
  final String caseId;
  final String kind;
  final String status;
  final String reason;
  final String decisionReason;
  final String proposedLegalName;
  final String proposedTaxId;
  final String proposedDisplayName;
  final String proposedEmail;
  final String proposedPhone;
  final String proposedAddress;
  final String proposedFoundedDate;
  final String? submittedAt, dueAt, decidedAt, updatedAt;
  final int? version;
  String proposal(String key) => switch (key) {
    'proposedLegalName' => proposedLegalName,
    'proposedTaxId' => proposedTaxId,
    'proposedDisplayName' => proposedDisplayName,
    'proposedEmail' => proposedEmail,
    'proposedPhone' => proposedPhone,
    'proposedAddress' => proposedAddress,
    'proposedFoundedDate' => proposedFoundedDate,
    _ => '',
  };
}
