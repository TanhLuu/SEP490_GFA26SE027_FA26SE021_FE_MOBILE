import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/utils/date_format.dart' show formatDateTime;
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../../payment/data/payment_repository.dart';
import '../../data/membership_repository.dart';
import '../workflow_messages.dart';
import '../bloc/membership_allowances_cubit.dart';
import 'membership_allowance_widgets.dart';
import 'package_promotion.dart';

class PackagePurchaseState {
  const PackagePurchaseState({
    this.offers = const [],
    this.terms = const [],
    this.busy = false,
    this.failure,
    this.notice,
  });
  final List<Json> offers, terms;
  final bool busy;
  final AppFailure? failure;
  final String? notice;
}

class PackagePurchaseCubit extends Cubit<PackagePurchaseState> {
  PackagePurchaseCubit(this.repository, this.companyId, this.member)
    : super(const PackagePurchaseState());
  final MembershipRepository repository;
  final String companyId;
  final Json member;
  Json? _request;
  String get id => textOf(member, 'membershipId');
  AppFailure _failure(Object e) =>
      e is AppFailure ? e : const AppFailure(FailureCategory.unexpected);
  Future<void> load() async {
    if (state.busy) return;
    emit(PackagePurchaseState(offers: state.offers, terms: state.terms, busy: true));
    try {
      final options = await repository.options(companyId, textOf(member, 'tenantId'));
      final terms = await repository.packageSubscriptions(companyId, id);
      if (!isClosed) {
        emit(PackagePurchaseState(offers: jsonRows(options['packages']), terms: terms));
      }
    } catch (e) {
      if (!isClosed) {
        emit(PackagePurchaseState(offers: state.offers, terms: state.terms, failure: _failure(e)));
      }
    }
  }

  Future<void> purchase(String versionId) async {
    if (state.busy) return;
    if (state.terms.any((item) {
      final term = jsonObject(item['subscription']);
      final starts = DateTime.tryParse(textOf(term, 'startsAt'));
      return term['status'] == 'PENDING' ||
          term['status'] == 'PAID' && starts != null && starts.isAfter(DateTime.now());
    })) {
      return;
    }
    if (_request != null && _request!['packageVersionId'] != versionId) {
      return;
    }
    _request ??= {'packageVersionId': versionId, 'clientRequestId': newPaymentRequestId()};
    await _write(() => repository.purchasePackage(companyId, id, _request!));
  }

  Future<void> retry(String subscriptionId) =>
      _write(() => repository.retryPackageInvoice(companyId, id, subscriptionId));
  Future<void> cancel(String subscriptionId) => _write(() async {
    await repository.cancelPackage(companyId, id, subscriptionId);
    return <String, Object?>{};
  }, checkProvisioning: false);
  Future<void> _write(Future<Json> Function() action, {bool checkProvisioning = true}) async {
    if (state.busy) return;
    final old = state;
    emit(PackagePurchaseState(offers: old.offers, terms: old.terms, busy: true));
    try {
      final result = await action();
      _request = null;
      final terms = await repository.packageSubscriptions(companyId, id);
      if (!isClosed) {
        emit(
          PackagePurchaseState(
            offers: old.offers,
            terms: terms,
            notice: !checkProvisioning || result['invoiceProvisioningStatus'] == 'PROVISIONED'
                ? null
                : 'Chưa tạo được hóa đơn. Vui lòng thử lại yêu cầu đã có.',
          ),
        );
      }
    } catch (e) {
      if (!isClosed) {
        emit(PackagePurchaseState(offers: old.offers, terms: old.terms, failure: _failure(e)));
      }
    }
  }
}

/// Package area of a membership: benefits in use, the bill waiting to be paid, packages to buy or
/// renew, and every past term grouped in one history list (a row each; tap for its details).
class MembershipPackagePanel extends StatelessWidget {
  const MembershipPackagePanel({
    super.key,
    required this.companyId,
    required this.member,
    this.historyFooter,
  });
  final String companyId;
  final Json member;

