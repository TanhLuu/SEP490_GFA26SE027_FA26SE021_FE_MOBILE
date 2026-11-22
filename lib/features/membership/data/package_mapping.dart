import '../../../core/network/json_readers.dart';
import '../domain/package_promotion.dart';
import '../domain/package_offer.dart';
import '../domain/package_subscription.dart';
import '../domain/package_subscription_view.dart';
import '../domain/membership_options.dart';
import '../domain/package_renewal_quote.dart';
import '../domain/package_purchase_request.dart';
import '../domain/package_purchase_result.dart';

num? _number(Object? value) => num.tryParse('$value');
PackagePromotion packagePromotionFromJson(Json row) => PackagePromotion(
  name: textOf(row, 'name'),
  discountType: textOf(row, 'discountType'),
  endsAt: textOf(row, 'endsAt'),
  discountValue: _number(row['discountValue']),
  maxDiscountAmount: _number(row['maxDiscountAmount']),
  newPurchaseDiscount: _number(row['newPurchaseDiscount']),
  renewalDiscount: _number(row['renewalDiscount']),
  remainingRedemptions: _number(row['remainingRedemptions']),
);
const _offerKeys = {
  'name',
  'description',
  'packageId',
  'currentVersionId',
  'packageVersionId',
  'billingCycle',
  'price',
  'version',
  'promotion',
};
PackageOffer packageOfferFromJson(Json row) => PackageOffer(
  name: textOf(row, 'name'),
  description: textOf(row, 'description'),
  packageId: row['packageId']?.toString(),
  currentVersionId: row['currentVersionId']?.toString(),
  packageVersionId: row['packageVersionId']?.toString(),
  billingCycle: row['billingCycle']?.toString(),
  price: _number(row['price']),
  version: row['version'] is int ? row['version'] as int : null,
  promotion: row['promotion'] is Map
      ? packagePromotionFromJson(jsonObject(row['promotion']))
      : null,
  allowances: [
    for (final entry in row.entries)
      if (!_offerKeys.contains(entry.key) && (entry.value == null || _number(entry.value) != null))
        PackageAllowanceValue(entry.key, _number(entry.value)),
  ],
);
PackageSubscription packageSubscriptionFromJson(Json row) => PackageSubscription(
  status: textOf(row, 'status'),
  promotionName: textOf(row, 'promotionName'),
  subscriptionId: row['subscriptionId']?.toString(),
  packageVersionId: row['packageVersionId']?.toString(),
  billingInvoiceId: row['billingInvoiceId']?.toString(),
  clientRequestId: row['clientRequestId']?.toString(),
  startsAt: row['startsAt']?.toString(),
  endsAt: row['endsAt']?.toString(),
  dueAt: row['dueAt']?.toString(),
  replacedAt: row['replacedAt']?.toString(),
  operation: row['operation']?.toString(),
  purchaseKind: row['purchaseKind']?.toString(),
  discountAmount: _number(row['discountAmount']),
);
PackageSubscriptionView packageSubscriptionViewFromJson(Json row) => PackageSubscriptionView(
  subscription: packageSubscriptionFromJson(jsonObject(row['subscription'] ?? {})),
  packageVersion: packageOfferFromJson(jsonObject(row['packageVersion'] ?? {})),
);
MembershipOptions membershipOptionsFromJson(Json row) =>
    MembershipOptions(packages: jsonRows(row['packages']).map(packageOfferFromJson).toList());
PackageRenewalQuote packageRenewalQuoteFromJson(Json row) => PackageRenewalQuote(
  currentConfiguration: packageOfferFromJson(jsonObject(row['currentConfiguration'])),
  renewalConfiguration: packageOfferFromJson(jsonObject(row['renewalConfiguration'])),
  startsAt: row['startsAt']?.toString(),
  endsAt: row['endsAt']?.toString(),
  subscriptionId: row['subscriptionId']?.toString(),
  priceChanged: row['priceChanged'] == true,
  benefitsChanged: row['benefitsChanged'] == true,
);
PackagePurchaseResult packagePurchaseResultFromJson(Json row) => PackagePurchaseResult(
  purchase: row['purchase'] is Map
      ? packageSubscriptionViewFromJson(jsonObject(row['purchase']))
      : null,
  invoiceProvisioningStatus: textOf(row, 'invoiceProvisioningStatus'),
  warnings: jsonRows(row['warnings'] ?? [])
      .map(
        (w) => PackageAllowanceWarning(
          name: textOf(w, 'name'),
          used: _number(w['used']),
          targetLimit: _number(w['targetLimit']),
        ),
      )
      .toList(),
);

/// Request body of the purchase, change or renew command.
Json packagePurchaseBody(PackagePurchaseRequest request) => request.operation == 'renew'
    ? {
        'expectedPackageVersionId': request.packageVersionId,
        'expectedSubscriptionId': request.expectedSubscriptionId,
        'clientRequestId': request.clientRequestId,
      }
    : {
        'packageVersionId': request.packageVersionId,
        'clientRequestId': request.clientRequestId,
        if (request.operation == 'change') 'acceptRemainingTimeLoss': true,
      };
