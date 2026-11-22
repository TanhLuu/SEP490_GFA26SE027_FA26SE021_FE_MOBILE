import 'package_offer.dart';
import 'package_subscription.dart';

class PackageSubscriptionView {
  const PackageSubscriptionView({
    this.subscription = const PackageSubscription(),
    this.packageVersion = const PackageOffer(),
  });
  final PackageSubscription subscription;
  final PackageOffer packageVersion;
}