  /// Extra last row of the history card (the association membership history).
  final Widget? historyFooter;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) =>
            PackagePurchaseCubit(context.read<MembershipRepository>(), companyId, member)..load(),
      ),
      BlocProvider(
        create: (_) => MembershipAllowancesCubit(
          context.read<MembershipRepository>(),
          companyId,
          textOf(member, 'tenantId'),
          member['status'] == 'ACTIVE',
        )..load(),
      ),
    ],
    child: BlocBuilder<PackagePurchaseCubit, PackagePurchaseState>(
      builder: (context, state) {
        final cubit = context.read<PackagePurchaseCubit>();
        final benefits = context.watch<MembershipAllowancesCubit>().state;
        bool isPending(Json r) => jsonObject(r['subscription'])['status'] == 'PENDING';
        final pendingTerms = state.terms.where(isPending).toList();
        bool isScheduled(Json r) {
          final term = jsonObject(r['subscription']);
          final starts = DateTime.tryParse(textOf(term, 'startsAt'));
          return term['status'] == 'PAID' && starts != null && starts.isAfter(DateTime.now());
        }

        final scheduledTerms = state.terms.where(isScheduled).toList();
        final pastTerms = state.terms.where((r) => !isPending(r) && !isScheduled(r)).toList();
        final canBuy = const ['PENDING_FEE', 'ACTIVE', 'EXPIRED'].contains(member['status']);
        final end = DateTime.tryParse(textOf(member, 'endsAt'));
        final paidTermOpen =
            member['status'] == 'ACTIVE' && end != null && end.isAfter(DateTime.now());
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (benefits.busy || benefits.failure != null || benefits.usage.isNotEmpty) ...[
              const SectionTitle('Quyền lợi đang dùng'),
              if (benefits.busy) const LinearProgressIndicator(),
              if (benefits.failure != null)
                RecordError(
                  failure: benefits.failure!,
                  reload: context.read<MembershipAllowancesCubit>().load,
                  message: workflowFailure(benefits.failure!),
                ),
              if (benefits.usage.isNotEmpty) MembershipAllowanceUsageList(usage: benefits.usage),
              const SizedBox(height: AppSpacing.s5),
            ],
            if (state.busy) const LinearProgressIndicator(),
            if (state.failure != null)
              RecordError(
                failure: state.failure!,
                reload: cubit.load,
                message: workflowFailure(state.failure!),
              ),
            if (state.notice != null) InlineAlert(tone: AlertTone.warning, message: state.notice!),
            for (final item in pendingTerms)
              _PendingTerm(item: item, busy: state.busy, id: cubit.id),
            for (final item in scheduledTerms)
              AppPanel(
                children: [
                  const StatusBadge(label: 'Đã thanh toán kỳ tiếp theo', tone: StatusTone.success),
                  Text(
                    textOf(jsonObject(item['packageVersion']), 'name'),
                    style: AppTypography.titleSmall,
                  ),
                  Text(
                    'Bắt đầu từ ${_day(jsonObject(item['subscription'])['startsAt'])}. Quyền lợi hiện tại được giữ đến thời điểm đó.',
                  ),
                ],
              ),
            if (canBuy && pendingTerms.isEmpty && scheduledTerms.isEmpty) ...[
              SectionTitle(paidTermOpen ? 'Chọn gói cho kỳ tiếp theo' : 'Chọn gói hội viên'),
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s3),
                child: Text(
                  'Có thể trả trước để gia hạn hoặc chọn gói khác. Gói mới nối tiếp kỳ đang dùng; không hoàn tiền hoặc quy đổi thời gian còn lại.',
                  style: AppTypography.caption,
                ),
              ),
              if (!state.busy && state.offers.isEmpty)
                const EmptyBlock(
                  icon: Icons.inventory_2_outlined,
                  title: 'Hiệp hội chưa mở bán gói hội viên.',
                ),
              for (final offer in state.offers)
                _OfferCard(
                  offer: offer,
                  fields: benefits.fields,
                  current: member['packageId'] == offer['packageId'],
                  renewal: member['packageId'] == offer['packageId'] && member['endsAt'] != null,
                  paidTermOpen: paidTermOpen,
                  enabled: !state.busy && state.failure == null,
                  onBuy: () => cubit.purchase(textOf(offer, 'currentVersionId')),
                ),
            ] else if (!state.busy && state.offers.isEmpty && pendingTerms.isEmpty)
              Text('Hiệp hội chưa mở bán gói hội viên.', style: AppTypography.caption),
            if (pastTerms.isNotEmpty || historyFooter != null) ...[
              const SizedBox(height: AppSpacing.s3),
              const SectionTitle('Lịch sử gói & thanh toán'),
              _TermHistory(terms: pastTerms, busy: state.busy, id: cubit.id, footer: historyFooter),
            ],
          ],
        );
      },
    ),
  );
}

String _cycle(Object? value) => const {'MONTHLY': 'tháng', 'YEARLY': 'năm'}[value] ?? '$value';

String _day(Object? value) =>
    formatDateTime(DateTime.tryParse(value is String ? value : ''))?.split(' ').first ?? '—';

