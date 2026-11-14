import '../../../../core/utils/date_format.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';

import '../bloc/membership_allowances_bloc.dart';

import 'package_promotion.dart';
import 'membership_package_review.dart';

import '../bloc/package_purchase_bloc.dart';
import 'membership_package_panel_helpers.dart';

Future<void> renewCurrentMembership(
  BuildContext context,
  PackagePurchaseBloc bloc,
  MembershipAllowancesState benefits,
  PackagePurchaseState state,
) async {
  final quote = await bloc.ask(PackagePurchasePreviewRenewalRequested());
  if (quote == null || !context.mounted) return;
  final next = quote.renewalConfiguration;
  final current = quote.currentConfiguration;
  final offer = state.offers.where((r) => r.currentVersionId == next.packageVersionId).firstOrNull;
  final expectedAmount = packagePayableAmount(offer ?? next, renewal: true);
  final confirmed = await showPackageReview(
    context,
    title: 'Gia hạn gói đang sử dụng',
    message:
        'Kỳ gia hạn nối tiếp kỳ đang dùng; nếu đã hết hạn thì bắt đầu khi đăng ký. Quyền lợi chỉ áp dụng sau xác nhận thanh toán. Hạn thanh toán yêu cầu mới là 2 giờ.',
    confirmLabel: 'Xác nhận và thanh toán',
    details: [
      Text(
        '${next.name} · ${formatMoney(num.tryParse('${next.price}') ?? 0, currency: 'đ')} / ${membershipPackagePanelCycle(next.billingCycle)}',
      ),
      Text(
        'Dự kiến: ${membershipPackagePanelDay(quote.startsAt)} – ${membershipPackagePanelDay(quote.endsAt)}',
      ),
      if (quote.priceChanged == true)
        Text(
          'Giá kỳ trước: ${formatMoney(num.tryParse('${current.price}') ?? 0, currency: 'đ')}. Giá gia hạn: ${formatMoney(num.tryParse('${next.price}') ?? 0, currency: 'đ')}.',
        ),
      if (offer != null) PackagePromotionNote(package: offer, renewal: true),
      Text(
        'Cần thanh toán: ${formatMoney(expectedAmount, currency: 'đ')}',
        style: AppTypography.titleSmall,
      ),
      for (final field in benefits.fields.where(
        (f) => current.allowanceValue(f.fieldName) != next.allowanceValue(f.fieldName),
      ))
        Text(
          '${field.name}: ${membershipPackagePanelAllowanceValue(current.allowanceValue(field.fieldName), field.fieldName)} → ${membershipPackagePanelAllowanceValue(next.allowanceValue(field.fieldName), field.fieldName)}',
        ),
      if (quote.benefitsChanged != true) const Text('Quyền lợi giữ nguyên.'),
    ],
  );
  if (confirmed && context.mounted) {
    await membershipPackagePanelPurchaseAndCheckout(
      context,
      bloc,
      bloc.ask(
        PackagePurchasePurchaseRequested(
          (next.packageVersionId ?? ''),
          operation: 'renew',
          expectedSubscriptionId: (quote.subscriptionId ?? ''),
        ),
      ),
      expectedAmount: expectedAmount,
    );
  }
}
