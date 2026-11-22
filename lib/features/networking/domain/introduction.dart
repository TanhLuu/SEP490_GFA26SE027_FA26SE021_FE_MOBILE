/// One introduction of a company to another within an association (B2B introduction view).
final class Introduction {
  const Introduction({
    required this.introductionId,
    required this.fromCompanyId,
    required this.toCompanyId,
    required this.status,
    required this.introducerId,
    required this.introducerType,
    this.fromCompanyName,
    this.toCompanyName,
    this.message = '',
    this.createdAt,
  });

  final String introductionId;
  final String fromCompanyId;
  final String toCompanyId;

  /// PROPOSED, SENT, ACCEPTED, DECLINED or EXPIRED.
  final String status;
  final String introducerId;

  /// BUSINESS when a member company introduced the pair.
  final String introducerType;
  final String? fromCompanyName;
  final String? toCompanyName;
  final String message;
  final DateTime? createdAt;

  static bool _same(String a, String b) => a.toLowerCase() == b.toLowerCase();

  bool isRecipient(String companyId) => _same(toCompanyId, companyId);
  bool involves(String companyId) => isRecipient(companyId) || _same(fromCompanyId, companyId);
  bool get byBusiness => introducerType == 'BUSINESS';
  bool introducedBy(String companyId) => byBusiness && _same(introducerId, companyId);

  /// The introducer's name when it is one of the two introduced companies.
  String? get introducerName => _same(introducerId, fromCompanyId)
      ? fromCompanyName
      : _same(introducerId, toCompanyId)
      ? toCompanyName
      : null;
}