/// A package that can be bought or renewed: name, price per cycle, what it includes, the action.
class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.offer,
    required this.fields,
    required this.current,
    required this.renewal,
    required this.paidTermOpen,
    required this.enabled,
    required this.onBuy,
  });
  final Json offer;
  final List<Json> fields;
  final bool current, renewal, paidTermOpen, enabled;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final price = num.tryParse('${offer['price']}');
    final description = textOf(offer, 'description');
    final cycle = offer['billingCycle'];
    return AppPanel(
      children: [
        Row(
          children: [
            Expanded(child: Text(textOf(offer, 'name'), style: AppTypography.titleSmall)),
            if (current) const StatusBadge(label: 'Gói hiện tại', tone: StatusTone.info),
          ],
        ),
        if (price != null)
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: formatMoney(price),
                  style: AppTypography.titleLarge.copyWith(fontSize: 24),
                ),
                if (cycle != null)
                  TextSpan(text: ' / ${_cycle(cycle)}', style: AppTypography.bodyMedium),
              ],
            ),
          ),
        if (description.isNotEmpty) Text(description, style: AppTypography.bodyMedium),
        ...packageAllowanceWidgets(offer, fields),
        PackagePromotionNote(package: offer, renewal: renewal),
        FilledButton(
          onPressed: enabled ? onBuy : null,
          child: Text(paidTermOpen ? 'Đặt gói cho kỳ tiếp theo' : 'Chọn gói và tạo hóa đơn'),
        ),
      ],
    );
  }
}

/// The bill of a term not paid yet, kept above everything else with its action.
class _PendingTerm extends StatelessWidget {
  const _PendingTerm({required this.item, required this.busy, required this.id});
  final Json item;
  final bool busy;
  final String id;

  @override
  Widget build(BuildContext context) {
    final term = jsonObject(item['subscription']);
    final offer = jsonObject(item['packageVersion']);
    final price = num.tryParse('${offer['price']}') ?? 0;
    final discount = num.tryParse('${term['discountAmount'] ?? 0}') ?? 0;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.s4),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.accentSurface,
        borderRadius: AppRadius.xl,
        border: Border.all(color: AppColors.warningBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'KHOẢN CHỜ THANH TOÁN',
            style: AppTypography.eyebrow.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(textOf(offer, 'name'), style: AppTypography.titleSmall),
          const SizedBox(height: 2),
          Text(
            '${formatMoney(price - discount)} · Hạn ${_day(term['dueAt'])}',
            style: AppTypography.bodyMedium.copyWith(color: AppColors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.s3),
          _TermActions(term: term, busy: busy, id: id),
          TextButton(
            onPressed: () => _showTerm(context, item, busy: busy, id: id),
            child: const Text('Xem chi tiết'),
          ),
        ],
      ),
    );
  }
}

/// "Thanh toán gói" or "Thử tạo lại hóa đơn" for a pending term; nothing for other terms.
class _TermActions extends StatelessWidget {
  const _TermActions({required this.term, required this.busy, required this.id});
  final Json term;
  final bool busy;
  final String id;

  @override
  Widget build(BuildContext context) {
    if (term['status'] != 'PENDING') return const SizedBox.shrink();
    final checkout = term['billingInvoiceId'] != null
        ? FilledButton(
            onPressed: busy ? null : () => context.push('/payments/membership/$id'),
            child: const Text('Thanh toán gói'),
          )
        : OutlinedButton(
            onPressed: busy
                ? null
                : () => context.read<PackagePurchaseCubit>().retry(textOf(term, 'subscriptionId')),
            child: const Text('Thử tạo lại hóa đơn'),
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
                    await context.read<PackagePurchaseCubit>().cancel(
                      textOf(term, 'subscriptionId'),
                    );
                  }
                },
          child: const Text('Hủy yêu cầu mua / gia hạn'),
        ),
      ],
    );
  }
}

/// Past terms, one compact row each; the first three show, the rest behind "Xem tất cả".
class _TermHistory extends StatefulWidget {
  const _TermHistory({required this.terms, required this.busy, required this.id, this.footer});
  final List<Json> terms;
  final bool busy;
  final String id;
  final Widget? footer;

  @override
  State<_TermHistory> createState() => _TermHistoryState();
}

