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
