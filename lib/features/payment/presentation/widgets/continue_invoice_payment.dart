import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/widgets/inline_alert.dart';
import 'package:bizconnect_mobile/features/auth/auth_api.dart';
import 'package:bizconnect_mobile/features/membership/membership_api.dart';
import '../../domain/payment_repository.dart';
import '../bloc/invoice_checkout_bloc.dart';

class ContinueInvoicePayment extends StatelessWidget {
  const ContinueInvoicePayment({
    super.key,
    required this.invoiceId,
    required this.companyId,
    required this.onUpdated,
  });
  final String invoiceId, companyId;
  final VoidCallback onUpdated;

  @override
  Widget build(BuildContext context) {
    final account = context.read<AuthBloc>().state.account;
    if (account == null) return const SizedBox.shrink();
    return BlocProvider(
      create: (_) =>
          InvoiceCheckoutBloc(context.read<PaymentRepository>(), account.id, companyId, invoiceId),
      child: _ContinueView(onUpdated: onUpdated),
    );
  }
}

class _ContinueView extends StatefulWidget {
  const _ContinueView({required this.onUpdated});
  final VoidCallback onUpdated;
  @override
  State<_ContinueView> createState() => _ContinueViewState();
}

class _ContinueViewState extends State<_ContinueView> with WidgetsBindingObserver {
  String? _launchError;
  bool _opening = false;
  bool _away = false;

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
    if (!_away || state != AppLifecycleState.resumed) return;
    _away = false;
    context.read<InvoiceCheckoutBloc>().add(const InvoiceCheckoutSynchronizeRequested());
  }

  Future<void> _resume() async {
    if (_opening) return;
    setState(() {
      _opening = true;
      _launchError = null;
    });
    final url = await context.read<InvoiceCheckoutBloc>().ask(InvoiceCheckoutResumeRequested());
    if (!mounted) return;
    if (url != null) {
      try {
        _away = true;
        if (!await launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView)) {
          _away = false;
          if (mounted) setState(() => _launchError = 'Không thể mở PayOS. Vui lòng thử lại.');
        }
      } catch (_) {
        _away = false;
        if (mounted) setState(() => _launchError = 'Không thể mở PayOS. Vui lòng thử lại.');
      }
    }
    if (mounted) setState(() => _opening = false);
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<InvoiceCheckoutBloc, InvoiceCheckoutState>(
    listener: (context, state) {
      if (state.refreshInvoice) widget.onUpdated();
    },
    builder: (context, state) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed: state.busy || _opening ? null : _resume,
          child: Text(state.busy || _opening ? 'Đang mở thanh toán…' : 'Tiếp tục thanh toán'),
        ),
        TextButton(
          onPressed: state.busy || _opening
              ? null
              : () => context.read<InvoiceCheckoutBloc>().add(
                  const InvoiceCheckoutSynchronizeRequested(),
                ),
          child: const Text('Kiểm tra thanh toán'),
        ),
        if (state.failure != null)
          InlineAlert(
            tone: AlertTone.danger,
            message: switch (state.failure!.code) {
              'PAYMENT_REQUIRES_RECONCILIATION' =>
                'Đã ghi nhận tiền tại PayOS. Vui lòng kiểm tra giao dịch trước khi chuyển thêm.',
              'PAYOS_PAYMENT_URL_INVALID' =>
                'Chưa lấy được link PayOS hợp lệ. Vui lòng thử lại với cùng hóa đơn.',
              _ => workflowFailure(state.failure!),
            },
          ),
        if (_launchError != null) InlineAlert(tone: AlertTone.danger, message: _launchError!),
      ],
    ),
  );
}
