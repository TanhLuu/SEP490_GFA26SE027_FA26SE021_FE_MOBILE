part of 'membership_package_panel.dart';

Future<void> _purchaseOffer(
  BuildContext context,
  PackagePurchaseBloc bloc,
  PackageOffer offer,
  MembershipRecord member,
  MembershipAllowancesState benefits,
  bool paidTermOpen,
) async {
  final renewal = _isRenewalPrice(member, offer);
  final current = paidTermOpen
      ? bloc.state.terms
            .where((r) => r.subscription.billingInvoiceId == member.billingInvoiceId)
            .firstOrNull
            ?.packageVersion
      : null;
  final confirmed = await showPackageReview(
    context,
    title: paidTermOpen ? 'Đổi gói ngay sau thanh toán?' : 'Xác nhận mua gói',
    message: paidTermOpen
        ? 'Gói mới bắt đầu một chu kỳ đầy đủ khi thanh toán được xác nhận. Lượt hỏi AI, kết nối và lịch hẹn được tính lại từ đầu theo gói mới. Gói cũ kết thúc ngay; thời gian còn lại không hoàn tiền hoặc quy đổi. Trước khi thanh toán thành công, gói cũ vẫn hoạt động.'
        : 'Tạo hóa đơn có hạn thanh toán 1 giờ. Gói chỉ có hiệu lực sau khi thanh toán được xác nhận.',
    confirmLabel: 'Xác nhận và thanh toán',
    details: [
      Text(offer.name),
      Text(
        '${formatMoney(num.tryParse('${offer.price}') ?? 0, currency: 'đ')} / ${membershipPackagePanelCycle(offer.billingCycle)}',
      ),
      PackagePromotionNote(package: offer, renewal: renewal),
      Text(
        'Cần thanh toán: ${formatMoney(packagePayableAmount(offer, renewal: renewal), currency: 'đ')}',
        style: AppTypography.titleSmall,
      ),
      if (current != null) ..._benefitChanges(current, offer, benefits),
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
      expectedAmount: packagePayableAmount(offer, renewal: renewal),
    );
  }
}

/// What changes with the new package, and which limits are already used up, before anything is paid.
List<Widget> _benefitChanges(
  PackageOffer current,
  PackageOffer next,
  MembershipAllowancesState benefits,
) {
  final changed = benefits.fields.where(
    (field) => current.allowanceValue(field.fieldName) != next.allowanceValue(field.fieldName),
  );
  // Monthly benefits start again with the new package; only what stays open can exceed its limit.
  final exceeded = benefits.usage.where((usage) {
    final limit = next.allowanceValue(usage.fieldName);
    return usage.periodEnd == null && limit != null && (usage.used ?? 0) > limit;
  });
  return [
    if (changed.isEmpty)
      const Text('Hạn mức quyền lợi giống gói đang dùng.')
    else ...[
      Text('Quyền lợi thay đổi', style: AppTypography.bodySemiBold),
      for (final field in changed)
        Text(
          '${field.name}: ${membershipPackagePanelAllowanceValue(current.allowanceValue(field.fieldName))} → ${membershipPackagePanelAllowanceValue(next.allowanceValue(field.fieldName))}',
        ),
    ],
    for (final usage in exceeded)
      InlineAlert(
        tone: AlertTone.warning,
        message:
            '${usage.name}: đang có ${usage.used}, gói mới chỉ cho ${next.allowanceValue(usage.fieldName)}. Bài đang mở được giữ nguyên nhưng chưa đăng thêm được.',
      ),
  ];
}
