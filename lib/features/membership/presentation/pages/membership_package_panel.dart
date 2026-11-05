import '../widgets/membership_sections.dart';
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
import 'membership_package_review.dart';
import '../../../payment/presentation/membership_checkout_request.dart';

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
  PackagePurchaseCubit(this.repository, this.companyId, this.member, {this.onChanged})
    : super(const PackagePurchaseState());
  final MembershipRepository repository;
  final String companyId;
  final Json member;
  final VoidCallback? onChanged;
  Json? _request;
  String? _requestOperation;
  String get id => textOf(member, 'membershipId');
  AppFailure _failure(Object e) =>
      e is AppFailure ? e : const AppFailure(FailureCategory.unexpected);
  Future<void> load() async {
    if (state.busy) return;
    emit(PackagePurchaseState(offers: state.offers, terms: state.terms, busy: true));
    try {
      final options = await repository.options(companyId, textOf(member, 'tenantId'));
      final terms = await repository.packageSubscriptions(companyId, id);
      if (_request != null &&
          terms.any(
            (item) =>
                jsonObject(item['subscription'])['clientRequestId'] == _request!['clientRequestId'],
          )) {
        _request = null;
        _requestOperation = null;
      }
      if (!isClosed) {
        emit(PackagePurchaseState(offers: jsonRows(options['packages']), terms: terms));
      }
    } catch (e) {
      if (!isClosed) {
        emit(PackagePurchaseState(offers: state.offers, terms: state.terms, failure: _failure(e)));
      }
    }
  }

  Future<Json?> purchase(
    String versionId, {
    String operation = 'purchase',
    String? expectedSubscriptionId,
  }) async {
    if (state.busy) return null;
    if (state.terms.any((item) {
      final term = jsonObject(item['subscription']);
      final starts = DateTime.tryParse(textOf(term, 'startsAt'));
      return term['status'] == 'PENDING' ||
          term['status'] == 'PAID' && starts != null && starts.isAfter(DateTime.now());
    })) {
      return null;
    }
    if (_request != null &&
        ((_request!['packageVersionId'] ?? _request!['expectedPackageVersionId']) != versionId ||
            _requestOperation != operation)) {
      return null;
    }
    _requestOperation = operation;
    _request ??= operation == 'renew'
        ? {
            'expectedPackageVersionId': versionId,
            'expectedSubscriptionId': expectedSubscriptionId,
            'clientRequestId': newPaymentRequestId(),
          }
        : {
            'packageVersionId': versionId,
            'clientRequestId': newPaymentRequestId(),
            if (operation == 'change') 'acceptRemainingTimeLoss': true,
          };
    return _write(
      () => repository.purchasePackage(companyId, id, _request!, operation: operation),
      notifyParent: false,
    );
  }

  Future<Json?> previewRenewal() async {
    if (state.busy) return null;
    final old = state;
    emit(PackagePurchaseState(offers: old.offers, terms: old.terms, busy: true));
    try {
      final quote = await repository.renewalPreview(companyId, id);
      if (!isClosed) emit(PackagePurchaseState(offers: old.offers, terms: old.terms));
      return quote;
    } catch (e) {
      if (!isClosed) {
        emit(PackagePurchaseState(offers: old.offers, terms: old.terms, failure: _failure(e)));
      }
      return null;
    }
  }

  Future<void> activate(String subscriptionId) async {
    await _write(
      () => repository.activatePackageNow(companyId, id, subscriptionId),
      checkProvisioning: false,
    );
  }

  Future<Json?> retry(String subscriptionId) => _write(
    () => repository.retryPackageInvoice(companyId, id, subscriptionId),
    notifyParent: false,
  );
  Future<void> cancel(String subscriptionId) async {
    await _write(() async {
      await repository.cancelPackage(companyId, id, subscriptionId);
      return <String, Object?>{};
    }, checkProvisioning: false);
  }

  Future<Json?> _write(
    Future<Json> Function() action, {
    bool checkProvisioning = true,
    bool notifyParent = true,
  }) async {
    if (state.busy) return null;
    final old = state;
    Json? completed;
    emit(PackagePurchaseState(offers: old.offers, terms: old.terms, busy: true));
    try {
      final result = await action();
      completed = result;
      final warnings = jsonRows(result['warnings'] ?? []);
      _request = null;
      _requestOperation = null;
      final terms = await repository.packageSubscriptions(companyId, id);
      if (!isClosed) {
        emit(
          PackagePurchaseState(
            offers: old.offers,
            terms: terms,
            notice: warnings.isNotEmpty
                ? warnings
                      .map(
                        (w) =>
                            '${textOf(w, 'name')}: đã dùng ${w['used']}, hạn mức gói mới ${w['targetLimit']}. Lượt đã dùng được giữ nguyên.',
                      )
                      .join('\n')
                : !checkProvisioning || result['invoiceProvisioningStatus'] == 'PROVISIONED'
                ? null
                : 'Chưa tạo được hóa đơn. Vui lòng thử lại yêu cầu đã có.',
          ),
        );
        if (notifyParent) onChanged?.call();
      }
    } catch (e) {
      final failure = _failure(e);
      if (failure.statusCode != null && failure.statusCode! >= 400 && failure.statusCode! < 500) {
        _request = null;
        _requestOperation = null;
      }
      if (!isClosed) {
        emit(PackagePurchaseState(offers: old.offers, terms: old.terms, failure: _failure(e)));
      }
    }
    return completed;
  }
}

