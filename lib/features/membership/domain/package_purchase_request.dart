/// One package purchase, change or renewal attempt. The same request (and client request id) is
/// sent again on retry, so the Backend never opens a second invoice for one attempt.
final class PackagePurchaseRequest {
  const PackagePurchaseRequest({
    required this.operation,
    required this.packageVersionId,
    required this.clientRequestId,
    this.expectedSubscriptionId,
  });

  /// purchase, change (accepts losing the remaining time) or renew.
  final String operation;
  final String packageVersionId;
  final String clientRequestId;

  /// The term being renewed (renew only).
  final String? expectedSubscriptionId;
}
