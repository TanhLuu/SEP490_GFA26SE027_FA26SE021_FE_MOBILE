/// An association the authenticated Company holds a Membership in (Company & Membership data).
final class CommunityAssociation {
  const CommunityAssociation({
    required this.tenantId,
    required this.name,
    required this.membershipStatus,
    this.associationStatus = 'ACTIVE',
  });

  final String tenantId;
  final String name;
  final String membershipStatus;
  final String associationStatus;

  bool get communityAvailable => associationStatus == 'ACTIVE';

  /// It operated before and does not now; false while the status is not known.
  bool get inactive => const {'SUSPENDED', 'CLOSING', 'CLOSED'}.contains(associationStatus);
}
