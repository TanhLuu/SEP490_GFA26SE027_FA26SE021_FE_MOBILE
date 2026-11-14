import '../../../../core/network/request_id.dart';
import '../../domain/package_offer.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/network/json_readers.dart';

import '../../domain/membership_repository.dart';

class PackagePurchaseState {
  const PackagePurchaseState({
    this.offers = const [],
    this.terms = const [],
    this.busy = false,
    this.failure,
    this.notice,
  });
  final List<PackageOffer> offers;
  final List<PackageSubscriptionView> terms;
  final bool busy;
  final AppFailure? failure;
  final String? notice;
}

class PackagePurchaseCubit extends Cubit<PackagePurchaseState> {
  PackagePurchaseCubit(this.repository, this.companyId, this.member, {this.onChanged})
    : super(const PackagePurchaseState());
  final MembershipRepository repository;
  final String companyId;
  final MembershipRecord member;
  final VoidCallback? onChanged;
  Json? _request;
  String? _requestOperation;
  String get id => member.membershipId;
  AppFailure _failure(Object e) =>
      e is AppFailure ? e : const AppFailure(FailureCategory.unexpected);
  Future<void> load() async {
    if (state.busy) return;
    emit(PackagePurchaseState(offers: state.offers, terms: state.terms, busy: true));
    try {
      final options = await repository.packageOptions(companyId, member.tenantId);
      final terms = await repository.subscriptions(companyId, id);
      if (_request != null &&
          terms.any((item) => item.subscription.clientRequestId == _request!['clientRequestId'])) {
        _request = null;
        _requestOperation = null;
      }
      if (!isClosed) {
        emit(PackagePurchaseState(offers: options.packages, terms: terms));
      }
    } catch (e) {
      if (!isClosed) {
        emit(PackagePurchaseState(offers: state.offers, terms: state.terms, failure: _failure(e)));
      }
    }
  }

  Future<PackagePurchaseResult?> purchase(
    String versionId, {
    String operation = 'purchase',
    String? expectedSubscriptionId,
  }) async {
    if (state.busy) return null;
    if (state.terms.any((item) {
      final term = item.subscription;
      final starts = DateTime.tryParse((term.startsAt ?? ''));
      return term.status == 'PENDING' ||
          term.status == 'PAID' && starts != null && starts.isAfter(DateTime.now());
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
            'clientRequestId': newClientRequestId(),
          }
        : {
            'packageVersionId': versionId,
            'clientRequestId': newClientRequestId(),
            if (operation == 'change') 'acceptRemainingTimeLoss': true,
          };
    return _write(
      () => repository.buyPackage(companyId, id, _request!, operation: operation),
      notifyParent: false,
    );
  }

  Future<PackageRenewalQuote?> previewRenewal() async {
    if (state.busy) return null;
    final old = state;
    emit(PackagePurchaseState(offers: old.offers, terms: old.terms, busy: true));
    try {
      final quote = await repository.previewRenewal(companyId, id);
      if (!isClosed) emit(PackagePurchaseState(offers: old.offers, terms: old.terms));
      return quote;
    } catch (e) {
      if (!isClosed) {
        emit(PackagePurchaseState(offers: old.offers, terms: old.terms, failure: _failure(e)));
      }
      return null;
    }
  }

  Future<PackagePurchaseResult?> retry(String subscriptionId) =>
      _write(() => repository.retryInvoice(companyId, id, subscriptionId), notifyParent: false);
  Future<void> cancel(String subscriptionId) async {
    await _write(() async {
      await repository.cancelPackage(companyId, id, subscriptionId);
      return const PackagePurchaseResult();
    }, checkProvisioning: false);
  }

  Future<PackagePurchaseResult?> _write(
    Future<PackagePurchaseResult> Function() action, {
    bool checkProvisioning = true,
    bool notifyParent = true,
  }) async {
    if (state.busy) return null;
    final old = state;
    PackagePurchaseResult? completed;
    emit(PackagePurchaseState(offers: old.offers, terms: old.terms, busy: true));
    try {
      final result = await action();
      completed = result;
      final warnings = result.warnings;
      _request = null;
      _requestOperation = null;
      final terms = await repository.subscriptions(companyId, id);
      if (!isClosed) {
        emit(
          PackagePurchaseState(
            offers: old.offers,
            terms: terms,
            notice: warnings.isNotEmpty
                ? warnings
                      .map(
                        (w) =>
                            '${w.name}: đã dùng ${w.used}, hạn mức gói mới ${w.targetLimit}. Lượt đã dùng được giữ nguyên.',
                      )
                      .join('\n')
                : !checkProvisioning || result.invoiceProvisioningStatus == 'PROVISIONED'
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
