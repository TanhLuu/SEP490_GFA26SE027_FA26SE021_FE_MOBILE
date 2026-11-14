import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../app/theme/app_spacing.dart';

import '../../domain/payment_repository.dart';
import '../../../../core/widgets/d_list.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/record_widgets.dart';
import 'package:bizconnect_mobile/features/company/company_api.dart';
import '../../../../core/utils/date_format.dart';
import 'package:bizconnect_mobile/features/membership/membership_api.dart';
import '../bloc/payment_cubit.dart';
import '../membership_checkout_request.dart';
import 'payos_facts.dart';
import 'membership_payment_view_payment_view_content.dart';
part 'membership_payment_view_list.dart';
part 'membership_payment_view_content.dart';

class MembershipPaymentView extends StatefulWidget {
  const MembershipPaymentView({super.key, this.checkout});
  final MembershipCheckoutRequest? checkout;
  @override
  State<MembershipPaymentView> createState() => _MembershipPaymentViewState();
}

class _MembershipPaymentViewState extends State<MembershipPaymentView> with WidgetsBindingObserver {
  bool _autoTried = false, _opening = false;
  String? _launchError;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) context.read<PaymentCubit>().synchronize();
  }

  Future<void> _pay({MembershipCheckoutRequest? expected}) async {
    if (_opening) return;
    setState(() {
      _opening = true;
      _launchError = null;
    });
    final cubit = context.read<PaymentCubit>();
    try {
      if (expected == null && cubit.state.failure != null) await cubit.load();
      final url = await cubit.checkout(expected: expected);
      if (url == null || !mounted) return;
      final uri = Uri.tryParse(url);
      if (uri == null ||
          uri.scheme != 'https' ||
          uri.userInfo.isNotEmpty ||
          !(uri.host == 'payos.vn' || uri.host.endsWith('.payos.vn'))) {
        setState(() => _launchError = 'Đường dẫn thanh toán không hợp lệ.');
        return;
      }
      if (!await launchUrl(uri, mode: LaunchMode.inAppBrowserView) && mounted) {
        setState(
          () => _launchError = 'Chưa mở được PayOS. Bạn có thể thử lại cùng khoản thanh toán.',
        );
      }
    } catch (_) {
      if (mounted) setState(() => _launchError = 'Chưa mở được PayOS. Vui lòng thử lại.');
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) => CompanyStandingBuilder(
    builder: (context, suspended, _) => BlocConsumer<PaymentCubit, PaymentState>(
      listener: (context, state) {
        if (!_autoTried &&
            widget.checkout != null &&
            !state.loading &&
            !state.busy &&
            state.member != null) {
          _autoTried = true;
          if (!suspended && state.failure == null) _pay(expected: widget.checkout);
        }
      },
      builder: (context, state) {
        final cubit = context.read<PaymentCubit>();
        final invoice = state.status?.invoice ?? const InvoiceRecord();
        final pending = state.paymentPending;
        final amount = invoice.remainingAmount ?? invoice.totalAmount ?? 0;
        final busy = state.loading || state.busy || _opening;
        final operation = state.purchase?.operation;
        final changedPrice = state.failure?.code == 'PAYMENT_AMOUNT_CHANGED';
        return Scaffold(
          appBar: AppBar(
            actions: [
              IconButton(
                tooltip: 'Cập nhật thanh toán',
                onPressed: busy ? null : cubit.synchronize,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          bottomNavigationBar: pending
              ? SafeArea(
                  top: false,
                  child: _MembershipPaymentViewSection(
                    busy: busy,
                    opening: _opening,
                    amount: amount,
                    onPressedCallback0: busy || (state.failure != null && !changedPrice)
                        ? null
                        : () => _pay(),
                    onPressedCallback1: busy || state.hasUnsettledFunds
                        ? null
                        : () async {
                            final confirmed = await showPackageReview(
                              context,
                              title: 'Hủy yêu cầu chưa thanh toán?',
                              message:
                                  'Hóa đơn đang chờ sẽ được hủy. Gói đang dùng và thời hạn đã thanh toán giữ nguyên.',
                              confirmLabel: 'Hủy yêu cầu',
                            );
                            if (confirmed && context.mounted) {
                              await cubit.cancelPendingPurchase();
                            }
                          },
                    state: state,
                    suspended: suspended,
                  ),
                )
              : null,
          body: _MembershipPaymentViewList(
            busy: busy,
            changedPrice: changedPrice,
            cubit: cubit,
            launchError: _launchError,
            pending: pending,
            operation: operation,
            amount: amount,
            invoice: invoice,
            state: state,
            suspended: suspended,
          ),
        );
      },
    ),
  );
}

class _MembershipPaymentViewSection extends StatelessWidget {
  const _MembershipPaymentViewSection({
    required this.busy,
    required this.opening,
    required this.amount,
    required this.onPressedCallback0,
    required this.onPressedCallback1,
    required this.state,
    required this.suspended,
  });

  final bool busy;
  final bool opening;
  final num amount;

  final void Function()? onPressedCallback0;

  final void Function()? onPressedCallback1;

  final PaymentState state;

  final bool suspended;

  @override
  Widget build(BuildContext context) {
    final busy = this.busy;
    final opening = this.opening;
    final amount = this.amount;
    final onPressedCallback0 = this.onPressedCallback0;
    final onPressedCallback1 = this.onPressedCallback1;
    final state = this.state;
    final suspended = this.suspended;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen, vertical: AppSpacing.s3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!state.hasUnsettledFunds && !suspended)
            FilledButton(
              onPressed: onPressedCallback0,
              child: Text(
                opening
                    ? 'Đang mở PayOS…'
                    : busy
                    ? 'Đang cập nhật…'
                    : '${state.attempt == null ? 'Thanh toán' : 'Tiếp tục thanh toán'} ${formatMoney(amount, currency: 'đ')}',
              ),
            ),
          TextButton(onPressed: onPressedCallback1, child: const Text('Hủy yêu cầu thanh toán')),
        ],
      ),
    );
  }
}