Future<void> _purchaseAndCheckout(
  BuildContext context,
  PackagePurchaseCubit cubit,
  Future<Json?> action, {
  num? expectedAmount,
}) async {
  final result = await action;
  if (!context.mounted || cubit.isClosed || result == null) return;
  final purchase = result['purchase'];
  final term = purchase is Map ? jsonObject(purchase['subscription'] ?? {}) : <String, dynamic>{};
  final invoice = textOf(term, 'billingInvoiceId');
  final subscription = textOf(term, 'subscriptionId');
  if (isReference(invoice) && isReference(subscription)) {
    await context.push(
      '/payments/membership/${cubit.id}',
      extra: MembershipCheckoutRequest(
        subscriptionId: subscription,
        invoiceId: invoice,
        expectedAmount: expectedAmount,
      ),
    );
  }
  if (!cubit.isClosed) await cubit.load();
  if (context.mounted && !cubit.isClosed) cubit.onChanged?.call();
}

/// Package area of a membership: benefits in use, the bill waiting to be paid, packages to buy or
/// renew, and every past term grouped in one history list (a row each; tap for its details).
class MembershipPackagePanel extends StatelessWidget {
  const MembershipPackagePanel({
    super.key,
    required this.companyId,
    required this.member,
    this.historyFooter,
    this.onChanged,
  });
  final String companyId;
  final Json member;

