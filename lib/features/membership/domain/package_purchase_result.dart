import 'package_subscription_view.dart';

class PackageAllowanceWarning {
  const PackageAllowanceWarning({this.name = '', this.used, this.targetLimit});
  final String name;
  final num? used, targetLimit;
}

class PackagePurchaseResult {
  const PackagePurchaseResult({
    this.purchase,
    this.warnings = const [],
    this.invoiceProvisioningStatus = '',
  });
  final PackageSubscriptionView? purchase;
  final List<PackageAllowanceWarning> warnings;
  final String invoiceProvisioningStatus;
}
