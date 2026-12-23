import '../../domain/package_subscription_view.dart';
import '../../domain/package_purchase_result.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/json_readers.dart';
import '../../../../core/utils/date_format.dart' show formatDateTime;

import '../bloc/membership_allowances_bloc.dart';

import 'package:bizconnect_mobile/features/payment/payment_api.dart';
import '../bloc/package_purchase_bloc.dart';
import '../widgets/membership_package_panel_term_detail.dart';

Future<void> membershipPackagePanelPurchaseAndCheckout(
  BuildContext context,
  PackagePurchaseBloc bloc,
  Future<PackagePurchaseResult?> action, {
  num? expectedAmount,
}) async {
  final result = await action;
  if (!context.mounted || bloc.isClosed || result == null) return;
  final term = result.purchase?.subscription;
  final invoice = term?.billingInvoiceId ?? '';
  final subscription = term?.subscriptionId ?? '';
  if (isReference(invoice) && isReference(subscription)) {
    await context.push(
      '/payments/membership/${bloc.id}',
      extra: MembershipCheckoutRequest(
        subscriptionId: subscription,
        invoiceId: invoice,
        expectedAmount: expectedAmount,
      ),
    );
    if (!bloc.isClosed) await bloc.ask(PackagePurchaseLoadRequested());
  }
  if (context.mounted && !bloc.isClosed) bloc.onChanged?.call();
}

String membershipPackagePanelCycle(Object? value) =>
    const {'MONTHLY': 'tháng', 'YEARLY': 'năm'}[value] ?? '$value';

String membershipPackagePanelAllowanceValue(Object? value, String key) => value == null
    ? key == 'aiQuestionsPerMonth'
          ? 'Theo hạn mức gói hiệp hội'
          : 'Không giới hạn'
    : value == 0
    ? 'Không cho dùng'
    : '$value';

String membershipPackagePanelDay(Object? value) =>
    formatDateTime(DateTime.tryParse(value is String ? value : ''))?.split(' ').first ?? '—';

/// Payment is due within the hour, so the time matters as much as the day.
String membershipPackagePanelDeadline(Object? value) =>
    formatDateTime(DateTime.tryParse(value is String ? value : '')) ?? '—';

/// Everything about one term, in a bottom sheet: benefits, price, discount, dates and action.
Future<void> membershipPackagePanelShowTerm(
  BuildContext context,
  PackageSubscriptionView item, {
  required bool busy,
  required String id,
}) {
  final purchase = context.read<PackagePurchaseBloc>();
  final benefits = context.read<MembershipAllowancesBloc>();
  return showModalBottomSheet<void>(
    useSafeArea: true,
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: purchase),
        BlocProvider.value(value: benefits),
      ],
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.92,
        builder: (sheet, scroll) =>
            MembershipPackagePanelTermDetail(item: item, busy: busy, id: id, scroll: scroll),
      ),
    ),
  );
}
