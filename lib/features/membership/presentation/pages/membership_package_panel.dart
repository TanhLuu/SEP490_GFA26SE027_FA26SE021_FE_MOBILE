import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../../payment/data/payment_repository.dart';
import '../../data/membership_repository.dart';
import '../workflow_messages.dart';
import '../bloc/membership_benefits_cubit.dart';
import 'membership_benefit_widgets.dart';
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
    if (_request != null && _request!['packageVersionId'] != versionId) {
      return;
    }
    _request ??= {'packageVersionId': versionId, 'clientRequestId': newPaymentRequestId()};
    await _write(() => repository.purchasePackage(companyId, id, _request!));
  }

  Future<void> retry(String subscriptionId) =>
      _write(() => repository.retryPackageInvoice(companyId, id, subscriptionId));
  Future<void> _write(Future<Json> Function() action) async {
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
            notice: result['invoiceProvisioningStatus'] == 'PROVISIONED'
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

class MembershipPackagePanel extends StatelessWidget {
  const MembershipPackagePanel({super.key, required this.companyId, required this.member});
  final String companyId;
  final Json member;
  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) =>
            PackagePurchaseCubit(context.read<MembershipRepository>(), companyId, member)..load(),
      ),
      BlocProvider(
        create: (_) => MembershipBenefitsCubit(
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
        final benefits = context.watch<MembershipBenefitsCubit>().state;
        final pending = state.terms.any(
          (r) => jsonObject(r['subscription'])['status'] == 'PENDING',
        );
        final canBuy = const ['PENDING_FEE', 'ACTIVE', 'EXPIRED'].contains(member['status']);
        final end = DateTime.tryParse(textOf(member, 'endsAt'));
        final paidTermOpen =
            member['status'] == 'ACTIVE' && end != null && end.isAfter(DateTime.now());
        return RecordCard(
          title: 'Gói hội viên',
          children: [
            const Text(
              'Chọn gói sau khi hồ sơ được duyệt. Kỳ đã thanh toán giữ nguyên quyền lợi; gia hạn tạo kỳ mới.',
            ),
            if (benefits.busy) const LinearProgressIndicator(),
            if (benefits.failure != null)
              RecordError(
                failure: benefits.failure!,
                reload: context.read<MembershipBenefitsCubit>().load,
                message: workflowFailure(benefits.failure!),
              ),
            if (benefits.usage.isNotEmpty) MembershipBenefitUsageList(usage: benefits.usage),
            if (state.busy) const LinearProgressIndicator(),
            if (state.failure != null)
              RecordError(
                failure: state.failure!,
                reload: cubit.load,
                message: workflowFailure(state.failure!),
              ),
            if (state.notice != null) Text(state.notice!),
            if (!state.busy && state.offers.isEmpty)
              const Text('Hiệp hội chưa mở bán gói hội viên.'),
            if (canBuy && !pending)
              for (final offer in state.offers)
                RecordCard(
                  title: textOf(offer, 'name'),
                  children: [
                    RecordFacts(
                      row: offer,
                      fields: const {
                        'price': 'Giá mỗi kỳ',
                        'billingCycle': 'Chu kỳ',
                        'description': 'Mô tả',
                      },
                    ),
                    ...packageBenefitWidgets(offer['benefitLimits'], benefits.definitions),
                    PackagePromotionNote(
                      package: offer,
                      renewal:
                          member['packageId'] == offer['packageId'] && member['endsAt'] != null,
                    ),
                    FilledButton(
                      onPressed:
                          state.busy ||
                              state.failure != null ||
                              (paidTermOpen && member['packageId'] != offer['packageId'])
                          ? null
                          : () => cubit.purchase(textOf(offer, 'currentVersionId')),
                      child: Text(
                        paidTermOpen && member['packageId'] != offer['packageId']
                            ? 'Đổi gói sau khi hết kỳ hiện tại'
                            : paidTermOpen
                            ? 'Gia hạn gói'
                            : 'Chọn gói và tạo hóa đơn',
                      ),
                    ),
                  ],
                ),
            for (final item in state.terms)
              _PackageTerm(item: item, busy: state.busy, id: cubit.id),
          ],
        );
      },
    ),
  );
}

class _PackageTerm extends StatelessWidget {
  const _PackageTerm({required this.item, required this.busy, required this.id});
  final Json item;
  final bool busy;
  final String id;
  @override
  Widget build(BuildContext context) {
    final term = jsonObject(item['subscription']);
    final offer = jsonObject(item['packageVersion']);
    final definitions = context.watch<MembershipBenefitsCubit>().state.definitions;
    return RecordCard(
      title: '${textOf(offer, 'name')} · Phiên bản ${offer['version']}',
      status: textOf(term, 'status'),
      children: [
        ...packageBenefitWidgets(offer['benefitLimits'], definitions),
        RecordFacts(
          row: offer,
          fields: const {'description': 'Mô tả', 'price': 'Giá đã chọn', 'billingCycle': 'Chu kỳ'},
        ),
        PurchaseDiscountNote(term: term, price: num.tryParse('${offer['price']}') ?? 0),
        RecordFacts(
          row: term,
          fields: const {
            'startsAt': 'Bắt đầu kỳ',
            'endsAt': 'Hết hạn kỳ',
            'dueAt': 'Hạn thanh toán',
          },
        ),
        if (term['status'] == 'PENDING' && term['billingInvoiceId'] != null)
          FilledButton(
            onPressed: busy ? null : () => context.push('/payments/membership/$id'),
            child: const Text('Thanh toán gói'),
          ),
        if (term['status'] == 'PENDING' && term['billingInvoiceId'] == null)
          OutlinedButton(
            onPressed: busy
                ? null
                : () => context.read<PackagePurchaseCubit>().retry(textOf(term, 'subscriptionId')),
            child: const Text('Thử tạo lại hóa đơn'),
          ),
      ],
    );
  }
}
