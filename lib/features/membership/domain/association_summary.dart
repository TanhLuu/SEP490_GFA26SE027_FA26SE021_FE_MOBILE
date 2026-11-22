class AssociationRelationship {
  const AssociationRelationship({
    this.membershipId,
    this.membershipStatus = '',
    this.applicationStatus = '',
  });
  final String? membershipId;
  final String membershipStatus, applicationStatus;
}

class AssociationSummary {
  const AssociationSummary({
    this.tenantId = '',
    this.displayName = '',
    this.shortName = '',
    this.legalVerifiedAt = '',
    this.relationship,
  });
  final String tenantId, displayName, shortName, legalVerifiedAt;
  final AssociationRelationship? relationship;
}
