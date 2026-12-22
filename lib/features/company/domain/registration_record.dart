class RegistrationRecord {
  const RegistrationRecord({
    this.registrationId = '',
    this.companyId = '',
    this.displayName = '',
    this.legalName = '',
    this.taxId = '',
    this.status = '',
    this.decisionReason = '',
    this.submittedAt = '',
    this.reviewedAt = '',
    this.version,
  });
  final String registrationId;
  final String companyId;
  final String displayName;
  final String legalName;
  final String taxId;
  final String status;
  final String decisionReason;
  final String submittedAt;
  final String reviewedAt;
  final int? version;

  /// Not approved yet, so its applicant can still withdraw it.
  bool get cancellable => const ['DRAFT', 'SUBMITTED', 'NEED_MORE_INFO'].contains(status);

  /// Closed for good: history only. It holds neither the tax ID nor the account's one registration.
  bool get cancelled => status == 'CANCELLED';
  Map<String, Object?> displayValues() => {
    'registrationId': registrationId,
    'companyId': companyId,
    'displayName': displayName,
    'legalName': legalName,
    'taxId': taxId,
    'status': status,
    'decisionReason': decisionReason,
    'submittedAt': submittedAt,
    'reviewedAt': reviewedAt,
  };
}
