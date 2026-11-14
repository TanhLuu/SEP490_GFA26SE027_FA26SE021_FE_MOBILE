part of 'membership_package_panel.dart';

Future<void> _purchaseOffer(
  BuildContext context,
  PackagePurchaseBloc bloc,
  PackageOffer offer,
  bool paidTermOpen,
) async {
  final confirmed = await showPackageReview(
    context,
    title: paidTermOpen ? 'Đổi gói ngay sau thanh toán?' : 'Xác nhận mua gói',
    message: paidTermOpen
        ? 'Gói mới bắt đầu một chu kỳ đầy đủ khi thanh toán được xác nhận. Gói cũ kết thúc ngay; thời gian còn lại không hoàn tiền hoặc quy đổi. Trước khi thanh toán thành công, gói cũ vẫn hoạt động.'
        : 'Tạo hóa đơn có hạn thanh toán 2 giờ. Gói chỉ có hiệu lực sau khi thanh toán được xác nhận.',
    confirmLabel: 'Xác nhận và thanh toán',
    details: [
      Text(offer.name),
      Text(
        '${formatMoney(num.tryParse('${offer.price}') ?? 0, currency: 'đ')} / ${membershipPackagePanelCycle(offer.billingCycle)}',
      ),
      PackagePromotionNote(package: offer, renewal: false),
      Text(
        'Cần thanh toán: ${formatMoney(packagePayableAmount(offer, renewal: false), currency: 'đ')}',
        style: AppTypography.titleSmall,
      ),
    ],
  );
  if (confirmed && context.mounted) {
    await membershipPackagePanelPurchaseAndCheckout(
      context,
      bloc,
      bloc.ask(
        PackagePurchasePurchaseRequested(
          (offer.currentVersionId ?? ''),
          operation: paidTermOpen ? 'change' : 'purchase',
        ),
      ),
      expectedAmount: packagePayableAmount(offer, renewal: false),
    );
  }
}
