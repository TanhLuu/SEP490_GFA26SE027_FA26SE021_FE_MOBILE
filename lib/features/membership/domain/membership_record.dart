/// The identity and standing shown in membership/application/invitation lists.
class MembershipRecord {
  const MembershipRecord({
    this.membershipId = '',
    this.applicationId = '',
    this.invitationId = '',
    this.companyId = '',
    this.companyName = '',
    this.tenantId = '',
    this.tenantName = '',
    this.status = '',
    this.effectiveStatus = '',
    this.packageName = '',
    this.decisionReason = '',
    this.packageId,
    this.billingInvoiceId,
    this.currentTermEndsAt,
    this.currentTermStartsAt,
    this.startsAt,
    this.endsAt,
    this.submittedAt,
    this.reviewedAt,
    this.createdAt,
    this.expiresAt,
    this.version,
    this.invitation,
  });
  final String membershipId;
  final String applicationId;
  final String invitationId;
  final String companyId;
  final String companyName;
  final String tenantId;
  final String tenantName;
  final String status;
  final String effectiveStatus;
  final String packageName;
  final String decisionReason;
  final String? packageId;
  final String? billingInvoiceId;
  final String? currentTermEndsAt;
  final String? currentTermStartsAt;
  final String? startsAt;
  final String? endsAt;
  final String? submittedAt;
  final String? reviewedAt;
  final String? createdAt;
  final String? expiresAt;
  final int? version;
  final MembershipRecord? invitation;
  String text(String field) => switch (field) {
    'membershipId' => membershipId,
    'applicationId' => applicationId,
    'invitationId' => invitationId,
    'companyId' => companyId,
    'companyName' => companyName,
    'tenantId' => tenantId,
    'tenantName' => tenantName,
    'status' => status,
    'effectiveStatus' => effectiveStatus,
    'packageName' => packageName,
    'decisionReason' => decisionReason,
    'packageId' => packageId ?? '',
    'billingInvoiceId' => billingInvoiceId ?? '',
    'currentTermEndsAt' => currentTermEndsAt ?? '',
    'currentTermStartsAt' => currentTermStartsAt ?? '',
    'startsAt' => startsAt ?? '',
    'endsAt' => endsAt ?? '',
    'submittedAt' => submittedAt ?? '',
    'reviewedAt' => reviewedAt ?? '',
    'createdAt' => createdAt ?? '',
    'expiresAt' => expiresAt ?? '',
    _ => '',
  };
  Map<String, Object?> displayValues() => {
    'membershipId': membershipId,
    'applicationId': applicationId,
    'invitationId': invitationId,
    'companyId': companyId,
    'companyName': companyName,
    'tenantId': tenantId,
    'tenantName': tenantName,
    'status': status,
    'effectiveStatus': effectiveStatus,
    'packageName': packageName,
    'decisionReason': decisionReason,
    'packageId': packageId,
    'billingInvoiceId': billingInvoiceId,
    'currentTermEndsAt': currentTermEndsAt,
    'currentTermStartsAt': currentTermStartsAt,
    'startsAt': startsAt,
    'endsAt': endsAt,
    'submittedAt': submittedAt,
    'reviewedAt': reviewedAt,
    'createdAt': createdAt,
    'expiresAt': expiresAt,
  };
}