  /// Extra last row of the history card (the association membership history).
  final Widget? historyFooter;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) => PackagePurchaseCubit(
          context.read<MembershipRepository>(),
          companyId,
          member,
          onChanged: onChanged,
        )..load(),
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
          return term['status'] == 'PAID' &&
              term['replacedAt'] == null &&
              starts != null &&
              starts.isAfter(DateTime.now());
        }

        final scheduledTerms = state.terms.where(isScheduled).toList()
          ..sort(
            (a, b) => textOf(
              jsonObject(a['subscription']),
              'startsAt',
            ).compareTo(textOf(jsonObject(b['subscription']), 'startsAt')),
          );
        final pastTerms = state.terms.where((r) => !isPending(r) && !isScheduled(r)).toList();
        final canBuy = const ['PENDING_FEE', 'ACTIVE', 'EXPIRED'].contains(member['status']);
        final end = DateTime.tryParse(textOf(member, 'currentTermEndsAt'));
        final paidTermOpen =
            member['status'] == 'ACTIVE' && end != null && end.isAfter(DateTime.now());
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state.busy) const LinearProgressIndicator(),
            if (state.failure != null)
              RecordError(
                failure: state.failure!,
                reload: cubit.load,
                message: workflowFailure(state.failure!),
              ),
            if (state.notice != null) InlineAlert(tone: AlertTone.warning, message: state.notice!),
            MembershipSections(
              needsPayment: pendingTerms.isNotEmpty,
              overview: [
                if (benefits.busy || benefits.failure != null || benefits.usage.isNotEmpty) ...[
                  if (benefits.busy) const LinearProgressIndicator(),
                  if (benefits.failure != null)
                    RecordError(
                      failure: benefits.failure!,
                      reload: context.read<MembershipAllowancesCubit>().load,
                      message: workflowFailure(benefits.failure!),
                    ),
                  if (benefits.usage.isNotEmpty)
                    MembershipAllowanceUsageList(usage: benefits.usage),
                  const SizedBox(height: AppSpacing.s5),
                ],

                if (!benefits.busy && benefits.failure == null && benefits.usage.isEmpty)
                  const Text('Chưa có quyền lợi đang sử dụng.'),
              ],
              packages: [
                for (final item in pendingTerms)
                  _PendingTerm(item: item, busy: state.busy, id: cubit.id),
                for (final item in scheduledTerms)
                  AppPanel(
                    children: [
                      const StatusBadge(
                        label: 'Đã thanh toán kỳ tiếp theo',
                        tone: StatusTone.success,
                      ),
                      Text(
                        textOf(jsonObject(item['packageVersion']), 'name'),
                        style: AppTypography.titleSmall,
                      ),
                      if (item == scheduledTerms.first && paidTermOpen)
                        FilledButton(
                          onPressed: state.busy
                              ? null
                              : () async {
                                  final confirmed = await showPackageReview(
                                    context,
                                    title: 'Áp dụng gói đã thanh toán ngay?',
                                    message:
                                        'Gói cũ kết thúc ngay; thời gian còn lại không hoàn tiền hoặc quy đổi. Kỳ đã trả tiền bắt đầu một chu kỳ đầy đủ từ bây giờ, giữ nguyên hóa đơn và không thu thêm tiền. Các kỳ trả trước phía sau được xếp nối tiếp, giữ đủ thời lượng.',
                                    confirmLabel: 'Xác nhận áp dụng ngay',
                                  );
                                  if (confirmed && context.mounted) {
                                    await cubit.activate(
                                      textOf(jsonObject(item['subscription']), 'subscriptionId'),
                                    );
                                  }
                                },
                          child: const Text('Áp dụng gói đã thanh toán ngay'),
                        ),
                      Text(
                        'Bắt đầu từ ${_day(jsonObject(item['subscription'])['startsAt'])}. Quyền lợi hiện tại được giữ đến thời điểm đó.',
                      ),
                    ],
                  ),
                if (canBuy && pendingTerms.isEmpty && scheduledTerms.isEmpty) ...[
                  if (member['packageId'] != null)
                    FilledButton(
                      onPressed: state.busy
                          ? null
                          : () async {
                              final quote = await cubit.previewRenewal();
                              if (quote == null || !context.mounted) return;
                              final next = jsonObject(quote['renewalConfiguration']);
                              final current = jsonObject(quote['currentConfiguration']);
                              final offer = state.offers
                                  .where((r) => r['currentVersionId'] == next['packageVersionId'])
                                  .firstOrNull;
                              final expectedAmount = packagePayableAmount(
                                offer ?? next,
                                renewal: true,
                              );
                              final confirmed = await showPackageReview(
                                context,
                                title: 'Gia hạn gói đang sử dụng',
                                message:
                                    'Kỳ gia hạn nối tiếp kỳ đang dùng; nếu đã hết hạn thì bắt đầu khi đăng ký. Quyền lợi chỉ áp dụng sau xác nhận thanh toán. Hạn thanh toán yêu cầu mới là 1 ngày.',
                                confirmLabel: 'Xác nhận và thanh toán',
                                details: [
                                  Text(
                                    '${textOf(next, 'name')} · ${formatMoney(num.tryParse('${next['price']}') ?? 0)} / ${_cycle(next['billingCycle'])}',
                                  ),
                                  Text(
                                    'Dự kiến: ${_day(quote['startsAt'])} – ${_day(quote['endsAt'])}',
                                  ),
                                  if (quote['priceChanged'] == true)
                                    Text(
                                      'Giá kỳ trước: ${formatMoney(num.tryParse('${current['price']}') ?? 0)}. Giá gia hạn: ${formatMoney(num.tryParse('${next['price']}') ?? 0)}.',
                                    ),
                                  if (offer != null)
                                    PackagePromotionNote(package: offer, renewal: true),
                                  Text(
                                    'Cần thanh toán: ${formatMoney(expectedAmount)}',
                                    style: AppTypography.titleSmall,
                                  ),
                                  for (final field in benefits.fields.where(
                                    (f) => current[f['fieldName']] != next[f['fieldName']],
                                  ))
                                    Text(
                                      '${textOf(field, 'name')}: ${_allowanceValue(current[field['fieldName']], textOf(field, 'fieldName'))} → ${_allowanceValue(next[field['fieldName']], textOf(field, 'fieldName'))}',
                                    ),
                                  if (quote['benefitsChanged'] != true)
                                    const Text('Quyền lợi giữ nguyên.'),
                                ],
                              );
                              if (confirmed && context.mounted) {
                                await _purchaseAndCheckout(
                                  context,
                                  cubit,
                                  cubit.purchase(
                                    textOf(next, 'packageVersionId'),
                                    operation: 'renew',
                                    expectedSubscriptionId: textOf(quote, 'subscriptionId'),
                                  ),
                                  expectedAmount: expectedAmount,
                                );
                              }
                            },
                      child: const Text('Gia hạn gói hiện tại'),
                    ),
                  SectionTitle(paidTermOpen ? 'Khám phá gói khác' : 'Chọn gói hội viên'),
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.s3),
                    child: Text(
                      'Yêu cầu mới có hạn thanh toán 1 ngày. Gia hạn nối tiếp kỳ đang dùng; đổi gói áp dụng ngay sau xác nhận thanh toán.',
                      style: AppTypography.caption,
                    ),
                  ),
                  if (!state.busy && state.offers.isEmpty)
                    const EmptyBlock(
                      icon: Icons.inventory_2_outlined,
                      title: 'Hiệp hội chưa mở bán gói hội viên.',
                    ),
                  for (final offer in state.offers.where(
                    (offer) =>
                        !paidTermOpen ||
                        offer['packageId'] != member['packageId'] ||
                        state.terms.any(
                          (r) =>
                              jsonObject(r['subscription'])['billingInvoiceId'] ==
                                  member['billingInvoiceId'] &&
                              jsonObject(r['subscription'])['packageVersionId'] !=
                                  offer['currentVersionId'],
                        ),
                  ))
                    _OfferCard(
                      offer: offer,
                      fields: benefits.fields,
                      current: member['packageId'] == offer['packageId'],
                      renewal: false,
                      paidTermOpen: paidTermOpen,
                      enabled: !state.busy && state.failure == null,
                      onBuy: () async {
                        final confirmed = await showPackageReview(
                          context,
                          title: paidTermOpen ? 'Đổi gói ngay sau thanh toán?' : 'Xác nhận mua gói',
                          message: paidTermOpen
                              ? 'Gói mới bắt đầu một chu kỳ đầy đủ khi thanh toán được xác nhận. Gói cũ kết thúc ngay; thời gian còn lại không hoàn tiền hoặc quy đổi. Trước khi thanh toán thành công, gói cũ vẫn hoạt động.'
                              : 'Tạo hóa đơn có hạn thanh toán 1 ngày. Gói chỉ có hiệu lực sau khi thanh toán được xác nhận.',
                          confirmLabel: 'Xác nhận và thanh toán',
                          details: [
                            Text(textOf(offer, 'name')),
                            Text(
                              '${formatMoney(num.tryParse('${offer['price']}') ?? 0)} / ${_cycle(offer['billingCycle'])}',
                            ),
                            PackagePromotionNote(package: offer, renewal: false),
                            Text(
                              'Cần thanh toán: ${formatMoney(packagePayableAmount(offer, renewal: false))}',
                              style: AppTypography.titleSmall,
                            ),
                          ],
                        );
                        if (confirmed && context.mounted) {
                          await _purchaseAndCheckout(
                            context,
                            cubit,
                            cubit.purchase(
                              textOf(offer, 'currentVersionId'),
                              operation: paidTermOpen ? 'change' : 'purchase',
                            ),
                            expectedAmount: packagePayableAmount(offer, renewal: false),
                          );
                        }
                      },
                    ),
                ] else if (!state.busy && state.offers.isEmpty && pendingTerms.isEmpty)
                  Text('Hiệp hội chưa mở bán gói hội viên.', style: AppTypography.caption),
              ],
              history: [
                if (pastTerms.isNotEmpty || historyFooter != null) ...[
                  const SizedBox(height: AppSpacing.s3),
                  _TermHistory(
                    terms: pastTerms,
                    busy: state.busy,
                    id: cubit.id,
                    footer: historyFooter,
                  ),
                ],
                if (pastTerms.isEmpty && historyFooter == null)
                  const Text('Chưa có lịch sử gói hội viên.'),
              ],
            ),
          ],
        );
      },
    ),
  );
}