class _TermHistoryState extends State<_TermHistory> {
  static const _preview = 3;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final shown = _all ? widget.terms : widget.terms.take(_preview).toList();
    final rows = <Widget>[
      for (final item in shown)
        _TermRow(
          item: item,
          onTap: () => _showTerm(context, item, busy: widget.busy, id: widget.id),
        ),
      if (widget.terms.length > _preview)
        TextButton(
          onPressed: () => setState(() => _all = !_all),
          child: Text(_all ? 'Thu gọn' : 'Xem tất cả ${widget.terms.length} kỳ'),
        ),
      ?widget.footer,
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xl,
        border: Border.all(color: AppColors.border),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.xl,
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) Divider(height: 1, color: AppColors.border),
              rows[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// One term: package, period and amount on the left, its status on the right.
class _TermRow extends StatelessWidget {
  const _TermRow({required this.item, required this.onTap});
  final Json item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final term = jsonObject(item['subscription']);
    final offer = jsonObject(item['packageVersion']);
    final status = textOf(term, 'status');
    final price = num.tryParse('${offer['price']}') ?? 0;
    final discount = num.tryParse('${term['discountAmount'] ?? 0}') ?? 0;
    final kind = const {'RENEWAL': 'Gia hạn', 'NEW_PURCHASE': 'Mua mới'}[term['purchaseKind']];
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    kind == null ? textOf(offer, 'name') : '${textOf(offer, 'name')} · $kind',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySemiBold,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    term['startsAt'] == null
                        ? formatMoney(price - discount)
                        : '${_day(term['startsAt'])} – ${_day(term['endsAt'])} · ${formatMoney(price - discount)}',
                    style: AppTypography.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s2),
            StatusBadge(label: statusLabel(status), tone: statusToneOf(status)),
            Icon(Icons.chevron_right_rounded, color: AppColors.textPlaceholder),
          ],
        ),
      ),
    );
  }
}

/// Everything about one term, in a bottom sheet: benefits, price, discount, dates and action.
Future<void> _showTerm(BuildContext context, Json item, {required bool busy, required String id}) {
  final purchase = context.read<PackagePurchaseCubit>();
  final benefits = context.read<MembershipAllowancesCubit>();
  return showModalBottomSheet<void>(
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
        builder: (sheet, scroll) => _TermDetail(item: item, busy: busy, id: id, scroll: scroll),
      ),
    ),
  );
}

class _TermDetail extends StatelessWidget {
  const _TermDetail({
    required this.item,
    required this.busy,
    required this.id,
    required this.scroll,
  });
  final Json item;
  final bool busy;
  final String id;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final purchase = context.watch<PackagePurchaseCubit>().state;
    final current = purchase.terms.firstWhere(
      (entry) =>
          jsonObject(entry['subscription'])['subscriptionId'] ==
          jsonObject(item['subscription'])['subscriptionId'],
      orElse: () => item,
    );
    final term = jsonObject(current['subscription']);
    final offer = jsonObject(current['packageVersion']);
    final status = textOf(term, 'status');
    final fields = context.watch<MembershipAllowancesCubit>().state.fields;
    final price = num.tryParse('${offer['price']}') ?? 0;
    final paid = price - (num.tryParse('${term['discountAmount'] ?? 0}') ?? 0);
    final benefitLines = packageAllowanceWidgets(offer, fields);
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      children: [
        if (purchase.busy) const LinearProgressIndicator(),
        if (purchase.failure != null)
          InlineAlert(tone: AlertTone.danger, message: workflowFailure(purchase.failure!)),
        Row(
          children: [
            Expanded(
              child: Text(
                '${textOf(offer, 'name')} · Phiên bản ${offer['version']}',
                style: AppTypography.titleMedium,
              ),
            ),
            StatusBadge(label: statusLabel(status), tone: statusToneOf(status)),
          ],
        ),
        const SizedBox(height: AppSpacing.s4),
        Text(status == 'PAID' ? 'Đã thanh toán' : 'Số tiền', style: AppTypography.caption),
        Text(formatMoney(paid), style: AppTypography.titleLarge.copyWith(fontSize: 26)),
        Text(
          'Giá gói ${formatMoney(price)}${offer['billingCycle'] == null ? '' : ' / ${_cycle(offer['billingCycle'])}'}',
          style: AppTypography.bodyMedium,
        ),
        PurchaseDiscountNote(term: term, price: price),
        if (textOf(offer, 'description').isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s2),
          Text(textOf(offer, 'description'), style: AppTypography.caption),
        ],
        const SizedBox(height: AppSpacing.s3),
        RecordFacts(
          row: term,
          fields: const {
            'startsAt': 'Bắt đầu kỳ',
            'endsAt': 'Hết hạn kỳ',
            'dueAt': 'Hạn thanh toán',
          },
        ),
        if (benefitLines.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s4),
          Text('Quyền lợi trong gói', style: AppTypography.bodySemiBold),
          const SizedBox(height: AppSpacing.s2),
          ...benefitLines,
        ],
        const SizedBox(height: AppSpacing.s4),
        _TermActions(term: term, busy: purchase.busy, id: id),
      ],
    );
  }
}
