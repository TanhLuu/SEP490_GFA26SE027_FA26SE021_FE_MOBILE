class PackagePromotion {
  const PackagePromotion({
    this.name = '',
    this.discountType = '',
    this.endsAt = '',
    this.discountValue,
    this.maxDiscountAmount,
    this.newPurchaseDiscount,
    this.renewalDiscount,
    this.remainingRedemptions,
  });
  final String name, discountType, endsAt;
  final num? discountValue,
      maxDiscountAmount,
      newPurchaseDiscount,
      renewalDiscount,
      remainingRedemptions;
  num? discountFor(bool renewal) => renewal ? renewalDiscount : newPurchaseDiscount;
}