String _cycle(Object? value) => const {'MONTHLY': 'tháng', 'YEARLY': 'năm'}[value] ?? '$value';
String _allowanceValue(Object? value, String key) => value == null
    ? key == 'aiQuestionsPerMonth'
          ? 'Theo hạn mức gói hiệp hội'
          : 'Không giới hạn'
    : value == 0
    ? 'Không cho dùng'
    : '$value';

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
    final cycle = offer['billingCycle'];
    return AppPanel(
      children: [
        Row(
          children: [
            Expanded(child: Text(textOf(offer, 'name'), style: AppTypography.titleSmall)),
            if (current) const StatusBadge(label: 'Phiên bản mới', tone: StatusTone.info),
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
        ExpansionTile(
          title: const Text('Xem quyền lợi'),
          children: packageAllowanceWidgets(offer, fields),
        ),
        PackagePromotionNote(package: offer, renewal: renewal),
        FilledButton(
          onPressed: enabled ? onBuy : null,
          child: Text(paidTermOpen ? 'Đổi sang gói này' : 'Chọn gói này'),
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
          if (term['operation'] == 'CHANGE_PLAN')
            const Text(
              'Đổi gói ngay sau xác nhận thanh toán. Gói cũ vẫn hoạt động trước khi thanh toán thành công.',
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
            onPressed: busy
                ? null
                : () async {
                    final cubit = context.read<PackagePurchaseCubit>();
                    await context.push(
                      '/payments/membership/$id',
                      extra: MembershipCheckoutRequest(
                        subscriptionId: textOf(term, 'subscriptionId'),
                        invoiceId: textOf(term, 'billingInvoiceId'),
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
                    _purchaseAndCheckout(
                      context,
                      cubit,
                      cubit.retry(textOf(term, 'subscriptionId')),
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
    final kind = term['operation'] == 'CHANGE_PLAN'
        ? 'Đổi gói'
        : const {'RENEWAL': 'Gia hạn', 'NEW_PURCHASE': 'Mua mới'}[term['purchaseKind']];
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
            StatusBadge(
              label: term['replacedAt'] != null ? 'Đã kết thúc sớm' : statusLabel(status),
              tone: statusToneOf(status),
            ),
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
