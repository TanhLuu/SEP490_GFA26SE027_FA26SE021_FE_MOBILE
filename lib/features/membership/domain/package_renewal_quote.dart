import 'package_offer.dart';

class PackageRenewalQuote {
  const PackageRenewalQuote({
    this.currentConfiguration = const PackageOffer(),
    this.renewalConfiguration = const PackageOffer(),
    this.startsAt,
    this.endsAt,
    this.subscriptionId,
    this.priceChanged = false,
    this.benefitsChanged = false,
  });
  final PackageOffer currentConfiguration, renewalConfiguration;
  final String? startsAt, endsAt, subscriptionId;
  final bool priceChanged, benefitsChanged;
}
