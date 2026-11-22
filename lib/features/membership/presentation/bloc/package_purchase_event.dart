part of 'package_purchase_bloc.dart';

sealed class PackagePurchaseEvent {
  const PackagePurchaseEvent();
}

final class PackagePurchaseLoadRequested extends PackagePurchaseEvent with Reply<void> {
  PackagePurchaseLoadRequested();
}

final class PackagePurchasePurchaseRequested extends PackagePurchaseEvent
    with Reply<PackagePurchaseResult?> {
  PackagePurchasePurchaseRequested(
    this.versionId, {
    this.operation = 'purchase',
    this.expectedSubscriptionId,
  });
  final String versionId;
  final String operation;
  final String? expectedSubscriptionId;
}

final class PackagePurchasePreviewRenewalRequested extends PackagePurchaseEvent
    with Reply<PackageRenewalQuote?> {
  PackagePurchasePreviewRenewalRequested();
}

final class PackagePurchaseRetryRequested extends PackagePurchaseEvent
    with Reply<PackagePurchaseResult?> {
  PackagePurchaseRetryRequested(this.subscriptionId);
  final String subscriptionId;
}

final class PackagePurchaseCancelRequested extends PackagePurchaseEvent with Reply<void> {
  PackagePurchaseCancelRequested(this.subscriptionId);
  final String subscriptionId;
}
