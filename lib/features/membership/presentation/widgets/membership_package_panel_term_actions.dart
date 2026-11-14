import '../../domain/package_subscription.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/confirm_sheet.dart';

import 'package:bizconnect_mobile/features/payment/payment_api.dart';
import '../bloc/package_purchase_cubit.dart';
import '../pages/membership_package_panel_helpers.dart';

/// "Thanh toán gói" or "Thử tạo lại hóa đơn" for a pending term; nothing for other terms.
class MembershipPackagePanelTermActions extends StatelessWidget {
  const MembershipPackagePanelTermActions({
    super.key,
    required this.term,
    required this.busy,
    required this.id,
  });
  final PackageSubscription term;
  final bool busy;
  final String id;

  @override
  Widget build(BuildContext context) {
    if (term.status != 'PENDING') return const SizedBox.shrink();
    final checkout = term.billingInvoiceId != null
        ? FilledButton(
            onPressed: busy
                ? null
                : () async {
                    final cubit = context.read<PackagePurchaseCubit>();
                    await context.push(
                      '/payments/membership/$id',
                      extra: MembershipCheckoutRequest(
                        subscriptionId: (term.subscriptionId ?? ''),
                        invoiceId: (term.billingInvoiceId ?? ''),
                      ),
                    );
                    if (!cubit.isClosed) await cubit.load();
                    if (context.mounted && !cubit.isClosed) cubit.onChanged?.call();
                  },
            child: const Text('Thanh toán gói'),
          )
        : OutlinedButton(
            onPressed: busy
                ? null
                : () {
                    final cubit = context.read<PackagePurchaseCubit>();
                    membershipPackagePanelPurchaseAndCheckout(
                      context,
                      cubit,
                      cubit.retry((term.subscriptionId ?? '')),
                    );
                  },
            child: const Text('Thử lại thanh toán'),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        checkout,
        TextButton(
          onPressed: busy
              ? null
              : () async {
                  final confirmed = await showConfirmSheet(
                    context,
                    title: 'Hủy yêu cầu mua / gia hạn gói?',
                    message:
                        'Chỉ hủy khoản chưa nhận tiền. Gói đang sử dụng và thời hạn đã thanh toán được giữ nguyên; bạn vẫn ở lại hiệp hội.',
                    confirmLabel: 'Hủy yêu cầu',
                  );
                  if (confirmed && context.mounted) {
                    await context.read<PackagePurchaseCubit>().cancel((term.subscriptionId ?? ''));
                  }
                },
          child: const Text('Hủy yêu cầu mua / gia hạn'),
        ),
      ],
    );
  }
}
