/// An association the authenticated Company holds a Membership in (Company & Membership data).
final class CommunityAssociation {
  const CommunityAssociation({
    required this.tenantId,
    required this.name,
    required this.membershipStatus,
  });

  final String tenantId;
  final String name;
  final String membershipStatus;
}
